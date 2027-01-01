"""The electric car against the old one (v290.6). Invented numbers only.
Run: python3 -m unittest tests.test_ev_balance  (from the repository's root)"""
import os
import sys
import tempfile
import time
import unittest
from datetime import date, datetime, timedelta

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "bridge"))
import ev_balance as eb      # noqa: E402
import fuelprice             # noqa: E402
import shc_bridge as sb      # noqa: E402

T0 = date(2026, 3, 1)


def fc(**kw):
    f = {"name": "E", "old": "D", "fin": "bar", "km": 12000, "l100": 8, "fuelP": 1.6, "fuelEsc": 0, "elecEsc": 0, "pvK": 600, "gridK": 1400,
         "pubK": 400, "grid": 0.3, "feedin": 0.08, "pubPrice": 0.6, "insOld": 800, "insNew": 1000, "taxOld": 400, "taxNew": 0,
         "maintOld": 1200, "maintNew": 240, "thg": 120, "p14a": 0, "once": 30000, "rate": 0, "nRate": 0, "sale": 12000, "sub": 0}
    f.update(kw)
    run = sum(eb.plan_table(eb.forecast({**f, "curve": [0] * 61}))[k][1] for k in eb.RUN)
    f["curve"] = [round(run * m - 100 * m - 500, 4) for m in range(61)]
    f["val"] = [30000 - 300 * m for m in range(61)]
    return f


def go(days, raw=None, **kw):
    """`days` days exactly as planned, unless told otherwise."""
    f = fc()
    st = eb.settings({"start": T0.isoformat(), "odo0": 0, "adb": 0, "fc": f, **(raw or {})})
    D = [T0 + timedelta(days=i) for i in range(days)]
    k = f["km"] / 365.25
    a = dict(odo=[(d, k * (i + 1)) for i, d in enumerate(D)], home={d: {"kwh": 2000 / 365.25, "pv": 600 / 365.25} for d in D},
             steps_home=[], away=[], box_days=set(D), price=0.3, feed=0.08, fuel={d: 1.6 for d in D}, pub=0.6)
    a.update(kw)
    return eb.build(st, D[-1], **a)


