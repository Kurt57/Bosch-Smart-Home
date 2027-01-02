#!/usr/bin/env python3
"""BMW CarData client – the official customer data access of BMW (v278).

Standard library only, same spirit as ``growatt.py`` and ``tibber.py``.

BMW CarData is BMW's own, free access for customers to their car's data
(EU Data Act). You switch it on in the **myBMW web portal** (desktop browser):
vehicle overview → BMW CarData → technical access → create a *client ID* and
subscribe "CarData API". No password ever reaches this bridge:

1. **Device code flow** (OAuth 2.0, RFC 8628, with PKCE S256)::

       POST https://customer.bmwgroup.com/gcdm/oauth/device/code
            client_id, response_type=device_code, scope, code_challenge,
            code_challenge_method=S256
       → user_code, device_code, verification_uri(_complete), interval, expires_in

   The user opens the link, signs in at BMW and confirms the code. Meanwhile::

       POST https://customer.bmwgroup.com/gcdm/oauth/token
            client_id, device_code, code_verifier,
            grant_type=urn:ietf:params:oauth:grant-type:device_code
       → access_token (1 h), refresh_token (2 weeks), id_token, gcid
       (or error authorization_pending / slow_down / expired_token / access_denied)

   Refresh: ``grant_type=refresh_token, refresh_token, client_id`` – every
   refresh returns a new refresh token, so the two weeks start again.

2. **REST API** ``https://api-cardata.bmwgroup.com`` with
   ``Authorization: Bearer <access_token>`` and ``x-version: v1``::

       GET    /customers/vehicles/mappings              → VINs (PRIMARY = own car)
       GET    /customers/containers                     → {"containers": [...]}
       POST   /customers/containers                     {name, purpose, technicalDescriptors}
       GET    /customers/vehicles/{vin}/telematicData?containerId=…
              → {"telematicData": {key: {"value", "unit", "timestamp"}}}
       GET    /customers/vehicles/{vin}/chargingHistory?from=…&to=…[&nextToken=…]
              → {"data": [charging sessions], "next_token"}        (v290.7)

   **About 50 requests a day** in total (error CU-429 above that) – the bridge
   polls rarely (default every 40 minutes) and keeps a daily counter.

Descriptor keys: the same ones the open-source charging controller evcc reads
(``vehicle/bmw/cardata``); which ones a given car delivers shows the data list
in the CarData portal. Extra keys from BMW's Telematics Data Catalogue can be
added in the app.

Privacy: tokens stay in ``config.json`` only (git-ignored, never returned by
an endpoint). The car's GPS position is not logged – only whether it is within
~150 m of home. One exception, on request: "the car is at home now" keeps that
one position as home in ``config.json`` (v287, never returned either).
"""

from __future__ import annotations

import base64
import hashlib
import http.client
import json
import math
import secrets
import ssl
import time
import urllib.parse
from datetime import datetime, timezone

AUTH_HOST = "customer.bmwgroup.com"
API_HOST = "api-cardata.bmwgroup.com"
DEVICE_PATH = "/gcdm/oauth/device/code"
TOKEN_PATH = "/gcdm/oauth/token"
SCOPE = "authenticate_user openid cardata:api:read"
DAILY_LIMIT = 50
CONTAINER_NAME = "bosch-smart-home-energy"
CONTAINER_PURPOSE = "v1"
HOME_RADIUS_M = 150

