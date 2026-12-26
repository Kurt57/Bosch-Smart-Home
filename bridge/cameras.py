"""Bosch outdoor cameras (Eyes Außenkamera II, "Gen2") for Apple Home, the Apple TV
app and the web app – without Home Assistant.

The cameras speak neither HomeKit nor Matter. Since autumn 2026 they have an
official local interface ("Lokale Datenschnittstelle", switched on per camera in
the Bosch Smart Camera app): RTSP over TLS on port 9554, user "localuser" and the
password from the camera's sticker. Apple Home wants the HomeKit protocol, so a
small helper translates – the same way Home Assistant does it:

    camera ──RTSPS──> go2rtc ──HomeKit (HAP/SRTP)──> Apple Home (iPhone, Apple TV …)
                        └──RTSP on 127.0.0.1──> ffmpeg ──> stills (JPEG) and live
                                    video (HLS) for the web app and the Apple TV app

* go2rtc (MIT, one binary) and ffmpeg are not part of the repository. They are
  fetched once on request, pinned to a version and checked against a SHA-256.
* One go2rtc process per camera: several cameras behind one port only work with
  clients that send a Host header – and one camera never disturbs another.
* go2rtc's HTTP API stays closed: only the two HomeKit pairing paths are
  registered on the network port (its HLS answers every web site, "CORS *").
  Pictures leave through the bridge only.
* The camera is only contacted while somebody looks, and only once at a time.

Standard library only, like the rest of the bridge.
"""

from __future__ import annotations

import base64
import hashlib
import json
import os
import platform
import re
import secrets
import shutil
import signal
import socket
import ssl
import subprocess
import sys
import tarfile
import tempfile
import threading
import time
import zipfile
from concurrent.futures import ThreadPoolExecutor
from urllib.parse import quote, unquote, urlparse
from urllib.request import Request, urlopen

RTSPS_PORT = 9554                # Bosch Gen2: "Lokale Datenschnittstelle"
LOCAL_USER = "localuser"
MAX_CAMS = 8
PORT_FIRST = 8101                # HomeKit (TCP) and SRTP (UDP); +10000 on 127.0.0.1: RTSP for ffmpeg
RTSP_OFFSET = 10000

STILL_TTL = 10                   # seconds a still is served from memory
PROBE_OK_S, PROBE_RETRY_S = 6 * 3600, 300   # look at the camera's formats again after …
STILL_TIMEOUT = 20               # camera connect + wait for a key frame
LIVE_IDLE = 20                   # nobody fetched live video for so long: stop it
LIVE_START = 20                  # wait so long for the first piece of live video
LOG_MAX = 512 * 1024

# go2rtc: the version Home Assistant ships as well (2026.12)
GO2RTC_VERSION = "1.10.0"
_GO2RTC_URL = "https://github.com/AlexxIT/go2rtc/releases/download/v" + GO2RTC_VERSION + "/go2rtc_{}.tar.gz"
_GO2RTC = {                      # (system, machine) -> (asset, SHA-256 of the archive, bytes)
    ("darwin", "arm64"): ("darwin_arm64", "637090072bef360f373de716e5db8764f609282b871e2efaf942d2e5504fac2b", 7648256),
    ("darwin", "amd64"): ("darwin_amd64", "a3beaa83b66c66f53e8558e345928486bc44c211723be4933db7606d36480d59", 8336353),
    ("linux", "amd64"): ("linux_amd64", "345d02a82ccd36028d98ef821cdc50cedabe919710c0d7506a86ed0e397d179b", 8188212),
    ("linux", "arm64"): ("linux_arm64", "8951fda217fd637969b9936c8fc49ab2392e87fea6979b2ee99b755a70a8399d", 7346742),
    ("linux", "armv7"): ("linux_arm", "11a6140021ab9a56e452d4f73c0717f191a73da658ceaef893a30f39208a619f", 7716209),
    ("linux", "armv6"): ("linux_armv6", "8b50fb915571795f6653a6956b34aae860760150057160f8d0b76bb0856ac04c", 7727905),
}
# ffmpeg for the Mac: the static build from the PyPI package "imageio-ffmpeg"
# (with Opus, which HomeKit needs). Linux has ffmpeg in its package manager.
FFMPEG_VERSION = "0.8.2"
_PYPI = "https://files.pythonhosted.org/packages/"
_FFMPEG = {
    ("darwin", "arm64"): (
        _PYPI + "dc/4d/6dd3d55215c69761ffcdd5042ac761cc8b70f2777f363e0e7850336523d0/"
        "imageio_ffmpeg-0.8.2-py3-none-macosx_12_0_arm64.whl",
        "113f7c0b6ea4bbc67005ddb0d8b63ed27a35b01c13c79ea9c459442f627aa4f3", 22625837,
        "imageio_ffmpeg/binaries/ffmpeg-macos-aarch64-v9.0"),
    ("darwin", "amd64"): (
        _PYPI + "9a/ba/3fec33193ac1ac28eb1a096d753955fa1db6cb09affc9eb935f3f6abbb2f/"
        "imageio_ffmpeg-0.8.2-py3-none-macosx_10_13_x86_64.whl",
        "f9cbd6416cf0238f0e94167d91b3326b22d4588eeae1fd788c2e7cac9fc0c7c5", 26974745,
        "imageio_ffmpeg/binaries/ffmpeg-macos-x86_64-v9.0.2"),
}


class CamError(Exception):
    """A problem in words the user can act on; ``kind`` for the code, ``short`` for the
    small picture on the TV (no address on the living-room wall)."""

    _SHORT = {"refused": "Kein Zugang – Privatsphäre-Modus an?", "busy": "Kein Bild – Privatsphäre-Modus an?",
              "auth": "Das Passwort passt nicht", "timeout": "Nicht erreichbar", "dns": "Nicht erreichbar",
              "starting": "Verbindung startet …", "gone": "Diese Kamera gibt es nicht mehr"}

    def __init__(self, msg: str, kind: str = "error"):
        super().__init__(msg)
        self.kind = kind
        self.short = self._SHORT.get(kind, "Gerade kein Bild")


# --------------------------------------------------------------------------- #
# Settings (config.json → "cameras")
# --------------------------------------------------------------------------- #
_AUDIO = ("aac", "opus", "pcma", "pcmu", "pcm")


def new_id() -> str:
    return secrets.token_hex(4)


