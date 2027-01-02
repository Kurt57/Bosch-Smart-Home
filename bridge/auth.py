"""Optional password for the bridge.

Off until someone sets a password – then every /api/ request needs a signed-in
device. Only the Python standard library is used.

* The password is stored as PBKDF2-SHA256 (salted), never in clear text.
* A signed-in device holds a random token in an HttpOnly cookie; on disk there
  is only its SHA-256, so auth.json alone does not let anyone in.
* Devices without a keyboard (Apple TV, a wall display) show a six-digit code
  that is confirmed on a device that is already signed in.
* Wrong passwords slow the sender down (per address).

Everything lives in auth.json next to config.json – a file of its own, so that
`shc_bridge.py password` works in a terminal while the bridge is running.
"""
from __future__ import annotations

import hashlib
import hmac
import json
import os
import secrets
import threading
import time

ITERATIONS = 600_000
MIN_LEN = 8
MAX_LEN = 200
IDLE_DAYS = 180                 # a device that was not seen this long has to sign in again
COOKIE_DAYS = 390               # browsers cap cookies at 400 days; renewed while in use
MAX_SESSIONS = 40
FREE_TRIES = 5                  # wrong passwords before the first pause
MAX_WAIT = 900
PAIR_TTL = 300
MAX_PAIRS = 8


def hash_password(pw: str, iterations: int = ITERATIONS) -> str:
    salt = secrets.token_bytes(16)
    dk = hashlib.pbkdf2_hmac("sha256", pw.encode("utf-8"), salt, iterations)
    return f"pbkdf2_sha256${iterations}${salt.hex()}${dk.hex()}"


def check_password(pw: str, stored: str) -> bool:
    try:
        kind, it, salt, want = str(stored).split("$")
        if kind != "pbkdf2_sha256":
            return False
        dk = hashlib.pbkdf2_hmac("sha256", pw.encode("utf-8"), bytes.fromhex(salt), int(it))
        return hmac.compare_digest(dk.hex(), want)
    except (ValueError, TypeError, OverflowError):
        return False


def password_problem(pw) -> str | None:
    if not isinstance(pw, str) or len(pw) < MIN_LEN:
        return f"Das Passwort braucht mindestens {MIN_LEN} Zeichen."
    if len(pw) > MAX_LEN:
        return f"Das Passwort darf höchstens {MAX_LEN} Zeichen haben."
    if len(set(pw)) < 4:
        return "Das Passwort ist zu einfach – nimm mehr verschiedene Zeichen."
    return None


def device_name(ua: str) -> str:
    """A name people recognise, from the browser's own description."""
    u = ua or ""
    if "HausDashboard" in u or "AppleTV" in u:
        return "Apple TV"
    if "iPhone" in u:
        return "iPhone"
    if "iPad" in u:
        return "iPad"
    if "Android" in u:
        return "Android-Handy" if "Mobile" in u else "Android-Tablet"
    if "Macintosh" in u:
        return "Mac oder iPad"              # iPadOS describes itself as a Mac
    if "Windows" in u:
        return "Windows-PC"
    if "CrOS" in u:
        return "Chromebook"
    if "Linux" in u or "X11" in u:
        return "Linux-Rechner"
    return "Gerät"


def _digest(token: str) -> str:
    return hashlib.sha256(token.encode("utf-8", "replace")).hexdigest()


