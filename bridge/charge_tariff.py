"""What a charge on the road cost – without typing it in (v292).

No charging provider offers its customers an interface for their bills. But the
car maker's list of charges (BMW CarData, see ``bmw_cardata``) names the
operator of the charging point, the energy and the time. With the price list of
the charging card that is enough. In this order:

1. an amount the user entered, 2. the amount the car maker knows,
3. the user's own price for that operator, 4. the price of the last bill from
that operator, 5. the price list chosen in the app, 6. an assumed price.

Pure functions, invented numbers in the tests. Prices of the templates: public
price lists, checked January 2027, without guarantee.
"""
from __future__ import annotations

import re
from datetime import date, datetime

DC_KW = 23.0                      # above that no car charges with alternating current
_PARTNERS = ("Aral pulse", "Allego", "Electra", "Fastned", "Mer", "Pfalzwerke", "Shell")
_ACTIVE = [{"p": p, "ac": 0.39, "dc": 0.49, "min": 0.20, "free": 60} for p in _PARTNERS]
# id → name, monthly fee, prices per operator (€/kWh; `min` €/minute after `free` minutes)
TEMPLATES = {
    "bmw-active": {"name": "BMW Charging Active", "fee": 4.99, "rules": _ACTIVE,
                   "note": "Partnernetz 0,49 € (DC) und 0,39 € (AC) je kWh, ab der 61. Minute 0,20 € je Minute. Andere Betreiber: eigener Preis je Säule."},
    "bmw-active-ionity": {"name": "BMW Charging Active + IONITY Plus", "fee": 10.98, "rules": _ACTIVE + [{"p": "IONITY", "ac": None, "dc": 0.45, "min": 0, "free": 0}],
                          "note": "Wie Active, dazu IONITY für 0,45 € je kWh."},
}


def _num(v, lo, hi):
    try:
        v = float(v)
    except (TypeError, ValueError):
        return None
    return v if lo <= v <= hi else None


def words(name) -> list:
    return re.findall(r"[a-z0-9äöüß]+", str(name or "").lower())


def same(rule, name) -> bool:
    """Does the operator's name contain the rule's words in a row? ("HPC Musterladen GmbH" – "Musterladen")"""
    a, b = words(rule), words(name)
    return bool(a) and any(b[i:i + len(a)] == a for i in range(len(b) - len(a) + 1))


def settings(raw) -> dict:
    """The app's `bhe_ev_tarif` object, checked."""
    r = raw if isinstance(raw, dict) else {}
    t = TEMPLATES.get(r.get("id")) if isinstance(r.get("id"), str) else None
    own = []
    for x in (r.get("own") if isinstance(r.get("own"), list) else [])[:40]:
        if isinstance(x, dict) and words(x.get("p")):
            ac, dc = _num(x.get("ac"), 0, 3), _num(x.get("dc"), 0, 3)
            if ac is not None or dc is not None:
                own.append({"p": str(x["p"])[:40], "ac": ac, "dc": dc, "min": 0, "free": 0})
    fee = _num(r.get("fee"), 0, 200)
    try:
        since = date.fromisoformat(str(r.get("from")))
    except ValueError:
        since = None
    return {"id": r.get("id") if t else None, "name": t["name"] if t else None, "rules": t["rules"] if t else [], "own": own,
            "fee": fee if fee is not None else t["fee"] if t else 0.0, "from": since}


def kind(h: dict) -> str:
    """"dc" or "ac" – from the power, and from the operator's name where it says so."""
    hours = max(1, h["end"] - h["start"]) / 3600
    fast = "hpc" in words(h.get("prov")) or "dc" in words(h.get("prov"))
    return "dc" if fast or max(h.get("kw") or 0, h["kwh"] / hours) >= DC_KW else "ac"


def _day(h) -> date:
    return datetime.fromtimestamp(h["end"]).date()


def bill(log: list, hist: list) -> dict:
    """{start of a charge: € entered for it}. An entry without a charge of its own
    belongs to the day and is shared by the kWh."""
    out: dict = {}
    for e in log:
        if e.get("t") != "laden" or e.get("eur") is None:
            continue
        hit = [h for h in hist if h["home"] != 1 and _day(h) == e["d"]]
        if e.get("ses"):
            near = [h for h in hist if h["home"] != 1 and h["start"] - 3 * 3600 <= e["ses"] <= h["end"]]
            hit = sorted(near, key=lambda h: abs(h["start"] - e["ses"]))[:1]
        k = sum(h["kwh"] for h in hit)
        for h in hit:
            out[h["start"]] = out.get(h["start"], 0.0) + e["eur"] * h["kwh"] / k
    return out


def learn(paid: dict, hist: list) -> dict:
    """{(operator, ac|dc): €/kWh} of the newest bill; gifts and odd amounts teach nothing."""
    out = {}
    for h in sorted(hist, key=lambda x: x["start"]):
        eur = paid.get(h["start"], h.get("eur"))
        if eur and h.get("prov") and h["kwh"] >= 2 and 0.05 <= eur / h["kwh"] <= 1.5:
            out[(" ".join(words(h["prov"])), kind(h))] = eur / h["kwh"]
    return out


def quote(h: dict, tar: dict, learned: dict) -> tuple | None:
    """(€, how) for one charge nobody entered an amount for, None = unknown."""
    if h.get("eur") is not None:
        return h["eur"], "auto"
    k = kind(h)
    for x in tar["own"]:
        if same(x["p"], h.get("prov")) and x[k] is not None:
            return round(h["kwh"] * x[k], 2), "own"
    ct = learned.get((" ".join(words(h.get("prov"))), k))
    if ct:
        return round(h["kwh"] * ct, 2), "bill"
    for x in tar["rules"]:
        if same(x["p"], h.get("prov")) and x[k] is not None:
            late = max(0.0, (h["end"] - h["start"]) / 60 - x["free"]) if x["min"] else 0.0
            return round(h["kwh"] * x[k] + late * x["min"], 2), "list"
    return None


def charges(hist: list, log: list, tar: dict, pub: float) -> list:
    """Every charge on the road with its amount and where that comes from, oldest first."""
    paid = bill(log, hist)
    learned = learn(paid, hist)
    out = []
    for h in sorted(hist, key=lambda x: x["start"]):
        if h["home"] == 1 or h["kwh"] < 0.3:
            continue
        q = (round(paid[h["start"]], 2), "paid") if h["start"] in paid else quote(h, tar, learned)
        eur, how = q or (round(h["kwh"] * pub, 2), "guess")
        out.append({"start": h["start"], "end": h["end"], "kwh": h["kwh"], "prov": h.get("prov"), "kind": kind(h), "eur": eur, "how": how})
    return out


def mean_price(rows: list, since: int) -> float | None:
    """€/kWh over the charges since a point in time."""
    rows = [r for r in rows if r["end"] >= since]
    kwh = sum(r["kwh"] for r in rows)
    return sum(r["eur"] for r in rows) / kwh if kwh >= 1 else None


def templates() -> list:
    return [{"id": k, "name": v["name"], "fee": v["fee"], "note": v["note"]} for k, v in TEMPLATES.items()]