class Balance(unittest.TestCase):
    def test_as_planned(self):
        """Everything as forecast except the public charging nobody reported."""
        r = go(120)
        self.assertTrue(r["ready"])
        miss = 400 / 365.25 * 120 * 0.6
        self.assertAlmostEqual(r["real"]["all"] - r["want"]["all"], miss, delta=1.5)
        self.assertAlmostEqual(sum(x["eur"] for x in r["reasons"]), r["real"]["all"] - r["want"]["all"], delta=1)

    def test_reasons_add_up(self):
        D = [T0 + timedelta(days=i) for i in range(200)]
        r = go(200, {"ins": [{"d": "2026-03-01", "eur": 100, "per": 4}], "buy": 31000, "sale": 12500, "l100": 9,
                     "log": [{"id": "1", "d": "2026-05-01", "t": "laden", "kwh": 40, "eur": 20}, {"id": "2", "d": "2026-06-01", "t": "reifen", "eur": 700},
                             {"id": "3", "d": "2026-06-02", "t": "thg", "eur": 90}, {"id": "4", "d": "2026-06-03", "t": "sonst", "eur": 50}]},
               fuel={d: 1.8 for d in D}, price=0.35)
        dev = r["real"]["all"] - r["want"]["all"]
        self.assertAlmostEqual(sum(x["eur"] for x in r["reasons"]), dev, delta=1.5)
        by = {x["id"]: x["eur"] for x in r["reasons"]}
        self.assertAlmostEqual(by["deal"], -500, delta=0.1)
        self.assertAlmostEqual(by["ins"], (1000 - 400) * 200 / 365.25, delta=1)
        self.assertAlmostEqual(by["maint"], 240 * 200 / 365.25 - 700, delta=1)
        self.assertAlmostEqual(sum(t["real"] for t in r["table"]), r["real"]["all"], delta=1)
        self.assertAlmostEqual(sum(t["plan"] for t in r["table"]), r["want"]["all"], delta=1)
        self.assertAlmostEqual(r["monthly"][0]["run"] + sum(m["run"] for m in r["monthly"][1:]), r["real"]["run"], delta=1)

    def test_price_change_by_date(self):
        a = go(100)["real"]["run"]
        b = go(100, {"elP": [{"d": "2026-03-01", "p": 0.3}, {"d": (T0 + timedelta(days=50)).isoformat(), "p": 0.4}]})["real"]["run"]
        self.assertAlmostEqual(a - b, 50 * 1400 / 365.25 * 0.1, delta=0.5)

    def test_away_sessions(self):
        d = T0 + timedelta(days=10)
        s = [{"id": 77, "start": 0, "end": 1, "kwh": 30.0, "day": d}]
        base = go(40)["real"]["run"]
        self.assertAlmostEqual(base - go(40, away=s)["real"]["run"], 18.0, delta=0.2)
        paid = go(40, {"log": [{"id": "a", "d": d.isoformat(), "t": "laden", "ses": 77, "eur": 25}]}, away=s)
        self.assertAlmostEqual(base - paid["real"]["run"], 25.0, delta=0.2)
        self.assertTrue(paid["away"][0]["done"])
        free = go(40, {"log": [{"id": "a", "d": d.isoformat(), "t": "laden", "eur": 0}]}, away=s)
        self.assertAlmostEqual(base, free["real"]["run"], delta=0.2)
        self.assertEqual(paid["kwh"]["away"], 30.0)

    def test_nothing_known_is_the_forecast(self):
        """No car data, no prices: the curve must not look better than planned."""
        r = go(60, {"odo0": None}, odo=[], home={}, box_days=set(), fuel={}, cons=2000 * 0.9 / 120)
        self.assertLess(abs(r["real"]["all"] - r["want"]["all"]), 45)        # only the public share is home here
        self.assertTrue(any("Kilometerstand" in h for h in r["hints"]))
        self.assertEqual({t["id"]: t["src"] for t in r["table"]}["fuel"], "Prognose")

    def test_care_never_looks_like_a_saving(self):
        self.assertFalse([x for x in go(300)["reasons"] if x["id"] == "maint"])

    def test_sale_without_forecast_price(self):
        r = go(40, {"sale": 9000, "fc": fc(sale=0)})
        self.assertFalse([x for x in r["reasons"] if x["id"] == "deal"])

    def test_not_ready(self):
        self.assertEqual(eb.build(eb.settings({}), T0, odo=[], home={}, steps_home=[], away=[], box_days=set(), price=.3, feed=.08, fuel={}, pub=.6)["need"], "fc")
        self.assertEqual(go(1, {"start": "2026-05-01"})["need"], "wait")
        r = go(1)
        self.assertEqual(r["mood"], "early")
        self.assertIsNone(r["proj"])

    def test_beyond_the_horizon(self):
        r = go(2200)
        self.assertEqual(r["plan"]["all"][-1], r["want"]["all"])
        self.assertIsNone(r["proj"])

    def test_bad_settings(self):
        for raw in (None, [], {"log": [1, {"t": "x"}], "ins": 5, "elP": [{"d": "x"}], "fc": {"curve": ["a"]}, "home": ["x", None]}, {"start": "99"}):
            self.assertIsNone(eb.settings(raw)["fc"])

    def test_km(self):
        k, first = eb.km_days([(T0 + timedelta(days=4), 50)], T0, T0 + timedelta(days=9), 0)
        self.assertEqual((len(k), round(sum(k.values()), 6)), (5, 50))
        k, _ = eb.km_days([(T0, 100), (T0, 120), (T0 + timedelta(days=1), 150)], T0, T0 + timedelta(days=5), None)
        self.assertEqual(sum(k.values()), 50)
        k, _ = eb.km_days([(T0, 100), (T0 + timedelta(days=1), 10), (T0 + timedelta(days=2), 40)], T0, T0 + timedelta(days=5), 100)
        self.assertEqual(sum(k.values()), 30)


