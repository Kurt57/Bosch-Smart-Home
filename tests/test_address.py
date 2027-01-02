"""The address of the house (v291): search, accuracy, what follows from it. Invented places only."""
import json
import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "bridge"))
import address                # noqa: E402
import shc_bridge as sb       # noqa: E402


def row(lat="51.00004", lon="10.50004", **a):
    return {"lat": lat, "lon": lon, "address": {"road": "Musterweg", "house_number": "4", "postcode": "00000",
                                                "town": "Musterstadt", "state": "Hessen", "ISO3166-2-lvl4": "DE-HE", **a}}


class Search(unittest.TestCase):
    def test_house(self):
        seen = []
        r = address.search(" Musterweg ", "4", "00000", "Musterstadt", getter=lambda p: seen.append(p) or [row(), row("51.1")])
        self.assertEqual(seen, [{"street": "4 Musterweg", "postalcode": "00000", "city": "Musterstadt"}])
        self.assertEqual(r, [{"street": "Musterweg", "nr": "4", "plz": "00000", "city": "Musterstadt", "district": "",
                              "state": "HE", "lat": 51.0, "lon": 10.5, "exact": True}])

    def test_falls_back_to_the_free_form(self):
        seen = []
        r = address.search("Musterweg", "4", "", "Musterstadt", getter=lambda p: seen.append(p) or ([row(house_number="")] if "q" in p else []))
        self.assertEqual(seen[1], {"q": "Musterweg 4, Musterstadt"})
        self.assertFalse(r[0]["exact"])

    def test_state(self):
        self.assertEqual(address.state_code({"state": "Thüringen"}), "TH")
        self.assertEqual(address.state_code({"city": "Hamburg"}), "HH")
        self.assertIsNone(address.state_code({"state": "Tirol", "ISO3166-2-lvl4": "AT-7"}))

    def test_bad_rows_and_empty_question(self):
        self.assertEqual(address.parse([{}, {"lat": "x", "lon": "1", "address": {}}, row(lat=None)]), [])
        with self.assertRaises(address.AddressError):
            address.search("Musterweg", "4", "", "")


class Follows(unittest.TestCase):
    def st(self, **a):
        d = {"lat": 51.0, "lon": 10.5, "exact": True, **a}
        return {"bhe_pv_lat": "51.0", "bhe_pv_lon": "10.5", "bhe_addr": json.dumps(d)}

    def test_car_home(self):
        self.assertEqual(sb.bmw_home({}, self.st()), ((51.0, 10.5), "addr"))
        self.assertEqual(sb.bmw_home({}, self.st(exact=False))[1], "pv")       # only the town
        self.assertEqual(sb.bmw_home({}, self.st(lat=51.2))[1], "pv")          # the PV tab says something else
        self.assertEqual(sb.bmw_home({}, {**self.st(), "bhe_addr": "[1]"})[1], "pv")
        self.assertEqual(sb.bmw_home({"bmw_home": [51.1, 10.1]}, self.st())[1], "car")

    def test_weather_moves_along(self):
        with tempfile.TemporaryDirectory() as t:
            s = sb.Store(os.path.join(t, "a.db"))
            s.wx_put([{"day": "2026-01-05", "tmax": 3, "tmin": 1}], 51.0, 10.5)
            self.assertEqual(s.wx_days("2026-01-01", "2026-02-01", 51.0, 10.6), [])
            self.assertEqual(s.wx_move((51.0, 10.5), (51.0, 10.6)), 1)
            self.assertEqual(len(s.wx_days("2026-01-01", "2026-02-01", 51.0, 10.6)), 1)
        self.assertAlmostEqual(sb.address_km((51, 10), (51, 10.1)), 7.0, 1)


if __name__ == "__main__":
    unittest.main()
