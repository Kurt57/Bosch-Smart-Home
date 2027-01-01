"""Wärme → Alle Daten: one invented heat pump, 5-minute readings, known totals."""
import datetime as dt
import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "bridge"))
import shc_bridge as B  # noqa: E402

D = dt.datetime
NOW = int(D(2027, 1, 1, 15, 2).timestamp())


class Overview(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        """Hot water 0–2 h (2 kW → 6 kW), heating 2–14 h (1 kW → 4 kW), then off:
        16.1 kWh a day. No readings on 10–14 Nov; October 2026 is imported."""
        cls.tmp = tempfile.TemporaryDirectory()
        cls.st = st = B.Store(os.path.join(cls.tmp.name, "e.db"))
        st.hp_history_upsert([("day", f"2026-10-{d:02d}", 10, 40, 8, 2, 5, 33, 48, None) for d in range(1, 32)])
        c, q, starts, t = 9000.0, 30000.0, 700, D(2026, 11, 1)
        while t.timestamp() <= NOW:
            w, hw, m = (2000, 6000, "dhw") if t.hour < 2 else (1000, 4000, "ch") if t.hour < 14 else (10, 0, "off")
            starts += t.hour == 0 and t.minute == 5
            if not D(2026, 11, 10) <= t < D(2026, 11, 15):
                st.add_hp_sample(dict(gateway="g", ts=int(t.timestamp()), energy_kwh=round(c, 3), heat_kwh=round(q, 3),
                                      starts=starts, power_w=w, heat_w=hw, mode=m, outdoor_c=2, return_c=28,
                                      supply_c=45 if m == "dhw" else 33, modulation=60 if w > 100 else 0))
            c, q, t = c + w / 12000, q + hw / 12000, t + dt.timedelta(minutes=5)

    @classmethod
    def tearDownClass(cls):
        cls.st.conn.close()
        cls.tmp.cleanup()

    def over(self, scale, at="", hc=None):
        return B.compute_hp_overview(self.st, scale, at, hc or {}, NOW)

    def test_day(self):
        r = self.over("day", "2026-12-10")
        t = r["total"]
        self.assertAlmostEqual(t["e"], 16.1, delta=0.1)
        self.assertEqual((t["tW"], t["tH"], t["st"], t["sup"], t["supW"], t["hdd"]), (120, 720, 1, 33, 45, 18))
        self.assertAlmostEqual(t["copH"], 4, delta=0.02)
        self.assertEqual(len(r["rows"]), 24)
        self.assertAlmostEqual(sum(x["e"] for x in r["rows"]), t["e"], delta=0.1)

    def test_gap_keeps_the_energy_but_not_the_running_time(self):
        r = self.over("month", "2026-11")
        g = next(x for x in r["rows"] if x["key"] == "2026-11-12")
        self.assertAlmostEqual(g["e"], 16.1, delta=0.4)
        self.assertIsNone(g["run"])
        self.assertAlmostEqual(r["total"]["e"], 30 * 16.1, delta=3)

    def test_import_without_a_heat_split_gives_no_cop_per_purpose(self):
        t = self.over("month", "2026-10")["total"]
        self.assertEqual((t["e"], t["cop"], t["eH"], t["qH"], t["copH"], t["run"]), (310, 4, 248, None, None, None))

    def test_homecom_month_wins_and_years_add_up(self):
        m = {"ch": {"compressor": [400.0] * 12, "outputProduced": [1600.0] * 12},
             "dhw": {"compressor": [100.0] * 12, "outputProduced": [300.0] * 12}}
        hc = {"years": {"2026": {"ok": True, "year": 2026, "fetched": NOW, "months": m}}}
        r = self.over("year", "2026", hc)
        dec = r["rows"][-1]
        self.assertEqual((dec["e"], dec["copH"], dec["src"], dec["st"]), (500, 4, ["HomeCom"], 31))
        self.assertEqual(r["total"]["e"], 6000)
        self.assertEqual([x["key"] for x in self.over("all", "", hc)["rows"]], ["2026", "2027"])

    def test_bad_input(self):
        for scale, at in (("x", "x"), ("day", "2026-99-99"), ("month", "2026-13"), ("year", "abc")):
            self.assertTrue(self.over(scale, at)["ok"])


if __name__ == "__main__":
    unittest.main()
