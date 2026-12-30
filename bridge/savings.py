"""What PV system, electric car and heat pump saved – today and so far (v290).

Pure functions, no I/O: shc_bridge.py collects the numbers, this module does the
money and words every text, so app, dashboards and Apple TV show the same.

The three amounts can be added up without counting anything twice: the
electricity of the car and of the heat pump is charged at the full grid price,
also when it came from the roof – that advantage is already in the PV amount.
"""
import time

ETA_GAS = 0.9            # yearly efficiency of a condensing gas boiler (as in "Wärmepumpe oder Gas?")
LOSS = 0.10              # charging losses, as in car_plan
KWH100_DEFAULT = 18.0    # battery kWh per 100 km until enough was driven
DEFAULTS = {"l100": 7.0, "fuel": 1.80, "gas_ct": 13.0, "gas_base": 150.0, "gas_serv": 250.0, "wp_serv": 120.0}


def de(v, d=0) -> str:
    s = f"{float(v):,.{d}f}".replace(",", " ").replace(".", ",").replace(" ", ".")
    return "0" + s[2:] if s.startswith("-0") and not s.strip("-0,.") else s


def euro(v) -> str:
    """Cents up to 100 €, whole euros above."""
    if v is None:
        return "–"
    v = 0.0 if abs(v) < 0.005 else v
    return f"{de(v, 0 if abs(v) >= 100 else 2)} €".replace("-", "−")


def day_text(ts) -> str:
    t = time.localtime(ts)
    return f"{t.tm_mday}.{t.tm_mon}.{t.tm_year % 100:02d}"


def _r(v):
    return None if v is None else round(v, 2)


def pv_part(money: dict | None, today: dict | None, etot_kwh=None, exp0_kwh=None) -> dict | None:
    """`money`: compute_pv_money, `today`: today's row of compute_pv (fresher).
    etot_kwh (the inverter's lifetime counter) and exp0_kwh (the meter's export
    counter at the first stored reading) tell what happened before the bridge
    was connected."""
    if not money or not money.get("total"):
        return None
    tot, price, feed = money["total"], money["price"], money["feedin"]
    td = today if today and today.get("saved_eur") is not None else money.get("today") or {}
    t_eur = td.get("saved_eur")
    # the total is cached for minutes: swap its "today" for the fresh one
    total = tot["saved_eur"] + ((t_eur or 0.0) - ((money.get("today") or {}).get("saved_eur") or 0.0))
    lines, approx, since = [], False, f"seit {day_text(money['since'])}"
    own_t = max(0.0, (td.get("load_kwh") or 0.0) - (td.get("imp_kwh") or 0.0))
    if t_eur is not None:
        lines.append(f"Heute: {de(own_t, 1)} kWh nicht gekauft × {de(price * 100, 1)} ct + "
                     f"{de(td.get('exp_kwh') or 0, 1)} kWh eingespeist × {de(feed * 100, 1)} ct")
    lines.append(f"Gemessen seit {day_text(money['since'])}: {euro(tot['self_eur'])} Eigenverbrauch + "
                 f"{euro(tot['feed_eur'])} Einspeisung")
    before = 0.0
    if etot_kwh and exp0_kwh is not None:
        made = max(0.0, tot["load_kwh"] - tot["imp_kwh"]) + tot["exp_kwh"]     # AC, like the inverter's counter
        out0 = etot_kwh - made
        if out0 >= 30 and out0 >= 0.02 * etot_kwh and 0 <= exp0_kwh <= out0:
            before = (out0 - exp0_kwh) * price + exp0_kwh * feed
            approx, since = True, "seit Inbetriebnahme"
            lines.append(f"Davor ≈ {euro(before)} aus den Zählerständen: {de(out0)} kWh erzeugt, "
                         f"{de(exp0_kwh)} kWh davon eingespeist")
    return {"id": "pv", "icon": "☀️", "label": "PV-Anlage", "today": _r(t_eur), "total": _r(total + before),
            "since": since, "approx": approx, "lines": lines}


def car_odo(rows: list, midnight: int) -> dict | None:
    """rows: [(ts, odo)] oldest first. Kilometres today and since the first
    reading; a lower value than before means another car – count from there."""
    start = 0
    for i in range(1, len(rows)):
        if rows[i][1] < rows[i - 1][1] - 1:
            start = i
    rows = rows[start:]
    if not rows:
        return None
    base = [o for ts, o in rows if ts <= midnight]
    last = rows[-1][1]
    return {"since": rows[0][0], "first": rows[0][1], "last": last, "km": max(0.0, last - rows[0][1]),
            "today": max(0.0, last - (base[-1] if base else rows[0][1]))}


