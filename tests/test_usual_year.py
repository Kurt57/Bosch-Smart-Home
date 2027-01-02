"""The basis of "Erwartet": degree days per month and HomeCom's complete months."""
import datetime as dt
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "bridge"))
import shc_bridge as B  # noqa: E402
import weather as W  # noqa: E402


def temps(a, b):
    """5 °C in every January but 0 °C in 2026, warm summers"""
    while a <= b:
        jan = 0.0 if a.year == 2026 else 5.0
        yield a.isoformat(), jan if a.month == 1 else 20.0 if 5 <= a.month <= 9 else 10.0
        a += dt.timedelta(days=1)


class DegreeDays(unittest.TestCase):
    def test_usual_and_actual(self):
        r = W.degree_days(list(temps(dt.date(2017, 1, 1), dt.date(2026, 12, 26))), 2027)
        self.assertEqual(r["years"], 10)
        self.assertAlmostEqual(r["normal"][0], (9 * 31 * 15 + 31 * 20) / 10, places=1)
        self.assertEqual(r["normal"][6], 0)
        self.assertEqual(r["months"]["2026-01"]["hdd"], 620)
        self.assertEqual(r["months"]["2026-12"]["hdd"], 310)        # 26 of 31 days, scaled

    def test_too_few_days(self):
        r = W.degree_days(list(temps(dt.date(2026, 12, 1), dt.date(2026, 12, 20))), 2027)
        self.assertNotIn("2026-12", r["months"])


class HomeComMonths(unittest.TestCase):
    now = int(dt.datetime(2027, 1, 1, 3).timestamp())

    def year(self, fetched):
        mon = {"ch": {"compressor": [100] * 12}, "dhw": {"compressor": [20] * 12}, "total": {"compressor": [120] * 12}}
        return {"years": {"2026": {"ok": True, "year": 2026, "fetched": fetched, "months": mon}}}

    def test_complete(self):
        r = B._hc_full_months(self.year(self.now - 3600), self.now)
        self.assertEqual(len(r), 12)
        self.assertEqual(r["2026-12"], {"e": 120, "heat": 100})

    def test_month_asked_for_too_early(self):
        r = B._hc_full_months(self.year(int(dt.datetime(2026, 12, 20).timestamp())), self.now)
        self.assertNotIn("2026-12", r)
        self.assertEqual(len(r), 11)


if __name__ == "__main__":
    unittest.main()
