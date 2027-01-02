"""What the car's polled values are good for (v288): when to plug in, what 100 km
cost, how far it gets in the cold, whether the battery lasts for the coming days
and how it ages. Pure functions – no network, no database; the bridge passes in
the rows (`car_samples`), the weather, the PV history and the calendar.

BMW allows about 50 requests a day, so the rows are ~40 minutes apart: good for
planning, not for controlling anything.
"""

from __future__ import annotations

import math
import re
import statistics
import time
from datetime import datetime, timedelta

LOSS = 0.10                 # AC charging: wall → battery (typical for 11 kW, more below)
CAP_DEFAULT = 65.0          # kWh usable, until BMW or the user says otherwise
DEFAULTS = {"cap": None, "target": 80, "reserve": 15, "low": 30, "from_h": 18, "ready": 7, "remind": True}
MIN_1P, MIN_3P = 1400.0, 4200.0          # W: 6 A on one / three phases, the least a wallbox gives
WD = ("Mo", "Di", "Mi", "Do", "Fr", "Sa", "So")


def _clamp(v, lo, hi, d):
    try:
        v = float(v)
        return max(lo, min(hi, v)) if math.isfinite(v) else d
    except (TypeError, ValueError):
        return d


def settings(raw) -> dict:
    """The app's `bhe_car` object, checked."""
    r = raw if isinstance(raw, dict) else {}
    km = {}
    for k, v in (r.get("km") if isinstance(r.get("km"), dict) else {}).items():
        x = _clamp(v, 0, 2000, None)
        if x is not None:
            km[str(k)[:120]] = x
    return {"cap": _clamp(r.get("cap"), 10, 200, None) if r.get("cap") not in (None, "", 0) else None,
            "target": _clamp(r.get("target"), 30, 100, 80), "reserve": _clamp(r.get("reserve"), 0, 50, 15),
            "low": _clamp(r.get("low"), 5, 80, 30), "from_h": int(_clamp(r.get("from_h"), 12, 23, 18)),
            "ready": int(_clamp(r.get("ready"), 0, 23, 7)), "remind": r.get("remind") is not False, "km": km,
            "odo0": _clamp(r.get("odo0"), 0, 999999, None)}


def _day(ts) -> str:
    return time.strftime("%Y-%m-%d", time.localtime(ts))


def _hour(ts) -> int:
    return time.localtime(ts).tm_hour


def _de(v, d=0) -> str:
    return f"{v:,.{d}f}".replace(",", "X").replace(".", ",").replace("X", ".")


def capacity(rows: list, st: dict) -> tuple:
    """(kWh, source): the user's value, else BMW's newest, else an assumption."""
    if st.get("cap"):
        return st["cap"], "own"
    for r in reversed(rows):
        v = (r.get("extra") or {}).get("battery_kwh")
        if isinstance(v, (int, float)) and 10 <= v <= 200:
            return float(v), "bmw"
    return CAP_DEFAULT, "default"


# --------------------------------------------------------------------------- #
# driving: km and battery per day, consumption against the outdoor temperature
# --------------------------------------------------------------------------- #
def steps(rows: list) -> list:
    """Consecutive polls as steps: km driven, battery used (+) or charged (−)."""
    out = []
    have = [r for r in rows if r.get("soc") is not None]
    for a, b in zip(have, have[1:]):
        km = None
        if a.get("odo_km") is not None and b.get("odo_km") is not None:
            km = max(0.0, b["odo_km"] - a["odo_km"])
        ds = a["soc"] - b["soc"]
        charge = ds < -1.5 or (ds < 0 and bool(a.get("charging") or b.get("charging")))
        out.append({"t0": a["ts"], "t1": b["ts"], "km": km, "ds": ds, "charge": charge or bool(b.get("charging")),
                    "home": b.get("at_home"), "home0": a.get("at_home")})
    return out


def drive_days(stp: list) -> dict:
    """Per local day: km (all) and – from the steps without charging – km_c and
    the battery percent used in them (driving plus standing around)."""
    out: dict = {}
    for s in stp:
        if s["t1"] - s["t0"] > 36 * 3600:
            continue
        d = out.setdefault(_day(s["t1"]), {"km": 0.0, "km_c": 0.0, "used": 0.0, "charged": False})
        d["km"] += s["km"] or 0.0
        if s["charge"]:
            d["charged"] = True
        elif s["km"] is not None:
            d["km_c"] += s["km"]
            d["used"] += s["ds"]
    return out


