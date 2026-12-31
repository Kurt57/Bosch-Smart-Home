"""Gas meter → a year's use."""
import datetime as dt
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "bridge"))
import planning as P  # noqa: E402


def ts(y, m, d, h=0):
    return int(dt.datetime(y, m, d, h).timestamp())


def meter(points, year_m3=1500.0, dhw=0.15, start=4000.0):
    """readings of a house that uses exactly year_m3 with the table's course"""
    return [{"ts": t, "m3": start + year_m3 * P.span_weight(points[0], t, dhw)} for t in points]


class Year(unittest.TestCase):
    def test_all_days_make_one_year(self):
        for y in (2026, 2028):
            for dhw in (0, 0.15, 0.6):
                self.assertAlmostEqual(P.span_weight(ts(y, 1, 1), ts(y + 1, 1, 1), dhw), 1.0, places=6)

    def test_any_season_gives_the_same_year(self):
        for a, b in ((ts(2026, 1, 3, 18), ts(2026, 2, 1, 7)), (ts(2026, 10, 1), ts(2026, 12, 31)), (ts(2026, 5, 1), ts(2026, 8, 20))):
            self.assertAlmostEqual(P.year_estimate(meter([a, b]))["m3"], 1500, delta=0.2)

    def test_quality(self):
        q = lambda *p: P.year_estimate(meter(list(p)))["quality"]
        self.assertEqual(q(ts(2026, 12, 1), ts(2026, 12, 20)), "grob")
        self.assertEqual(q(ts(2026, 11, 1), ts(2027, 1, 5)), "mittel")
        self.assertEqual(q(ts(2026, 10, 1), ts(2027, 4, 1)), "gut")
        self.assertEqual(q(ts(2026, 1, 1), ts(2026, 7, 1), ts(2027, 1, 1)), "gemessen")

    def test_too_early(self):
        self.assertEqual(P.year_estimate([])["m3"], None)
        one = P.year_estimate(meter([ts(2026, 12, 1)]))
        self.assertEqual((one["m3"], one["need_days"]), (None, 7))
        self.assertEqual(P.year_estimate(meter([ts(2026, 12, 1), ts(2026, 12, 4)]))["need_days"], 4)
        self.assertIsNone(P.year_estimate([{"ts": ts(2026, 1, 1), "m3": 5}, {"ts": ts(2026, 2, 1), "m3": 5}])["m3"])

    def test_exchanged_meter(self):
        old = meter([ts(2026, 10, 1), ts(2026, 11, 1)])
        new = [{**r, "m3": r["m3"] - 4000} for r in meter([ts(2026, 11, 10), ts(2026, 12, 20)])]
        self.assertEqual(len(P.intervals(old + new)), 2)
        self.assertAlmostEqual(P.year_estimate(new + old)["m3"], 1500, delta=0.5)      # any order


if __name__ == "__main__":
    unittest.main()
