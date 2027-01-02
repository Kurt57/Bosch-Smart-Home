"""Does the sum work out? The electric car against the old one – what was
calculated before the purchase, next to what really happened (v290.6).

Pure functions, no I/O. The app freezes the forecast of its purchase tool once
(`fc`: the curve of the whole advantage plus the running costs it was made of);
shc_bridge.py collects kilometres, charged kWh and prices per day. Everything
here is counted as ADVANTAGE of the electric car: + saves, − costs more.

What nobody measured stays at the forecast value and is marked as an
assumption, so a missing receipt never looks like a saving.
"""

from __future__ import annotations

import math
from datetime import date, timedelta

MONTH = 365.25 / 12
LOSS = 0.10                                   # wall → battery, as in car_plan
LOG = {"laden": "Laden unterwegs", "abo": "Ladekarte / Grundgebühr", "heim": "zu Hause geladen", "km": "Kilometerstand",
       "wartung": "Wartung", "reifen": "Reifen", "reparatur": "Reparatur", "thg": "THG-Prämie",
       "wert": "Wert des E-Autos", "sonst": "Sonstige Kosten", "vorteil": "Sonstiger Vorteil"}
CARE = ("wartung", "reifen", "reparatur")
MAX_LOG = 1500


def num(v, lo, hi, d=None):
    if v is None or isinstance(v, bool) or v == "":
        return d
    try:
        v = float(str(v).replace(",", "."))
    except (TypeError, ValueError):
        return d
    return v if math.isfinite(v) and lo <= v <= hi else d


def day(v):
    try:
        d = date.fromisoformat(str(v)[:10])
        return d if 2000 <= d.year <= 2100 else None
    except ValueError:
        return None


def de(v, d=0) -> str:
    s = f"{float(v):,.{d}f}".replace(",", " ").replace(".", ",").replace(" ", ".")
    return "0" + s[2:] if s.startswith("-0") and not s.strip("-0,.") else s


def euro(v, sign=False) -> str:
    v = 0.0 if abs(v) < 0.5 else v
    s = f"{de(abs(v))}\u00a0€"                 # never torn apart at the line end
    return ("−" if v < 0 else "+" if sign and v > 0 else "") + s


# --------------------------------------------------------------------------- #
# what the app stores under bhe_ev_bil
# --------------------------------------------------------------------------- #
def _prices(raw, lo, hi) -> list:
    out = {}
    for r in raw if isinstance(raw, list) else []:
        if isinstance(r, dict):
            d, p = day(r.get("d")), num(r.get("p"), lo, hi)
            if d and p is not None:
                out[d] = p
    return sorted(out.items())


def forecast(raw) -> dict | None:
    f = raw if isinstance(raw, dict) else {}
    curve = [num(v, -1e6, 1e6) for v in f.get("curve") or []] if isinstance(f.get("curve"), list) else []
    if len(curve) < 13 or None in curve or len(curve) > 121:
        return None
    lim = {"km": (0, 2e5), "l100": (0, 40), "fuelP": (0, 9), "fuelEsc": (-10, 30), "elecEsc": (-10, 30), "pvK": (0, 1e5),
           "gridK": (0, 1e5), "pubK": (0, 1e5), "grid": (0, 5), "feedin": (0, 5), "pubPrice": (0, 5), "insOld": (0, 2e4),
           "insNew": (0, 2e4), "taxOld": (0, 5e3), "taxNew": (0, 5e3), "maintOld": (0, 5e4), "maintNew": (0, 5e4),
           "thg": (0, 5e3), "p14a": (0, 5e3), "once": (0, 1e6), "rate": (0, 2e4), "nRate": (0, 240), "sale": (0, 1e6), "sub": (0, 1e5)}
    out = {k: num(f.get(k), *v, 0.0) for k, v in lim.items()}
    val = [num(v, 0, 1e6, 0.0) for v in f["val"]] if isinstance(f.get("val"), list) and len(f["val"]) == len(curve) else None
    out.update({"curve": curve, "val": val, "name": str(f.get("name") or "E-Auto")[:60], "old": str(f.get("old") or "bisheriges Auto")[:60],
                "fin": f.get("fin") if f.get("fin") in ("leasing", "kredit", "bar") else "bar", "biz": f.get("biz") is True,
                "ts": num(f.get("ts"), 0, 4e9, 0)})
    return out