# what the app reads (evcc's list) – in order of preference per value
KEYS = {
    "soc": ["vehicle.drivetrain.batteryManagement.header",
            "vehicle.powertrain.electric.battery.stateOfCharge.displayed",
            "vehicle.trip.segment.end.drivetrain.batteryManagement.hvSoc"],
    "soc_target": ["vehicle.powertrain.electric.battery.stateOfCharge.target"],
    "range_km": ["vehicle.drivetrain.electricEngine.kombiRemainingElectricRange",
                 "vehicle.drivetrain.lastRemainingRange",
                 "vehicle.drivetrain.electricEngine.remainingElectricRange"],
    "odo_km": ["vehicle.vehicle.travelledDistance",
               "vehicle.trip.segment.end.travelledDistance"],
    "charge_status": ["vehicle.drivetrain.electricEngine.charging.status",
                      "vehicle.drivetrain.electricEngine.charging.hvStatus"],
    "port": ["vehicle.body.chargingPort.status",
             "vehicle.body.chargingPort.combinedStatus"],
    "time_remaining": ["vehicle.drivetrain.electricEngine.charging.timeRemaining"],
    "climate": ["vehicle.cabin.hvac.preconditioning.status.comfortState",
                "vehicle.vehicle.preConditioning.activity"],
    # battery: usable energy now, else the rated size; health in percent (v288, not every car sends them)
    "battery_kwh": ["vehicle.drivetrain.batteryManagement.maxEnergy",
                    "vehicle.drivetrain.batteryManagement.batterySizeMax"],
    "soh": ["vehicle.powertrain.electric.battery.stateOfHealth.displayed"],
    "lat": ["vehicle.cabin.infotainment.navigation.currentLocation.latitude"],
    "lon": ["vehicle.cabin.infotainment.navigation.currentLocation.longitude"],
}
DESCRIPTORS = sorted({k for ks in KEYS.values() for k in ks})
OPTIONAL = set(KEYS["battery_kwh"] + KEYS["soh"])       # left out if BMW refuses a container with them

CHARGING_ON = {"CHARGINGACTIVE", "CHARGING"}
CHARGING_PLUGGED = {"INITIALIZATION", "CHARGINGPAUSED", "CHARGINGENDED", "WAITING_FOR_CHARGING",
                    "FINISHED_FULLY_CHARGED", "FINISHED_NOT_FULL"}
CLIMATE_ON = {"HEATING", "COOLING", "VENTILATION", "DEFROST", "ACTIVE", "STANDBY_ACTIVE"}

_CTX = ssl.create_default_context()


class CarDataError(RuntimeError):
    pass


class CarDataAuthError(CarDataError):
    """Token rejected or expired – sign in again (device code)."""


class CarDataRateLimit(CarDataError):
    """BMW's daily limit (about 50 requests) is used up."""


# --------------------------------------------------------------------------- #
# HTTP                                                                         #
# --------------------------------------------------------------------------- #
def _request(host: str, method: str, path: str, *, form: dict | None = None, body: dict | None = None,
             headers: dict | None = None, timeout: float = 20.0, opener=None) -> tuple[int, object]:
    """One HTTPS request → (status, parsed JSON or text). ``opener`` replaces
    the network in tests: opener(host, method, path, headers, data) → (status, text)."""
    h = {"Accept": "application/json"}
    data = None
    if form is not None:
        data = urllib.parse.urlencode(form).encode()
        h["Content-Type"] = "application/x-www-form-urlencoded"
    elif body is not None:
        data = json.dumps(body).encode()
        h["Content-Type"] = "application/json"
    h.update(headers or {})
    if opener is not None:
        status, text = opener(host, method, path, h, data)
    else:
        conn = http.client.HTTPSConnection(host, 443, timeout=timeout, context=_CTX)
        try:
            conn.request(method, path, body=data, headers=h)
            r = conn.getresponse()
            status, text = r.status, r.read().decode("utf-8", "replace")
        finally:
            conn.close()
    try:
        return status, (json.loads(text) if text else {})
    except ValueError:
        return status, text


def _err_text(obj) -> str:
    if isinstance(obj, dict):
        for k in ("error_description", "message", "error", "exveErrorMsg", "code"):
            if obj.get(k):
                return str(obj[k])
    return str(obj)[:200]


# --------------------------------------------------------------------------- #
# Sign-in (device code + PKCE)                                                 #
# --------------------------------------------------------------------------- #
def pkce_pair() -> tuple[str, str]:
    """(code_verifier, code_challenge S256)."""
    verifier = base64.urlsafe_b64encode(secrets.token_bytes(48)).decode().rstrip("=")
    challenge = base64.urlsafe_b64encode(hashlib.sha256(verifier.encode()).digest()).decode().rstrip("=")
    return verifier, challenge