def split_url(raw: str) -> dict:
    """An own stream address → {"url" (without login), "user", "password"}.
    Raises CamError when it is not rtsp(s)://host/…"""
    raw = (raw or "").strip()
    m = re.fullmatch(r"(rtsps?)://(?:([^/]*)@)?([^/@\s]+)(/\S*)?", raw, re.I)
    if not m or len(raw) > 500:
        raise CamError("Die Stream-Adresse muss mit rtsp:// oder rtsps:// beginnen "
                       "(z. B. rtsps://192.168.1.40:9554/rtsp_tunnel?line=1&inst=1).", "url")
    scheme, login, host, path = m.group(1).lower(), m.group(2) or "", m.group(3), m.group(4) or "/"
    if not re.fullmatch(r"[A-Za-z0-9.\-]+(:\d{1,5})?", host):
        raise CamError("Die Stream-Adresse enthält keinen gültigen Gerätenamen und keine IP-Adresse.", "url")
    user, _, pw = login.partition(":")
    return {"url": f"{scheme}://{host}{path}", "user": unquote(user), "password": unquote(pw)}


def clean(raw) -> list:
    """The camera list from the config, checked and completed."""
    out, ids, ports = [], set(), set()
    for c in raw if isinstance(raw, list) else []:
        if not isinstance(c, dict) or len(out) >= MAX_CAMS:
            continue
        cid, ip, url = str(c.get("id") or ""), str(c.get("ip") or "").strip(), str(c.get("url") or "").strip()
        if not re.fullmatch(r"[a-z0-9]{4,16}", cid) or cid in ids or not (ip or url):
            continue
        try:
            port = int(c.get("port") or 0)
        except (TypeError, ValueError):
            port = 0
        if not (1024 <= port <= 55000) or port in ports:
            port = 0
        ids.add(cid)
        if port:
            ports.add(port)
        out.append({"id": cid, "name": (str(c.get("name") or "").strip() or "Kamera")[:40], "ip": ip, "url": url,
                    "user": str(c.get("user") or ""), "password": str(c.get("password") or ""),
                    "quality": "low" if c.get("quality") == "low" else "high",
                    "tv": c.get("tv", True) is not False, "port": port,
                    "video": c.get("video") if c.get("video") in ("h264", "h265") else "",   # "" = not seen yet
                    "audio": c["audio"] if c.get("audio") in _AUDIO else ""})
    for c in out:                        # ports are handed out once and then stay
        if not c["port"]:
            c["port"] = next(p for p in range(PORT_FIRST, PORT_FIRST + 200) if p not in ports)
            ports.add(c["port"])
    return out


def base_url(cam: dict) -> str:
    """Where the stream is – without the login."""
    if cam.get("url"):
        return cam["url"]
    return (f"rtsps://{cam['ip']}:{RTSPS_PORT}/rtsp_tunnel?line=1"
            f"&inst={2 if cam.get('quality') == 'low' else 1}&enableaudio=1")


def cam_host(cam: dict) -> str:
    return urlparse(base_url(cam)).hostname or ""


def _login(cam: dict) -> tuple:
    return cam.get("user") or ("" if cam.get("url") else LOCAL_USER), cam.get("password") or ""


# --------------------------------------------------------------------------- #
# Talking to the camera: is it there, does the password fit, which codecs?
# --------------------------------------------------------------------------- #
_HINT_LOCAL = ("In der Bosch Smart Camera App bei dieser Kamera die „Lokale Datenschnittstelle“ einschalten "
               "und den Privatsphäre-Modus ausschalten.")


def _tls_context() -> ssl.SSLContext:
    """The camera's certificate comes from Bosch's private CA – nothing to check it
    against. The password is never sent in the clear (RTSP Digest)."""
    ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_CLIENT)
    ctx.check_hostname = False
    ctx.verify_mode = ssl.CERT_NONE
    return ctx


def _why(exc: Exception) -> str:
    """A connection error in words."""
    if isinstance(exc, (ConnectionError, ssl.SSLEOFError)):
        return "sie legt sofort wieder auf"
    return str(getattr(exc, "reason", "") or exc)


def _md5(*parts) -> str:
    return hashlib.md5(":".join(parts).encode()).hexdigest()


class _Rtsp:
    """Just enough RTSP for a look at the stream (OPTIONS, DESCRIBE)."""

    def __init__(self, sock):
        self.sock, self.buf, self.cseq = sock, sock.makefile("rb"), 0

    def request(self, method: str, uri: str, auth: str = "", accept: str = "") -> tuple:
        self.cseq += 1
        lines = [f"{method} {uri} RTSP/1.0", f"CSeq: {self.cseq}", "User-Agent: haus-bridge"]
        if auth:
            lines.append("Authorization: " + auth)
        if accept:
            lines.append("Accept: " + accept)
        self.sock.sendall(("\r\n".join(lines) + "\r\n\r\n").encode())
        first = self.buf.readline(1000)
        if not first:
            raise ConnectionResetError("die Kamera hat aufgelegt")
        m = re.match(rb"RTSP/\d\.\d (\d{3})", first)
        if not m:
            raise CamError("Unter dieser Adresse antwortet etwas anderes als eine Kamera.", "notrtsp")
        head: dict = {}
        for _ in range(100):
            ln = self.buf.readline(4000).decode("latin1").strip()
            if not ln:
                break
            k, _, v = ln.partition(":")
            head.setdefault(k.strip().lower(), []).append(v.strip())
        try:
            n = min(200000, int((head.get("content-length") or ["0"])[0]))
        except ValueError:
            n = 0
        return int(m.group(1)), head, self.buf.read(n) if n else b""


def _auth(offer: str, method: str, uri: str, user: str, pw: str) -> str:
    """The login exactly as go2rtc does it (Basic, or Digest with MD5 and without
    qop) – what works here works there. "" = go2rtc cannot do this one."""
    if offer.startswith("Basic "):
        return "Basic " + base64.b64encode(f"{user}:{pw}".encode()).decode()
    if not offer.startswith("Digest") or "sha-" in offer.lower():
        return ""
    f = dict(re.findall(r'(\w+)="([^"]*)"', offer))
    realm, nonce = f.get("realm", ""), f.get("nonce", "")
    resp = _md5(_md5(user, realm, pw), nonce, _md5(method, uri))
    return f'Digest username="{user}", realm="{realm}", nonce="{nonce}", uri="{uri}", response="{resp}"'