TEMP_BINS = ((None, 0, "unter 0°"), (0, 5, "0–5°"), (5, 10, "5–10°"), (10, 15, "10–15°"), (15, 20, "15–20°"),
             (20, None, "über 20°"))


def consumption(days: dict, temps: dict, cap: float) -> dict:
    """kWh per 100 km out of the battery: overall, by outdoor temperature, and a
    simple line (more the colder it is below 20 °C) once the data carry it."""
    pts = []
    for day, d in days.items():
        if d["km_c"] >= 5 and d["used"] > 0:
            pts.append((d["km_c"], d["used"] * cap / 100, temps.get(day)))
    km = sum(p[0] for p in pts)
    out = {"kwh100": round(sum(p[1] for p in pts) / km * 100, 1) if km >= 50 else None, "km": round(km),
           "days": len(pts), "bins": [], "line": None}
    wt = [p for p in pts if p[2] is not None]
    for lo, hi, label in TEMP_BINS:
        b = [p for p in wt if (lo is None or p[2] >= lo) and (hi is None or p[2] < hi)]
        k = sum(p[0] for p in b)
        if k >= 40 and len(b) >= 2:
            out["bins"].append({"label": label, "kwh100": round(sum(p[1] for p in b) / k * 100, 1),
                                "km": round(k), "days": len(b)})
    if len(wt) >= 8:
        xs = [max(0.0, 20 - p[2]) for p in wt]
        ys = [p[1] / p[0] * 100 for p in wt]
        w = [p[0] for p in wt]
        W = sum(w)
        mx, my = sum(a * b for a, b in zip(w, xs)) / W, sum(a * b for a, b in zip(w, ys)) / W
        sxx = sum(a * (x - mx) ** 2 for a, x in zip(w, xs))
        if max(xs) - min(xs) >= 6 and sxx > 0:
            b = sum(a * (x - mx) * (y - my) for a, x, y in zip(w, xs, ys)) / sxx
            if b >= 0:
                out["line"] = {"a": my - b * mx, "b": b, "x0": min(xs), "x1": max(xs)}
    return out


def kwh100_at(con: dict, temp) -> float:
    """Expected consumption at `temp` – never far beyond what was measured."""
    ln = con.get("line")
    if ln and temp is not None:
        x = max(ln["x0"] - 4, min(ln["x1"] + 4, max(0.0, 20 - temp)))
        return max(8.0, ln["a"] + ln["b"] * max(0.0, x))
    if con.get("kwh100"):
        return con["kwh100"]
    return 18.0 if temp is None else 18.0 + 0.25 * max(0.0, 20 - temp)      # a compact SUV, assumed


# --------------------------------------------------------------------------- #
# costs per 100 km
# --------------------------------------------------------------------------- #
def costs(stp: list, ext_total: dict | None, imp_w, con: dict, cap: float, price: float, feed: float, pub: float) -> dict:
    """Where the charged kWh came from and what 100 km cost. Measured by the
    wallbox when it reports; otherwise estimated from the battery percent and
    the grid import while the car was charging. `imp_w(t0, t1)`: mean grid
    import in W or None. PV power is worth the feed-in tariff it forgoes."""
    away = home = pv = grid = 0.0
    for s in stp:
        if not s["charge"] or s["ds"] >= 0:
            continue
        kwh = -s["ds"] * cap / 100 / (1 - LOSS)
        if 0 in (s["home"], s["home0"]) and 1 not in (s["home"], s["home0"]):
            away += kwh
            continue
        home += kwh
        h = max(0.1, (s["t1"] - s["t0"]) / 3600)
        im = imp_w(s["t0"], s["t1"]) if imp_w else None
        g = kwh if im is None else min(kwh, max(0.0, im) * h / 1000)
        grid += g
        pv += kwh - g
    measured = bool(ext_total and (ext_total.get("kwh") or 0) >= 5)
    if measured:
        home, pv = ext_total["kwh"], ext_total.get("pv") or 0.0
        grid = max(0.0, home - pv)
    tot = home + away
    out = {"measured": measured, "home_kwh": round(home, 1), "pv_kwh": round(pv, 1), "grid_kwh": round(grid, 1),
           "away_kwh": round(away, 1), "price": price, "feed": feed, "pub": pub, "ct_kwh": None, "eur100": None,
           "pv_share": round(pv / tot, 3) if tot > 0 else None, "wall100": None, "eur100_grid": None, "eur100_pv": None}
    c = con.get("kwh100")
    if c:
        w = c / (1 - LOSS)
        out["wall100"] = round(w, 1)
        out["eur100_grid"], out["eur100_pv"] = round(w * price, 2), round(w * feed, 2)
        if tot >= 5:
            ek = (grid * price + pv * feed + away * pub) / tot
            out["ct_kwh"], out["eur100"] = round(ek * 100, 1), round(w * ek, 2)
    return out