def valid_client_id(cid: str) -> bool:
    cid = str(cid or "").strip()
    return 8 <= len(cid) <= 100 and all(c.isalnum() or c in "-_." for c in cid)


def device_start(client_id: str, opener=None) -> dict:
    """Start the sign-in. Returns the fields for the user plus the private
    device_code / verifier (the bridge keeps those to itself)."""
    verifier, challenge = pkce_pair()
    st, r = _request(AUTH_HOST, "POST", DEVICE_PATH, opener=opener, form={
        "client_id": client_id, "response_type": "device_code", "scope": SCOPE,
        "code_challenge": challenge, "code_challenge_method": "S256"})
    if st != 200 or not isinstance(r, dict) or not r.get("device_code"):
        raise CarDataError(f"BMW lehnt die Anmeldung ab ({st}): {_err_text(r)} – Client-ID und "
                           "das Abo „CarData API“ im BMW-Portal prüfen.")
    return {"user_code": r.get("user_code"), "device_code": r["device_code"], "verifier": verifier,
            "verification_uri": r.get("verification_uri"),
            "verification_uri_complete": r.get("verification_uri_complete") or r.get("verification_uri"),
            "interval": int(r.get("interval") or 5), "expires_in": int(r.get("expires_in") or 300),
            "started": time.time()}


def _tokens_from(r: dict, now: float | None = None) -> dict:
    now = time.time() if now is None else now
    return {"access_token": r["access_token"], "refresh_token": r.get("refresh_token", ""),
            "expires_at": now + int(r.get("expires_in") or 3600) - 60,
            "refresh_expires_at": now + 14 * 86400 - 3600}


def device_poll(client_id: str, pending: dict, opener=None, now: float | None = None) -> dict:
    """One token poll → {"status": "ok", "tokens": …} | {"status": "pending" |
    "slow_down" | "expired" | "denied" | "error", "error": …}."""
    now = time.time() if now is None else now
    if now - pending.get("started", now) > pending.get("expires_in", 300):
        return {"status": "expired", "error": "Der Code ist abgelaufen – bitte neu starten."}
    st, r = _request(AUTH_HOST, "POST", TOKEN_PATH, opener=opener, form={
        "client_id": client_id, "device_code": pending["device_code"],
        "grant_type": "urn:ietf:params:oauth:grant-type:device_code",
        "code_verifier": pending["verifier"]})
    if st == 200 and isinstance(r, dict) and r.get("access_token"):
        return {"status": "ok", "tokens": _tokens_from(r, now)}
    err = (r.get("error") if isinstance(r, dict) else "") or ""
    if err == "authorization_pending":
        return {"status": "pending"}
    if err == "slow_down":
        return {"status": "slow_down"}
    if err == "expired_token":
        return {"status": "expired", "error": "Der Code ist abgelaufen – bitte neu starten."}
    if err == "access_denied":
        return {"status": "denied", "error": "Bei BMW abgelehnt."}
    return {"status": "error", "error": f"{st}: {_err_text(r)}"}


def refresh(client_id: str, refresh_token: str, opener=None, now: float | None = None) -> dict:
    st, r = _request(AUTH_HOST, "POST", TOKEN_PATH, opener=opener, form={
        "grant_type": "refresh_token", "refresh_token": refresh_token, "client_id": client_id})
    if st == 200 and isinstance(r, dict) and r.get("access_token"):
        return _tokens_from(r, now)
    raise CarDataAuthError(f"Anmeldung bei BMW abgelaufen ({st}: {_err_text(r)}) – bitte neu verbinden.")


