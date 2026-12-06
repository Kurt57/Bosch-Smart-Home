#!/usr/bin/env python3
"""LED strip as a signal display – standard library only.

The bridge paints its hints (window open, bins, PV surplus, price, heat pump …)
onto an LED strip: the strip is split into FIELDS, each field shows one signal.
Three ways to drive a strip:

Govee Cloud – Govee Developer API, needs the personal API key (Govee Home app →
Profil → Einstellungen → „Apply for API Key“, it arrives by e-mail)
    GET  https://openapi.api.govee.com/router/api/v1/user/devices
    POST https://openapi.api.govee.com/router/api/v1/device/control
         {"requestId": "…", "payload": {"sku": "H619A", "device": "AA:BB:…",
          "capability": {"type": "devices.capabilities.segment_color_setting",
                         "instance": "segmentedColorRgb",
                         "value": {"segment": [0, 1, 2], "rgb": 16711680}}}}
    header ``Govee-API-Key``. RGBIC strips are split into SEGMENTS (often 10–15),
    not single LEDs; one request sets ONE colour on a list of segments. Govee's
    limits: 10 control requests per minute and device, 10 000 requests a day per
    account (HTTP 429 beyond). So the bridge sends only what changed, groups the
    segments by colour and stays below LIMIT_PER_MIN / LIMIT_PER_DAY.

Govee LAN – local, no account; switch on „LAN Control“ for the device in the
Govee Home app (not every model has it)
    discovery: UDP multicast 239.255.255.250:4001 {"msg":{"cmd":"scan","data":{"account_topic":"reserve"}}}
               the devices answer on UDP port 4002 of the asking computer
    control:   UDP to <device-ip>:4003 – turn / brightness / colorwc / devStatus
    Officially the whole strip has ONE colour over LAN – no segments.

WLED – open-source firmware for ESP8266/ESP32 with WS2812B/SK6812 strips,
every LED on its own, local HTTP
    GET  http://<host>/json/info   → leds.count, name, version
    GET  http://<host>/json/state  → the segments (start/stop)
    POST http://<host>/json/state  {"on": true, "bri": 128,
                                    "seg": [{"id": 0, "i": [0, 10, "FF0000", 10, 20, "00FF00"]}]}
    "i" = individual LEDs: start, stop (exclusive), colour – ranges keep it short.
    While "i" is used the segment is frozen (its effect pauses); a power cycle
    or a change in the WLED app ends that – the bridge simply sends again.

Nothing here knows about the house: ``render`` turns fields + signal values
into a frame (one colour per segment/LED), the drivers send frames.
"""

from __future__ import annotations

import base64
import errno
import math
import http.client
import json
import socket
import ssl
import threading
import time
import uuid
from collections import deque
from urllib.parse import urlparse

GOVEE_BASE = "https://openapi.api.govee.com"
GOVEE_PATH = "/router/api/v1"
LIMIT_PER_MIN = 8          # Govee allows 10 control requests per minute and device
LIMIT_PER_DAY = 6000       # Govee allows 10 000 a day per ACCOUNT – room for other apps

WLED_UDP_PORT = 21324     # WLED "UDP realtime" (DNRGB): frames without HTTP, for animations
FPS = {"wled": 20, "govee_razer": 15, "govee_lan": 5}   # frames per second while something moves

LAN_MCAST = ("239.255.255.250", 4001)
LAN_LISTEN_PORT = 4002
LAN_CTRL_PORT = 4003
_LAN_LOCK = threading.Lock()   # one listener on port 4002 at a time

_CTX = ssl.create_default_context()

# groups from the Govee Home app show up in the device list but cannot be
# controlled through the API
GOVEE_GROUP_SKUS = {"SameModeGroup", "BaseGroup", "DreamViewScenic"}

# twelve colours that are easy to tell apart on a strip (identify the fields)
TEST_COLORS = [0xFF0000, 0x00D000, 0x0040FF, 0xFFD000, 0xFF00C8, 0x00E0E0,
               0xFF7000, 0xFFFFFF, 0x8000FF, 0x90FF00, 0xFF6090, 0x008080]


class LedError(RuntimeError):
    """A strip did not take a command (network, device or API refused).
    kind: "refused" (device there, port closed), "timeout", "unreachable", "dns",
    "notwled" (a web server, but no WLED), "noanswer" (Govee LAN silent), "" (other)."""

    def __init__(self, msg: str = "", kind: str = ""):
        super().__init__(msg)
        self.kind = kind