def settings(raw) -> dict:
    r = raw if isinstance(raw, dict) else {}
    log = []
    for e in (r.get("log") if isinstance(r.get("log"), list) else [])[:MAX_LOG]:
        if not isinstance(e, dict) or e.get("t") not in LOG or not day(e.get("d")):
            continue
        log.append({"id": str(e.get("id") or "")[:40], "d": day(e["d"]), "t": e["t"], "eur": num(e.get("eur"), 0, 1e6),
                    "kwh": num(e.get("kwh"), 0, 1e5), "km": num(e.get("km"), 0, 2e6), "wo": str(e.get("wo") or "")[:60],
                    "ses": num(e.get("ses"), 0, 4e9)})
    ins = []
    for e in r.get("ins") if isinstance(r.get("ins"), list) else []:
        if isinstance(e, dict) and day(e.get("d")) and num(e.get("eur"), 0, 2e4) is not None:
            per = e.get("per") if e.get("per") in (1, 2, 4, 12) else 1
            ins.append((day(e["d"]), num(e["eur"], 0, 2e4) * per))
    return {"start": day(r.get("start")), "odo0": num(r.get("odo0"), 0, 2e6), "fuel": r.get("fuel") if r.get("fuel") in ("diesel", "e5", "e10") else "diesel",
            "l100": num(r.get("l100"), 1, 40), "adb": num(r.get("adb"), 0, 50), "insOld": num(r.get("insOld"), 0, 2e4),
            "taxOld": num(r.get("taxOld"), 0, 5e3), "taxNew": num(r.get("taxNew"), 0, 5e3), "maintOld": num(r.get("maintOld"), 0, 5e4),
            "fuelP": _prices(r.get("fuelP"), 0.3, 9), "elP": _prices(r.get("elP"), 0.01, 5), "ins": sorted(ins),
            "buy": num(r.get("buy"), 0, 1e6), "rate": num(r.get("rate"), 0, 2e4), "sale": num(r.get("sale"), 0, 1e6),
            "sub": num(r.get("sub"), 0, 1e5), "pub": num(r.get("pub"), 0, 5), "log": sorted(log, key=lambda e: e["d"]),
            "home": {int(x) for x in r.get("home") or [] if num(x, 0, 4e9) is not None} if isinstance(r.get("home"), list) else set(),
            "fc": forecast(r.get("fc"))}


# --------------------------------------------------------------------------- #
# days
# --------------------------------------------------------------------------- #
def at(series: list, d, default=None):
    """The value valid on day d of [(day, value)]; before the first: the first."""
    v = None
    for a, x in series:
        if a <= d:
            v = x
        else:
            return v if v is not None else x
    return v if v is not None else default


def fuel_on(d, fuel: dict, manual: list, default: float) -> float:
    """€/l on a day ("2026-03-01"): measured around the house (up to a week off),
    else entered, else the nearest measured, else the default."""
    if d in fuel:
        return fuel[d]
    day0 = date.fromisoformat(d)
    near = min(fuel, key=lambda x: abs((date.fromisoformat(x) - day0).days), default=None)
    if near and abs((date.fromisoformat(near) - day0).days) <= 7:
        return fuel[near]
    m = at(manual, day0)
    return m if m is not None else fuel[near] if near else default


def km_days(odo: list, start: date, today: date, odo0=None) -> tuple:
    """[(day, odometer)] → ({day: km}, first day really measured). Kilometres
    between two readings are spread evenly over the days between them."""
    last: dict = {}
    for d, v in sorted(odo):
        last[d] = max(v, last.get(d, 0.0))
    pts = [(d, v) for d, v in sorted(last.items()) if start <= d <= today]
    before = [(d, v) for d, v in sorted(last.items()) if d < start]
    if odo0 is not None:
        base = (start - timedelta(days=1), odo0)
    elif before:
        base = before[-1]
    else:
        base = None
    out: dict = {}
    first = pts[0][0] if pts else None
    if base is None:
        if not pts:
            return {}, None
        lo = min(v for d, v in odo if d == pts[0][0])          # the first day counts from its first reading
        base = (pts[0][0] - timedelta(days=1), lo)
    p = base
    for d, v in pts:
        if v < p[1] - 1:                                       # a typo or another car: start from here
            p = (d, v)
            continue
        n = (d - p[0]).days
        for i in range(n):
            x = p[0] + timedelta(days=i + 1)
            if x >= start:
                out[x] = out.get(x, 0.0) + (v - p[1]) / n
        p = (d, v)
    return out, first


