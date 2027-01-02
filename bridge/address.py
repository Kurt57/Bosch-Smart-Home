#!/usr/bin/env python3
"""The address of the house -> coordinates and federal state (v291).

Source: Nominatim, the free address search of OpenStreetMap (no key). It is
asked only when the user presses "search" – once, or twice if the exact form
finds nothing. The address goes nowhere else and is not logged.

    GET https://nominatim.openstreetmap.org/search?street=…&postalcode=…&city=…
        &countrycodes=de&format=jsonv2&addressdetails=1
        -> [{"lat": "…", "lon": "…", "address": {"house_number", "road",
             "postcode", "city"|"town"|"village"|…, "state", "ISO3166-2-lvl4"}}]

Standard library only.
"""

from __future__ import annotations

import json
import threading
import time
import urllib.error
import urllib.parse
import urllib.request

URL = "https://nominatim.openstreetmap.org/search?"
UA = "HomeEnergyBridge/1.0 (self-hosted, address set up by hand)"
STATES = {"BW": "Baden-Württemberg", "BY": "Bayern", "BE": "Berlin", "BB": "Brandenburg", "HB": "Bremen",
          "HH": "Hamburg", "HE": "Hessen", "MV": "Mecklenburg-Vorpommern", "NI": "Niedersachsen",
          "NW": "Nordrhein-Westfalen", "RP": "Rheinland-Pfalz", "SL": "Saarland", "SN": "Sachsen",
          "ST": "Sachsen-Anhalt", "SH": "Schleswig-Holstein", "TH": "Thüringen"}
_TOWN = ("city", "town", "village", "municipality", "hamlet")
_lock = threading.Lock()
_last = [0.0]


class AddressError(RuntimeError):
    """Shown to the user (German); never contains the address."""


def _clean(v, n: int) -> str:
    return " ".join(str(v or "").split())[:n]


def state_code(a: dict) -> str | None:
    iso = str(a.get("ISO3166-2-lvl4") or "")
    if iso.startswith("DE-") and iso[3:] in STATES:
        return iso[3:]
    for name in (a.get("state"), a.get("city")):        # the city states come without "state"
        for code, full in STATES.items():
            if name == full:
                return code
    return None


def _get(params: dict, timeout: float = 15.0) -> list:
    with _lock:                                         # the service asks for at most one request a second
        wait = 1.1 - (time.time() - _last[0])
        if 0 < wait <= 1.1:
            time.sleep(wait)
        _last[0] = time.time()
    q = {**params, "countrycodes": "de", "format": "jsonv2", "addressdetails": 1, "limit": 6, "accept-language": "de"}
    req = urllib.request.Request(URL + urllib.parse.urlencode(q), headers={"User-Agent": UA, "Accept": "application/json"})
    try:
        with urllib.request.urlopen(req, timeout=timeout) as r:
            d = json.loads(r.read(2 * 1024 * 1024).decode("utf-8", "replace"))
    except urllib.error.HTTPError as exc:
        raise AddressError(f"Die Adresssuche antwortet mit HTTP {exc.code}.") from None
    except ValueError:
        raise AddressError("Die Adresssuche liefert kein lesbares Ergebnis.") from None
    except OSError:
        raise AddressError("Die Adresssuche (OpenStreetMap) ist gerade nicht erreichbar.") from None
    if not isinstance(d, list):
        raise AddressError("Die Adresssuche liefert ein unbekanntes Format.")
    return d


def parse(rows: list) -> list[dict]:
    """Nominatim rows -> [{street, nr, plz, city, district, state, lat, lon, exact}]"""
    out, seen = [], set()
    for r in rows:
        try:
            a, lat, lon = r["address"], round(float(r["lat"]), 4), round(float(r["lon"]), 4)
        except (KeyError, TypeError, ValueError):
            continue
        if not isinstance(a, dict):
            continue
        d = {"street": _clean(a.get("road") or a.get("pedestrian") or a.get("square"), 80), "nr": _clean(a.get("house_number"), 12),
             "plz": _clean(a.get("postcode"), 10), "city": _clean(next((a[k] for k in _TOWN if a.get(k)), ""), 80),
             "district": _clean(a.get("suburb") or a.get("city_district"), 80), "state": state_code(a), "lat": lat, "lon": lon}
        d["exact"] = bool(d["street"] and d["nr"])
        key = (d["street"], d["nr"], d["plz"], d["city"])  # a house can be there several times (building, shop …)
        if key not in seen:
            seen.add(key)
            out.append(d)
    return sorted(out, key=lambda d: not d["exact"])


def search(street: str, nr: str, plz: str, city: str, getter=None) -> list[dict]:
    street, nr, plz, city = _clean(street, 80), _clean(nr, 12), _clean(plz, 10), _clean(city, 80)
    if not plz and not city:
        raise AddressError("Bitte mindestens Postleitzahl oder Ort eingeben.")
    get = getter or _get
    p = {"street": f"{nr} {street}".strip() if street else "", "postalcode": plz, "city": city}
    got = parse(get({k: v for k, v in p.items() if v}))
    if not got:                                         # other spelling, wrong postcode: the free form is more tolerant
        got = parse(get({"q": ", ".join(x for x in (f"{street} {nr}".strip(), f"{plz} {city}".strip()) if x)}))
    return got


def demo() -> list[dict]:
    """An invented house for the demo mode – nothing is asked."""
    return [{"street": "Musterweg", "nr": "1", "plz": "00000", "city": "Musterstadt", "district": "", "state": "TH",
             "lat": 51.0, "lon": 10.5, "exact": True}]