# --------------------------------------------------------------------------- #
# REST                                                                         #
# --------------------------------------------------------------------------- #
def api(token: str, method: str, path: str, body: dict | None = None, opener=None):
    st, r = _request(API_HOST, method, path, body=body, opener=opener,
                     headers={"Authorization": f"Bearer {token}", "x-version": "v1"})
    code = (r.get("exveErrorId") or r.get("errorCode") or r.get("code")) if isinstance(r, dict) else None
    if st == 429 or code == "CU-429":
        raise CarDataRateLimit("BMW-Tageslimit (etwa 50 Abrufe) erreicht – morgen geht es weiter.")
    if st in (401, 403) or code in ("CU-100", "CU-101", "CU-102", "CU-103"):
        raise CarDataAuthError(f"BMW: {_err_text(r)} ({st})")
    if st >= 400:
        raise CarDataError(f"BMW {method} {path.split('?')[0]}: {st}{' ' + str(code) if code else ''} {_err_text(r)}")
    return r


def vehicles(token: str, opener=None) -> list[str]:
    r = api(token, "GET", "/customers/vehicles/mappings", opener=opener)
    rows = r if isinstance(r, list) else (r.get("mappings") or r.get("vehicles") or []) if isinstance(r, dict) else []
    vins = [str(x.get("vin")) for x in rows if isinstance(x, dict) and x.get("vin")
            and str(x.get("mappingType", "PRIMARY")).upper() == "PRIMARY"]
    return vins or [str(x.get("vin")) for x in rows if isinstance(x, dict) and x.get("vin")]


def ensure_container(token: str, descriptors: list[str], opener=None) -> tuple[str, int]:
    """Reuse our ACTIVE container if its keys match, else create one.
    Returns (containerId, requests used)."""
    used = 1
    r = api(token, "GET", "/customers/containers", opener=opener)
    rows = r.get("containers", []) if isinstance(r, dict) else (r if isinstance(r, list) else [])
    want = sorted(set(descriptors))
    purpose = CONTAINER_PURPOSE + "-" + hashlib.sha1("|".join(want).encode()).hexdigest()[:8]
    for c in rows:
        if (isinstance(c, dict) and c.get("name") == CONTAINER_NAME and c.get("purpose") == purpose
                and str(c.get("state", "ACTIVE")).upper() == "ACTIVE" and c.get("containerId")):
            return str(c["containerId"]), used
    r = api(token, "POST", "/customers/containers", opener=opener,
            body={"name": CONTAINER_NAME, "purpose": purpose, "technicalDescriptors": want})
    used += 1
    cid = r.get("containerId") if isinstance(r, dict) else None
    if not cid:
        raise CarDataError(f"BMW hat keinen Container angelegt: {_err_text(r)}")
    return str(cid), used


def telematics(token: str, vin: str, container: str, opener=None) -> dict:
    path = f"/customers/vehicles/{urllib.parse.quote(vin)}/telematicData?containerId={urllib.parse.quote(container)}"
    r = api(token, "GET", path, opener=opener)
    data = r.get("telematicData") if isinstance(r, dict) else None
    return data if isinstance(data, dict) else {}


def charging_history(token: str, vin: str, since: float, until: float, opener=None, room=None, pages: int = 4) -> tuple:
    """BMW's own list of charging sessions → (rows as BMW sends them, requests
    used). `room()` is called before every request (the daily limit)."""
    iso = lambda t: datetime.fromtimestamp(t, timezone.utc).strftime("%Y-%m-%dT%H:%M:%S.000Z")      # noqa: E731
    rows, more, used = [], None, 0
    while used < pages:
        if room:
            room()
        q = {"from": iso(since), "to": iso(until)}
        if more:
            q["nextToken"] = more
        used += 1
        r = api(token, "GET", f"/customers/vehicles/{urllib.parse.quote(vin)}/chargingHistory?{urllib.parse.urlencode(q)}", opener=opener)
        part = r if isinstance(r, list) else r.get("data") if isinstance(r, dict) else None
        rows += [x for x in part or [] if isinstance(x, dict)]
        more = (r.get("next_token") or r.get("nextToken")) if isinstance(r, dict) else None
        if not more:
            break
    return rows, used