def _net_error(what: str, host: str, exc: BaseException, port: int | None = None) -> LedError:
    """A network error in plain German instead of "[Errno 61] Connection refused"."""
    if isinstance(exc, socket.timeout):
        return LedError(f"{what} {host} antwortet nicht (Zeitüberschreitung) – Adresse richtig und das Gerät "
                        "im selben WLAN?", "timeout")
    if isinstance(exc, ConnectionRefusedError):
        return LedError(f"An {host} läuft kein {what}: das Gerät ist erreichbar, lehnt die Verbindung aber ab"
                        + (f" (Port {port})." if port else "."), "refused")
    if isinstance(exc, socket.gaierror):
        return LedError(f"Den Namen {host} kennt das Netz nicht – besser die IP-Adresse eintragen.", "dns")
    if getattr(exc, "errno", None) in (errno.EHOSTUNREACH, errno.ENETUNREACH, getattr(errno, "EHOSTDOWN", -1)):
        return LedError(f"{host} ist nicht erreichbar – Adresse prüfen; ist das Gerät an und im selben WLAN?",
                        "unreachable")
    return LedError(f"{what} {host} nicht erreichbar ({getattr(exc, 'strerror', None) or exc}).")


class LedAuthError(LedError):
    """Govee refused the API key."""


class LedRateLimit(LedError):
    """Govee answered 429 – too many requests; wait `retry_s`."""

    def __init__(self, msg: str, retry_s: float = 60.0):
        super().__init__(msg)
        self.retry_s = retry_s


# --------------------------------------------------------------------------- #
# colours
# --------------------------------------------------------------------------- #
def rgb_int(c, default: int = 0) -> int:
    """'#RRGGBB' / 'RRGGBB' / 0xRRGGBB / [r, g, b] → int (0…0xFFFFFF)."""
    try:
        if isinstance(c, bool):
            return default
        if isinstance(c, (int, float)):
            return max(0, min(0xFFFFFF, int(c)))
        if isinstance(c, (list, tuple)) and len(c) >= 3:
            r, g, b = (max(0, min(255, int(x))) for x in c[:3])
            return (r << 16) | (g << 8) | b
        s = str(c).strip().lstrip("#")
        if len(s) == 3:
            s = "".join(ch * 2 for ch in s)
        if len(s) == 6:
            return int(s, 16)
    except (TypeError, ValueError):
        pass
    return default


def rgb_hex(i: int) -> str:
    return f"{max(0, min(0xFFFFFF, int(i or 0))):06X}"


def rgb_css(i: int) -> str:
    return "#" + rgb_hex(i).lower()


def rgb_parts(i: int) -> tuple[int, int, int]:
    i = int(i or 0)
    return (i >> 16) & 255, (i >> 8) & 255, i & 255


# --------------------------------------------------------------------------- #
# fields + signals → frame
# --------------------------------------------------------------------------- #
def even_fields(sigs: list, units: int) -> list:
    """Split `units` into len(sigs) contiguous fields of (almost) equal size."""
    n = max(1, min(len(sigs) or 1, units))
    out, a = [], 0
    for k in range(n):
        size = units // n + (1 if k < units % n else 0)
        out.append({"sig": sigs[k] if k < len(sigs) else "off", "a": a, "b": a + size - 1})
        a += size
    return out


def clean_fields(fields, units: int) -> list:
    """Fields from the app: indexes clamped to the strip, at most 48 fields."""
    out = []
    for f in (fields or [])[:48]:
        if not isinstance(f, dict):
            continue
        try:
            a, b = int(f.get("a", 0)), int(f.get("b", 0))
        except (TypeError, ValueError):
            continue
        a, b = max(0, min(units - 1, a)), max(0, min(units - 1, b))
        if b < a:
            a, b = b, a
        g = {"sig": str(f.get("sig") or "off")[:24], "a": a, "b": b}
        if f.get("color") not in (None, ""):
            g["color"] = rgb_int(f.get("color"), 0xFFFFFF)
        out.append(g)
    return out


def _lit(fill, k: int, prev) -> int:
    """How many of k units a bar lights – with a little hysteresis so a value
    near a step does not make the strip flicker (and does not cost requests)."""
    x = max(0.0, min(1.0, float(fill))) * k
    if prev is not None and 0 <= prev <= k and abs(x - prev) < 0.75:
        return prev
    n = int(round(x))
    return max(1 if x > 0.01 else 0, min(k, n))


FESTIVE_GOLD, FESTIVE_WHITE = 0xFFA000, 0xFFF2D0


def _scale(rgb: int, f: float) -> int:
    f = max(0.0, min(1.0, f))
    r, g, b = rgb_parts(rgb)
    return (int(r * f + 0.5) << 16) | (int(g * f + 0.5) << 8) | int(b * f + 0.5)


def _mix(a: int, b: int, w: float) -> int:
    """a → b by w (0…1)."""
    w = max(0.0, min(1.0, w))
    pa, pb = rgb_parts(a), rgb_parts(b)
    r, g, bl = (int(x + (y - x) * w + 0.5) for x, y in zip(pa, pb))
    return (r << 16) | (g << 8) | bl


