#!/usr/bin/env python3
"""Growatt OpenAPI V1 client – micro-inverters such as the NEO 800M-X.

Standard library only, same spirit as ``tibber.py``.

Growatt has no documented local API for the NEO series; its data goes to the
Growatt cloud (ShineServer) every ~5 minutes. The official **OpenAPI V1** reads
it back with a personal API token:

    Base:   https://openapi.growatt.com/v1/   (Europe; -us / -cn for other regions)
    Auth:   header ``token: <API token>``
            (ShinePhone app → Me → user name → "API Token"; "Use Status" on)
    Reply:  {"error_code": 0, "error_msg": "", "data": {...}}

We only use the **plant-level** endpoints, which work independent of the
inverter family (the device endpoints of V1 are documented for MIN/TLX and SPH,
not explicitly for NEO):

    plant/list                     → plants of the account
    plant/data?plant_id            → current power, today / total energy
    plant/power?plant_id&date      → the day's 5-minute power curve

The token grants full (also writing) access to the account. It is stored only
in ``config.json`` (git-ignored), never returned by the bridge, and this client
only ever sends GET requests.
"""

from __future__ import annotations

import http.client
import json
import ssl
import time
import urllib.parse

SERVERS = {
    "eu": "openapi.growatt.com",
    "us": "openapi-us.growatt.com",
    "cn": "openapi-cn.growatt.com",
}
_CTX = ssl.create_default_context()


class GrowattError(RuntimeError):
    pass


class GrowattAuthError(GrowattError):
    """Token rejected – a new one is needed (ShinePhone → API Token → Reopen)."""


def host_for(region: str) -> str:
    return SERVERS.get(str(region or "eu").lower(), SERVERS["eu"])


def _get(token: str, path: str, params: dict | None = None, region: str = "eu",
         timeout: float = 20.0) -> object:
    q = ("?" + urllib.parse.urlencode(params)) if params else ""
    conn = http.client.HTTPSConnection(host_for(region), 443, timeout=timeout, context=_CTX)
    try:
        conn.request("GET", "/v1/" + path + q, headers={
            "token": (token or "").strip(),
            "Accept": "application/json",
            "User-Agent": "energy-bridge/1.0",
        })
        resp = conn.getresponse()
        raw = resp.read()
        if resp.status in (401, 403):
            raise GrowattAuthError("Growatt-Token abgelehnt (401/403) – in ShinePhone neu erzeugen.")
        if resp.status == 429:
            raise GrowattError("Growatt: zu viele Anfragen (429) – später erneut.")
        if resp.status != 200:
            raise GrowattError(f"Growatt HTTP {resp.status}")
        try:
            data = json.loads(raw)
        except ValueError:
            raise GrowattError("Growatt: unerwartete Antwort (kein JSON)")
    finally:
        conn.close()
    return unwrap(data)


def unwrap(data) -> object:
    """The ``data`` part of a V1 reply, or an error with Growatt's message."""
    if not isinstance(data, dict):
        raise GrowattError("Growatt: unerwartete Antwort")
    code = data.get("error_code", 0)
    try:
        code = int(code)
    except (TypeError, ValueError):
        code = -1
    if code != 0:
        msg = str(data.get("error_msg") or f"Fehlercode {code}")
        low = msg.lower()
        if "token" in low or "auth" in low or "permission" in low or code in (10011, 10012):
            raise GrowattAuthError("Growatt-Token ungültig: " + msg)
        if "frequent" in low or "limit" in low:
            raise GrowattError("Growatt: Abfragelimit erreicht – später erneut.")
        raise GrowattError("Growatt: " + msg)
    return data.get("data")


def _num(v):
    try:
        f = float(v)
    except (TypeError, ValueError):
        return None
    return f if f == f else None     # drop NaN


def plants(token: str, region: str = "eu", getter=None) -> list[dict]:
    """[{id, name, peak_kw}] of the account (first page – a household has one or two)."""
    g = getter or (lambda p, q: _get(token, p, q, region))
    d = g("plant/list", {"page": 1, "perpage": 20}) or {}
    out = []
    for p in (d.get("plants") if isinstance(d, dict) else None) or []:
        pid = p.get("plant_id")
        if pid is None:
            continue
        out.append({"id": str(pid), "name": str(p.get("name") or "Anlage")[:40],
                    "peak_kw": _num(p.get("peak_power"))})
    return out


def plant_now(token: str, plant_id: str, region: str = "eu", getter=None) -> dict:
    """{w, today_kwh, month_kwh, total_kwh, updated} from plant/data (fields that
    are missing come back as None – the reply differs a little between accounts)."""
    g = getter or (lambda p, q: _get(token, p, q, region))
    d = g("plant/data", {"plant_id": plant_id}) or {}
    if not isinstance(d, dict):
        d = {}
    w = _num(d.get("current_power"))
    return {"w": w, "today_kwh": _num(d.get("today_energy")), "month_kwh": _num(d.get("monthly_energy")),
            "total_kwh": _num(d.get("total_energy")), "updated": str(d.get("last_update_time") or "")[:19]}


def parse_time(s: str) -> int | None:
    """'2026-12-20 13:05' (plant local time = the bridge's time zone) → epoch."""
    s = str(s or "").strip()
    for fmt in ("%Y-%m-%d %H:%M:%S", "%Y-%m-%d %H:%M"):
        try:
            return int(time.mktime(time.strptime(s, fmt)))
        except ValueError:
            continue
    return None


def plant_day(token: str, plant_id: str, date: str, region: str = "eu", getter=None) -> list[tuple[int, float]]:
    """[(epoch, W)] of one day's 5-minute curve (gaps = None are skipped)."""
    g = getter or (lambda p, q: _get(token, p, q, region))
    d = g("plant/power", {"plant_id": plant_id, "date": date}) or {}
    rows = []
    for p in (d.get("powers") if isinstance(d, dict) else None) or []:
        ts, w = parse_time(p.get("time")), _num(p.get("power"))
        if ts is None or w is None:
            continue
        if str(p.get("time") or "")[:10] != date:
            continue
        rows.append((ts, max(0.0, w)))
    return rows