# --------------------------------------------------------------------------- #
# trips (v292)
# --------------------------------------------------------------------------- #
def mark_places(stp: list, hist: list) -> list:
    """BMW's own list of charges knows better where the car was charged."""
    for s in stp:
        if s["charge"] and s["ds"] < 0:
            for h in hist or []:
                if h.get("home") in (0, 1) and h["start"] < s["t1"] and h["end"] > s["t0"]:
                    s["home"] = s["home0"] = h["home"]
    return stp


def trips(rows: list, cap: float, expect: float, hist=()) -> list:
    """Drives read from the odometer and the battery of the regular polls, oldest
    first. A poll every 40 minutes cannot tell two drives in a row apart: they
    count as one, and the times are limits ("between"). `hist`: BMW's charges –
    with them even a drive with a charge in the middle keeps a real consumption.
    `expect`: kWh/100 km where nothing better is known."""
    out, run = [], []

    def close():
        if not run:
            return
        t0, t1, km = run[0]["t0"], run[-1]["t1"], sum(s["km"] for s in run)
        kwh, src = sum(s["ds"] for s in run) * cap / 100, "soc"
        if any(s["charge"] for s in run):
            inside = [h for h in hist or [] if h["start"] >= t0 - 300 and h["end"] <= t1 + 300]
            touched = [h for h in hist or [] if h["start"] < t1 and h["end"] > t0]
            if inside and len(inside) == len(touched):
                kwh, src = kwh + sum(h["kwh"] for h in inside) * (1 - LOSS), "hist"
            else:
                kwh = 0.0
        c = kwh / km * 100
        if not 6 <= c <= 90:                     # whole percents say nothing about a short hop
            kwh, src = km * expect / 100, "est"
        out.append({"t0": int(t0), "t1": int(t1), "km": round(km, 1), "kwh": round(kwh, 2), "kwh100": round(kwh / km * 100, 1),
                    "src": src, "rough": src == "est" or km < 10, "to": run[-1]["home"], "gap": any(s["t1"] - s["t0"] > 3 * 3600 for s in run)})
        run.clear()
    for s in steps(rows):
        if s["km"] is None or s["km"] < 0.5 or s["km"] > 1500:
            close()
            continue
        if run and s["t1"] - s["t0"] > 3 * 3600:
            close()
        run.append(s)
        if s["home"] == 1 or s["t1"] - s["t0"] > 3 * 3600:
            close()
    close()
    return out


def trip_money(tr: list, ct_kwh: float, l100: float, fuel_at) -> list:
    """Adds cost (at the plug, loss included), the old car's fuel and the saving."""
    for t in tr:
        p = fuel_at(_day(t["t1"]))
        t["eur"] = round(t["kwh"] / (1 - LOSS) * ct_kwh / 100, 2)
        t["fuel"] = round(t["km"] * l100 / 100 * p, 2)
        t["save"] = round(t["fuel"] - t["eur"], 2)
    return tr


