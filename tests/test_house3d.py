"""3D house: windows and PV fields come from the shape the app sends (v303), the first model still works."""
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "bridge"))
import shc_bridge as b                                                                      # noqa: E402

WINS = [["f00", "vorne, EG links", "Küche", ""], ["f01", "vorne, EG rechts", "Küche", ""], ["b00", "hinten, EG", "Wohnzimmer", ""],
        ["tuer", "Haustür (Glas)", "Flur", ""]]
PV = [{"id": "f", "name": "Süddach", "mods": 10, "str": 0}, {"id": "b", "name": "Norddach", "mods": 5, "str": 0}, {"id": "g", "name": "Garage", "mods": 8, "str": 2}]


def scene(**at):
    return {"P": [], "S": [], "wins": WINS, "pv": PV, "at": {"gate": 1, "car": [5, 1], "hp": {"c": [1, 1, 1]}, **at}}


def state(meta, strings=None, cfg=None, pv_w=3000.0, **house):
    h = {"devices": [], "lights": [], "shutters": [], "windows": [], **house}
    return b.compute_house3d(h, {"win": {}, "shut": {}, "lamp": {}, **(cfg or {})}, {"pv_w": pv_w}, strings, True, 700, None, (30, 180), 1_800_000_000, meta)


class House3d(unittest.TestCase):
    def test_old_app_keeps_the_first_model(self):
        self.assertIs(b.h3_meta({"P": [], "S": []}), b.H3_OLD)
        out = state(None, [{"n": 1, "p_w": 900}, {"n": 2, "p_w": 1500}])
        self.assertEqual(len(out["lit"]), 12)
        self.assertEqual((out["pv"]["roof"], out["pv"]["flat"], out["pv"]["live"], out["pv"]["rs"], out["pv"]["fs"]), (900, 1500, True, 0, 1))
        self.assertEqual([f["src"] for f in out["pv"]["fields"]], ["String 1", "String 2"])
        out = state(None, pv_w=3400.0)
        self.assertEqual((out["pv"]["roof"], out["pv"]["flat"], out["pv"]["live"]), (1200, 2200, False))

    def test_fields_share_a_string(self):
        out = state(b.h3_meta(scene()), [{"n": 1, "p_w": 1500}, {"n": 2, "p_w": 0}, {"n": 3, "p_w": 800}])
        f = {x["id"]: x for x in out["pv"]["fields"]}
        self.assertEqual([f[k]["w"] for k in "fbg"], [1000, 500, 800])
        self.assertEqual([f[k]["src"] for k in "fbg"], ["geschätzt", "geschätzt", "String 3"])

    def test_without_string_values_by_modules(self):
        out = state(b.h3_meta(scene()), None, pv_w=2300.0)
        self.assertEqual([x["w"] for x in out["pv"]["fields"]], [1000, 500, 800])
        self.assertEqual({x["src"] for x in out["pv"]["fields"]}, {"geschätzt"})
        out = state(b.h3_meta({**scene(), "pv": PV[:1]}), None, pv_w=2300.0)
        self.assertEqual((out["pv"]["fields"][0]["w"], out["pv"]["fields"][0]["src"]), (2300, "gemessen"))
        out = state(b.h3_meta({**scene(), "pv": []}), None, pv_w=None)
        self.assertEqual((out["pv"]["fields"], out["pv"]["live"]), ([], False))

    def test_own_string_choice(self):
        out = state(b.h3_meta(scene()), None, {"pvStr": {"f": "3", "b": "9", "g": None}})
        self.assertEqual([x["str"] for x in out["pv"]["fields"]], [3, 0, 2])

    def test_windows_rooms_and_shutters(self):
        shut = [{"id": "s1", "name": "Rollladen rechts", "room": "Küche", "level": 0.0}, {"id": "s2", "name": "Rollladen links", "room": "Küche", "level": 1.0}]
        asg = b.h3_assign({}, [{"id": "l1", "name": "Decke", "room": "Küche", "light": True}], shut, WINS)
        self.assertEqual(asg["map"]["f00"], "Küche")
        self.assertEqual([x["id"] for x in asg["lamps"]["f01"]], ["l1"])
        self.assertEqual((asg["shd"]["f00"]["id"], asg["shd"]["f01"]["id"]), ("s2", "s1"))
        self.assertIsNone(asg["map"].get("b00"))

    def test_what_the_house_does_not_have(self):
        out = state(b.h3_meta(scene(gate=0, car=None, hp=None)))
        self.assertEqual((out["gar"][0], out["car"]["home"], out["hp"]), (None, False, {"on": False, "w": None, "there": False}))
        out = state(b.h3_meta(scene()))
        self.assertEqual((out["car"]["home"], out["hp"]["on"], out["hp"]["there"]), (True, True, True))

    def test_nonsense_is_cleaned(self):
        m = b.h3_meta({"wins": [["x"], 3, ["a" * 99, None, 5, ""]], "pv": [{"id": "f", "mods": "viele", "str": -4}, {"name": "ohne"}, 7], "at": {}})
        self.assertEqual(m["wins"], [["a" * 20, "", "5", ""]])
        self.assertEqual(m["pv"], [{"id": "f", "name": "", "mods": 1, "str": 0}])
        self.assertFalse(m["gate"] or m["car"] or m["hp"])


if __name__ == "__main__":
    unittest.main()