def _hash01(i: int, salt: int = 0) -> float:
    """A fixed pseudo-random 0…1 per unit (the app's preview uses the same)."""
    x = (i * 374761393 + salt * 668265263) & 0xFFFFFFFF
    x = ((x ^ (x >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((x ^ (x >> 16)) & 0xFFFF) / 65535.0


def anim_colors(kind: str, rgb: int, n: int, t: float, speed: float = 0.5, direction: int = 1) -> list:
    """The colours of n units of one field at time t (seconds):
    flow    – a light running along the bar, faster the higher `speed` (0…1);
              direction -1 runs the other way (a battery discharging)
    festive – twinkling gold and white over the colour (surplus: time for the washing machine)
    breathe – the whole field slowly brighter and darker (also flow on one or two units)."""
    speed = max(0.0, min(1.0, float(speed or 0)))
    if n <= 0:
        return []
    if kind == "festive":
        if n <= 2:                                  # one colour: colour, gold, white in turn
            pal = [rgb, FESTIVE_GOLD, FESTIVE_WHITE]
            x = (t * (0.5 + speed) / 4.0) % 3.0
            i = int(x)
            w = x - i
            c = _mix(pal[i % 3], pal[(i + 1) % 3], w * w * (3 - 2 * w))
            return [_scale(c, 0.6 + 0.4 * (0.5 + 0.5 * math.sin(2 * math.pi * t * (0.3 + 0.7 * speed))))] * n
        rate, out = 0.5 + 1.8 * speed, []
        for j in range(n):
            ph, rr = _hash01(j, 1), 0.6 + 0.8 * _hash01(j, 2)
            w = max(0.0, math.sin(2 * math.pi * (t * rate * rr + ph))) ** 6
            spark = (FESTIVE_GOLD, FESTIVE_WHITE, rgb)[min(2, int(_hash01(j, 3) * 3))]
            out.append(_mix(_scale(rgb, 0.45), spark, w))
        return out
    if kind == "flow" and n >= 3:
        v = 0.6 + 7.0 * speed                       # units per second
        pos = (t * v * (1 if direction >= 0 else -1)) % n
        tail, out = max(1.5, 0.45 * n), []
        for j in range(n):
            d = (pos - j) % n if direction >= 0 else (j - pos) % n     # how far behind the head
            out.append(_scale(rgb, 0.22 + 0.78 * max(0.0, 1.0 - d / tail)))
        return out
    hz = 0.25 + 1.25 * speed                        # breathe
    return [_scale(rgb, 0.3 + 0.7 * (0.5 + 0.5 * math.sin(2 * math.pi * t * hz)))] * n


def render(fields: list, signals: dict, units: int, *, phase: bool = True, now: float | None = None,
           blink_ok: bool = True, reverse: bool = False, prev_lit: dict | None = None,
           test: bool = False, anim_ok: bool = False) -> dict:
    """The frame for one moment.

    signals: id → {"rgb": int|None, "fill": 0…1|None, "blink": bool, "parts": [rgb…], "prio": int,
                   "anim": "flow"|"festive"|"breathe"|None, "speed": 0…1, "dir": ±1}
    phase:   blink phase (False = the dark half of a blink)
    anim_ok: animations on (local strips); `now` is then the time they run on
    Returns {"frame": [rgb per unit], "prio": [per unit, lower = more urgent], "lit": {field: n},
             "moving": True if anything animates or blinks}.
    """
    now = time.time() if now is None else now
    frame, prio, lit, moving = [0] * units, [9] * units, {}, False
    for fi, f in enumerate(fields):
        a, b = max(0, f["a"]), min(units - 1, f["b"])
        if b < a:
            continue
        k = b - a + 1
        if test:
            for u in range(a, b + 1):
                frame[u], prio[u] = TEST_COLORS[fi % len(TEST_COLORS)], 0
            continue
        s = signals.get(f["sig"]) or {}
        rgb = s.get("rgb")
        if rgb and f.get("color") is not None and s.get("custom"):
            rgb = f["color"]
        p = int(s.get("prio", 5))
        if not rgb:
            continue
        if s.get("blink") and blink_ok:
            moving = True
            if not phase:
                continue                               # dark half of the blink
        parts = s.get("parts") or []
        if len(parts) > 1:
            if k >= len(parts):                        # several colours side by side
                for j, c in enumerate(parts):
                    lo = a + (k * j) // len(parts)
                    hi = a + (k * (j + 1)) // len(parts) - 1
                    for u in range(lo, hi + 1):
                        frame[u], prio[u] = c, p
                continue
            rgb = parts[int(now // 4) % len(parts)] if blink_ok else parts[0]
        n = k
        if s.get("fill") is not None and k > 1:
            n = _lit(s["fill"], k, (prev_lit or {}).get(fi))
            lit[fi] = n
        kind = s.get("anim") if anim_ok else None
        if kind in ("flow", "festive", "breathe") and n:
            moving = True
            for j, c in enumerate(anim_colors(kind, rgb, n, now, s.get("speed", 0.5), s.get("dir", 1))):
                frame[a + j], prio[a + j] = c, p
            continue
        for u in range(a, a + n):
            frame[u], prio[u] = rgb, p
    if reverse:
        frame, prio = frame[::-1], prio[::-1]
    return {"frame": frame, "prio": prio, "lit": lit, "moving": moving}


def plan_groups(prev: list | None, frame: list, prio: list | None = None) -> list:
    """Govee: [(rgb, [segment, …]), …] – only segments whose colour changed,
    grouped by colour (one request each), the most urgent first."""
    groups: dict = {}
    for i, c in enumerate(frame):
        if prev is not None and i < len(prev) and prev[i] == c:
            continue
        groups.setdefault(c, []).append(i)
    pr = prio or [9] * len(frame)
    return sorted(groups.items(), key=lambda g: (min(pr[i] for i in g[1]), -len(g[1]), g[0]))


def resample(seq: list, n: int) -> list:
    """seq stretched or squeezed to n entries (nearest neighbour)."""
    m = len(seq)
    if n <= 0 or m == 0:
        return [0] * max(0, n)
    if m == n:
        return list(seq)
    return [seq[min(m - 1, int((i + 0.5) * m / n))] for i in range(n)]


def device_frames(frame: list, prio: list, units: list, layout: str = "same", reverse: list | None = None) -> list:
    """Several strips: "chain" = one after the other, like one long strip (each
    gets its part of the frame); "same" = every strip shows the whole frame
    (stretched to its own length). reverse: per strip, mounted the other way round.
    Returns [(frame, prio), …] – one per strip."""
    out, off = [], 0
    for k, n in enumerate(units):
        n = max(1, int(n))
        if layout == "chain":
            f, p = list(frame[off:off + n]), list(prio[off:off + n])
            f += [0] * (n - len(f))
            p += [9] * (n - len(p))
            off += n
        else:
            f, p = resample(frame, n), resample(prio, n)
        if reverse and k < len(reverse) and reverse[k]:
            f, p = f[::-1], p[::-1]
        out.append((f, p))
    return out


def wled_ranges(frame: list) -> list:
    """WLED "i": [start, stop, "RRGGBB", …] – runs of one colour as ranges."""
    out, i, n = [], 0, len(frame)
    while i < n:
        j = i
        while j + 1 < n and frame[j + 1] == frame[i]:
            j += 1
        out += [i, j + 1, rgb_hex(frame[i])]
        i = j + 1
    return out


def in_window(hhmm_from: str, hhmm_to: str, now: float | None = None) -> bool:
    """Is the local time inside [from, to) – a window may span midnight."""
    def mins(s):
        try:
            h, m = str(s).split(":")
            return (int(h) % 24) * 60 + int(m) % 60
        except (ValueError, AttributeError):
            return None
    a, b = mins(hhmm_from), mins(hhmm_to)
    if a is None or b is None or a == b:
        return False
    lt = time.localtime(time.time() if now is None else now)
    t = lt.tm_hour * 60 + lt.tm_min
    return a <= t < b if a < b else (t >= a or t < b)


class RateBudget:
    """Sliding windows: at most `per_min` requests per minute and `per_day` a day."""

    def __init__(self, per_min: int = LIMIT_PER_MIN, per_day: int = LIMIT_PER_DAY):
        self.per_min, self.per_day = per_min, per_day
        self.t_min: deque = deque()
        self.t_day: deque = deque()
        self.blocked_until = 0.0

    def _trim(self, now):
        while self.t_min and now - self.t_min[0] >= 60:
            self.t_min.popleft()
        while self.t_day and now - self.t_day[0] >= 86400:
            self.t_day.popleft()

    def free(self, now: float | None = None) -> int:
        now = time.time() if now is None else now
        if now < self.blocked_until:
            return 0
        self._trim(now)
        return max(0, min(self.per_min - len(self.t_min), self.per_day - len(self.t_day)))

    def take(self, now: float | None = None):
        now = time.time() if now is None else now
        self.t_min.append(now)
        self.t_day.append(now)

    def block(self, seconds: float, now: float | None = None):
        now = time.time() if now is None else now
        self.blocked_until = max(self.blocked_until, now + max(5.0, seconds))

    def today(self, now: float | None = None) -> int:
        self._trim(time.time() if now is None else now)
        return len(self.t_day)


# --------------------------------------------------------------------------- #
# Govee Cloud
# --------------------------------------------------------------------------- #
def _segment_count(params) -> int:
    for f in (params or {}).get("fields") or []:
        if f.get("fieldName") != "segment":
            continue
        er = f.get("elementRange") or {}
        try:
            if er.get("max") is not None:
                return int(er["max"]) - int(er.get("min") or 0) + 1
            sz = f.get("size") or {}
            if sz.get("max") is not None:
                return int(sz["max"])
        except (TypeError, ValueError):
            pass
        if isinstance(f.get("options"), list):
            return len(f["options"])
    return 0


def parse_govee_devices(data: dict) -> list:
    """The device list → what a strip can do (segments, colour, brightness, power)."""
    out = []
    for d in (data or {}).get("data") or []:
        if not isinstance(d, dict) or not d.get("device") or d.get("sku") in GOVEE_GROUP_SKUS:
            continue
        dev = {"device": d.get("device"), "sku": d.get("sku") or "", "name": d.get("deviceName") or d.get("sku") or "",
               "type": d.get("type") or "", "segments": 0, "color": False, "brightness": False, "power": False}
        for c in d.get("capabilities") or []:
            inst = (c or {}).get("instance")
            if inst == "segmentedColorRgb":
                dev["segments"] = _segment_count(c.get("parameters"))
            elif inst == "colorRgb":
                dev["color"] = True
            elif inst == "brightness":
                dev["brightness"] = True
            elif inst == "powerSwitch":
                dev["power"] = True
        if dev["segments"] or dev["color"]:
            out.append(dev)
    return out


def _retry_seconds(headers) -> float:
    for k in ("API-RateLimit-Reset", "X-RateLimit-Reset", "Retry-After"):
        v = headers.get(k) if headers else None
        try:
            v = float(v)
        except (TypeError, ValueError):
            continue
        if v > 1e12:                      # epoch milliseconds
            v = v / 1000.0 - time.time()
        elif v > 1e9:                     # epoch seconds
            v = v - time.time()
        return max(5.0, min(3600.0, v))
    return 60.0


class GoveeCloud:
    kind = "govee"

    def __init__(self, api_key: str, base: str | None = None, timeout: float = 12.0):
        self.key = (api_key or "").strip()
        u = urlparse(base or GOVEE_BASE)
        self.tls = u.scheme != "http"
        self.host = u.hostname or "openapi.api.govee.com"
        self.port = u.port or (443 if self.tls else 80)
        self.timeout = timeout
        self.limits: dict = {}            # last rate-limit headers Govee sent

    def _req(self, method: str, path: str, body: dict | None = None) -> dict:
        if not self.key:
            raise LedAuthError("Kein Govee-API-Key eingetragen.")
        conn = (http.client.HTTPSConnection(self.host, self.port, timeout=self.timeout, context=_CTX) if self.tls
                else http.client.HTTPConnection(self.host, self.port, timeout=self.timeout))
        headers = {"Govee-API-Key": self.key, "Accept": "application/json"}
        raw = None
        if body is not None:
            raw = json.dumps(body).encode()
            headers["Content-Type"] = "application/json"
        try:
            conn.request(method, GOVEE_PATH + path, body=raw, headers=headers)
            resp = conn.getresponse()
            data = resp.read()
            hdr = {k: v for k, v in resp.getheaders()}
        except socket.timeout as exc:
            raise LedError("Govee antwortet nicht (Zeitüberschreitung).", "timeout") from exc
        except OSError as exc:
            raise LedError("Govee-Server nicht erreichbar – Internet am Rechner der Bridge in Ordnung? "
                           f"({getattr(exc, 'strerror', None) or exc})") from exc
        finally:
            conn.close()
        for k in ("X-RateLimit-Remaining", "API-RateLimit-Remaining"):
            if k in hdr:
                self.limits[k] = hdr[k]
        try:
            js = json.loads(data or b"{}")
        except ValueError:
            js = {}
        msg = str(js.get("msg") or js.get("message") or "").strip()
        if resp.status in (401, 403):
            raise LedAuthError("Govee lehnt den API-Key ab" + (f" ({msg})" if msg else "")
                               + " – Key prüfen; ein neu beantragter Key macht den alten ungültig.")
        if resp.status == 429:
            raise LedRateLimit("Govee: zu viele Anfragen (Grenze 10 pro Minute und Gerät, 10 000 am Tag).",
                               _retry_seconds(hdr))
        if resp.status != 200:
            raise LedError(f"Govee HTTP {resp.status}" + (f": {msg}" if msg else ""))
        code = js.get("code")
        if code not in (None, 200, "200"):
            if code in (401, 403):
                raise LedAuthError(f"Govee lehnt den API-Key ab ({msg or code}).")
            if code == 429:
                raise LedRateLimit(f"Govee: zu viele Anfragen ({msg or code}).", 60.0)
            raise LedError(f"Govee: {msg or 'Fehler'} (Code {code})")
        return js

    def devices(self) -> list:
        return parse_govee_devices(self._req("GET", "/user/devices"))

    def control(self, sku: str, device: str, type_: str, instance: str, value) -> dict:
        return self._req("POST", "/device/control", {
            "requestId": str(uuid.uuid4()),
            "payload": {"sku": sku, "device": device,
                        "capability": {"type": type_, "instance": instance, "value": value}}})

    def set_segments(self, sku, device, segments: list, rgb: int):
        return self.control(sku, device, "devices.capabilities.segment_color_setting", "segmentedColorRgb",
                            {"segment": [int(s) for s in segments], "rgb": int(rgb)})

    def set_color(self, sku, device, rgb: int):
        return self.control(sku, device, "devices.capabilities.color_setting", "colorRgb", int(rgb))

    def set_brightness(self, sku, device, pct: int):
        return self.control(sku, device, "devices.capabilities.range", "brightness", max(1, min(100, int(pct))))

    def set_power(self, sku, device, on: bool):
        return self.control(sku, device, "devices.capabilities.on_off", "powerSwitch", 1 if on else 0)

    def _scene_list(self, path: str, sku: str, device: str) -> list:
        js = self._req("POST", path, {"requestId": str(uuid.uuid4()), "payload": {"sku": sku, "device": device}})
        out = []
        for cap in ((js.get("payload") or {}).get("capabilities") or []):
            t, inst = str(cap.get("type") or ""), str(cap.get("instance") or "")
            for o in ((cap.get("parameters") or {}).get("options") or []):
                if isinstance(o, dict) and o.get("value") is not None:
                    out.append({"kind": "diy" if "diy" in inst.lower() else "light", "type": t, "instance": inst,
                                "value": o["value"], "name": str(o.get("name") or "")[:60]})
        return out

    def scenes(self, sku: str, device: str) -> list:
        """The strip's own scenes (Govee's library) – each with the capability type and
        instance Govee names, so activating one uses exactly what Govee said."""
        return self._scene_list("/device/scenes", sku, device)

    def diy_scenes(self, sku: str, device: str) -> list:
        """Your DIY scenes from the Govee Home app."""
        return self._scene_list("/device/diy-scenes", sku, device)

    def set_scene(self, sku: str, device: str, scene: dict):
        return self.control(sku, device, scene["type"], scene["instance"], scene["value"])


# --------------------------------------------------------------------------- #
# Govee LAN
# --------------------------------------------------------------------------- #
def _lan_msg(cmd: str, data: dict) -> bytes:
    return json.dumps({"msg": {"cmd": cmd, "data": data}}).encode()


def _listener(port: int, timeout: float):
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM, socket.IPPROTO_UDP)
    s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    if hasattr(socket, "SO_REUSEPORT"):
        try:
            s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEPORT, 1)
        except OSError:
            pass
    try:
        s.bind(("", port))
    except OSError as exc:
        s.close()
        raise LedError(f"UDP-Port {port} ist belegt – läuft auf diesem Rechner schon ein anderes "
                       f"Govee-Programm (z. B. Home Assistant)? ({exc})") from exc
    s.settimeout(timeout)
    return s


def lan_discover(timeout: float = 3.0, local_ip: str | None = None, mcast=LAN_MCAST,
                 listen_port: int = LAN_LISTEN_PORT) -> list:
    """Ask every Govee device with „LAN Steuerung“ (LAN Control) to report itself."""
    found: dict = {}
    with _LAN_LOCK:
        rx = _listener(listen_port, 0.4)
        # Govee's guide: the client joins the multicast group (answers usually come
        # straight to port 4002 – joining as well catches devices that send to the group)
        if 224 <= int(str(mcast[0]).split(".")[0] or 0) <= 239:
            try:
                iface = socket.inet_aton(local_ip if local_ip and local_ip != "127.0.0.1" else "0.0.0.0")
                rx.setsockopt(socket.IPPROTO_IP, socket.IP_ADD_MEMBERSHIP, socket.inet_aton(mcast[0]) + iface)
            except OSError:
                pass
        tx = socket.socket(socket.AF_INET, socket.SOCK_DGRAM, socket.IPPROTO_UDP)
        try:
            tx.setsockopt(socket.IPPROTO_IP, socket.IP_MULTICAST_TTL, 2)
            if local_ip and local_ip != "127.0.0.1":
                try:
                    tx.setsockopt(socket.IPPROTO_IP, socket.IP_MULTICAST_IF, socket.inet_aton(local_ip))
                except OSError:
                    pass
            end, sent = time.time() + timeout, 0
            while time.time() < end:
                if sent < 3 and time.time() >= end - timeout + sent * 0.8:
                    try:
                        tx.sendto(_lan_msg("scan", {"account_topic": "reserve"}), mcast)
                    except OSError as exc:
                        if not sent:
                            raise LedError(f"Suche im Netz nicht möglich: {exc}") from exc
                    sent += 1
                try:
                    raw, addr = rx.recvfrom(4096)
                except socket.timeout:
                    continue
                try:
                    d = (json.loads(raw).get("msg") or {})
                except ValueError:
                    continue
                if d.get("cmd") != "scan":
                    continue
                data = d.get("data") or {}
                ip = data.get("ip") or addr[0]
                key = data.get("device") or ip
                found[key] = {"ip": ip, "device": data.get("device") or "", "sku": data.get("sku") or "",
                              "ble": data.get("bleVersionSoft") or "", "wifi": data.get("wifiVersionSoft") or ""}
        finally:
            rx.close()
            tx.close()
    return sorted(found.values(), key=lambda x: x["ip"])


class GoveeLan:
    kind = "govee_lan"

    def __init__(self, ip: str, ctrl_port: int = LAN_CTRL_PORT, listen_port: int = LAN_LISTEN_PORT):
        self.ip = (ip or "").strip()
        self.ctrl_port, self.listen_port = ctrl_port, listen_port
        if not self.ip:
            raise LedError("Keine IP-Adresse für die Govee-Leiste eingetragen.")

    def send(self, cmd: str, data: dict):
        s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM, socket.IPPROTO_UDP)
        try:
            s.sendto(_lan_msg(cmd, data), (self.ip, self.ctrl_port))
        except OSError as exc:
            raise _net_error("Govee", self.ip, exc) from exc
        finally:
            s.close()

    def set_power(self, on: bool):
        self.send("turn", {"value": 1 if on else 0})

    def set_brightness(self, pct: int):
        self.send("brightness", {"value": max(1, min(100, int(pct)))})

    def set_color(self, rgb: int):
        r, g, b = rgb_parts(rgb)
        self.send("colorwc", {"color": {"r": r, "g": g, "b": b}, "colorTemInKelvin": 0})

    def razer(self, on: bool):
        """Switch the strip's real-time mode (Govee DreamView / „Razer Chroma“) on or off."""
        self.send("razer", {"pt": base64.b64encode(razer_packet(0xB1, bytes([1 if on else 0]))).decode()})

    def razer_frame(self, colors: list, gradient: bool = False):
        """One colour per zone (at most 255) – the strip spreads them over its length."""
        n = min(255, len(colors))
        if not n:
            return                                   # an empty frame confuses the strip
        payload = bytes([1 if gradient else 0, n]) + b"".join(bytes(rgb_parts(c)) for c in colors[:n])
        self.send("razer", {"pt": base64.b64encode(razer_packet(0xB0, payload)).decode()})

    def status(self, timeout: float = 2.0) -> dict:
        try:
            want = socket.gethostbyname(self.ip)        # answers come from the numeric address
        except OSError:
            want = self.ip
        with _LAN_LOCK:
            rx = _listener(self.listen_port, 0.4)
            try:
                end = time.time() + timeout
                self.send("devStatus", {})
                while time.time() < end:
                    try:
                        raw, addr = rx.recvfrom(4096)
                    except socket.timeout:
                        continue
                    try:
                        d = json.loads(raw).get("msg") or {}
                    except ValueError:
                        continue
                    if d.get("cmd") == "devStatus" and addr[0] == want:     # not another strip's answer
                        return d.get("data") or {}
            finally:
                rx.close()
        raise LedError(f"Keine Antwort von {self.ip} – ist „LAN Steuerung“ in der Govee-Home-App für "
                       "diese Leiste eingeschaltet und die IP richtig?", "noanswer")


def razer_packet(cmd: int, payload: bytes) -> bytes:
    """Govee's inofficial LAN real-time packet (as OpenRGB sends it):
    0xBB, length of the payload (2 bytes, big-endian), command, payload, XOR of all bytes before.
    0xB1 + [1|0] switches the mode on/off, 0xB0 + [gradient, n, r,g,b × n] are the colours."""
    body = bytes([0xBB]) + len(payload).to_bytes(2, "big") + bytes([cmd & 0xFF]) + bytes(payload)
    x = 0
    for b in body:
        x ^= b
    return body + bytes([x])


def probe_govee_lan(ip: str, timeout: float = 1.5, ctrl_port: int = LAN_CTRL_PORT,
                    listen_port: int = LAN_LISTEN_PORT) -> dict | None:
    """Does a Govee strip with „LAN Steuerung“ answer at ip? Its status, else None."""
    try:
        return GoveeLan(ip, ctrl_port, listen_port).status(timeout=timeout)
    except LedError:
        return None


# --------------------------------------------------------------------------- #
# WLED
# --------------------------------------------------------------------------- #
def normalize_host(host: str) -> str:
    h = (host or "").strip()
    if "://" in h:
        u = urlparse(h)
        h = u.netloc or u.path
    return h.strip("/").strip()


class Wled:
    kind = "wled"

    def __init__(self, host: str, timeout: float = 5.0):
        self.host = normalize_host(host)
        if not self.host:
            raise LedError("Keine Adresse für WLED eingetragen.")
        hp = self.host.rsplit(":", 1)
        self._h = hp[0] if len(hp) == 2 and hp[1].isdigit() else self.host
        self._p = int(hp[1]) if len(hp) == 2 and hp[1].isdigit() else 80
        self.timeout = timeout

    def _req(self, method: str, path: str, body: dict | None = None) -> dict:
        conn = http.client.HTTPConnection(self._h, self._p, timeout=self.timeout)
        try:
            raw = json.dumps(body, separators=(",", ":")).encode() if body is not None else None
            conn.request(method, path, body=raw,
                         headers={"Content-Type": "application/json"} if raw is not None else {})
            resp = conn.getresponse()
            data = resp.read()
        except (socket.timeout, OSError) as exc:
            raise _net_error("WLED", self.host, exc, self._p) from exc
        finally:
            conn.close()
        if resp.status != 200:
            raise LedError(f"An {self.host} antwortet ein Webserver, aber kein WLED (HTTP {resp.status}).", "notwled")
        try:
            return json.loads(data or b"{}")
        except ValueError as exc:
            raise LedError(f"An {self.host} antwortet ein Webserver, aber kein WLED.", "notwled") from exc

    def info(self) -> dict:
        inf = self._req("GET", "/json/info")
        if not isinstance(inf, dict) or "leds" not in inf:
            raise LedError(f"An {self.host} antwortet ein Webserver, aber kein WLED.", "notwled")
        st = self._req("GET", "/json/state")
        segs = [s for s in (st.get("seg") or []) if isinstance(s, dict)]
        count = int((inf.get("leds") or {}).get("count") or 0)
        s0 = segs[0] if segs else {"start": 0, "stop": count}
        start, stop = int(s0.get("start") or 0), int(s0.get("stop") or count)
        return {"name": inf.get("name") or "WLED", "ver": inf.get("ver") or "", "count": count,
                "seg_start": start, "seg_len": max(0, stop - start), "segments": len(segs),
                "rgbw": bool((inf.get("leds") or {}).get("rgbw")), "mac": inf.get("mac") or ""}

    def set_frame(self, frame: list, bri_pct: int | None = None, transition: int | None = None):
        body: dict = {"on": True, "seg": [{"id": 0, "i": wled_ranges(frame)}]}
        if bri_pct is not None:
            body["bri"] = max(1, min(255, (int(bri_pct) * 255 + 50) // 100))
        if transition is not None:
            body["tt"] = int(transition)
        self._req("POST", "/json/state", body)

    def set_power(self, on: bool):
        self._req("POST", "/json/state", {"on": bool(on)})

    def apply_preset(self, pid: int):
        self._req("POST", "/json/state", {"on": True, "ps": int(pid)})

    def send_realtime(self, frame: list, timeout_s: int = 2):
        """Frames for animations without HTTP: WLED's UDP realtime protocol DNRGB
        (byte 0 = 4, byte 1 = seconds until WLED goes back to its own state, bytes
        2–3 = first LED, then R,G,B …; at most 489 LEDs a packet). Needs „Receive UDP
        realtime“ in WLED (Sync Interfaces – on by default)."""
        try:
            ip = socket.gethostbyname(self._h)
        except OSError as exc:
            raise _net_error("WLED", self.host, exc) from exc
        s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        try:
            for start in range(0, max(1, len(frame)), 489):
                part = frame[start:start + 489]
                pkt = bytes([4, max(1, min(255, int(timeout_s))), (start >> 8) & 0xFF, start & 0xFF])
                pkt += b"".join(bytes(rgb_parts(c)) for c in part)
                s.sendto(pkt, (ip, WLED_UDP_PORT))
        except OSError as exc:
            raise _net_error("WLED", self.host, exc) from exc
        finally:
            s.close()


def wled_presets(host: str, timeout: float = 5.0) -> list:
    """The presets saved in WLED (GET /presets.json): [{"kind": "preset", "value": id, "name"}]."""
    js = Wled(host, timeout=timeout)._req("GET", "/presets.json")
    out = []
    for k, v in (js or {}).items():
        if str(k).isdigit() and int(k) > 0 and isinstance(v, dict) and v:
            out.append({"kind": "preset", "value": int(k), "name": str(v.get("n") or f"Preset {k}")[:60]})
    return sorted(out, key=lambda x: x["value"])


def probe_wled(host: str, timeout: float = 2.5) -> dict | None:
    """Does WLED answer at host? Its info, else None."""
    try:
        return Wled(host, timeout=timeout).info()
    except LedError:
        return None