def sessions(steps: list, cap: float, since_ts: float, day_of, home_marked=()) -> tuple:
    """Charging seen by the car's own percent. Returns (away sessions, home
    [(day, kWh, t0, t1)]). kWh are estimated at the plug, 10 % loss included."""
    away, home = [], []
    for s in steps:
        if not s["charge"] or s["ds"] >= 0 or s["t1"] < since_ts:
            continue
        kwh = -s["ds"] * cap / 100 / (1 - LOSS)
        out = 0 in (s["home"], s["home0"]) and 1 not in (s["home"], s["home0"])
        if not out:
            home.append((day_of(s["t1"]), kwh, s["t0"], s["t1"]))
            continue
        if away and s["t0"] - away[-1]["end"] <= 5400:
            a = away[-1]
            a["end"], a["kwh"] = s["t1"], a["kwh"] + kwh
        else:
            away.append({"id": int(s["t0"]), "start": s["t0"], "end": s["t1"], "kwh": kwh, "day": day_of(s["t1"])})
    keep = []
    for a in away:
        if a["id"] in home_marked:
            home.append((a["day"], a["kwh"], a["start"], a["end"]))
        elif a["kwh"] >= 1:
            keep.append(a)
    return keep, home


def with_history(away: list, home: list, hist: list, since_ts: float, day_of, home_marked=(), price=None) -> tuple:
    """The car maker's own list of charges (v290.7): its kWh are measured, so they
    replace the estimate from the percent; a charge on the road that nobody saw
    is added. At home the wallbox stays the truth; only what came from the
    percent there gets the better kWh. `price(h)` → (€, how) or None: the amount
    from the price list of the charging card (charge_tariff.quote)."""
    away, home = [dict(a) for a in away], list(home)
    exact: dict = {}
    for h in sorted(hist, key=lambda x: x["start"]):
        if h["end"] < since_ts or h["kwh"] < 0.3:
            continue
        hit = next((a for a in away if a["start"] <= h["end"] and h["start"] <= a["end"]), None)
        near = [i for i, x in enumerate(home) if x[2] <= h["end"] and h["start"] <= x[3]]
        if not hit and h["home"] == 0 and not any(int(home[i][2]) in home_marked for i in near) and h["start"] not in home_marked:
            t0 = min([home[i][2] for i in near] + [h["start"]])
            hit = {"id": int(t0), "start": h["start"], "end": h["end"], "kwh": h["kwh"], "day": day_of(h["end"])}
            home = [x for i, x in enumerate(home) if i not in near]
            away.append(hit)
        if hit:
            exact.setdefault(hit["id"], []).append(h)
        elif near:
            f = h["kwh"] / max(0.01, sum(home[i][1] for i in near))
            if 0.5 <= f <= 2:
                for i in near:
                    d, k, t0, t1 = home[i]
                    home[i] = (d, k * f, t0, t1)
    for a in away:
        x = exact.get(a["id"])
        if x:
            a["kwh"], a["src"] = sum(h["kwh"] for h in x), "car"
            a["ids"] = {a["id"], *(h["start"] for h in x)}
            a["prov"] = next((h["prov"] for h in x if h.get("prov")), None)
            q = [price(h) if price else (h["eur"], "auto") if h["eur"] is not None else None for h in x]
            if all(q):
                a["eur"], a["how"] = round(sum(v[0] for v in q), 2), q[0][1]
    return sorted(away, key=lambda a: a["start"]), home


# --------------------------------------------------------------------------- #
# the forecast, taken apart
# --------------------------------------------------------------------------- #
def interp(a: list, x: float) -> float:
    x = max(0.0, min(len(a) - 1.0, x))
    i = int(x)
    return a[i] if i + 1 >= len(a) else a[i] + (a[i + 1] - a[i]) * (x - i)


def plan_table(fc: dict) -> dict:
    """Cumulated per month, as the purchase tool adds it up (evtSim in app.js):
    advantage per category; `km` and the two prices are kept for the reasons."""
    n = len(fc["curve"])
    out = {k: [0.0] for k in ("fuel", "home", "away", "ins", "tax", "maint", "thg", "p14a", "km")}
    for m in range(1, n):
        f, e = (1 + fc["fuelEsc"] / 100) ** (m / 12), (1 + fc["elecEsc"] / 100) ** (m / 12)
        add = {"fuel": fc["km"] / 1200 * fc["l100"] * fc["fuelP"] * f,
               "home": -(fc["pvK"] * fc["feedin"] + fc["gridK"] * fc["grid"] * e) / 12, "away": -fc["pubK"] * fc["pubPrice"] * e / 12,
               "ins": (fc["insOld"] - fc["insNew"]) / 12, "tax": (fc["taxOld"] - fc["taxNew"]) / 12,
               "maint": (fc["maintOld"] - fc["maintNew"]) / 12, "thg": fc["thg"] / 12, "p14a": fc["p14a"] / 12, "km": fc["km"] / 12}
        for k, v in add.items():
            out[k].append(out[k][-1] + v)
    return out


