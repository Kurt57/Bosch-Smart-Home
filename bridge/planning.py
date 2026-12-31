"""Before the new heating is there: what a gas meter tells (v292).

A few readings of the gas meter are enough for a rough figure of the whole year:
heating follows the degree days, so a cubic metre used in October stands for a
different share of the year than one used in January. The shares per month are the
usual German table (1000 parts a year), hot water is spread evenly.

Everything here is in cubic metres; the app turns them into kWh with the figures
of the gas bill. Standard library only.
"""
from __future__ import annotations

import calendar
import datetime as dt

# parts per thousand of a heating year, January … December
DEGREE_PARTS = (170.0, 150.0, 130.0, 80.0, 40.0, 40 / 3, 40 / 3, 40 / 3, 30.0, 80.0, 120.0, 160.0)
MIN_DAYS = 7            # below that a single cold or warm day decides
MIN_WEIGHT = 0.02       # … and below 2 % of a year's use the figure is noise


def day_weight(day: dt.date, dhw: float) -> float:
    """The share of a year's gas that falls on this day (all days: 1)."""
    in_year = 366 if calendar.isleap(day.year) else 365
    month = calendar.monthrange(day.year, day.month)[1]
    return dhw / in_year + (1 - dhw) * DEGREE_PARTS[day.month - 1] / 1000 / month


def span_weight(a: float, b: float, dhw: float) -> float:
    """The same for a stretch of time (unix seconds, local days)."""
    total, t = 0.0, a
    while t < b:
        d = dt.datetime.fromtimestamp(t).date()
        nxt = dt.datetime.combine(d + dt.timedelta(days=1), dt.time()).timestamp()
        end = min(b, nxt)
        start = dt.datetime.combine(d, dt.time()).timestamp()
        total += day_weight(d, dhw) * (end - t) / (nxt - start)
        t = end
    return total


def intervals(readings: list) -> list:
    """[{from, to, m3, days}] between neighbouring readings. A counter that went
    backwards was exchanged: nothing is known about that stretch."""
    rows = sorted(readings, key=lambda r: r["ts"])
    out = []
    for a, b in zip(rows, rows[1:]):
        if b["ts"] <= a["ts"] or b["m3"] < a["m3"]:
            continue
        out.append({"from": a["ts"], "to": b["ts"], "m3": round(b["m3"] - a["m3"], 3),
                    "days": (b["ts"] - a["ts"]) / 86400})
    return out


def year_estimate(readings: list, dhw: float = 0.15) -> dict:
    """{"m3", "days", "share", "quality"} – or {"need_days"} while it is too early.

    quality: "gemessen" (a full year), "gut" (at least 60 % of a year's use seen),
    "mittel" (25 %), "grob"."""
    dhw = min(0.6, max(0.0, float(dhw)))
    iv = intervals(readings)
    if iv:                                       # the last 13 months are enough: people change
        iv = [x for x in iv if x["to"] > iv[-1]["to"] - 396 * 86400]
    days = sum(x["days"] for x in iv)
    weight = sum(span_weight(x["from"], x["to"], dhw) for x in iv)
    used = sum(x["m3"] for x in iv)
    if days < MIN_DAYS or weight < MIN_WEIGHT or used <= 0:
        return {"m3": None, "days": round(days, 1), "need_days": max(0, int(-(-(MIN_DAYS - days) // 1)))}
    quality = ("gemessen" if days >= 350 else "gut" if weight >= 0.6 else "mittel" if weight >= 0.25 else "grob")
    return {"m3": round(used / weight, 1), "days": round(days, 1), "share": round(min(weight, 1.0), 3),
            "used": round(used, 1), "quality": quality}
