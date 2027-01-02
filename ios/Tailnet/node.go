// Package main is the small piece of Go inside the iPhone app: a Tailscale node
// (Tailscale's own library tsnet) that lives in the app alone. No VPN profile, no
// entry in the iOS settings; nothing but this app's requests to the bridge uses it.
package main

import (
	"context"
	"crypto/rand"
	"encoding/hex"
	"errors"
	"net"
	"os"
	"path/filepath"
	"sort"
	"strings"
	"sync"
	"time"

	"tailscale.com/client/local"
	"tailscale.com/envknob"
	"tailscale.com/net/netns"
	"tailscale.com/net/socks5"
	"tailscale.com/tsnet"
	"tailscale.com/types/logger"
)

// Peer is another device in the tailnet.
type Peer struct {
	Name   string `json:"name"`
	IP     string `json:"ip"`
	OS     string `json:"os"`
	Online bool   `json:"online"`
}

// Status is what the app shows.
type Status struct {
	State   string `json:"state"` // off, start, login, approve, on
	URL     string `json:"url,omitempty"`
	User    string `json:"user,omitempty"`
	Name    string `json:"name,omitempty"`
	IP      string `json:"ip,omitempty"`
	Port    int    `json:"port,omitempty"` // SOCKS5 proxy on 127.0.0.1, name "tsnet"
	Secret  string `json:"secret,omitempty"`
	Problem string `json:"problem,omitempty"`
	Peers   []Peer `json:"peers"`
}

// Node holds the one Tailscale node of the app.
type Node struct {
	mu     sync.Mutex
	srv    *tsnet.Server
	lc     *local.Client
	ln     net.Listener
	dir    string
	secret string
}

func init() {
	// no log uploads; the library is also built without them (see build.sh)
	envknob.Setenv("TS_NO_LOGS_NO_SUPPORT", "true")
}

// Start brings the node up. It returns as soon as the node runs, long before it
// is connected: follow Status. Calling it again changes nothing.
func (n *Node) Start(dir, host, control string) error {
	n.mu.Lock()
	defer n.mu.Unlock()
	if n.srv != nil {
		return nil
	}
	if dir == "" {
		return errors.New("no folder")
	}
	if err := os.MkdirAll(dir, 0o700); err != nil {
		return err
	}
	os.Setenv("TS_LOGS_DIR", dir)
	if control != "" {
		// only the test network on one Mac has its own sign-in server; its traffic stays
		// on that Mac and must not be tied to the network card
		netns.SetEnabled(false)
	}
	srv := &tsnet.Server{Dir: dir, Hostname: host, ControlURL: control, Logf: logger.Discard, UserLogf: logger.Discard}
	if err := srv.Start(); err != nil {
		srv.Close()
		return err
	}
	lc, err := srv.LocalClient()
	if err != nil {
		srv.Close()
		return err
	}
	var b [16]byte
	if _, err := rand.Read(b[:]); err != nil {
		srv.Close()
		return err
	}
	n.srv, n.lc, n.dir, n.secret = srv, lc, dir, hex.EncodeToString(b[:])
	return n.listen()
}

// listen opens the proxy. It asks for a password that only this app knows, so that
// other apps on the iPhone cannot use the connection.
func (n *Node) listen() error {
	ln, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		return err
	}
	n.ln = ln
	p := &socks5.Server{Logf: logger.Discard, Username: "tsnet", Password: n.secret, Dialer: n.srv.Dial}
	go p.Serve(ln)
	return nil
}