# --------------------------------------------------------------------------- #
# Interpretation                                                               #
# --------------------------------------------------------------------------- #
def _first(tele: dict, keys: list[str]):
    for k in keys:
        v = tele.get(k)
        if isinstance(v, dict):
            val = v.get("value")
            if val not in (None, "", "null"):
                return val, v.get("unit"), v.get("timestamp")
    return None, None, None


def _num(v):
    try:
        f = float(v)
        return f if math.isfinite(f) else None
    except (TypeError, ValueError):
        return None


def _truthy(v):
    if isinstance(v, bool):
        return v
    s = str(v).strip().lower()
    if s in ("true", "1", "on", "yes", "active", "open", "closed_locked"):
        return True
    if s in ("false", "0", "off", "no", "inactive"):
        return False
    return None


def distance_m(lat1, lon1, lat2, lon2) -> float:
    r = 6371000.0
    p1, p2 = math.radians(lat1), math.radians(lat2)
    a = math.sin((p2 - p1) / 2) ** 2 + math.cos(p1) * math.cos(p2) * math.sin(math.radians(lon2 - lon1) / 2) ** 2
    return 2 * r * math.asin(min(1.0, math.sqrt(a)))


def parse_ts(s) -> int | None:
    """BMW's ISO time stamp → unix seconds."""
    try:
        d = datetime.fromisoformat(str(s).strip().replace("Z", "+00:00"))
        return int((d if d.tzinfo else d.replace(tzinfo=timezone.utc)).timestamp())
    except (TypeError, ValueError):
        return None


def position(tele: dict) -> tuple | None:
    """(lat, lon, unix time or None) as BMW last reported it."""
    lat, _, t1 = _first(tele, KEYS["lat"])
    lon, _, t2 = _first(tele, KEYS["lon"])
    lat, lon = _num(lat), _num(lon)
    return None if lat is None or lon is None else (lat, lon, parse_ts(t1) or parse_ts(t2))


def interpret(tele: dict, home: tuple | None = None, extra: dict | None = None, rough_m: float = 0) -> dict:
    """The raw telematic map → the values the app shows. ``home`` = (lat, lon)
    of the house (then only "at home" is kept, never the position). ``extra``
    maps a role ("lights", "moving", "locked", "doors_open") to a descriptor.
    ``rough_m``: `home` may be off by that much (e.g. the centre of the town), so
    a car nearer than that but not at `home` is "unknown", not "away"."""
    out: dict = {}
    soc, _, ts = _first(tele, KEYS["soc"])
    out["soc"] = _num(soc)
    out["soc_target"] = _num(_first(tele, KEYS["soc_target"])[0])
    rng, unit, _ = _first(tele, KEYS["range_km"])
    rng = _num(rng)
    if rng is not None and unit and str(unit).lower() in ("mi", "miles"):
        rng *= 1.609344
    out["range_km"] = rng
    odo, unit, _ = _first(tele, KEYS["odo_km"])
    odo = _num(odo)
    if odo is not None and unit and str(unit).lower() in ("mi", "miles"):
        odo *= 1.609344
    out["odo_km"] = odo
    cap = [x for x in (_num(_first(tele, [k])[0]) for k in KEYS["battery_kwh"]) if x is not None and 10 <= x <= 200]
    out["battery_kwh"] = cap[0] if cap else None
    out["soh"] = _num(_first(tele, KEYS["soh"])[0])
    cs = str(_first(tele, KEYS["charge_status"])[0] or "").upper()
    port = str(_first(tele, KEYS["port"])[0] or "").upper()
    out["charge_status"] = cs or None
    out["charging"] = 1 if cs in CHARGING_ON else 0 if (cs or port) else None
    out["plugged"] = (1 if (cs in CHARGING_ON or cs in CHARGING_PLUGGED or port == "CONNECTED")
                      else 0 if (cs or port) else None)
    out["time_remaining_min"] = _num(_first(tele, KEYS["time_remaining"])[0])
    cl = str(_first(tele, KEYS["climate"])[0] or "").upper().replace("COMFORT_", "")
    out["climate"] = cl or None
    out["climate_on"] = (1 if cl in CLIMATE_ON else 0) if cl else None
    lat, lon = _num(_first(tele, KEYS["lat"])[0]), _num(_first(tele, KEYS["lon"])[0])
    out["at_home"] = None
    if home and lat is not None and lon is not None and home[0] is not None and home[1] is not None:
        dist = distance_m(lat, lon, float(home[0]), float(home[1]))
        out["home_dist_m"] = round(dist)              # for the app's hint only, never stored
        out["at_home"] = 1 if dist <= HOME_RADIUS_M else None if dist <= rough_m else 0
    for role, key in (extra or {}).items():
        if key and isinstance(tele.get(key), dict):
            v = tele[key].get("value")
            t = _truthy(v)
            out[role] = (1 if t else 0) if t is not None else (_num(v) if _num(v) is not None else str(v)[:40])
    out["data_ts"] = ts
    return out


