"""The electric car against the old one (v290.6). Invented numbers only.
Run: python3 -m unittest tests.test_ev_balance  (from the repository's root)"""
import os
import sys
import tempfile
import time
import unittest
from datetime import date, datetime, timedelta

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "bridge"))
import bmw_cardata as bc     # noqa: E402
import car_plan as cp        # noqa: E402
import charge_tariff as ct   # noqa: E402
import ev_balance as eb      # noqa: E402
import fuelprice             # noqa: E402
import shc_bridge as sb      # noqa: E402

T0 = date(2026, 3, 1)


class History(unittest.TestCase):
    """BMW's own list of charges (v290.7), with an invented answer and place."""
    HOME = (10.0, 20.0)
    NOW = 1_790_000_000

    def row(self, ago_h, kwh, lat=10.5, **kw):
        t = self.NOW - int(ago_h * 3600)
        return {"startTime": t, "endTime": t + 3600, "energyConsumedFromPowerGridKwh": kwh,
                "chargingLocation": {"mapMatchedLatitude": lat, "mapMatchedLongitude": 20.0, "formattedAddress": "Geheimweg 1"}, **kw}

    def test_row(self):
        r = bc.charge_session(self.row(5, 31.4, chargingCostInformation={"calculatedChargingCost": 18.5, "currency": "EUR"}), self.HOME)
        self.assertEqual((r["kwh"], r["eur"], r["home"]), (31.4, 18.5, 0))
        self.assertEqual(set(r), {"start", "end", "kwh", "eur", "home"})
        self.assertEqual(bc.charge_session(self.row(5, 8, lat=10.0), self.HOME)["home"], 1)
        self.assertIsNone(bc.charge_session(self.row(5, 8, lat=10.05), self.HOME, 15000)["home"])
        iso = {**self.row(5, 8), "startTime": "2026-03-02T10:00:00Z", "endTime": "2026-03-02T11:00:00Z"}
        self.assertEqual(bc.charge_session(iso)["end"] - bc.charge_session(iso)["start"], 3600)
        for bad in ({}, {**self.row(5, 8), "startTime": None}, self.row(5, None), self.row(5, 0)):
            self.assertIsNone(bc.charge_session(bad))
        self.assertIsNone(bc.charge_session(self.row(5, 8, chargingCostInformation={"calculatedChargingCost": 9, "currency": "CHF"}))["eur"])

    def test_merge(self):
        day = lambda t: datetime.fromtimestamp(t).date()      # noqa: E731
        t = self.NOW
        h = lambda a, b, k, home, eur=None: {"start": t + a, "end": t + b, "kwh": k, "home": home, "eur": eur}   # noqa: E731
        away = [{"id": t, "start": t, "end": t + 4000, "kwh": 30.0, "day": day(t)}]
        home = [(day(t), 10.0, t + 90000, t + 99000), (day(t), 20.0, t + 200000, t + 209000)]
        hist = [h(600, 1800, 20, 0, 12.0), h(2400, 3000, 7, 0, 4.0),      # two at one stop
                h(91000, 98000, 11, 1), h(201000, 208000, 22, 0),         # the second was not at home after all
                h(300000, 303000, 15, 0), h(400000, 403000, 9, None), h(-9e6, -8.9e6, 50, 0)]
        a, hm = eb.with_history(away, home, hist, t - 86400, day)
        self.assertEqual([(x["id"] - t, x["kwh"], x.get("eur")) for x in a], [(0, 27, 16.0), (200000, 22, None), (300000, 15, None)])
        self.assertEqual([x[1] for x in hm], [11.0])
        self.assertEqual(away[0]["kwh"], 30.0)                            # the input stays as it was
        a, hm = eb.with_history([], home, hist, t - 86400, day, home_marked=[t + 200000, t + 300000])
        self.assertNotIn(200000, [x["id"] - t for x in a])
        self.assertNotIn(300000, [x["id"] - t for x in a])
        self.assertEqual(eb.with_history(away, home, [], 0, day), (away, home))

    def sync(self, answers, kv=None, cfg=None):
        class S:
            def __init__(s): s.kv = dict(kv or {})
            def kv_get(s, k): return s.kv.get(k)
            def kv_set(s, k, v): s.kv[k] = v
        s, asked = S(), []

        def ask(token, method, path, body=None, opener=None):
            asked.append(path)
            r = answers[min(len(asked), len(answers)) - 1]
            if isinstance(r, Exception):
                raise r
            return r
        old, bc.api = bc.api, ask
        try:
            c = sb.bmw_charges_sync({"bmw_vin": "TESTWAGEN", "bmw_tokens": {"access_token": "x"}, "bmw_home": list(self.HOME), **(cfg or {})}, s, {}, now=self.NOW)
        finally:
            bc.api = old
        return c, asked, s

    def test_sync(self):
        c, asked, s = self.sync([{"data": [self.row(50, 30)], "next_token": "n2"}, {"data": [self.row(5, 12)]}])
        self.assertEqual([r["kwh"] for r in c["rows"]], [30, 12])
        self.assertIn("nextToken=n2", asked[1])
        self.assertEqual(sb.bmw_quota(s, self.NOW)["n"], 2)
        self.assertNotIn("Geheimweg", s.kv[sb.BMW_KV_CHARGES])
        again, asked, _ = self.sync([{"data": []}], s.kv)
        self.assertEqual((again, asked), (None, []))                      # once a day

    def test_operator_but_no_address(self):
        p = {"potentialChargingPointMatches": [{"streetAddress": "Geheimweg 1", "city": "Ort"}, {"providerName": " HPC  Musterladen ", "city": "Ort"}]}
        r = bc.charge_session(self.row(5, 30, publicChargingPoint=p, chargingBlocks=[{"averagePowerGridKw": 44.04}, {}]), self.HOME)
        self.assertEqual((r["prov"], r["kw"], r["home"]), ("HPC Musterladen", 44.0, 0))
        self.assertNotIn("Ort", str(r))
        self.assertNotIn("prov", bc.charge_session(self.row(5, 30, lat=10.0, publicChargingPoint=p), self.HOME))         # at home next to a public one
        for odd in ({"potentialChargingPointMatches": None}, {"potentialChargingPointMatches": ["x"]}, [], "x"):
            self.assertNotIn("prov", bc.charge_session(self.row(5, 30, publicChargingPoint=odd), self.HOME))

    def due(self, samples, tried_ago=3600, rows=(), force=False):
        class S:
            def car_rows(s, a, b): return [{"ts": self.NOW - m * 60, "soc": soc, "charging": ch} for m, soc, ch in samples]
        return sb.bmw_charges_due({"rows": list(rows), "try": self.NOW - tried_ago}, S(), self.NOW, force)

    def test_due(self):
        charged = [(120, 20, 0), (80, 20, 1), (40, 45, 0), (0, 45, 0)]
        self.assertTrue(self.due(charged))                                         # right after the charge
        self.assertFalse(self.due(charged, tried_ago=1800))                        # asked since then: wait
        self.assertTrue(self.due([(300, 20, 0), (260, 45, 0), (0, 45, 0)], tried_ago=3 * 3600))
        self.assertFalse(self.due(charged, rows=[{"start": self.NOW - 4800, "end": self.NOW - 3000}]))
        self.assertFalse(self.due([(80, 20, 0), (40, 30, 1), (0, 45, 1)]))         # still charging
        self.assertFalse(self.due([(80, 45, 0), (40, 44, 0), (0, 40, 0)]))         # only driven
        self.assertFalse(self.due([]))
        self.assertTrue(self.due([], tried_ago=21 * 3600))
        self.assertTrue(self.due([], force=True))
        self.assertFalse(self.due([], tried_ago=20, force=True))                   # pressed twice

    def test_attempts_without_energy(self):
        c, _, _ = self.sync([{"data": [self.row(3, 15), self.row(4, 0), self.row(5, 0), self.row(6, 0)]}])
        self.assertEqual(([r["kwh"] for r in c["rows"]], c["zero"], c["nokwh"], c["odd"]), ([15], 3, 0, None))
        c, _, _ = self.sync([{"data": [self.row(4, 0), self.row(5, None, displayedStartSoc=20, displayedSoc=60)]}])
        self.assertEqual((c["rows"], c["zero"], c["nokwh"], c["odd"]), ([], 1, 1, None))

    def test_refused(self):
        c, asked, _ = self.sync([bc.CarDataError("BMW GET /customers/vehicles/TESTWAGEN/chargingHistory: 400"), {"data": [self.row(5, 12)]}])
        self.assertEqual((len(asked), c["err"], len(c["rows"])), (2, None, 1))    # the second try asks for less
        c, asked, _ = self.sync([bc.CarDataError("BMW GET /customers/vehicles/TESTWAGEN/chargingHistory: 400")])
        self.assertEqual(len(asked), 2)
        self.assertNotIn("TESTWAGEN", c["err"])
        c, asked, _ = self.sync([bc.CarDataAuthError("nein (403)")])
        self.assertEqual((len(asked), c["err"]), (1, "nein (403)"))
        c, _, _ = self.sync([{"data": [{"ganz": 1, "anders": 2}]}])
        self.assertEqual(c["odd"], ["anders", "ganz"])
        full = {sb.BMW_KV_QUOTA: '{"day": "%s", "n": 46}' % sb._local_day(self.NOW)}
        c, asked, _ = self.sync([{"data": []}], full)
        self.assertEqual(asked, [])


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