def car_part(odo: dict | None, plan: dict | None, price: float, cfg: dict, odo0=None) -> dict | None:
    """Fuel a comparable combustion car would have burnt minus the electricity.
    cfg: l100, fuel, own (False: assumed values), pub. odo0: the odometer when
    the car was taken over (0 = new) – then the kilometres before the first
    reading count as well."""
    if not odo:
        return None
    cost = (plan or {}).get("cost") or {}
    k = ((plan or {}).get("consumption") or {}).get("kwh100")
    wall = (k or KWH100_DEFAULT) / (1 - LOSS)
    home, away = cost.get("home_kwh") or 0.0, cost.get("away_kwh") or 0.0
    pub = cost.get("pub") or cfg.get("pub") or 0.59
    ek = (home * price + away * pub) / (home + away) if home + away >= 5 else price
    fuel100, el100 = cfg["l100"] * cfg["fuel"], wall * ek

    def save(km):
        return km * (fuel100 - el100) / 100
    km, since, approx = odo["km"], f"seit {day_text(odo['since'])}", not k
    whole = odo0 is not None and 0 <= odo0 <= odo["first"]
    if whole:
        km, since = odo["last"] - odo0, "seit Übernahme" if odo0 > 0 else "seit km 0"
        approx = approx or odo["first"] - odo0 > 0.1 * max(1.0, km)
    lines = [f"Je 100 km: Sprit {euro(fuel100)} ({de(cfg['l100'], 1)} l × {de(cfg['fuel'], 2)} €) − "
             f"Strom {euro(el100)} ({de(wall, 1)} kWh × {de(ek * 100, 1)} ct)",
             f"Heute {de(odo['today'])} km, insgesamt {de(km)} km"]
    if not k:
        lines.append(f"Verbrauch noch angenommen ({de(KWH100_DEFAULT)} kWh/100 km), bis etwa 50 km gemessen sind")
    if not cfg.get("own"):
        lines.append("Sprit-Verbrauch und -Preis sind Annahmen – ändern unter PV → E-Auto → ⚙️ Annahmen")
    if not whole:
        lines.append("Zählt erst seit der Verbindung mit BMW CarData. Für alle Kilometer: Kilometerstand bei "
                     "Übernahme unter PV → E-Auto → ⚙️ Einstellungen eintragen")
    return {"id": "car", "icon": "🚗", "label": "E-Auto", "today": _r(save(odo["today"])), "total": _r(save(km)),
            "since": since, "approx": approx, "km": round(km), "lines": lines}


def hp_part(today: dict | None, life: dict | None, price: float, gas_ct: float, own: bool, fixed_year=None,
            since: str = "seit Inbetriebnahme", sun: dict | None = None) -> dict | None:
    """Gas a condensing boiler would have needed for the same heat minus the heat
    pump's electricity – energy only. today/life: {e, h} in kWh."""
    def save(x):
        if not x or x.get("e") is None or x.get("h") is None:
            return None
        return x["h"] / ETA_GAS * gas_ct / 100 - x["e"] * price
    total = save(life) if life and life["e"] > 0 and 1.2 <= life["h"] / life["e"] <= 8 else None
    t = save(today)
    if total is None and t is None:
        return None

    def line(name, x):
        return (f"{name}: {de(x['h'], 0 if x['h'] >= 100 else 1)} kWh Wärme · Gas {euro(x['h'] / ETA_GAS * gas_ct / 100)} − "
                f"Strom {euro(x['e'] * price)} ({de(x['e'], 0 if x['e'] >= 100 else 1)} kWh × {de(price * 100, 1)} ct)")
    lines = []
    if t is not None:
        lines.append(line("Heute", today))
    if total is not None:
        lines.append(line("Insgesamt", life))
    lines.append(f"Vergleich: Gas-Brennwertkessel, {de(gas_ct, 1)} ct/kWh, 90 % Nutzungsgrad" + ("" if own else " (Annahme)"))
    if fixed_year is not None and abs(fixed_year) >= 1:
        lines.append(f"Grundpreis und Wartung sind nicht dabei: ≈ {euro(abs(fixed_year))} im Jahr "
                     f"{'zusätzlich gespart' if fixed_year > 0 else 'weniger'}")
    sk = ((sun or {}).get("total") or {}).get("hp_sun_kwh") or 0.0
    if sk >= 1:
        lines.append(f"Sonnenstrom für die Wärmepumpe seit {day_text(sun['since'])}: {de(sk)} kWh, "
                     f"≈ {euro(sk * (sun['price'] - sun['feedin']))} Vorteil – steckt schon in der PV-Zahl")
    return {"id": "hp", "icon": "♨️", "label": "Wärmepumpe", "today": _r(t), "total": _r(total),
            "since": since if total is not None else "", "approx": False, "lines": lines}


def combine(parts: list, now: int, demo: bool = False) -> dict:
    """The answer of /api/savings, with display texts."""
    items = [p for p in parts if p]
    for p in items:
        p["today_txt"] = euro(p["today"])
        p["total_txt"] = ("≈ " if p["approx"] and p["total"] is not None else "") + euro(p["total"])
    out = {"ok": True, "ts": int(now), "demo": demo, "items": items, "sum": None,
           "note": "Auto und Wärmepumpe rechnen mit dem Netzpreis, auch bei Sonnenstrom – dessen Vorteil steckt schon "
                   "in der PV-Zahl. So zählt nichts doppelt. Mit heutigen Preisen gerechnet, ohne Gewähr."}
    if len(items) > 1:
        t = [p["today"] for p in items if p["today"] is not None]
        a = [p["total"] for p in items if p["total"] is not None]
        ap = any(p["approx"] for p in items)
        out["sum"] = {"today": _r(sum(t)) if t else None, "total": _r(sum(a)) if a else None,
                      "today_txt": euro(sum(t)) if t else "–",
                      "total_txt": ("≈ " if ap else "") + euro(sum(a)) if a else "–"}
    return out