class Auth:
    def __init__(self, path: str, now=time.time, iterations: int = ITERATIONS):
        self.path = path
        self._now = now
        self._iter = iterations
        self._lock = threading.RLock()
        self._hash_lock = threading.Lock()      # one password check at a time: it is slow on purpose
        self._data: dict = {}
        self._stamp = None
        self._broken = False
        self._fails: dict = {}                  # address → [count, blocked until]
        self._pairs: dict = {}                  # secret → {code, name, addr, ts, token}
        with self._lock:
            self._reload()

    # -- file ------------------------------------------------------------- #
    def _reload(self):
        """Picks up a change made in the terminal (password / password --clear)."""
        try:
            st = os.stat(self.path)
            stamp = (st.st_mtime_ns, st.st_size, st.st_ino)
        except FileNotFoundError:
            self._data, self._stamp, self._broken = {}, None, False
            return
        except OSError:
            self._broken = True
            return
        if stamp == self._stamp:
            return
        try:
            with open(self.path, encoding="utf-8") as fh:
                d = json.load(fh)
            if not isinstance(d, dict):
                raise ValueError("kein Objekt")
            self._data, self._broken = d, False
        except (OSError, ValueError):
            # unreadable: stay closed rather than open the house to everyone
            self._data, self._broken = {}, True
        self._stamp = stamp

    def _save(self):
        tmp = f"{self.path}.tmp"
        fd = os.open(tmp, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
        with open(fd, "w", encoding="utf-8") as fh:
            json.dump(self._data, fh, ensure_ascii=False, indent=1)
            fh.flush()
            try:
                os.fsync(fh.fileno())
            except OSError:
                pass
        os.replace(tmp, self.path)
        st = os.stat(self.path)
        self._stamp = (st.st_mtime_ns, st.st_size, st.st_ino)
        self._broken = False

    @property
    def enabled(self) -> bool:
        with self._lock:
            self._reload()
            return self._broken or bool(self._data.get("password"))

    @property
    def broken(self) -> bool:
        with self._lock:
            self._reload()
            return self._broken

    # -- password --------------------------------------------------------- #
    def wait_s(self, addr: str) -> int:
        with self._lock:
            f = self._fails.get(addr)
            return max(0, int(f[1] - self._now() + 0.999)) if f else 0

    def _failed(self, addr: str):
        with self._lock:
            now = self._now()
            if len(self._fails) > 500:
                self._fails = {a: f for a, f in self._fails.items() if f[1] > now}
            f = self._fails.setdefault(addr, [0, 0.0])
            f[0] += 1
            if f[0] >= FREE_TRIES:
                f[1] = now + min(MAX_WAIT, 15 * 2 ** (f[0] - FREE_TRIES))

    def verify(self, pw, addr: str) -> tuple[bool, str | None]:
        """(ok, message). Counts wrong tries; never says more than necessary."""
        with self._hash_lock:
            w = self.wait_s(addr)
            if w:
                return False, f"Zu viele falsche Versuche – bitte {w} s warten."
            with self._lock:
                self._reload()
                if self._broken:
                    return False, ("Die Datei auth.json ist beschädigt. Setze das Passwort am Rechner der Bridge neu: "
                                   "python3 shc_bridge.py password")
                stored = self._data.get("password")
            if not stored:
                return False, "Es ist kein Passwort gesetzt."
            if isinstance(pw, str) and 0 < len(pw) <= MAX_LEN and check_password(pw, stored):
                with self._lock:
                    self._fails.pop(addr, None)
                return True, None
            self._failed(addr)
            return False, "Das Passwort stimmt nicht."

    def set_password(self, pw: str, keep: str | None = None):
        """Sets or changes the password. All devices are signed out, except the
        one with the token `keep`."""
        p = password_problem(pw)
        if p:
            raise ValueError(p)
        h = hash_password(pw, self._iter)
        with self._lock:
            self._reload()
            old = self._data.get("sessions") or {}
            k = _digest(keep) if keep else None
            self._data = {"password": h, "sessions": {k: old[k]} if k in old else {}}
            self._pairs.clear()
            self._save()

    def clear(self):
        with self._lock:
            self._data, self._pairs = {}, {}
            try:
                os.unlink(self.path)
            except FileNotFoundError:
                pass
            self._stamp, self._broken = None, False

    # -- devices ---------------------------------------------------------- #
    def new_session(self, name: str, addr: str) -> str:
        token = secrets.token_urlsafe(32)
        with self._lock:
            self._reload()
            now = int(self._now())
            s = self._data.setdefault("sessions", {})
            for k in [k for k, v in s.items() if now - v.get("seen", 0) > IDLE_DAYS * 86400]:
                del s[k]
            while len(s) >= MAX_SESSIONS:
                del s[min(s, key=lambda k: s[k].get("seen", 0))]
            s[_digest(token)] = {"id": secrets.token_hex(6), "name": str(name)[:60], "created": now,
                                 "seen": now, "addr": str(addr)[:60]}
            self._save()
        return token

    def session(self, token: str | None) -> dict | None:
        """The device behind a token, or None. Notes about once an hour that it
        was seen, so that devices in use stay signed in."""
        if not token or len(token) > 200:
            return None
        with self._lock:
            self._reload()
            s = (self._data.get("sessions") or {}).get(_digest(token))
            if self._broken or not self._data.get("password") or not s:
                return None
            now = int(self._now())
            if now - s.get("seen", 0) > IDLE_DAYS * 86400:
                return None
            if now - s.get("seen", 0) >= 3600:
                s["seen"] = now
                try:
                    self._save()
                except OSError:
                    pass
            return s

    def devices(self, token: str | None = None) -> list:
        mine = _digest(token) if token else None
        with self._lock:
            self._reload()
            out = [{"id": v.get("id"), "name": v.get("name"), "created": v.get("created"), "seen": v.get("seen"),
                    "addr": v.get("addr"), "me": k == mine} for k, v in (self._data.get("sessions") or {}).items()]
        return sorted(out, key=lambda d: (not d["me"], -(d["seen"] or 0)))

    def sign_out(self, token: str | None = None, sid: str | None = None) -> bool:
        with self._lock:
            self._reload()
            s = self._data.get("sessions") or {}
            hit = [k for k, v in s.items() if (token and k == _digest(token)) or (sid and v.get("id") == sid)]
            for k in hit:
                del s[k]
            if hit:
                self._save()
            return bool(hit)

    # -- devices without a keyboard --------------------------------------- #
    def _pairs_clean(self):
        now = self._now()
        for k in [k for k, p in self._pairs.items() if now - p["ts"] > PAIR_TTL]:
            del self._pairs[k]

    def pair_start(self, name: str, addr: str) -> dict:
        with self._lock:
            self._pairs_clean()
            for k in [k for k, p in self._pairs.items() if p["addr"] == addr and not p["ok"]][:-2]:
                del self._pairs[k]                  # asked again and again: only the latest few count
            if len(self._pairs) >= MAX_PAIRS:
                raise ValueError("Gerade warten schon mehrere Geräte auf eine Freigabe – bitte in ein paar Minuten noch einmal.")
            used = {p["code"] for p in self._pairs.values()}
            code = next(c for c in iter(lambda: f"{secrets.randbelow(10 ** 6):06d}", None) if c not in used)
            secret = secrets.token_urlsafe(24)
            self._pairs[secret] = {"code": code, "name": str(name)[:60], "addr": addr, "ts": self._now(), "ok": False}
            return {"id": secret, "code": code, "expires_s": PAIR_TTL}

    def pair_find(self, code: str) -> dict | None:
        c = "".join(ch for ch in str(code or "") if ch.isdigit())
        with self._lock:
            self._pairs_clean()
            p = next((p for p in self._pairs.values() if p["code"] == c and not p["ok"]), None)
            return {"name": p["name"], "addr": p["addr"]} if p else None

    def pair_approve(self, code: str, name: str | None = None) -> dict | None:
        c = "".join(ch for ch in str(code or "") if ch.isdigit())
        with self._lock:
            self._pairs_clean()
            for p in self._pairs.values():
                if p["code"] == c and not p["ok"]:
                    p["ok"] = True
                    p["name"] = (str(name).strip()[:60] if name else "") or p["name"]
                    return {"name": p["name"], "addr": p["addr"]}
        return None

    def pair_poll(self, secret: str) -> tuple[str, str | None]:
        """('wait'|'gone'|'ok', token). The token is handed out exactly once."""
        with self._lock:
            self._pairs_clean()
            p = self._pairs.get(str(secret or ""))
            if not p:
                return "gone", None
            if not p["ok"]:
                return "wait", None
            del self._pairs[str(secret)]
            return "ok", self.new_session(p["name"], p["addr"])