class Tariff(unittest.TestCase):
    """Amounts of charges on the road: invented operators and prices."""
    T = 1_790_000_000

    def h(self, d, kwh, minutes=25, prov="HPC Musterladen", **kw):
        t = self.T + d * 86400
        return {"start": t, "end": t + minutes * 60, "kwh": kwh, "eur": None, "home": 0, "prov": prov, **kw}

    def test_operator(self):
        self.assertTrue(ct.same("Muster laden", "HPC muster-LADEN GmbH"))
        self.assertFalse(ct.same("Mer", "Sommerladen"))
        self.assertFalse(ct.same("", "x"))

    def test_kind(self):
        self.assertEqual([ct.kind(self.h(0, 20, 20, "X")), ct.kind(self.h(0, 20, 120, "X")), ct.kind(self.h(0, 2, 30)), ct.kind(self.h(0, 20, 120, "X", kw=80))],
                         ["dc", "ac", "dc", "dc"])

    def test_order(self):
        tar = ct.settings({"id": "bmw-active"})
        fast = self.h(0, 20, 30, "HPC Allego")
        self.assertEqual(ct.quote(fast, tar, {}), (9.8, "list"))
        self.assertEqual(ct.quote({**fast, "end": fast["start"] + 90 * 60}, tar, {}), (15.8, "list"))           # 30 minutes too long
        self.assertEqual(ct.quote({**fast, "eur": 7.5}, tar, {}), (7.5, "auto"))
        self.assertEqual(ct.quote(fast, tar, {("hpc allego", "dc"): 0.5}), (10.0, "bill"))
        own = ct.settings({"id": "bmw-active", "own": [{"p": "Allego", "dc": 0.6}, {"p": "", "dc": 1}, {"p": "x", "dc": "y"}]})
        self.assertEqual((len(own["own"]), ct.quote(fast, own, {("hpc allego", "dc"): 0.5})), (1, (12.0, "own")))
        self.assertIsNone(ct.quote(self.h(0, 20), tar, {}))

    def test_learns_from_a_bill(self):
        hist = [self.h(0, 20), self.h(3, 30), self.h(4, 10, 200), self.h(5, 8, home=1)]
        log = [{"t": "laden", "d": datetime.fromtimestamp(self.T).date(), "eur": 11.0, "ses": hist[0]["start"]}]
        rows = ct.charges(hist, log, ct.settings(None), 0.6)
        # "HPC" makes the slow one a fast one, too; the one at home is not listed
        self.assertEqual([(r["eur"], r["how"]) for r in rows], [(11.0, "paid"), (16.5, "bill"), (5.5, "bill")])
        gift = [{**log[0], "eur": 0.0}]
        self.assertEqual([r["how"] for r in ct.charges(hist, gift, ct.settings(None), 0.6)], ["paid", "guess", "guess"])
        self.assertAlmostEqual(ct.mean_price(rows, self.T), 0.55)
        self.assertIsNone(ct.mean_price(rows, self.T + 9 * 86400))

    def test_settings(self):
        self.assertEqual(ct.settings({"id": "gibtsnicht", "from": "x", "fee": -1}), {"id": None, "name": None, "rules": [], "own": [], "fee": 0.0, "from": None})
        self.assertEqual(ct.settings({"id": "bmw-active", "from": "2026-03-01"})["fee"], 4.99)
        self.assertEqual(ct.settings({"id": ["x"], "own": "y"})["own"], [])

    def test_in_the_balance(self):
        tar = ct.settings({"id": "bmw-active"})
        day = lambda ts: datetime.fromtimestamp(ts).date()      # noqa: E731
        hist = [self.h(0, 20, 30, "HPC Allego"), self.h(1, 10, 30)]
        away, _ = eb.with_history([], [], hist, self.T - 5, day, (), lambda h: ct.quote(h, tar, {}))
        self.assertEqual([(a.get("eur"), a.get("how"), a["prov"]) for a in away], [(9.8, "list", "HPC Allego"), (None, None, "HPC Musterladen")])
        # an amount saved for the charge counts once, even when the balance saw it start earlier
        d = T0 + timedelta(days=3)
        a = [{"id": 5, "ids": {5, 9}, "start": 5, "end": 9, "kwh": 20, "day": d, "src": "car", "eur": 9.8}]
        base = go(40)
        auto, paid = go(40, away=a), go(40, {"log": [{"id": "a", "d": d.isoformat(), "t": "laden", "eur": 7.0, "ses": 9}]}, away=a)
        self.assertAlmostEqual(base["real"]["run"] - auto["real"]["run"], 9.8, delta=0.11)
        self.assertAlmostEqual(base["real"]["run"] - paid["real"]["run"], 7.0, delta=0.11)
        self.assertFalse([h for h in auto["hints"] if "ohne Betrag" in h])
        fee = go(40, fee=(4.99, T0 + timedelta(days=20)))
        self.assertAlmostEqual(base["real"]["run"] - fee["real"]["run"], 4.99 * 20 / eb.MONTH, delta=0.11)