# --------------------------------------------------------------------------- #
# plug in when?
# --------------------------------------------------------------------------- #
def presence(rows: list, now: int):
    """(weekend?, hour) → share of the last four weeks the car stood at home."""
    seen: dict = {}
    n = 0
    for r in rows:
        if r.get("at_home") is None or r["ts"] < now - 28 * 86400:
            continue
        lt = time.localtime(r["ts"])
        a = seen.setdefault((lt.tm_wday >= 5, lt.tm_hour), [0, 0])
        a[0] += 1 if r["at_home"] else 0
        a[1] += 1
        n += 1
    if n < 100:                          # less than about three days of polls
        return lambda ts: 1.0

    def p(ts):
        lt = time.localtime(ts)
        a = seen.get((lt.tm_wday >= 5, lt.tm_hour))
        return a[0] / a[1] if a and a[1] >= 2 else 1.0
    return p


def solar_days(hours: list, load_w: dict, now: int, need_kwh: float, *, batt_kwh=0.0, batt_soc=None, car_first=False,
               wb_kw=11.0, phase=True, at_home=None, here=None, days=3) -> list:
    """The sun left for the car per day. `hours`: [(start ts, expected PV W)],
    `load_w`: usual house load per clock hour. The house battery is served
    first unless `car_first`; hours the car is usually away do not count."""
    here = here or (lambda ts: 1.0)
    lo = MIN_1P if phase else MIN_3P
    today = datetime.fromtimestamp(now).date()
    out = []
    for k in range(days):
        d = today + timedelta(days=k)
        need_b = batt_kwh * (1 - (batt_soc / 100 if k == 0 and batt_soc is not None else 0.2)) * 1000
        got, away, pvsum, rows = 0.0, 0.0, 0.0, []
        for ts, pv in hours:
            if datetime.fromtimestamp(ts).date() != d or ts + 3600 <= now:
                continue
            f = min(1.0, (ts + 3600 - max(ts, now)) / 3600)
            pvsum += pv * f
            s = pv - load_w.get(_hour(ts), 400.0)
            if s > 0 and not car_first and need_b > 0:
                b = min(s, 5000.0, need_b / f)
                s -= b
                need_b -= b * f
            if s < lo:
                continue
            w = min(s, wb_kw * 1000) * f
            if here(ts) < 0.5 and not (ts <= now and at_home == 1):
                away += w
                continue
            rows.append((ts, w))
        best = []                                    # the block of consecutive hours with the most sun
        cur: list = []
        for x in rows:
            cur = cur + [x] if cur and x[0] - cur[-1][0] == 3600 else [x]
            if sum(y[1] for y in cur) > sum(y[1] for y in best):
                best = cur
        got = sum(x[1] for x in best) / 1000
        out.append({"day": d.isoformat(), "k": k, "label": ("Heute", "Morgen")[k] if k < 2 else WD[d.weekday()],
                    "pv_kwh": round(pvsum / 1000, 1), "kwh": round(min(got, need_kwh), 1), "sun_kwh": round(got, 1),
                    "from": max(best[0][0], now) if best else None, "to": best[-1][0] + 3600 if best else None,
                    "away_kwh": round(away / 1000, 1)})
    return out


def cheap_window(prices: list, need_kwh: float, wb_kw: float, now: int, ready_h: int) -> dict | None:
    """The cheapest unbroken hours for `need_kwh` until the car must be ready."""
    if need_kwh <= 0.5 or not prices:
        return None
    end = datetime.fromtimestamp(now).replace(hour=ready_h, minute=0, second=0, microsecond=0)
    while end.timestamp() < now + 4 * 3600:
        end += timedelta(days=1)
    end_ts = int(end.timestamp())
    hrs: dict = {}
    for p in prices:
        t = int(p["ts"]) // 3600 * 3600
        if p.get("consumer_ct") is not None and t >= now // 3600 * 3600 and t + 3600 <= end_ts:
            hrs.setdefault(t, []).append(float(p["consumer_ct"]))
    ts = sorted(hrs)
    avg = {t: sum(hrs[t]) / len(hrs[t]) for t in ts}
    n = max(1, math.ceil(need_kwh / wb_kw))
    best = None
    for i in range(len(ts) - n + 1):
        blk = ts[i:i + n]
        if blk[-1] - blk[0] != (n - 1) * 3600:
            continue
        c = sum(avg[t] for t in blk) / n
        if best is None or c < best[0] - 1e-9:
            best = (c, blk)
    if not best:
        return None
    first = [avg[t] for t in ts[:n]]
    return {"from": best[1][0], "to": best[1][-1] + 3600, "ct": round(best[0], 1), "kwh": round(need_kwh, 1),
            "now_ct": round(sum(first) / len(first), 1),
            "save_eur": round(max(0.0, sum(first) / len(first) - best[0]) * need_kwh / 100, 2)}