// Wake is for the return to the foreground: iOS takes the sockets of a sleeping
// app away. Renews the proxy if needed and looks at the network afresh.
func (n *Node) Wake() error {
	n.mu.Lock()
	defer n.mu.Unlock()
	if n.srv == nil {
		return nil
	}
	if m, ok := n.srv.Sys().NetMon.GetOK(); ok {
		m.InjectEvent()
	}
	if c, ok := n.srv.Sys().MagicSock.GetOK(); ok {
		c.Rebind()
		c.ReSTUN("app-active")
	}
	if n.ln != nil {
		c, err := net.DialTimeout("tcp", n.ln.Addr().String(), time.Second)
		if err == nil {
			// a dead listener can still take connections: does the proxy answer?
			c.SetDeadline(time.Now().Add(time.Second))
			_, err = c.Write([]byte{5, 1, 2})
			if err == nil {
				_, err = c.Read(make([]byte, 2))
			}
			c.Close()
		}
		if err == nil {
			return nil
		}
		n.ln.Close()
	}
	return n.listen()
}

// Status asks the node how it is doing.
func (n *Node) Status() Status {
	n.mu.Lock()
	lc, ln, secret := n.lc, n.ln, n.secret
	n.mu.Unlock()
	if lc == nil {
		return Status{State: "off", Peers: []Peer{}}
	}
	out := Status{State: "start", Peers: []Peer{}}
	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()
	st, err := lc.Status(ctx)
	if err != nil {
		out.Problem = err.Error()
		return out
	}
	switch st.BackendState {
	case "Running":
		out.State = "on"
	case "NeedsLogin":
		out.State, out.URL = "login", st.AuthURL
	case "NeedsMachineAuth":
		out.State = "approve"
	}
	if len(st.Health) > 0 && out.State != "on" {
		out.Problem = st.Health[0]
	}
	if len(st.TailscaleIPs) > 0 {
		out.IP = st.TailscaleIPs[0].String()
	}
	if st.Self != nil {
		out.Name = st.Self.HostName
		if u, ok := st.User[st.Self.UserID]; ok {
			out.User = u.LoginName
		}
	}
	if ln != nil && out.State == "on" {
		out.Port, out.Secret = ln.Addr().(*net.TCPAddr).Port, secret
	}
	for _, p := range st.Peer {
		if len(p.TailscaleIPs) == 0 {
			continue
		}
		name := p.HostName
		if d, _, ok := strings.Cut(p.DNSName, "."); ok && d != "" {
			name = d
		}
		out.Peers = append(out.Peers, Peer{Name: name, IP: p.TailscaleIPs[0].String(), OS: p.OS, Online: p.Online})
	}
	sort.Slice(out.Peers, func(i, j int) bool {
		a, b := out.Peers[i], out.Peers[j]
		if a.Online != b.Online {
			return a.Online
		}
		return a.Name < b.Name
	})
	return out
}

// Login asks for a fresh sign-in address (the old one runs out after a while).
func (n *Node) Login() error {
	n.mu.Lock()
	lc := n.lc
	n.mu.Unlock()
	if lc == nil {
		return errors.New("not running")
	}
	ctx, cancel := context.WithTimeout(context.Background(), 20*time.Second)
	defer cancel()
	return lc.StartLoginInteractive(ctx)
}

// Stop ends the node; the sign-in is kept for the next Start.
func (n *Node) Stop() {
	n.mu.Lock()
	defer n.mu.Unlock()
	if n.ln != nil {
		n.ln.Close()
	}
	if n.srv != nil {
		n.srv.Close()
	}
	n.srv, n.lc, n.ln = nil, nil, nil
}

// Forget signs this device out and deletes its key.
func (n *Node) Forget(dir string) error {
	n.mu.Lock()
	lc := n.lc
	n.mu.Unlock()
	if lc != nil {
		ctx, cancel := context.WithTimeout(context.Background(), 8*time.Second)
		lc.Logout(ctx)
		cancel()
	}
	n.Stop()
	var bad error
	for _, pattern := range []string{"tailscaled*", "derpmap*", "certs", "files", "profile-data"} {
		found, _ := filepath.Glob(filepath.Join(dir, pattern))
		for _, f := range found {
			if err := os.RemoveAll(f); err != nil {
				bad = err
			}
		}
	}
	return bad
}