def parse_sdp(sdp: str) -> dict:
    """The first video and audio codec of a stream description."""
    names = {"h264": "h264", "h265": "h265", "hevc": "h265", "mpeg4-generic": "aac", "mp4a-latm": "aac",
             "opus": "opus", "pcma": "pcma", "pcmu": "pcmu", "l16": "pcm"}
    out, kind = {"video": "", "audio": ""}, ""
    for ln in sdp.replace("\r", "").split("\n"):
        if ln.startswith("m="):
            p = ln[2:].split()
            kind = p[0] if p else ""
            if kind == "audio" and len(p) > 3 and p[3] in ("0", "8") and not out["audio"]:
                out["audio"] = "pcmu" if p[3] == "0" else "pcma"       # static types need no rtpmap
        m = re.match(r"a=rtpmap:\d+ ([\w\-]+)/", ln)
        if m and kind in out and not out[kind]:
            out[kind] = names.get(m.group(1).lower(), m.group(1).lower())
    return out


def probe(cam: dict, timeout: float = 6.0) -> dict:
    """Ask the camera for its stream description – the dialogue go2rtc will have.
    → {"video", "audio", "ms"}; a CamError says what is wrong and what helps."""
    uri = base_url(cam)
    u = urlparse(uri)
    host, port, tls = u.hostname or "", u.port or 554, u.scheme == "rtsps"
    bosch = not cam.get("url")
    user, pw = _login(cam)
    t0 = time.time()
    sock = None
    try:
        try:
            sock = socket.create_connection((host, port), timeout=timeout)
        except socket.gaierror:
            raise CamError(f"Der Name {host} lässt sich nicht auflösen – bitte die IP-Adresse eintragen.", "dns")
        except ConnectionRefusedError:
            raise CamError(f"{host} ist erreichbar, aber der lokale Zugang (Port {port}) ist zu. "
                           + (_HINT_LOCAL if bosch else "Ist RTSP in der Kamera eingeschaltet?"), "refused")
        except OSError:
            raise CamError(f"Unter {host} antwortet nichts auf Port {port}. Stimmt die IP-Adresse, ist die Kamera im "
                           "selben Netz (kein Gäste-WLAN) und eingeschaltet?" + (" " + _HINT_LOCAL if bosch else ""),
                           "timeout")
        sock.settimeout(timeout)
        if tls:
            try:
                sock = _tls_context().wrap_socket(sock, server_hostname=host)
            except (OSError, ValueError) as exc:
                raise CamError(f"Die Kamera ({host}) baut keine verschlüsselte Verbindung auf ({_why(exc)})."
                               + (" " + _HINT_LOCAL if bosch else ""), "tls")
        rtsp = _Rtsp(sock)
        rtsp.request("OPTIONS", uri)
        code, head, body = rtsp.request("DESCRIBE", uri, accept="application/sdp")
        if code == 401:
            offer = (head.get("www-authenticate") or [""])[0]
            if not pw:
                raise CamError("Die Kamera verlangt ein Passwort." + (" Es steht auf dem Aufkleber mit dem QR-Code an "
                               "der Kamera." if bosch else ""), "auth")
            auth = _auth(offer, "DESCRIBE", uri, user, pw)
            if not auth:
                raise CamError("Die Kamera verlangt ein Anmeldeverfahren, das go2rtc nicht beherrscht "
                               f"({re.sub(r'nonce=.*', '…', offer)[:80] or '?'}).", "authkind")
            code, head, body = rtsp.request("DESCRIBE", uri, auth=auth, accept="application/sdp")
        if code == 401:
            raise CamError("Die Kamera antwortet, aber das Passwort passt nicht." + (
                " Es ist das Passwort vom Aufkleber mit dem QR-Code an der Kamera – nicht das deines Bosch-Kontos. "
                "Groß-/Kleinschreibung zählt." if bosch else ""), "auth")
        if code in (400, 404, 454):
            raise CamError(f"Die Kamera kennt diese Stream-Adresse nicht (RTSP {code}).", "path")
        if code in (453, 503):
            raise CamError(f"Die Kamera gibt gerade kein Bild her (RTSP {code}): Privatsphäre-Modus an, oder es sehen "
                           "schon zu viele zu.", "busy")
        if code != 200:
            raise CamError(f"Die Kamera antwortet mit einem Fehler (RTSP {code}).", "rtsp")
        info = parse_sdp(body.decode("utf-8", "replace"))
        if info["video"] not in ("h264", "h265"):
            raise CamError(f"Unbekanntes Bildformat ({info['video'] or 'kein Bild'}).", "codec")
        info["ms"] = round((time.time() - t0) * 1000)
        return info
    except (socket.timeout, TimeoutError):
        raise CamError(f"Die Kamera ({host}) nimmt die Verbindung an, antwortet dann aber nicht.", "timeout")
    except (OSError, ValueError) as exc:
        raise CamError(f"Die Verbindung zur Kamera ({host}) riss ab ({_why(exc)})."
                       + (" " + _HINT_LOCAL if bosch else ""), "io")
    finally:
        if sock is not None:
            try:
                sock.close()
            except OSError:
                pass


def scan(prefix: str, skip: str = "", port: int = RTSPS_PORT, timeout: float = 0.6) -> list:
    """Every device of the /24 with the camera port open → [{"ip", "name"}]."""
    def check(ip):
        if ip == skip:
            return None
        try:
            socket.create_connection((ip, port), timeout=timeout).close()
        except OSError:
            return None
        try:
            name = socket.gethostbyaddr(ip)[0].split(".")[0]      # the router knows most names
        except OSError:
            name = ""
        return {"ip": ip, "name": name}
    with ThreadPoolExecutor(max_workers=40) as pool:          # macOS: 256 open files at most
        return [r for r in pool.map(check, [f"{prefix}.{i}" for i in range(1, 255)]) if r]


# --------------------------------------------------------------------------- #
# Helper programs: go2rtc and ffmpeg
# --------------------------------------------------------------------------- #
def _platform() -> tuple:
    m = platform.machine().lower()
    m = {"x86_64": "amd64", "aarch64": "arm64", "armv7l": "armv7", "armv8l": "armv7", "armv6l": "armv6"}.get(m, m)
    return platform.system().lower(), m