# --------------------------------------------------------------------------- #
# does the battery last?
# --------------------------------------------------------------------------- #
def place_key(e: dict) -> str:
    """What a trip is remembered under: the place (or the title) in plain form."""
    s = str(e.get("location") or e.get("title") or "")
    return re.sub(r"\s+", " ", s).strip().lower()[:120]


def usual_km(days: dict, today: str) -> dict:
    """Weekday (0 = Monday) → the usual km (median of the last eight weeks)."""
    by: dict = {}
    for d, v in days.items():
        if d < today:
            by.setdefault(datetime.strptime(d, "%Y-%m-%d").weekday(), []).append((d, v["km"]))
    every = [x for v in by.values() for _d, x in v]
    allm = statistics.median(every) if every else 0.0
    return {wd: statistics.median([x for _d, x in sorted(by[wd])[-8:]]) if len(by.get(wd, [])) >= 2 else allm
            for wd in range(7)}


def outlook(soc, cap: float, con: dict, days: dict, events: list, temps: dict, st: dict, now: int, n: int = 4) -> dict:
    """The coming days without charging: usual km plus the trips with a known
    distance; the first day the battery would fall below the reserve."""
    today = datetime.fromtimestamp(now).date()
    us = usual_km(days, today.isoformat())
    left, out, fail, last_t = soc, [], None, None
    for k in range(n):
        d = today + timedelta(days=k)
        ds = d.isoformat()
        last_t = temps.get(ds, last_t)
        km = us[d.weekday()]
        if k == 0:
            km = max(0.0, km - (days.get(ds) or {}).get("km", 0.0))
        trips = []
        for e in events:
            if e.get("all_day") or not (e.get("location") or place_key(e) in st["km"]):
                continue
            if _day(e.get("start") or 0) != ds or (e.get("start") or 0) < now:
                continue
            one = st["km"].get(place_key(e))
            trips.append({"title": str(e.get("title") or "")[:80], "place": str(e.get("location") or "")[:80],
                          "key": place_key(e), "km": one, "start": e.get("start")})
        extra = sum(2 * t["km"] for t in trips if t["km"])
        c = kwh100_at(con, last_t)
        if left is not None:
            left -= (km + extra) * c / cap
        ok = left is None or left >= st["reserve"]
        if not ok and fail is None:
            fail = k
        out.append({"day": ds, "label": ("Heute", "Morgen")[k] if k < 2 else WD[d.weekday()], "temp": last_t,
                    "km": round(km), "trip_km": round(extra), "kwh100": round(c, 1), "trips": trips,
                    "soc": None if left is None else round(max(0.0, left)), "ok": ok})
    return {"days": out, "fail": fail}


