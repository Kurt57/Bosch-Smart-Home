#!/usr/bin/env python3
"""Fuel prices at the stations around the house – standard library only (v290.6).

Source: Tankerkönig (creativecommons.tankerkoenig.de), which passes on the
official price reports of the Markttransparenzstelle für Kraftstoffe (MTS-K).
A free personal API key is needed; it stays in the bridge's config.json. The
location is the one set for the weather and is sent only with this request.

Tankerkönig asks for few requests: the bridge asks once an hour by day.
"""

from __future__ import annotations

import http.client
import json
import re
import ssl
import statistics
import urllib.parse

HOST = "creativecommons.tankerkoenig.de"
FUELS = ("diesel", "e5", "e10")
KEY_RE = re.compile(r"^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$")
CHEAPEST = 3                     # people drive to one of the cheaper stations, not to the average one
_CTX = ssl.create_default_context()


class FuelError(RuntimeError):
    """Message in German, meant for the app."""


def valid_key(key) -> bool:
    return bool(KEY_RE.match(str(key or "").strip()))


def _get(path: str, timeout: float = 20.0) -> dict:
    conn = http.client.HTTPSConnection(HOST, 443, timeout=timeout, context=_CTX)
    try:
        conn.request("GET", path, headers={"Accept": "application/json", "User-Agent": "energy-bridge/1.0"})
        resp = conn.getresponse()
        raw = resp.read(2_000_000)
        if resp.status in (401, 403):
            raise FuelError("Tankerkönig lehnt den Schlüssel ab.")
        if resp.status in (429, 503):
            raise FuelError("Tankerkönig ist gerade überlastet – die Bridge fragt später wieder.")
        if resp.status != 200:
            raise FuelError(f"Tankerkönig antwortet mit Fehler {resp.status}.")
        return json.loads(raw)
    finally:
        conn.close()


def fetch(key: str, lat: float, lon: float, radius: float = 5.0, getter=None) -> list[dict]:
    """Stations within `radius` km: [{name, brand, dist, open, diesel, e5, e10}]."""
    if not valid_key(key):
        raise FuelError("Das ist kein Tankerkönig-Schlüssel (Form: 8-4-4-4-12 Zeichen).")
    q = urllib.parse.urlencode({"lat": round(float(lat), 3), "lng": round(float(lon), 3),
                                "rad": max(1.0, min(25.0, float(radius))), "sort": "dist", "type": "all",
                                "apikey": str(key).strip()})
    try:
        data = (getter or _get)("/json/list.php?" + q)
    except FuelError:
        raise
    except Exception as exc:                          # never the URL: it contains the key
        raise FuelError(f"Tankerkönig nicht erreichbar ({type(exc).__name__}).") from None
    if not isinstance(data, dict) or not data.get("ok"):
        msg = str((data or {}).get("message") or "") if isinstance(data, dict) else ""
        if "key" in msg.lower():
            raise FuelError("Tankerkönig kennt den Schlüssel nicht – ist er schon freigeschaltet?")
        raise FuelError("Tankerkönig: " + (msg[:120] or "keine brauchbare Antwort"))
    out = []
    for s in data.get("stations") or []:
        if not isinstance(s, dict):
            continue
        row = {"name": str(s.get("name") or "").strip()[:60], "brand": str(s.get("brand") or "").strip()[:30],
               "dist": s.get("dist") if isinstance(s.get("dist"), (int, float)) else None,
               "open": s.get("isOpen") is not False}
        for f in FUELS:
            v = s.get(f)
            row[f] = float(v) if isinstance(v, (int, float)) and not isinstance(v, bool) and 0.5 <= v <= 5 else None
        out.append(row)
    return out


def level(stations: list[dict], fuel: str) -> dict | None:
    """The price level for one fuel: mean of the three cheapest open stations."""
    p = sorted(s[fuel] for s in stations if s.get(fuel) and s.get("open"))
    if not p:
        return None
    low = p[:CHEAPEST]
    return {"price": round(sum(low) / len(low), 4), "low": p[0], "median": round(statistics.median(p), 4), "n": len(p)}