class Fuel(unittest.TestCase):
    KEY = "00000000-0000-0000-0000-000000000001"
    ANS = {"ok": True, "stations": [{"name": "A", "brand": "X", "dist": 1, "isOpen": True, "diesel": 1.60, "e5": 1.8, "e10": False},
                                    {"name": "B", "isOpen": True, "diesel": 1.62}, {"name": "C", "isOpen": True, "diesel": 1.64},
                                    {"name": "D", "isOpen": True, "diesel": 1.90}, {"name": "E", "isOpen": False, "diesel": 1.20}]}

    def test_level(self):
        seen = []
        r = fuelprice.fetch(self.KEY, 50.12345, 7.98765, 5, getter=lambda p: seen.append(p) or self.ANS)
        self.assertEqual(fuelprice.level(r, "diesel"), {"price": 1.62, "low": 1.6, "median": 1.63, "n": 4})
        self.assertIsNone(fuelprice.level(r, "e10"))
        self.assertIn("lat=50.123&", seen[0])

    def test_errors_hide_the_key(self):
        def boom(p):
            raise OSError("https://x" + p)
        with self.assertRaises(fuelprice.FuelError) as e:
            fuelprice.fetch(self.KEY, 50, 7, getter=boom)
        self.assertNotIn(self.KEY, str(e.exception))
        for bad in ("", "abc", None):
            with self.assertRaises(fuelprice.FuelError):
                fuelprice.fetch(bad, 50, 7, getter=boom)
        with self.assertRaises(fuelprice.FuelError):
            fuelprice.fetch(self.KEY, 50, 7, getter=lambda p: {"ok": False, "message": "apikey nicht angegeben"})

    def test_store(self):
        with tempfile.TemporaryDirectory() as t:
            s = sb.Store(os.path.join(t, "a.db"))
            cfg, st = {"tanker_key": self.KEY}, {"bhe_pv_lat": "50", "bhe_pv_lon": "7"}
            now = int(time.mktime((2026, 3, 2, 12, 0, 0, 0, 0, -1)))
            self.assertTrue(sb.fuel_poll_once(cfg, s, {}, now)["need_location"])
            self.assertTrue(sb.fuel_poll_once(cfg, s, st, now, getter=lambda p: self.ANS)["ok"])
            up = {"ok": True, "stations": [{"isOpen": True, "diesel": 1.72}]}
            sb.fuel_poll_once(cfg, s, st, now + 3600, getter=lambda p: up)
            self.assertEqual(s.fuel_days("diesel"), {"2026-03-02": 1.67})


class Gather(unittest.TestCase):
    """compute_ev_balance with a real (temporary) database."""

    def test_wallbox_and_trip(self):
        class Ctx:
            mode, cfg = "live", {"bmw_home": [0, 0], "bmw_home_ts": 1}
        with tempfile.TemporaryDirectory() as t:
            s = Ctx.store = sb.Store(os.path.join(t, "a.db"))
            d0 = datetime(2026, 3, 1)
            ts = lambda d, h: int((d0 + timedelta(days=d, hours=h)).timestamp())      # noqa: E731
            car = lambda a, soc, km, ch, home: s.car_add(a, {"soc": soc, "odo_km": km, "charging": ch, "at_home": home})  # noqa: E731
            car(ts(0, 8), 80, 1000, 0, 1)
            car(ts(0, 18), 50, 1100, 0, 1)
            car(ts(0, 19), 50, 1100, 1, 1)                       # at the wallbox: 11 kW for two hours
            car(ts(0, 21), 80, 1100, 0, 1)
            car(ts(1, 12), 30, 1300, 0, 0)                       # on a trip
            car(ts(1, 13), 70, 1300, 1, 0)
            car(ts(1, 13.2), 75, 1300, 0, 0)
            car(ts(1, 20), 50, 1400, 0, 1)
            s.ext_add_bulk([(ts(0, 0) + 60 * i, 11000 if 19 * 60 <= i < 21 * 60 else 0, None, None, None, 1, None) for i in range(48 * 60)])
            st = {"bhe_ev_bil": sb.json.dumps({"start": "2026-03-01", "odo0": 1000, "adb": 0, "fc": fc()})}
            r = sb.compute_ev_balance(Ctx, st, {"cap": 60}, 0.3, 0.08, now=ts(1, 21))
            self.assertEqual(r["km"], 400)
            self.assertAlmostEqual(r["kwh"]["grid"], 22, delta=0.3)             # not counted twice from the percent
            self.assertEqual(len(r["away"]), 1)
            self.assertAlmostEqual(r["away"][0]["kwh"], 45 * 0.6 / 0.9, delta=0.2)
            r = sb.compute_ev_balance(Ctx, {"bhe_ev_bil": st["bhe_ev_bil"].replace('"adb"', f'"home": [{r["away"][0]["id"]}], "adb"')},
                                      {"cap": 60}, 0.3, 0.08, now=ts(1, 21))
            self.assertEqual(r["away"], [])


if __name__ == "__main__":
    unittest.main()