# --------------------------------------------------------------------------- #
# battery health
# --------------------------------------------------------------------------- #
def health(rows: list, sessions: list) -> dict:
    """Usable capacity per month. BMW's own value when the car reports it, else
    measured by the wallbox (charged kWh against the battery percent); the range
    at 100 % is shown too but follows the weather more than the age."""
    bmw: dict = {}
    rng: dict = {}
    wb: dict = {}
    soh = None
    for r in rows:
        m = _day(r["ts"])[:7]
        ex = r.get("extra") or {}
        if isinstance(ex.get("battery_kwh"), (int, float)):
            bmw.setdefault(m, []).append(float(ex["battery_kwh"]))
        if isinstance(ex.get("soh"), (int, float)) and 40 <= ex["soh"] <= 110:
            soh = float(ex["soh"])
        if r.get("range_km") and (r.get("soc") or 0) >= 40:
            rng.setdefault(m, []).append(r["range_km"] / r["soc"] * 100)
    for s in sessions or []:
        if (s.get("kwh") or 0) < 8:
            continue
        a = [r for r in rows if s["start"] - 3 * 3600 <= r["ts"] <= s["start"] + 300 and r.get("soc") is not None]
        b = [r for r in rows if s["end"] - 300 <= r["ts"] <= s["end"] + 3 * 3600 and r.get("soc") is not None]
        if not a or not b or b[0]["soc"] - a[-1]["soc"] < 20:
            continue
        if None not in (a[-1].get("odo_km"), b[0].get("odo_km")) and b[0]["odo_km"] - a[-1]["odo_km"] > 0.5:
            continue
        kwh = s["kwh"] * (1 - LOSS) / (b[0]["soc"] - a[-1]["soc"]) * 100
        if 15 <= kwh <= 200:
            wb.setdefault(_day(s["start"])[:7], []).append(kwh)
    src = "bmw" if bmw else "wallbox" if wb else None
    use = bmw or wb
    months = [{"m": m, "kwh": round(statistics.median(use[m]), 1) if m in use else None,
               "range100": round(statistics.median(rng[m])) if m in rng else None} for m in sorted(set(use) | set(rng))]
    k = [x["kwh"] for x in months if x["kwh"]]
    return {"src": src, "soh": soh, "months": months,
            "change_pct": round((k[-1] / k[0] - 1) * 100, 1) if len(k) >= 4 else None}


# --------------------------------------------------------------------------- #
# the sentences
# --------------------------------------------------------------------------- #
def ready_at(rows: list, st: dict, cap: float, wb_w, now: int) -> int | None:
    """When the running charge reaches its target."""
    L = rows[-1]
    ex = L.get("extra") or {}
    if ex.get("time_remaining_min"):
        t = L["ts"] + ex["time_remaining_min"] * 60
        return int(t) if t > now else None
    goal = ex.get("soc_target") or st["target"]
    if L.get("soc") is None or goal <= L["soc"]:
        return None
    rate = None                                                   # percent per hour
    if wb_w and wb_w > 500:
        rate = wb_w / 1000 * (1 - LOSS) / cap * 100
    elif len(rows) >= 2 and rows[-2].get("charging") and rows[-2].get("soc") is not None:
        dt = (L["ts"] - rows[-2]["ts"]) / 3600
        rate = (L["soc"] - rows[-2]["soc"]) / dt if 0 < dt < 6 else None
    t = L["ts"] + (goal - L["soc"]) / rate * 3600 if rate and rate > 0.5 else None
    return int(t) if t and t > now else None


def _hm(ts) -> str:
    return time.strftime("%H:%M", time.localtime(ts))


def _when(ts, now) -> str:
    k = (datetime.fromtimestamp(ts).date() - datetime.fromtimestamp(now).date()).days
    return {0: "heute", 1: "morgen"}.get(k, WD[datetime.fromtimestamp(ts).weekday()])