class Trips(unittest.TestCase):
    """Drives from odometer and battery, polled every 40 minutes."""
    T = 1_790_000_000 // 2400 * 2400

    def rows(self, *v):
        return [{"ts": self.T + i * 2400, "odo_km": 1000 + o, "soc": s, "at_home": h, "charging": c} for i, (o, s, h, c) in enumerate(v)]

    def test_drives(self):
        tr = cp.trips(self.rows((0, 80, 1, 0), (0, 80, 1, 0), (20, 73, 0, 0), (40, 66, 0, 0), (40, 66, 0, 0), (80, 54, 1, 0), (80, 54, 1, 0)), 60, 20)
        self.assertEqual([(t["km"], t["kwh"], t["kwh100"], t["src"], t["rough"], t["to"]) for t in tr],
                         [(40, 8.4, 21.0, "soc", False, 0), (40, 7.2, 18.0, "soc", False, 1)])
        self.assertEqual((tr[0]["t0"], tr[0]["t1"]), (self.T + 2400, self.T + 3 * 2400))

    def test_home_ends_a_drive(self):
        tr = cp.trips(self.rows((0, 80, 1, 0), (20, 73, 1, 0), (40, 66, 1, 0)), 60, 20)
        self.assertEqual([t["km"] for t in tr], [20, 20])

    def test_short_hop_and_gap(self):
        tr = cp.trips(self.rows((0, 80, 1, 0), (2, 80, 0, 0)), 60, 25)
        self.assertEqual((tr[0]["kwh"], tr[0]["src"], tr[0]["rough"]), (0.5, "est", True))
        r = self.rows((0, 80, 1, 0), (50, 60, 1, 0))
        r[1]["ts"] += 86400
        self.assertTrue(cp.trips(r, 60, 20)[0]["gap"])
        self.assertEqual(cp.trips(self.rows((0, 80, 1, 0), (None or 0, 80, 1, 0)), 60, 20), [])
        self.assertEqual(cp.trips([], 60, 20), [])

    def test_charge_in_the_middle(self):
        rows = self.rows((0, 30, 1, 0), (15, 40, 0, 1), (35, 45, 1, 0))
        h = {"start": self.T + 1000, "end": self.T + 2600, "kwh": 20.0, "home": 0}
        t = cp.trips(rows, 60, 20, [h])[0]
        self.assertEqual((t["km"], t["src"], t["kwh"]), (35, "hist", round(-9 + 20 * 0.9, 2)))
        self.assertEqual(cp.trips(rows, 60, 20)[0]["src"], "est")                    # without BMW's list only a guess

    def test_money(self):
        t = cp.trip_money([{"t1": self.T, "km": 100.0, "kwh": 18.0}], 30.0, 7.0, lambda d: 1.5)[0]
        self.assertEqual((t["eur"], t["fuel"], t["save"]), (6.0, 10.5, 4.5))

    def test_places_from_history(self):
        s = [{"charge": True, "ds": -10, "t0": 0, "t1": 100, "home": None, "home0": None}]
        self.assertEqual(cp.mark_places(s, [{"start": 50, "end": 120, "home": 0}])[0]["home"], 0)

    def test_fuel_price(self):
        f = {"2026-03-01": 1.5, "2026-04-01": 1.7}
        on = lambda d, m=(): eb.fuel_on(d, f, list(m), 1.9)      # noqa: E731
        self.assertEqual([on("2026-03-01"), on("2026-03-05"), on("2026-03-15", [(T0, 1.6)]), on("2026-05-30"), eb.fuel_on("2026-05-30", {}, [], 1.9)], [1.5, 1.5, 1.6, 1.7, 1.9])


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
            self.assertTrue(sb.fuel_poll_once(cfg, s, st, now + 14 * 3600, getter=lambda p: up)["ok"])   # 2 o'clock at night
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