class Tools:
    """Finds, fetches and checks the two helper programs."""

    def __init__(self, folder: str):
        self.dir = os.path.join(folder, "bin")
        self.plat = _platform()
        self.busy = False
        self.error = None
        self.done = self.total = 0
        self._lock = threading.Lock()
        self._ff_checked: dict = {}

    def _path(self, name: str, version: str) -> str:
        """A folder per version, but plain file names: the Mac's firewall asks for
        "go2rtc", and go2rtc finds "ffmpeg" via PATH (it would split a path with spaces)."""
        return os.path.join(self.dir, f"{name}-{version}", name)

    def _find(self, name: str, version: str):
        """The fetched program; after an update of the bridge an older one until the
        new version is loaded."""
        try:
            old = sorted((n for n in os.listdir(self.dir) if n.startswith(name + "-")), reverse=True)
        except OSError:
            return None
        for p in [self._path(name, version)] + [os.path.join(self.dir, n, name) for n in old]:
            if os.access(p, os.X_OK):
                return p
        return None

    def go2rtc(self):
        return self._find("go2rtc", GO2RTC_VERSION)

    def ffmpeg(self):
        """The fetched ffmpeg, else one of the system – only with Opus and JPEG."""
        for p in (self._find("ffmpeg", FFMPEG_VERSION), shutil.which("ffmpeg"), "/opt/homebrew/bin/ffmpeg",
                  "/usr/local/bin/ffmpeg", "/usr/bin/ffmpeg"):
            if p and os.access(p, os.X_OK) and self._ff_ok(p):
                return p
        return None

    def _ff_ok(self, path: str) -> bool:
        try:
            st = os.stat(path)
        except OSError:
            return False
        key = (path, st.st_mtime, st.st_size)
        if key not in self._ff_checked:
            try:
                r = subprocess.run([path, "-hide_banner", "-encoders"], capture_output=True, text=True, timeout=30,
                                   stdin=subprocess.DEVNULL, errors="replace")
                self._ff_checked[key] = r.returncode == 0 and " libopus " in r.stdout and " mjpeg " in r.stdout
            except (OSError, subprocess.SubprocessError):
                self._ff_checked[key] = False
        return self._ff_checked[key]

    def ready(self) -> bool:
        return bool(self.go2rtc() and self.ffmpeg())

    def wanted(self) -> list:
        """What is missing or outdated → [(url, sha256, bytes, member in the archive, target file)]."""
        out = []
        go, ff = self._path("go2rtc", GO2RTC_VERSION), self._path("ffmpeg", FFMPEG_VERSION)
        if self.go2rtc() != go and self.plat in _GO2RTC:
            asset, sha, size = _GO2RTC[self.plat]
            out.append((_GO2RTC_URL.format(asset), sha, size, "go2rtc_" + asset, go))
        have = self.ffmpeg()
        if (not have or (have != ff and have.startswith(self.dir + os.sep))) and self.plat in _FFMPEG:
            url, sha, size, member = _FFMPEG[self.plat]
            out.append((url, sha, size, member, ff))
        return out

    def status(self) -> dict:
        go, ff = self.go2rtc(), self.ffmpeg()
        hint = None
        if not go and self.plat not in _GO2RTC:
            hint = f"Für dieses System ({' '.join(self.plat)}) gibt es go2rtc nicht fertig zum Laden."
        elif not ff and self.plat not in _FFMPEG:
            hint = "ffmpeg fehlt (mit Opus): im Terminal „sudo apt install ffmpeg“ ausführen."
        return {"ready": bool(go and ff), "go2rtc": bool(go), "ffmpeg": bool(ff), "busy": self.busy, "done": self.done,
                "total": self.total if self.busy else sum(w[2] for w in self.wanted()), "error": self.error, "hint": hint}

    def install(self, then=None) -> bool:
        """Fetch what is missing in the background; ``then`` runs after success."""
        with self._lock:
            if self.busy:
                return True
            todo = self.wanted()
            if not todo:
                return False
            self.busy, self.error, self.done, self.total = True, None, 0, sum(w[2] for w in todo)

        def run():
            try:
                for w in todo:
                    self._fetch(*w)
                self._tidy()
            except CamError as exc:
                self.error = str(exc)
            except Exception as exc:
                self.error = f"Laden fehlgeschlagen: {exc}"
            finally:
                self.busy = False
                if self.error:
                    print(f"[cams] {self.error}", file=sys.stderr)
            if then and not self.error:
                then()
        threading.Thread(target=run, daemon=True, name="cams-install").start()
        return True

    def _fetch(self, url, sha, size, member, target):
        os.makedirs(os.path.dirname(self.dir), mode=0o700, exist_ok=True)
        os.makedirs(os.path.dirname(target), exist_ok=True)
        fd, tmp = tempfile.mkstemp(prefix=".laden-", dir=self.dir)
        try:
            h, got = hashlib.sha256(), 0
            try:
                with os.fdopen(fd, "wb") as out, \
                        urlopen(Request(url, headers={"User-Agent": "haus-bridge"}), timeout=30,
                                context=ssl.create_default_context()) as r:
                    while True:
                        b = r.read(256 * 1024)
                        if not b:
                            break
                        got += len(b)
                        if got > size:
                            break                     # not the file we know – the checksum says so
                        out.write(b)
                        h.update(b)
                        self.done += len(b)
            except OSError as exc:
                raise CamError(f"{urlparse(url).hostname} ist nicht erreichbar ({getattr(exc, 'reason', exc)}).", "net")
            if h.hexdigest() != sha:
                raise CamError(f"Die geladene Datei von {urlparse(url).hostname} hat nicht die erwartete Prüfsumme – "
                               "sie wurde verworfen.", "sha")
            part = tmp + ".bin"
            try:                                      # exactly one known file, never by the names in the archive
                if url.endswith(".tar.gz"):
                    with tarfile.open(tmp, "r:gz") as t:
                        src = t.extractfile(member)
                        with open(part, "wb") as out:
                            shutil.copyfileobj(src, out)
                else:
                    with zipfile.ZipFile(tmp) as z, z.open(member) as src, open(part, "wb") as out:
                        shutil.copyfileobj(src, out)
                os.chmod(part, 0o755)
                r = subprocess.run([part, "-version"], capture_output=True, timeout=60, stdin=subprocess.DEVNULL)
                if r.returncode != 0:
                    raise OSError((r.stderr or b"").decode("utf-8", "replace").strip()[:200] or f"Code {r.returncode}")
                os.replace(part, target)
            except (OSError, subprocess.SubprocessError) as exc:
                raise CamError(f"{os.path.basename(target)} lässt sich auf diesem Rechner nicht starten: {exc}"
                               + (" (nötig ist macOS 13 oder neuer)" if self.plat[0] == "darwin" else ""), "start")
            finally:
                if os.path.exists(part):
                    os.unlink(part)
        finally:
            if os.path.exists(tmp):
                os.unlink(tmp)

    def _tidy(self):
        """Older versions of the helpers are not needed any more."""
        keep = {"go2rtc-" + GO2RTC_VERSION, "ffmpeg-" + FFMPEG_VERSION}
        for n in os.listdir(self.dir):
            if n.startswith(("go2rtc-", "ffmpeg-")) and n not in keep:
                shutil.rmtree(os.path.join(self.dir, n), ignore_errors=True)