def advice(cur: dict, sun: list, cheap: dict | None, look: dict, cap: float, con: dict, st: dict, now: int,
           ready: int | None) -> dict:
    """One headline and one line below it."""
    soc = cur.get("soc")
    if soc is None:
        return {"kind": "none", "icon": "🚗", "title": "Noch kein Akkustand vom Auto", "text": ""}
    fail, days = look.get("fail"), look["days"]
    c = kwh100_at(con, days[0]["temp"] if days else None)
    km = lambda kwh: _de(kwh * (1 - LOSS) / c * 100)                       # noqa: E731
    if cur.get("charging"):
        goal = (cur.get("extra") or {}).get("soc_target") or st["target"]
        return {"kind": "charging", "icon": "⚡", "title": "Auto lädt" + (f" – fertig {_when(ready, now)} um {_hm(ready)} Uhr" if ready else ""),
                "text": f"{_de(soc)} % jetzt, Ziel {_de(goal)} %."}
    must = fail is not None and fail <= 1
    good = [d for d in sun if d["kwh"] >= 2]
    best = max(good, key=lambda d: d["kwh"], default=None)
    if best and sun[0]["kwh"] >= 0.6 * best["kwh"] and sun[0]["kwh"] >= 2:
        best = sun[0]                                                       # today, if it is nearly as good
    grid = ""
    if cheap:
        grid = f"Günstigster Netzstrom: {_when(cheap['from'], now)} {_hm(cheap['from'])}–{_hm(cheap['to'])} Uhr, {_de(cheap['ct'], 1)} ct/kWh."
    if soc >= st["target"] - 2:
        return {"kind": "full", "icon": "✅", "title": f"Akku voll genug ({_de(soc)} %)",
                "text": "Kein Laden nötig." if fail is None else f"Reicht bis {days[fail]['label']} – danach wieder laden."}
    # the sun comes too late: the battery would be below the reserve before
    if must and not (best and best["k"] == 0 and best["kwh"] * (1 - LOSS) / cap * 100 >= st["reserve"] - days[fail]["soc"]):
        return {"kind": "need", "icon": "🔌", "title": "Heute noch anstecken",
                "text": f"Ohne Laden wären es {'heute' if fail == 0 else 'morgen'} Abend nur noch {days[fail]['soc']} %. " +
                (grid or "Am besten über Nacht, bis du losfährst.")}
    if best:
        return {"kind": "sun", "icon": "☀️", "k": best["k"],
                "title": f"{best['label']} {_hour(best['from'])}–{_hour(best['to']) or 24} Uhr anstecken",
                "text": f"Die Sonne reicht für ≈ {_de(best['kwh'])} kWh, das sind ≈ {km(best['kwh'])} km."}
    away = max((d["away_kwh"] for d in sun), default=0)
    t = "Zu wenig Sonne für das Auto in den nächsten Tagen."
    if away >= 3:
        t = f"Sonne gäbe es (≈ {_de(away)} kWh), aber da ist das Auto meist unterwegs."
    left = "" if fail is None else f" Der Akku reicht bis {days[fail - 1]['label'] if fail else 'heute'}."
    return {"kind": "grid", "icon": "🌥️", "title": "Netzstrom, wenn nötig" if fail is not None else "Laden hat Zeit",
            "text": (t + left + (" " + grid if grid and fail is not None else "")).strip()}


def alerts(cur: dict, look: dict, sun_now_w, con: dict, cap: float, st: dict, now: int, wb_plugged=None) -> list:
    """Hints for the dashboards – only when the car surely stands at home,
    unplugged, and BMW's answer is not older than three hours."""
    if not st["remind"] or cur.get("soc") is None or cur.get("at_home") != 1 or cur.get("plugged") != 0 \
            or cur.get("charging") or wb_plugged or now - cur["ts"] > 3 * 3600:
        return []
    soc, h = cur["soc"], _hour(now)
    days = look["days"]
    fail = look.get("fail")
    c = kwh100_at(con, days[0]["temp"] if days else None)
    reach = f"reicht für ≈ {_de(soc * cap / c)} km"
    if h >= st["from_h"] and (soc <= st["low"] or (fail is not None and fail <= 1)):
        km = days[1]["km"] + days[1]["trip_km"] if len(days) > 1 else 0
        return [{"level": "warn", "icon": "🔌", "kind": "car", "key": "car:plug", "title": f"Auto anstecken: {_de(soc)} %",
                 "detail": reach + (f" · morgen ≈ {_de(km)} km" if km else "")}]
    if sun_now_w is not None and sun_now_w >= 1500 and soc < st["target"] - 5:
        return [{"level": "info", "icon": "☀️", "kind": "car", "key": "car:sun", "title": "Sonne übrig: Auto anstecken",
                 "detail": f"{_de(sun_now_w / 1000, 1)} kW gehen ins Netz · Akku {_de(soc)} %"}]
    return []