RUN = ("fuel", "home", "away", "ins", "tax", "maint", "thg", "p14a")


def build(st: dict, today: date, *, odo: list, home: dict, steps_home: list, away: list, box_days: set, price: float, feed: float,
          fuel: dict, pub: float, cons=None, demo: bool = False, fee=None) -> dict:
    """The answer of /api/ev/bilanz. fee: (€ a month for the charging card, first day) or None.

    odo: [(day, km)]; home: {day: {kwh, pv, unk}} measured by the wallbox;
    steps_home: [(day, kWh, grid share or None)] seen by the car's percent where
    the wallbox was silent; away: sessions(); box_days: days with wallbox rows;
    fuel: {day: €/l} of the stations around; cons: kWh/100 km out of the battery."""
    fc, start = st["fc"], st["start"]
    base = {"ok": True, "demo": demo, "today": today.isoformat(), "start": start.isoformat() if start else None}
    if not fc or not start or start > today:
        return {**base, "ready": False, "need": "fc" if not fc else "start" if not start else "wait"}
    N = len(fc["curve"]) - 1
    plan = plan_table(fc)
    days = [start + timedelta(days=i) for i in range((today - start).days + 1)]
    log = [e for e in st["log"] if e["d"] <= today]
    hints, notes = [], []

    # --- kilometres ---------------------------------------------------------
    points = odo + [(e["d"], e["km"]) for e in log if e["t"] == "km" and e["km"] is not None]
    kms, km_first = km_days(points, start, today, st["odo0"])
    km_src = "gemessen"
    if not points:
        kms, km_src = {d: fc["km"] / 365.25 for d in days}, "Prognose"
        hints.append("Noch kein Kilometerstand: gerechnet wird mit den geplanten Kilometern. BMW CarData verbinden oder unter „Eintragen“ einen Kilometerstand eingeben.")
    elif st["odo0"] is None and km_first and (km_first - start).days > 1:
        km_src = "teils"
        hints.append(f"Kilometerstand bei der Übernahme fehlt – die ersten {(km_first - start).days} Tage zählen noch ohne Kilometer.")

    # --- prices ---------------------------------------------------------------
    l100 = st["l100"] or fc["l100"]
    fsorted = sorted(fuel.items())
    manual = st["fuelP"]
    f_auto = f_man = f_none = 0

    def fuel_at(d):
        nonlocal f_auto, f_man, f_none
        if d in fuel:
            f_auto += 1
            return fuel[d]
        near = min(fsorted, key=lambda x: abs((x[0] - d).days), default=None)
        if near and abs((near[0] - d).days) <= 7:              # the bridge was off for a few days
            f_auto += 1
            return near[1]
        m = at(manual, d)
        if m is not None:
            f_man += 1
            return m
        if near:
            f_man += 1
            return near[1]
        f_none += 1
        return fc["fuelP"]

    def el_at(d):
        return at(st["elP"], d, price)

    # --- energy per day --------------------------------------------------------
    cons_wall = (cons or 18.0) / (1 - LOSS)
    pvs = fc["pvK"] / (fc["pvK"] + fc["gridK"]) if fc["pvK"] + fc["gridK"] > 0 else 0.0
    home_log: dict = {}
    for e in log:
        if e["t"] == "heim" and e["kwh"] is not None:
            home_log.setdefault(e["d"], []).append(e)
    by_step: dict = {}
    for d, kwh, grid in steps_home:
        a = by_step.setdefault(d, [0.0, 0.0])
        a[0] += kwh
        a[1] += kwh if grid is None else min(kwh, grid)
    bills = [e for e in log if e["t"] == "laden" and (e["eur"] is not None or e["kwh"] is not None)]
    sid = {e["ses"] for e in bills if e["ses"]}
    sday = {e["d"] for e in bills if not e["ses"]}
    pub_price = st["pub"] if st["pub"] is not None else pub
    found = []
    for a in away:
        if a["day"] < start:
            continue
        a = {**a, "done": bool(sid & a.get("ids", {a["id"]})) or a["day"] in sday}
        found.append(a)
    seen = [d for d in set(home) | set(by_step) | {a["day"] for a in found} | box_days if d >= start]
    data_from = min(seen) if seen else None
    est_days = 0
    kw = {"grid": 0.0, "pv": 0.0, "away": 0.0, "est": 0.0}
    cum = {k: [] for k in RUN + ("adb", "sonst")}
    run = dict.fromkeys(cum, 0.0)
    d_km = {}                                                   # what km and fuel price did to the sum
    km_sum = fuel_dev = km_plan_value = 0.0
    months: dict = {}
    insured = bool(st["ins"])
    ins_old = st["insOld"] if st["insOld"] is not None else fc["insOld"]
    tax_old = st["taxOld"] if st["taxOld"] is not None else fc["taxOld"]
    tax_new = st["taxNew"] if st["taxNew"] is not None else fc["taxNew"]
    m_old = st["maintOld"] if st["maintOld"] is not None else fc["maintOld"]
    adb = st["adb"] if st["adb"] is not None else (1.5 if st["fuel"] == "diesel" else 0.0)
    care = thg_got = 0.0
    thg_years = {e["d"].year for e in log if e["t"] == "thg" and e["eur"] is not None}
    Y = 365.25
    fuel_sum = el_sum = 0.0
    for i, d in enumerate(days):
        km = kms.get(d, 0.0)
        x = (i + 1) / MONTH
        fp, ep = fuel_at(d), el_at(d)
        km_sum += km
        fuel_sum += km * fp
        pf = fc["fuelP"] * (1 + fc["fuelEsc"] / 100) ** (x / 12)
        fuel_dev += km * l100 / 100 * (fp - pf)
        km_plan_value += km * fc["l100"] / 100 * pf
        run["fuel"] += km * l100 / 100 * fp
        run["adb"] += km / 1000 * adb
        g = p = 0.0
        if d in home_log:
            for e in home_log[d]:
                k = e["kwh"]
                if e["eur"] is not None:
                    run["home"] -= e["eur"]
                    kw["grid"] += k
                else:
                    p += k * pvs
                    g += k * (1 - pvs)
        else:
            h = home.get(d)
            if h:
                p += h["pv"]
                g += h["kwh"] - h["pv"]
            if d in by_step:
                p += by_step[d][0] - by_step[d][1]
                g += by_step[d][1]
            if data_from is None or d < data_from:
                k = km * cons_wall / 100                        # before the first measurement
                p += k * pvs
                g += k * (1 - pvs)
                kw["est"] += k
                est_days += 1 if km > 0 else 0
        run["home"] -= g * ep + p * feed
        kw["grid"] += g
        kw["pv"] += p
        aw = 0.0
        for a in found:
            if a["day"] == d and not a["done"]:
                aw += a["kwh"] * pub_price if a.get("eur") is None else a["eur"]
                kw["away"] += a["kwh"]
        for e in log:
            if e["d"] != d:
                continue
            if e["t"] == "laden":
                seen_kwh = sum(a["kwh"] for a in found if e["ses"] in a.get("ids", {a["id"]}) or (not e["ses"] and a["day"] == d))
                k = e["kwh"] if e["kwh"] is not None else seen_kwh or (e["eur"] or 0) / (pub_price or 0.59)
                aw += e["eur"] if e["eur"] is not None else k * pub_price
                kw["away"] += k
            elif e["t"] == "abo":
                aw += e["eur"] or 0.0
            elif e["t"] in CARE:
                care += e["eur"] or 0.0
            elif e["t"] == "thg":
                thg_got += e["eur"] or 0.0
            elif e["t"] == "sonst":
                run["sonst"] -= e["eur"] or 0.0
            elif e["t"] == "vorteil":
                run["sonst"] += e["eur"] or 0.0
        if fee and fee[1] and d >= fee[1]:                       # the charging card's monthly fee
            aw += fee[0] / MONTH
        run["away"] -= aw
        run["ins"] += (ins_old - (at(st["ins"], d) if insured else fc["insNew"])) / Y
        run["tax"] += (tax_old - tax_new) / Y
        # a receipt counts as soon as it is more than what was planned until then
        run["maint"] = (m_old * (i + 1)) / Y - max(care, fc["maintNew"] * (i + 1) / Y)
        run["thg"] += 0.0 if d.year in thg_years else fc["thg"] / Y
        run["p14a"] += fc["p14a"] / Y
        for k in cum:
            cum[k].append(run[k] + (thg_got if k == "thg" else 0.0))
        m = months.setdefault(d.isoformat()[:7], {"m": d.isoformat()[:7], "km": 0.0, "fuel": 0.0, "n": 0, "fp": 0.0, "end": i})
        m["km"] += km
        m["fuel"] += km * l100 / 100 * fp
        m["fp"] += fp
        m["n"] += 1
        m["end"] = i

    # --- purchase, sale, value --------------------------------------------------
    def dealt(i):
        """Real money against the forecast: price, rate, subsidy, the old car's sale."""
        d, x = days[i], (i + 1) / MONTH
        v = 0.0
        if st["buy"] is not None:
            v += fc["once"] - st["buy"]
        if st["rate"] is not None:
            v += (fc["rate"] - st["rate"]) * min(x, fc["nRate"] or x)
        if st["sale"] is not None and fc["sale"] > 0:           # without a forecast price nothing to compare
            v += st["sale"] - fc["sale"]
        if st["sub"] is not None:
            v += st["sub"] - fc["sub"]
        w = [e for e in log if e["t"] == "wert" and e["eur"] is not None and start <= e["d"] <= d]
        if w and fc["val"]:
            v += w[-1]["eur"] - interp(fc["val"], ((w[-1]["d"] - start).days + 1) / MONTH)
        return v

    def planned(k, x):
        return interp(plan[k], x)
    X = [(i + 1) / MONTH for i in range(len(days))]
    x1 = min(X[-1], N)

    def rest(x):
        return interp(fc["curve"], x) - sum(planned(k, x) for k in RUN)

    def real_run(i):
        return sum(cum[k][i] for k in cum)
    deal = [dealt(i) for i in range(len(days))]
    # the forecast starts with what the change cost at once (curve[0]); so does reality
    step = 1 if len(days) <= 120 else 7
    idx = sorted(set(list(range(0, len(days), step)) + [len(days) - 1]))
    pts = [{"x": 0.0, "d": start.isoformat(), "all": round(fc["curve"][0] + dealt(0), 1), "run": 0.0}]
    for i in idx:
        r = real_run(i)
        pts.append({"x": round(X[i], 3), "d": days[i].isoformat(), "all": round(rest(X[i]) + r + deal[i], 1), "run": round(r, 1)})
    fall = [round(v, 1) for v in fc["curve"]]
    frun = [round(sum(plan[k][m] for k in RUN), 1) for m in range(N + 1)]
    last = len(days) - 1
    real = {"all": pts[-1]["all"], "run": pts[-1]["run"]}
    want = {"all": round(interp(fc["curve"], x1), 1), "run": round(sum(planned(k, x1) for k in RUN), 1)}

    # --- reasons --------------------------------------------------------------
    plan_km = planned("km", x1)
    full = planned("fuel", x1) + planned("home", x1) + planned("away", x1)
    per_km = full / plan_km if plan_km > 0 else 0.0
    energy = cum["fuel"][last] + cum["home"][last] + cum["away"][last] - full
    r_km = (km_sum - plan_km) * per_km
    r_l = km_plan_value * (l100 / fc["l100"] - 1) if fc["l100"] else 0.0
    r_el = energy - r_km - fuel_dev - r_l
    why = [("km", "🛣️", "Mehr gefahren" if km_sum >= plan_km else "Weniger gefahren", r_km,
            f"{de(km_sum)} km statt {de(plan_km)} km"),
           ("fuel", "⛽", "Spritpreis", fuel_dev, f"im Mittel {de(fuel_sum / km_sum, 2)} € statt {de(fc['fuelP'], 2)} € je Liter" if km_sum > 0 else ""),
           ("l100", "🚙", "Verbrauch des alten Autos", r_l, f"{de(l100, 1)} statt {de(fc['l100'], 1)} l/100 km"),
           ("el", "🔌", "Strom: Preis, Verbrauch, Ladeort", r_el, ""),
           ("ins", "🛡️", "Versicherung", cum["ins"][last] - planned("ins", x1), ""),
           ("tax", "🧾", "Kfz-Steuer", cum["tax"][last] - planned("tax", x1), ""),
           ("maint", "🔧", "Wartung, Reifen, Reparatur", cum["maint"][last] - planned("maint", x1), ""),
           ("thg", "🌿", "THG-Prämie", cum["thg"][last] - planned("thg", x1), ""),
           ("deal", "🤝", "Kauf, Verkauf und Wert", deal[last], ""),
           ("adb", "💧", "AdBlue gespart", cum["adb"][last], "stand nicht in der Prognose"),
           ("sonst", "📎", "Sonstiges", cum["sonst"][last] + cum["p14a"][last] - planned("p14a", x1), "")]
    reasons = [{"id": k, "icon": ic, "label": lb, "eur": round(v, 1), "note": t, "run": k != "deal"} for k, ic, lb, v, t in why if abs(v) >= 0.5]
    reasons.sort(key=lambda r: -abs(r["eur"]))

    # --- going on like this ------------------------------------------------------
    proj = None
    fixed_now = (cum["maint"][last] - planned("maint", x1)) + cum["sonst"][last] + cum["thg"][last] - planned("thg", x1)
    pace = (real["run"] - want["run"] - fixed_now) / x1 if x1 > 0 else 0.0
    rate_dev = (fc["rate"] - st["rate"]) if st["rate"] is not None else 0.0
    early = len(days) < 30

    def ahead(m):
        run_ = frun[m] + fixed_now + pace * m
        once = deal[last] + rate_dev * (min(m, fc["nRate"] or m) - min(X[-1], fc["nRate"] or X[-1]))
        return run_, fall[m] - frun[m] + run_ + once
    if not early and x1 < N:
        proj = {"all": [[round(x1, 3), real["all"]]], "run": [[round(x1, 3), real["run"]]]}
        for m in range(int(x1) + 1, N + 1):
            r, a = ahead(m)
            proj["run"].append([m, round(r, 1)])
            proj["all"].append([m, round(a, 1)])

    def even(line):
        """First month from which the line stays at or above zero."""
        k = None
        for m, v in line:
            if v < 0:
                k = None
            elif k is None:
                k = m
        return k
    be = {"plan": even(list(enumerate(fall))), "now": even([[p["x"], p["all"]] for p in pts] + proj["all"][1:]) if proj else None}
    per = {"fuel": round(l100 * (fuel_sum / km_sum if km_sum > 0 else fuel_at(today)), 2), "el": None}
    kwh_all = kw["grid"] + kw["pv"] + kw["away"]
    el_eur = -(cum["home"][last] + cum["away"][last])
    if km_sum >= 50 and kwh_all > 0:
        per["el"] = round(el_eur / km_sum * 100, 2)
        per["kwh"] = round(kwh_all / km_sum * 100, 1)

    # --- table: planned | real | where it comes from -------------------------------
    f_src = "gemessen" if f_auto and not f_man and not f_none else "Prognose" if f_none and not f_auto and not f_man else \
        "eingetragen" if f_man and not f_auto and not f_none else "teils"
    open_ = [a for a in found if not a["done"] and a.get("eur") is None]
    e_src = "Prognose" if data_from is None else "teils" if est_days else "gemessen"
    rows = [("fuel", "⛽", f"Sprit, den das alte Auto gebraucht hätte ({de(km_sum)} km)", "Prognose" if km_src == "Prognose" else
             f_src if km_src == "gemessen" else "teils"),
            ("home", "🏠", f"Laden zu Hause ({de(kw['grid'] + kw['pv'])} kWh, {de(100 * kw['pv'] / max(0.01, kw['grid'] + kw['pv']))} % Sonne)", e_src),
            ("away", "🛣️", f"Laden unterwegs ({de(kw['away'])} kWh)", "teils" if open_ else "eingetragen" if bills else e_src if e_src != "teils" else "gemessen"),
            ("ins", "🛡️", "Versicherung", "eingetragen" if insured else "Prognose"),
            ("tax", "🧾", "Kfz-Steuer", "eingetragen" if st["taxOld"] is not None or st["taxNew"] is not None else "Prognose"),
            ("maint", "🔧", "Wartung, Reifen, Reparatur", "eingetragen" if care > fc["maintNew"] * len(days) / Y else "Prognose"),
            ("thg", "🌿", "THG-Prämie", "eingetragen" if today.year in thg_years else "Prognose"),
            ("p14a", "⚡", "§ 14a-Rabatt", "Prognose"), ("adb", "💧", "AdBlue gespart", "eingetragen" if st["adb"] is not None else "Faustwert"), ("sonst", "📎", "Sonstiges", "eingetragen")]
    table = []
    for k, ic, lb, src in rows:
        p_, r_ = planned(k, x1) if k in plan else 0.0, cum[k][last]
        if abs(p_) < 0.5 and abs(r_) < 0.5 and k not in ("fuel", "home", "away", "ins"):
            continue
        table.append({"id": k, "icon": ic, "label": lb, "plan": round(p_, 1), "real": round(r_, 1), "src": src})
    sold = any(st[k] is not None for k in ("buy", "rate", "sale", "sub")) or any(e["t"] == "wert" for e in log)
    table.append({"id": "deal", "icon": "🤝", "label": "Kauf, Wertverlust, Finanzierung" + (", Steuern" if fc["biz"] else ""),
                  "plan": round(rest(x1), 1), "real": round(rest(x1) + deal[last], 1), "src": "teils" if sold else "Prognose", "once": True})

    # --- month by month -----------------------------------------------------------
    mm, p0 = [], None
    for m in months.values():
        e = m["end"]
        now_ = {k: cum[k][e] for k in cum}
        b = p0 or dict.fromkeys(cum, 0.0)
        mm.append({"m": m["m"], "km": round(m["km"]), "fuel": round(m["fuel"], 1), "price": round(m["fp"] / m["n"], 3),
                   "el": round(-(now_["home"] - b["home"] + now_["away"] - b["away"]), 1),
                   "run": round(sum(now_.values()) - sum(b.values()), 1)})
        p0 = now_

    # --- words ------------------------------------------------------------------------
    n = len(days)
    span = f"Nach {n} {'Tag' if n == 1 else 'Tagen'}" if n < 60 else f"Nach {de(n / MONTH, 1)} Monaten"

    def say(k):
        diff = real[k] - want[k]
        t = f"{span}{' bei den laufenden Kosten' if k == 'run' else ''}: {euro(real[k], True)} statt der erwarteten {euro(want[k], True)}"
        if early:
            return {"mood": "early", "head": "Noch zu früh für ein Urteil", "text": t + ". Ab 30 Tagen rechnet die App hoch, wie es weitergeht."}
        tol = max(50.0, 0.1 * abs(want["run"]))
        mood = "good" if diff > tol else "bad" if diff < -tol else "even"
        return {"mood": mood, "head": {"good": "Besser als vorhergesagt", "bad": "Schlechter als vorhergesagt", "even": "Die Rechnung geht auf"}[mood],
                "text": t + (f" – {euro(abs(diff))} {'besser' if diff >= 0 else 'schlechter'}." if abs(diff) >= 0.5 else ".")}
    if fc["curve"][0] < -1 or min(fall) < -1:
        notes.append("Am Anfang steht ein Minus: Ein neues Auto verliert sofort an Wert. Das war in der Prognose genauso eingerechnet.")
    if f_none:
        hints.append("Noch kein Spritpreis aus deiner Umgebung: gerechnet wird mit dem Preis aus der Prognose. Unten den kostenlosen Tankerkönig-Schlüssel oder einen Preis eintragen.")
    if not insured:
        hints.append("Deine neue Versicherung fehlt noch – bis dahin zählt der Wert aus der Prognose.")
    if open_:
        hints.append(f"{len(open_)} {'Ladung' if len(open_) == 1 else 'Ladungen'} unterwegs ohne Betrag: geschätzt mit {de(pub_price * 100)} ct/kWh.")
    if est_days:
        hints.append(f"{est_days} {'Tag' if est_days == 1 else 'Tage'} vor der ersten Messung: Strom aus Kilometern und Verbrauch geschätzt.")
    if care < fc["maintNew"] * n / Y and fc["maintNew"] > 0:
        notes.append(f"Wartung: bisher {euro(care)} Belege, eingeplant sind {euro(fc['maintNew'] * n / Y)}. Es zählt der höhere Wert – Inspektion und Reifen kommen noch.")
    notes.append("Sonnenstrom zählt mit der Einspeisevergütung, die dir beim Laden entgeht. Die Kachel „bis heute gespart“ rechnet dagegen mit dem Netzpreis, "
                 "weil dort der Sonnenvorteil schon bei der PV-Anlage steht – deshalb zeigt sie weniger.")
    if fc["biz"]:
        notes.append("Die Prognose enthält deine Steuern. Abweichungen sind vor Steuern gerechnet.")
    notes.append("Was niemand gemessen oder eingetragen hat, steht auf dem Wert der Prognose. Ohne Gewähr.")
    return {**base, "ready": True, "days": n, "x": round(X[-1], 3), "months_total": N, "name": fc["name"], "old": fc["old"], "fin": fc["fin"],
            "fc_ts": fc["ts"], "km": round(km_sum), "km_plan": round(plan_km), "km_year": round(km_sum / n * 365.25) if n >= 14 else None,
            "pts": pts, "plan": {"all": fall, "run": frun}, "proj": proj, "real": real, "want": want,
            "end": {"plan": {"all": fall[N], "run": frun[N]}, "proj": {"all": proj["all"][-1][1], "run": proj["run"][-1][1]} if proj else None},
            "even": be, "per100": per, "kwh": {k: round(v, 1) for k, v in kw.items()}, "reasons": reasons, "table": table, "monthly": mm,
            "co2": round(km_sum * l100 / 100 * (2.65 if st["fuel"] == "diesel" else 2.37) - kw["grid"] * 0.35 - kw["away"] * 0.35) if km_sum > 0 else None,
            "away": [{"id": a["id"], "start": int(a["start"]), "end": int(a["end"]), "kwh": round(a["kwh"], 1), "done": a["done"],
                      "est": round(a["kwh"] * pub_price, 2), "src": a.get("src"), "eur": a.get("eur"), "how": a.get("how"), "prov": a.get("prov")} for a in found][-40:],
            "price_now": el_at(today), "fuel_now": at([x for x in fsorted], today), "pub": pub_price, "l100": l100,
            **say("all"), "say_run": say("run"), "hints": hints, "notes": notes}