# --------------------------------------------------------------------------- #
# HomeKit identity of a camera (homekit.yaml – go2rtc writes the pairings into it)
# --------------------------------------------------------------------------- #
def _new_pin() -> str:
    """8 random digits; HomeKit forbids the obvious ones."""
    while True:
        p = f"{secrets.randbelow(10 ** 8):08d}"
        if len(set(p)) > 1 and p not in ("12345678", "87654321"):
            return p


def homekit_name(name: str) -> str:
    """The name on the network: plain ASCII (go2rtc turns the rest into hyphens),
    and with "Kamera" in it – "Garten" alone could be another device's name."""
    for a, b in (("ä", "ae"), ("ö", "oe"), ("ü", "ue"), ("Ä", "Ae"), ("Ö", "Oe"), ("Ü", "Ue"), ("ß", "ss")):
        name = name.replace(a, b)
    name = " ".join(re.sub(r"[^A-Za-z0-9]+", " ", name).split())
    if not re.search(r"kamera|cam", name, re.I):
        name = ("Kamera " + name).strip()
    return name[:50]


class HomeKitFile:
    """Read and write go2rtc's HomeKit section. The private key and the pairings
    must survive everything – without them Apple Home shows "Keine Antwort"."""

    def __init__(self, path: str):
        self.path = path

    def read(self) -> dict:
        try:
            with open(self.path, encoding="utf-8") as fh:
                txt = fh.read()
        except OSError:
            return {}
        out = {k: v for k, v in re.findall(r'^\s+(pin|name|device_id|device_private): "?([^"\n]*)"?\s*$', txt, re.M)}
        out["pairings"] = re.findall(r"client_id=[^\s\"'&]+&client_public=[0-9a-fA-F]+&permissions=\d+", txt)
        return out if out.get("pin") and out.get("device_id") and out.get("device_private") else {}

    def write(self, d: dict):
        rows = ["homekit:", "  cam:"] + [f'    {k}: "{d[k]}"' for k in ("pin", "name", "device_id", "device_private")]
        if d.get("pairings"):
            rows += ["    pairings:"] + ["      - " + p for p in d["pairings"]]
        fd = os.open(self.path + ".tmp", os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
        with os.fdopen(fd, "w", encoding="utf-8") as fh:
            fh.write("\n".join(rows) + "\n")
            fh.flush()
            os.fsync(fh.fileno())
        os.replace(self.path + ".tmp", self.path)

    def ensure(self, name: str) -> dict:
        """Create the identity once; afterwards only the name may change."""
        d = self.read()
        if not d:
            if os.path.exists(self.path):             # unreadable: keep it for a look, never overwrite silently
                os.replace(self.path, self.path + ".defekt")
            mac = [0x5A] + [secrets.randbelow(256) for _ in range(5)]
            d = {"pin": _new_pin(), "device_id": ":".join(f"{b:02X}" for b in mac),
                 "device_private": secrets.token_hex(32), "pairings": []}
        if d.get("name") != name:
            d["name"] = name
            self.write(d)
        return d


# --------------------------------------------------------------------------- #
# The running part: go2rtc per camera, stills, live video
# --------------------------------------------------------------------------- #
# ffmpeg studies a stream for up to five seconds before it starts – a camera's needs no such care
_FF_QUICK = ["-hide_banner", "-loglevel", "error", "-nostdin", "-fflags", "nobuffer", "-probesize", "500000",
             "-analyzeduration", "300000", "-fpsprobesize", "0", "-rtsp_transport", "tcp"]


def _end(proc, wait: float = 4.0):
    """End a process and its children (own process group), hard if it must be."""
    if proc is None:
        return
    for sig, limit in ((signal.SIGTERM, wait), (signal.SIGKILL, 3.0)):
        try:
            os.killpg(proc.pid, sig)
        except OSError:
            pass
        try:
            proc.wait(limit)
            return
        except subprocess.TimeoutExpired:
            continue


def _ports_free(port: int) -> bool:
    """HomeKit (TCP), SRTP (UDP) and the internal RTSP port of a camera."""
    for typ, addr in ((socket.SOCK_STREAM, ("", port)), (socket.SOCK_DGRAM, ("", port)),
                      (socket.SOCK_STREAM, ("127.0.0.1", port + RTSP_OFFSET))):
        with socket.socket(socket.AF_INET, typ) as s:
            if typ == socket.SOCK_STREAM:
                s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
            try:
                s.bind(addr)
            except OSError:
                return False
    return True


def free_port(cams: list) -> int:
    """The first port no camera and no other program uses."""
    used = {c["port"] for c in cams}
    return next((p for p in range(PORT_FIRST, PORT_FIRST + 200) if p not in used and _ports_free(p)), PORT_FIRST)


class _Cam:
    """One camera at run time. Lock order: lock before live_lock."""

    def __init__(self, cam: dict, folder: str):
        self.cam, self.dir = cam, os.path.join(folder, cam["id"])
        self.hk = HomeKitFile(os.path.join(self.dir, "homekit.yaml"))
        self.lock = threading.RLock()    # starting and ending go2rtc
        self.proc = self.sig = None
        self.started = self.next_try = 0.0
        self.log_from = 0                # where the log of the current run begins
        self.fails = 0
        self.error = None                # why go2rtc does not run
        self.look_at = 0.0               # when to look at the camera's formats again
        self.look_err = None             # what the camera said last time (CamError)
        self.still = None                # last JPEG
        self.still_ts = 0.0
        self.still_err = None            # (time, CamError)
        self.still_lock = threading.Lock()
        self.live = None                 # {"proc", "dir", "used", "since"}
        self.live_lock = threading.Lock()

    def running(self) -> bool:
        p = self.proc
        return p is not None and p.poll() is None

    def rtsp(self, query: str) -> str:
        return f"rtsp://127.0.0.1:{self.cam['port'] + RTSP_OFFSET}/cam?{query}"


class CamManager(threading.Thread):
    """Keeps one go2rtc per camera running and serves stills and live video."""

    def __init__(self, folder: str, load, lan_ip, on_change=None):
        super().__init__(daemon=True, name="cams")
        self.folder = folder
        self.load = load                 # () -> clean camera list
        self.lan_ip = lan_ip             # () -> this computer's address
        self.on_change = on_change       # (id, {field: value}) – found out by itself, to be saved
        self.tools = Tools(folder)
        self.items: dict = {}            # id -> _Cam
        self.net = [None, 0, True]       # address, generation, up – see _watch_net
        self.net_ts = 0.0
        self.wake = threading.Event()
        self.halt = threading.Event()
        self._lock = threading.Lock()    # items
        self._auto_try = 0.0

    # -- life cycle ------------------------------------------------------- #
    def poke(self):
        self.wake.set()

    def run(self):
        self._end_orphans()
        last = time.time()
        while not self.halt.is_set():
            now = time.time()
            if now - last > 60:                  # the computer slept
                self.net[1] += 1
                self.net_ts = 0
            last = now
            try:
                self.step(now)
            except Exception as exc:             # one bad round must not end the cameras
                print(f"[cams] {exc}", file=sys.stderr)
            self.wake.wait(3.0)
            self.wake.clear()

    def stop(self):
        """End everything – before the bridge ends or restarts itself."""
        self.halt.set()
        self.wake.set()
        if self.is_alive() and threading.current_thread() is not self:
            self.join(10)
        with self._lock:
            todo, self.items = list(self.items.values()), {}
        ths = [threading.Thread(target=self._stop_cam, args=(c,), daemon=True) for c in todo]
        for t in ths:
            t.start()
        for t in ths:
            t.join(10)

    def _stop_cam(self, c: _Cam):
        with c.lock:
            proc, c.proc = c.proc, None
            _end(proc)                           # first: stills and live video hang on it
            try:
                os.unlink(os.path.join(c.dir, "go2rtc.pid"))
            except OSError:
                pass
        self._stop_live(c)

    def _end_orphans(self):
        """A bridge that was killed hard leaves its go2rtc behind: it would hold the
        port and answer Apple Home with old settings."""
        try:
            names = os.listdir(self.folder)
        except OSError:
            return
        for n in names:
            d = os.path.join(self.folder, n)
            try:
                with open(os.path.join(d, "go2rtc.pid"), encoding="ascii") as fh:
                    pid = int(fh.read().strip())
                cmd = subprocess.run(["ps", "-ww", "-o", "command=", "-p", str(pid)], capture_output=True, text=True,
                                     timeout=5, errors="replace").stdout
                if "go2rtc" in cmd and os.path.join(d, "homekit.yaml") in cmd:
                    os.killpg(pid, signal.SIGTERM)
                    time.sleep(0.5)
                os.unlink(os.path.join(d, "go2rtc.pid"))
            except (OSError, ValueError, subprocess.SubprocessError):
                continue

    def _watch_net(self, now: float):
        """go2rtc looks for the network once, at its start. A new address, a network
        that was away or a computer that slept therefore needs a new start – else
        Apple Home says "Keine Antwort"."""
        if now - self.net_ts < 15:
            return
        self.net_ts = now
        ip = self.lan_ip()
        up = bool(ip) and not ip.startswith("127.")
        if up and not self.net[2]:
            self.net[1] += 1
        if up:
            self.net[0] = ip
        self.net[2] = up

    def step(self, now: float):
        self._watch_net(now)
        cams = {c["id"]: c for c in self.load()}
        with self._lock:
            gone = [self.items.pop(i) for i in list(self.items) if i not in cams]
            for i, cam in cams.items():
                if i not in self.items:
                    self.items[i] = _Cam(cam, self.folder)
                self.items[i].cam = cam
            items = list(self.items.values())
        for c in gone:
            self._stop_cam(c)
            shutil.rmtree(c.dir, ignore_errors=True)
        if items and not self.tools.busy and now - self._auto_try > 3600:
            self._auto_try = now                 # an update of the bridge brought newer helpers
            if self.tools.ready():
                self.tools.install(then=self.poke)
        for c in items:
            if self.halt.is_set():
                return
            self._keep(c)
            self._stop_live(c, idle=True)
            if now >= c.look_at:
                c.look_at = now + PROBE_RETRY_S
                threading.Thread(target=self._look, args=(c,), daemon=True, name="cams-look").start()

    def _keep(self, c: _Cam):
        """go2rtc runs with the current settings – or is started (again)."""
        with c.lock:
            now, go, ff = time.time(), self.tools.go2rtc(), self.tools.ffmpeg()
            if not go or not ff:
                c.error = "Die Hilfsprogramme werden noch geladen." if self.tools.busy \
                    else "Die Hilfsprogramme fehlen noch."
                return
            sig = json.dumps([c.cam[k] for k in ("name", "ip", "url", "user", "password", "quality", "port", "video",
                                                 "audio")] + self.net[:2] + [go, ff])
            if c.running():
                if c.sig == sig:
                    if c.fails and now - c.started > 60:
                        c.fails = 0
                    self._trim_log(c)
                    return
                self._stop_cam(c)
                c.still_err = c.look_err = None
            elif c.proc is not None:             # it ended by itself
                rc = c.proc.poll()
                _end(c.proc)
                c.proc = None
                if c.sig == sig:
                    c.fails += 1
                    c.next_try = now + min(300, 5 * 2 ** min(6, c.fails - 1))
                    c.error = f"go2rtc hat sich beendet ({self._log_tail(c) or f'Code {rc}'}) – neuer Versuch folgt."
                    print(f"[cams] {c.cam['name']}: {c.error}", file=sys.stderr)
            if c.sig != sig:
                c.sig, c.fails, c.next_try = sig, 0, 0.0
            if now >= c.next_try and not self.halt.is_set():
                self._start(c, go, ff)

    def _start(self, c: _Cam, go: str, ff: str):
        cam = c.cam
        if not _ports_free(cam["port"]):
            c.fails += 1
            c.next_try = time.time() + 5
            c.error = f"Port {cam['port']} ist von einem anderen Programm belegt."
            if c.fails >= 3 and self.on_change:  # it stays taken: move on – Apple Home finds the new port by itself
                self.on_change(cam["id"], {"port": free_port(self.load())})
            return
        os.makedirs(c.dir, mode=0o700, exist_ok=True)
        c.hk.ensure(homekit_name(cam["name"]))
        user, pw = _login(cam)
        scheme, rest = base_url(cam).split("://", 1)
        # "rtspx" = TLS without a certificate check: the camera's comes from a private CA
        src = ("rtspx://" if scheme == "rtsps" else "rtsp://") + ("${CAM_LOGIN}@" if user else "") + rest \
            + "#backchannel=0"
        # HomeKit takes H.264 and Opus only; the rest is converted while someone watches
        conv = []
        if cam["video"] == "h265":
            conv.append("video=h264#width=min(1920\\,iw)#height=-2#bitrate=4M")
        if cam["audio"] and cam["audio"] != "opus":
            conv.append("audio=opus/16000")
        conf = {
            "app": {"modules": ["api", "rtsp", "exec", "ffmpeg", "homekit", "srtp"]},
            "api": {"listen": f":{cam['port']}", "allow_paths": ["/pair-setup", "/pair-verify"]},
            "rtsp": {"listen": f"127.0.0.1:{cam['port'] + RTSP_OFFSET}"},
            "srtp": {"listen": f":{cam['port']}"},
            "exec": {"allow_paths": ["ffmpeg"]},
            "log": {"format": "text", "level": "warn"},
            "streams": {"cam": [src] + (["ffmpeg:cam#" + "#".join(conv)] if conv else [])},
        }
        path = os.path.join(c.dir, "go2rtc.json")
        with open(path, "w", encoding="utf-8") as fh:
            json.dump(conf, fh, indent=1)
        env = {"PATH": os.path.dirname(ff) + os.pathsep + "/usr/bin:/bin",
               "HOME": os.path.expanduser("~"), "TMPDIR": tempfile.gettempdir(),
               # not in a file, and go2rtc hides it in its log
               "CAM_LOGIN": quote(user, safe="") + ":" + quote(pw, safe="")}
        log = open(os.path.join(c.dir, "go2rtc.log"), "ab")
        c.log_from = log.tell()
        try:
            c.proc = subprocess.Popen([go, "-c", c.hk.path, "-c", path], cwd=c.dir, env=env, stdin=subprocess.DEVNULL,
                                      stdout=log, stderr=subprocess.STDOUT, start_new_session=True)
            with open(os.path.join(c.dir, "go2rtc.pid"), "w", encoding="ascii") as fh:
                fh.write(str(c.proc.pid))
            c.started, c.error = time.time(), None
        except OSError as exc:
            c.next_try = time.time() + 60
            c.error = f"go2rtc startet nicht: {exc}"
        finally:
            log.close()

    @staticmethod
    def _trim_log(c: _Cam):
        p = os.path.join(c.dir, "go2rtc.log")
        try:
            if os.path.getsize(p) > LOG_MAX:
                os.truncate(p, 0)                # go2rtc appends, so it simply goes on
                c.log_from = 0
        except OSError:
            pass

    @staticmethod
    def _log_tail(c: _Cam) -> str:
        """The last line go2rtc wrote in this run."""
        try:
            with open(os.path.join(c.dir, "go2rtc.log"), "rb") as fh:
                fh.seek(max(c.log_from, os.path.getsize(fh.name) - 2000))
                rows = [r for r in fh.read().decode("utf-8", "replace").split("\n") if r.strip()]
        except OSError:
            return ""
        return rows[-1].strip()[:200] if rows else ""

    def _look(self, c: _Cam):
        """Ask the camera itself: is it there, which formats does it send (an update or
        a switch in the Bosch app may change them)? → None or a CamError."""
        cam = c.cam
        try:
            info = probe(cam)
        except CamError as exc:
            c.look_err = exc
            return exc
        c.look_err, c.look_at = None, time.time() + PROBE_OK_S
        new = {"video": info["video"], "audio": info["audio"] if info["audio"] in _AUDIO else ""}
        if base_url(cam) == base_url(c.cam) and any(c.cam[k] != v for k, v in new.items()) and self.on_change:
            self.on_change(cam["id"], new)
            self.poke()
            return CamError("Die Verbindung stellt sich gerade auf das Format der Kamera ein.", "starting")
        return None

    # -- asked by the bridge ---------------------------------------------- #
    def get(self, cid: str) -> _Cam:
        with self._lock:
            c = self.items.get(cid)
        if c is None:
            raise CamError("Diese Kamera gibt es nicht (mehr).", "gone")
        return c

    def status(self, cam: dict) -> dict:
        """State of one camera for the app – never the password."""
        with self._lock:
            c = self.items.get(cam["id"])
        hk = (c.hk if c else HomeKitFile(os.path.join(self.folder, cam["id"], "homekit.yaml"))).read()
        n, pin = len(hk.get("pairings") or []), hk.get("pin") or ""
        err = None
        if c:
            err = c.error or (c.still_err and str(c.still_err[1])) or (c.look_err and str(c.look_err))
        return {"id": cam["id"], "name": cam["name"], "ip": cam["ip"], "url": cam["url"], "user": cam["user"],
                "quality": cam["quality"], "tv": cam["tv"], "video": cam["video"], "audio": cam["audio"],
                "has_password": bool(cam["password"]), "port": cam["port"], "running": bool(c and c.running()),
                "error": err, "homekit_name": hk.get("name") or homekit_name(cam["name"]), "paired": n,
                "pin": f"{pin[:3]}-{pin[3:5]}-{pin[5:]}" if pin and not n else None,
                "still_ts": int(c.still_ts) if c and c.still_ts else None}

    def tv(self) -> list:
        """The cameras for the Apple TV app (addresses relative to the bridge)."""
        return [{"id": c["id"], "name": c["name"], "still": f"/api/cams/{c['id']}/still.jpg",
                 "live": f"/api/cams/{c['id']}/live/index.m3u8"}
                for c in self.load() if c["tv"]] if self.tools.ready() else []

    def unpair(self, cid: str):
        """A fresh HomeKit identity with a new code – for Apple Home a new device."""
        c = self.get(cid)
        with c.lock:
            self._stop_cam(c)
            try:
                os.unlink(c.hk.path)
            except OSError:
                pass
            c.sig = None
            self._keep(c)

    def _wait_up(self, c: _Cam, limit: float = 6.0):
        """go2rtc answers a moment after its start."""
        end = time.time() + limit
        while time.time() < end and not self.halt.is_set():
            if c.running():
                try:
                    socket.create_connection(("127.0.0.1", c.cam["port"] + RTSP_OFFSET), timeout=1).close()
                    return
                except OSError:
                    pass
            elif c.error:
                break
            time.sleep(0.15)
        raise CamError(c.error or "Die Verbindung zur Kamera startet noch – gleich noch einmal versuchen.", "starting")

    def still(self, cid: str) -> tuple:
        """(JPEG, time) – from memory if young enough; one request at a time per camera."""
        c = self.get(cid)
        with c.still_lock:
            now = time.time()
            if c.still and now - c.still_ts < STILL_TTL:
                return c.still, c.still_ts
            if c.still_err and now - c.still_err[0] < STILL_TTL:
                raise c.still_err[1]
            try:
                self._wait_up(c)
                jpg = b""
                try:
                    jpg = subprocess.run(
                        [self.tools.ffmpeg()] + _FF_QUICK + ["-skip_frame", "nokey", "-i", c.rtsp("video"),
                         "-frames:v", "1", "-vf",
                         "scale=w='min(1280,iw)':h=-2", "-q:v", "4", "-f", "image2pipe", "-c:v", "mjpeg", "pipe:1"],
                        capture_output=True, timeout=STILL_TIMEOUT, stdin=subprocess.DEVNULL).stdout
                except (OSError, subprocess.SubprocessError):
                    pass
                if jpg[:2] != b"\xff\xd8":
                    raise self._look(c) or CamError("Die Kamera ist verbunden, liefert aber gerade kein Bild.", "nopic")
            except CamError as exc:
                if exc.kind != "starting":
                    c.still_err = (time.time(), exc)
                raise
            c.still, c.still_ts, c.still_err, c.look_err = jpg, time.time(), None, None
            return c.still, c.still_ts

    # live video (HLS): the camera's picture is only repacked, not computed anew
    _LIVE_FILE = re.compile(r"index\.m3u8|init\.mp4|s\d{1,12}\.(?:ts|m4s)")

    def live_file(self, cid: str, name: str) -> tuple:
        """(bytes, content type) of the playlist or of a piece of video. Asking for the
        playlist starts the live video; LIVE_IDLE seconds without a request end it."""
        c = self.get(cid)
        if not self._LIVE_FILE.fullmatch(name):
            raise CamError("Unbekannte Datei.", "gone")
        if name != "index.m3u8":
            lv = c.live
            if not lv:
                raise CamError("Das Livebild ist schon beendet.", "gone")
            lv["used"] = time.time()
            return self._read(lv, name), "video/mp2t" if name.endswith(".ts") else "video/mp4"
        with c.live_lock:
            end = time.time() + LIVE_START
            for patient in (False, True):
                if c.live is None or c.live["proc"].poll() is not None:
                    self._drop_live(c)
                    self._start_live(c, patient)
                lv = c.live
                while time.time() < end and not self.halt.is_set():
                    lv["used"] = time.time()
                    try:
                        data = self._read(lv, name)
                    except CamError:
                        data = b""
                    # players give up on a list with a single piece; more only comes with the next key frame
                    if data.count(b"#EXTINF") > 1 or (data and time.time() - lv["since"] > 8):
                        return data, "application/vnd.apple.mpegurl"
                    if lv["proc"].poll() is not None:
                        break                    # ended without a picture: once more, with patience
                    time.sleep(0.1)
            self._drop_live(c)
        raise self._look(c) or CamError("Die Kamera ist verbunden, liefert aber gerade kein Video.", "nopic")

    @staticmethod
    def _read(lv: dict, name: str) -> bytes:
        try:
            with open(os.path.join(lv["dir"], name), "rb") as fh:
                return fh.read()
        except OSError:
            raise CamError("Dieses Stück Video gibt es nicht (mehr).", "gone")

    def _start_live(self, c: _Cam, patient: bool):
        """``patient``: study the stream until its first key frame. Only needed if the
        camera does not announce its picture size – it costs two seconds."""
        self._wait_up(c)
        d, h265, audio = tempfile.mkdtemp(prefix="haus-cam-"), c.cam["video"] == "h265", c.cam["audio"]
        cmd = [self.tools.ffmpeg()] + _FF_QUICK
        if patient:
            cmd += ["-probesize", "5000000", "-analyzeduration", "8000000"]
        cmd += ["-i", c.rtsp("video&audio=" + audio if audio else "video"), "-c:v", "copy"]
        if h265:
            cmd += ["-tag:v", "hvc1", "-hls_segment_type", "fmp4", "-hls_fmp4_init_filename", "init.mp4"]
        if audio:
            cmd += ["-c:a", "aac", "-ac", "1", "-ar", "32000", "-b:a", "64k", "-af", "aresample=async=1"]
        cmd += ["-f", "hls", "-hls_time", "1", "-hls_list_size", "8", "-hls_delete_threshold", "4",
                "-hls_start_number_source", "epoch",       # the numbers go on after a restart
                "-hls_flags", "delete_segments+independent_segments+omit_endlist+temp_file",
                "-hls_segment_filename", "s%d." + ("m4s" if h265 else "ts"), "index.m3u8"]
        try:
            p = subprocess.Popen(cmd, cwd=d, stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL,
                                 stderr=subprocess.DEVNULL, start_new_session=True)
        except OSError as exc:
            shutil.rmtree(d, ignore_errors=True)
            raise CamError(f"ffmpeg startet nicht: {exc}", "start")
        c.live = {"proc": p, "dir": d, "used": time.time(), "since": time.time()}

    def _stop_live(self, c: _Cam, idle: bool = False):
        """End the live video; ``idle``: only if nobody fetches it any more."""
        def done():
            lv = c.live
            return lv is not None and (not idle or time.time() - lv["used"] > LIVE_IDLE or lv["proc"].poll() is not None)
        if done():
            with c.live_lock:
                if done():
                    self._drop_live(c)

    @staticmethod
    def _drop_live(c: _Cam):
        lv, c.live = c.live, None
        if lv:
            _end(lv["proc"], 2.0)
            shutil.rmtree(lv["dir"], ignore_errors=True)