def tv_card(cur: dict, adv: dict, con: dict, cap: float, cost: dict, temp, ready, now: int) -> dict:
    """The car on the Apple TV: tiles worded here, so the TV only draws."""
    soc = cur.get("soc")
    c = kwh100_at(con, temp)
    tiles = [{"id": "soc", "icon": "🔋", "label": "Akku", "value": f"{_de(soc)} %" if soc is not None else "–",
              "tone": "warn" if (soc or 0) < 20 else "good", "bar": round((soc or 0) / 100, 2),
              "sub": "lädt" if cur.get("charging") else "angesteckt" if cur.get("plugged") else "nicht angesteckt"}]
    if soc is not None:
        tiles.append({"id": "range", "icon": "🛣️", "label": "Reichweite heute", "value": f"≈ {_de(soc * cap / c)} km",
                      "tone": "plain", "sub": f"laut Auto {_de(cur['range_km'])} km" if cur.get("range_km") else ""})
    if ready:
        tiles.append({"id": "ready", "icon": "⏱️", "label": "Fertig", "value": _hm(ready) + " Uhr", "tone": "good",
                      "sub": _when(ready, now)})
    if cost.get("eur100") is not None:
        s = cost.get("pv_share")
        tiles.append({"id": "cost", "icon": "💶", "label": "Strom je 100 km", "value": f"{_de(cost['eur100'], 2)} €",
                      "tone": "plain", "sub": f"{_de(s * 100)} % Sonne" if s else ""})
    where = {1: "zu Hause", 0: "unterwegs"}.get(cur.get("at_home"), "")
    age = max(0, round((now - cur["ts"]) / 60))
    return {"title": "Auto" + (f" · {where}" if where else ""), "tiles": tiles,
            "advice": f"{adv['icon']} {adv['title']}", "detail": adv["text"],
            "note": f"Stand vor {age} min" if age < 90 else f"Stand vor {round(age / 60)} Std."}


def build(rows: list, *, raw_settings=None, temps=None, hours=None, load_w=None, prices=None, events=None,
          ext=None, imp_w=None, wb_w=None, wb_plugged=None, price=0.35, feed=0.08, pub=0.59, batt_kwh=0.0,
          batt_soc=None, car_first=False, wb_kw=11.0, phase=True, sun_now_w=None, now=None, hist=None) -> dict:
    """Everything the app's card, the dashboards and the TV show."""
    now = int(now if now is not None else time.time())
    st = settings(raw_settings)
    if not rows:
        return {"ok": True, "empty": True, "settings": st, "alerts": []}
    temps = temps or {}
    cap, cap_src = capacity(rows, st)
    cur = rows[-1]
    stp = mark_places(steps(rows), hist)
    days = drive_days(stp)
    con = consumption(days, temps, cap)
    cost = costs([s for s in stp if s["t1"] > now - 90 * 86400], (ext or {}).get("total"), imp_w, con, cap, price, feed, pub)
    look = outlook(cur.get("soc"), cap, con, days, events or [], temps, st, now)
    need = max(0.0, st["target"] - (cur.get("soc") if cur.get("soc") is not None else st["target"])) * cap / 100 / (1 - LOSS)
    sun = solar_days(hours or [], load_w or {}, now, need, batt_kwh=batt_kwh, batt_soc=batt_soc, car_first=car_first,
                     wb_kw=wb_kw, phase=phase, at_home=cur.get("at_home"), here=presence(rows, now)) if hours else []
    cheap = cheap_window(prices or [], need, wb_kw, now, st["ready"])
    ready = ready_at(rows, st, cap, wb_w, now) if cur.get("charging") else None
    adv = advice(cur, sun, cheap, look, cap, con, st, now, ready)
    t0 = temps.get(_day(now))
    con_out = {k: con[k] for k in ("kwh100", "km", "days", "bins")}
    con_out["now"] = round(kwh100_at(con, t0), 1)
    con_out["warm"], con_out["cold"] = (round(kwh100_at(con, 20), 1), round(kwh100_at(con, 0), 1)) if con["line"] else (None, None)
    return {"ok": True, "empty": False, "ts": now, "settings": st, "cap": cap, "cap_src": cap_src,
            "soc": cur.get("soc"), "car_ts": cur["ts"], "need_kwh": round(need, 1), "advice": adv, "ready": ready,
            "sun": sun, "has_forecast": bool(hours), "cheap": cheap, "consumption": con_out, "cost": cost,
            "range_now": round(cur["soc"] * cap / kwh100_at(con, t0)) if cur.get("soc") is not None else None,
            "outlook": look, "health": health(rows, (ext or {}).get("sessions")),
            "alerts": alerts(cur, look, sun_now_w, con, cap, st, now, wb_plugged),
            "tv": tv_card(cur, adv, con, cap, cost, t0, ready, now)}