def charge_kind(raw: dict) -> str:
    """Why a row of the charging history is not a charge: "zero" – plugged in, but
    nothing flowed; "nokwh" – the battery rose, but BMW names no energy; "odd" –
    not the fields we know."""
    if "startTime" not in raw or "energyConsumedFromPowerGridKwh" not in raw:
        return "odd"
    a, b = _num(raw.get("displayedStartSoc")), _num(raw.get("displayedSoc"))
    return "nokwh" if a is not None and b is not None and b - a >= 2 else "zero"


def charge_session(raw: dict, home: tuple | None = None, rough_m: float = 0) -> dict | None:
    """One row of the charging history → start, end, kWh from the plug, cost, at
    home or not. Of the place only "at home" (1/0/None) and the operator of a
    public charging point are kept. None when the time or the energy is missing."""
    def ts(v):
        n = _num(v)
        if n is not None:
            return n / 1000 if n > 1e11 else n if n > 1e9 else None
        return parse_ts(v)
    start, end = ts(raw.get("startTime")), ts(raw.get("endTime"))
    kwh = _num(raw.get("energyConsumedFromPowerGridKwh"))
    if not start or not end or end < start or kwh is None or not 0 < kwh < 400:
        return None
    cost = raw.get("chargingCostInformation")
    cost = cost if isinstance(cost, dict) else {}
    eur = _num(cost.get("calculatedChargingCost"))
    if eur is not None and (str(cost.get("currency") or "EUR").upper() not in ("EUR", "€") or not 0 < eur < 1000):
        eur = None
    place = raw.get("chargingLocation")
    place = place if isinstance(place, dict) else {}
    lat, lon = _num(place.get("mapMatchedLatitude")), _num(place.get("mapMatchedLongitude"))
    at_home = None
    if home and lat is not None and lon is not None:
        dist = distance_m(home[0], home[1], lat, lon)
        at_home = 1 if dist <= HOME_RADIUS_M else None if dist <= rough_m else 0
    point = raw.get("publicChargingPoint")
    near = point.get("potentialChargingPointMatches") if isinstance(point, dict) else None
    prov = next((" ".join(str(m["providerName"]).split())[:40] for m in near if isinstance(m, dict) and m.get("providerName")), None) \
        if isinstance(near, list) else None
    if at_home is None and (prov or (lat is None and isinstance(point, dict) and any(point.values()))):
        at_home = 0
    out = {"start": int(start), "end": int(end), "kwh": round(kwh, 2), "eur": round(eur, 2) if eur is not None else None, "home": at_home}
    if prov and at_home != 1:                    # the operator's name for the price, never the address
        out["prov"] = prov
    blocks = raw.get("chargingBlocks")
    kw = [x for x in (_num(b.get("averagePowerGridKw")) for b in blocks if isinstance(b, dict)) if x and 0 < x < 500] if isinstance(blocks, list) else []
    if kw:
        out["kw"] = round(max(kw), 1)
    return out
