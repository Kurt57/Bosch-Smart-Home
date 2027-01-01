package main

import (
	"context"
	"fmt"
	"io"
	"net"
	"net/http"
	"net/http/httptest"
	"net/http/httputil"
	"net/url"
	"os"
	"strings"
	"testing"
	"time"

	"golang.org/x/net/proxy"
	"tailscale.com/net/netns"
	"tailscale.com/tailcfg"
	"tailscale.com/tsnet"
	"tailscale.com/tstest/integration"
	"tailscale.com/tstest/integration/testcontrol"
	"tailscale.com/types/logger"
)

// network starts a whole Tailscale network on this computer – sign-in server and
// relay – with one device "bridge" in it that answers on port 8090. Nothing here
// touches the real Tailscale.
func network(t *testing.T, listen string, answer http.Handler) *testcontrol.Server {
	t.Helper()
	netns.SetEnabled(false)
	control := &testcontrol.Server{
		DERPMap:        integration.RunDERPAndSTUN(t, logger.Discard, "127.0.0.1"),
		DNSConfig:      &tailcfg.DNSConfig{Proxied: true},
		MagicDNSDomain: "test.ts.net",
		Logf:           logger.Discard,
	}
	ln, err := net.Listen("tcp", listen)
	if err != nil {
		t.Fatal(err)
	}
	web := httptest.NewUnstartedServer(control)
	web.Listener.Close()
	web.Listener = ln
	control.HTTPTestServer = web
	web.Start()
	t.Cleanup(web.Close)

	bridge := &tsnet.Server{Dir: t.TempDir(), Hostname: "bridge", ControlURL: web.URL, Logf: logger.Discard, UserLogf: logger.Discard}
	t.Cleanup(func() { bridge.Close() })
	ctx, cancel := context.WithTimeout(context.Background(), 30*time.Second)
	defer cancel()
	if _, err := bridge.Up(ctx); err != nil {
		t.Fatal(err)
	}
	port, err := bridge.Listen("tcp", ":8090")
	if err != nil {
		t.Fatal(err)
	}
	go http.Serve(port, answer)
	return control
}

func wait(t *testing.T, n *Node, what string, good func(Status) bool) Status {
	t.Helper()
	var st Status
	for end := time.Now().Add(30 * time.Second); time.Now().Before(end); time.Sleep(50 * time.Millisecond) {
		if st = n.Status(); good(st) {
			return st
		}
	}
	t.Fatalf("%s: still %+v", what, st)
	return st
}

func on(s Status) bool { return s.State == "on" && len(s.Peers) > 0 }

func fetch(st Status, secret, address string) (string, error) {
	d, err := proxy.SOCKS5("tcp", fmt.Sprint("127.0.0.1:", st.Port), &proxy.Auth{User: "tsnet", Password: secret}, proxy.Direct)
	if err != nil {
		return "", err
	}
	c := &http.Client{Timeout: 15 * time.Second, Transport: &http.Transport{Dial: d.Dial, DisableKeepAlives: true}}
	r, err := c.Get(address)
	if err != nil {
		return "", err
	}
	defer r.Body.Close()
	b, err := io.ReadAll(r.Body)
	return string(b), err
}

func TestNode(t *testing.T) {
	control := network(t, "127.0.0.1:0", http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) { io.WriteString(w, "hello "+r.Host) }))
	control.RequireAuth = true
	dir, n := t.TempDir(), &Node{}
	t.Cleanup(n.Stop)
	if s := n.Status(); s.State != "off" {
		t.Fatal(s)
	}
	if err := n.Start(dir, "iphone", control.HTTPTestServer.URL); err != nil {
		t.Fatal(err)
	}
	st := wait(t, n, "sign-in address", func(s Status) bool { return s.State == "login" && s.URL != "" })
	if st.Port != 0 || st.Secret != "" {
		t.Fatal("proxy offered before the sign-in")
	}
	if !control.CompleteAuth(st.URL) {
		t.Fatal("sign-in refused")
	}
	st = wait(t, n, "connected", on)
	if st.Name != "iphone" || st.User == "" || !strings.HasPrefix(st.IP, "100.") || st.Peers[0].Name != "bridge" {
		t.Fatalf("%+v", st)
	}
	home := "http://" + st.Peers[0].IP + ":8090/"
	check := func(when string, st Status) {
		t.Helper()
		if got, err := fetch(st, st.Secret, home); err != nil || !strings.HasPrefix(got, "hello 100.") {
			t.Fatal(when, got, err)
		}
	}
	check("first", st)
	if got, err := fetch(st, "wrong", home); err == nil {
		t.Fatal("the proxy let a stranger in: ", got)
	}

	// back to the foreground: nothing wrong → same door; sockets gone → a new one
	if err := n.Wake(); err != nil || n.Status().Port != st.Port {
		t.Fatal("wake changed a healthy proxy", err)
	}
	n.ln.Close()
	if err := n.Wake(); err != nil {
		t.Fatal(err)
	}
	st = wait(t, n, "after wake", on)
	check("after wake", st)

	// next start of the app: still signed in, same address
	ip := st.IP
	n.Stop()
	n = &Node{}
	began := time.Now()
	if err := n.Start(dir, "iphone", control.HTTPTestServer.URL); err != nil {
		t.Fatal(err)
	}
	st = wait(t, n, "restart", func(s Status) bool {
		if s.State == "login" {
			t.Fatal("asks for the sign-in again")
		}
		return on(s)
	})
	check("after restart", st)
	t.Logf("restart to first answer: %v", time.Since(began).Round(time.Millisecond))
	if st.IP != ip {
		t.Fatal("new address after a restart")
	}

	// sign out: the key is gone, the next start asks again
	if err := n.Forget(dir); err != nil {
		t.Fatal(err)
	}
	if left, _ := os.ReadDir(dir); len(left) > 0 {
		t.Fatal("left behind: ", left)
	}
	if err := n.Start(dir, "iphone", control.HTTPTestServer.URL); err != nil {
		t.Fatal(err)
	}
	wait(t, n, "sign-in after forget", func(s Status) bool { return s.State == "login" && s.URL != "" })
	n.Stop()
}

// For the walk through the app in the simulator (.github/workflows/ios.yml): a test
// network whose "bridge" passes everything on to the demo bridge.
//
//	TESTNET=127.0.0.1:8099 BRIDGE=http://127.0.0.1:8090 go test -run TestNetwork -timeout 0
func TestNetwork(t *testing.T) {
	listen, target := os.Getenv("TESTNET"), os.Getenv("BRIDGE")
	if listen == "" {
		t.Skip("only for the simulator")
	}
	to, err := url.Parse(target)
	if err != nil {
		t.Fatal(err)
	}
	network(t, listen, httputil.NewSingleHostReverseProxy(to))
	fmt.Println("test network ready")
	select {}
}
