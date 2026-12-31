"""Password, safety copies and moving to another computer – against a real
bridge process with made-up data. Run: python3 -m unittest discover tests"""
import http.client
import json
import os
import socket
import sqlite3
import subprocess
import sys
import tempfile
import threading
import time
import unittest
import zipfile
from datetime import datetime, timedelta

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "bridge"))
import auth  # noqa: E402
import backup  # noqa: E402

PW = "Sonne-Mond-7"


class AuthUnit(unittest.TestCase):
    def setUp(self):
        self.d = tempfile.TemporaryDirectory()
        self.t = 1_000_000.0
        self.p = os.path.join(self.d.name, "auth.json")
        self.a = auth.Auth(self.p, now=lambda: self.t, iterations=1000)

    def tearDown(self):
        self.d.cleanup()

    def test_off_until_set(self):
        self.assertFalse(self.a.enabled)
        self.assertFalse(os.path.exists(self.p))

    def test_password_rules(self):
        for bad in ("", "kurz", "aaaaaaaaaaaa", "x" * 201, None, 12345678):
            with self.assertRaises(ValueError):
                self.a.set_password(bad)
        self.assertFalse(self.a.enabled)

    def test_nothing_readable_on_disk(self):
        self.a.set_password(PW)
        tok = self.a.new_session("iPhone", "192.168.0.5")
        raw = open(self.p, encoding="utf-8").read()
        self.assertNotIn(PW, raw)
        self.assertNotIn(tok, raw)
        self.assertEqual(os.stat(self.p).st_mode & 0o777, 0o600)

    def test_sessions_survive_restart_and_expire(self):
        self.a.set_password(PW)
        tok = self.a.new_session("iPhone", "a")
        b = auth.Auth(self.p, now=lambda: self.t)
        self.assertTrue(b.session(tok))
        self.assertIsNone(b.session(tok + "x"))
        self.t += 170 * 86400
        self.assertTrue(b.session(tok))             # used: stays signed in
        self.t += 170 * 86400
        self.assertTrue(b.session(tok))
        self.t += 181 * 86400
        self.assertIsNone(b.session(tok))

    def test_guessing_is_slowed_down(self):
        self.a.set_password(PW)
        for _ in range(5):
            self.assertFalse(self.a.verify("falsch-123", "evil")[0])
        self.assertGreater(self.a.wait_s("evil"), 0)
        self.assertFalse(self.a.verify(PW, "evil")[0])       # even the right one has to wait
        self.assertTrue(self.a.verify(PW, "friend")[0])      # others are not locked out
        self.t += 16
        self.assertTrue(self.a.verify(PW, "evil")[0])
        self.assertEqual(self.a.wait_s("evil"), 0)

    def test_change_signs_others_out(self):
        self.a.set_password(PW)
        me, other = self.a.new_session("iPhone", "a"), self.a.new_session("iPad", "b")
        self.a.set_password("Neues-Wort-9", keep=me)
        self.assertTrue(self.a.session(me))
        self.assertIsNone(self.a.session(other))

    def test_terminal_change_is_seen(self):
        self.a.set_password(PW)
        tok = self.a.new_session("iPhone", "a")
        auth.Auth(self.p, iterations=1000).set_password("Vom-Terminal-1")
        self.assertIsNone(self.a.session(tok))
        self.assertTrue(self.a.verify("Vom-Terminal-1", "a")[0])

    def test_broken_file_stays_closed(self):
        self.a.set_password(PW)
        tok = self.a.new_session("iPhone", "a")
        with open(self.p, "w") as fh:
            fh.write("{ kaputt")
        self.assertTrue(self.a.enabled)
        self.assertIsNone(self.a.session(tok))
        self.assertFalse(self.a.verify(PW, "a")[0])

    def test_pairing(self):
        self.a.set_password(PW)
        p = self.a.pair_start("Apple TV", "tv")
        self.assertRegex(p["code"], r"^\d{6}$")
        self.assertEqual(self.a.pair_poll(p["id"]), ("wait", None))
        self.assertIsNone(self.a.pair_approve("999999" if p["code"] != "999999" else "111111"))
        self.assertEqual(self.a.pair_approve(p["code"][:3] + " " + p["code"][3:])["name"], "Apple TV")
        st, tok = self.a.pair_poll(p["id"])
        self.assertEqual(st, "ok")
        self.assertTrue(self.a.session(tok))
        self.assertEqual(self.a.pair_poll(p["id"])[0], "gone")          # only once
        q = self.a.pair_start("Apple TV", "tv")
        self.t += auth.PAIR_TTL + 1
        self.assertIsNone(self.a.pair_approve(q["code"]))

    def test_pairing_keeps_newest(self):
        self.a.set_password(PW)
        for _ in range(6):
            p = self.a.pair_start("TV", "tv")
        self.assertEqual(self.a.pair_poll(p["id"])[0], "wait")


class BackupUnit(unittest.TestCase):
    def test_retention(self):
        t0 = datetime(2026, 12, 30, 3, 0)
        names = [backup.file_name((t0 - timedelta(days=i)).timestamp()) for i in range(400)]
        stay = backup.to_keep(names, (7, 4, 12))
        self.assertTrue(set(names[:7]) <= stay)
        self.assertLessEqual(len(stay), 7 + 4 + 12)
        self.assertGreaterEqual(len({backup.name_time(n).strftime("%Y%m") for n in stay}), 12)
        self.assertEqual(backup.to_keep([], (3, 2, 0)), set())
        old = backup.file_name(t0.timestamp() - 9e7, before=True)
        self.assertIn(old, backup.to_keep(names + [old], (3, 2, 0)))

    def test_due(self):
        n = datetime(2026, 12, 30, 12, 0).timestamp()
        self.assertTrue(backup.due(None, 3, n))
        self.assertFalse(backup.due(datetime(2026, 12, 30, 3, 5).timestamp(), 3, n))
        self.assertTrue(backup.due(datetime(2026, 12, 29, 3, 5).timestamp(), 3, n))
        self.assertFalse(backup.due(datetime(2026, 12, 29, 3, 5).timestamp(), 3, datetime(2026, 12, 30, 2, 0).timestamp()))

    def _cfg(self, d):
        db = os.path.join(d, "energy.db")
        c = sqlite3.connect(db)
        c.executescript("CREATE TABLE IF NOT EXISTS kv(key TEXT PRIMARY KEY, value TEXT);"
                        "CREATE TABLE IF NOT EXISTS devices(id TEXT);")
        c.commit()
        return c, os.path.join(d, "config.json"), {"db": db, "cert": os.path.join(d, "c.pem"), "key": os.path.join(d, "k.pem")}

    def test_consistent_while_writing(self):
        with tempfile.TemporaryDirectory() as d:
            c, cp, cfg = self._cfg(d)
            c.close()
            conn, lock, stop = sqlite3.connect(cfg["db"], check_same_thread=False), threading.Lock(), threading.Event()
            conn.execute("CREATE TABLE a(n INTEGER, x BLOB)")
            conn.execute("CREATE TABLE b(n INTEGER)")
            conn.executemany("INSERT INTO a VALUES(?, zeroblob(4000))", [(i,) for i in range(12000)])
            conn.executemany("INSERT INTO b VALUES(?)", [(i,) for i in range(12000)])
            conn.commit()
            n = [12000]

            def writer():
                while not stop.is_set():
                    with lock, conn:                           # always one row in each table
                        conn.execute("INSERT INTO a VALUES(?, zeroblob(4000))", (n[0],))
                        conn.execute("INSERT INTO b VALUES(?)", (n[0],))
                        n[0] += 1
                    time.sleep(0.0005)
            th = threading.Thread(target=writer)
            th.start()
            try:
                p = backup.create(cp, cfg, conn, lock)
            finally:
                stop.set()
                th.join()
            self.assertGreater(n[0], 12005)                    # the bridge kept working meanwhile
            with zipfile.ZipFile(p) as z:
                z.extract("energy.db", os.path.join(d, "x"))
            k = sqlite3.connect(os.path.join(d, "x", "energy.db"))
            self.assertEqual(k.execute("SELECT count(*), max(n) FROM a").fetchone(), k.execute("SELECT count(*), max(n) FROM b").fetchone())
            k.close()
            conn.close()

    def test_restore_on_another_computer(self):
        with tempfile.TemporaryDirectory() as a, tempfile.TemporaryDirectory() as b:
            c, cp, cfg = self._cfg(a)
            c.execute("INSERT INTO kv VALUES('hallo','welt')")
            c.commit()
            c.close()
            with open(cp, "w") as fh:
                json.dump({"db": "/Users/x/energy.db", "cert": "/Users/x/c.pem", "price_per_kwh": 0.31,
                           "homecom_refresh_token": "neu-a", "backup": {"dir": "/Volumes/Weg", "hour": 4}}, fh)
            for f in ("c.pem", "k.pem"):
                with open(os.path.join(a, f), "w") as fh:
                    fh.write(f)
            p = backup.create(cp, cfg)
            self.assertEqual(os.stat(p).st_mode & 0o777, 0o600)
            cp2 = os.path.join(b, "config.json")
            cfg2 = {"db": os.path.join(b, "energy.db"), "cert": os.path.join(b, "c.pem"), "key": os.path.join(b, "k.pem")}
            backup.stage(p, cp2)
            r = backup.apply(cp2, cfg2)
            self.assertTrue(r["ok"], r)
            new = json.load(open(cp2))
            self.assertEqual((new["db"], new["cert"], new["price_per_kwh"]), (cfg2["db"], cfg2["cert"], 0.31))
            self.assertEqual(new["homecom_refresh_token"], "neu-a")
            self.assertEqual(new["backup"], {"hour": 4})
            self.assertEqual(open(cfg2["key"]).read(), "k.pem")
            k = sqlite3.connect(cfg2["db"])
            self.assertEqual(k.execute("SELECT value FROM kv").fetchone()[0], "welt")
            k.close()
            self.assertIsNone(backup.apply(cp2, cfg2))         # only once

    def test_restore_keeps_state_and_current_tokens(self):
        with tempfile.TemporaryDirectory() as d:
            c, cp, cfg = self._cfg(d)
            c.execute("INSERT INTO kv VALUES('stand','alt')")
            c.commit()
            json.dump({"homecom_refresh_token": "verbraucht", "price_per_kwh": 0.3}, open(cp, "w"))
            p = backup.create(cp, cfg, now=time.time() - 9000)
            c.execute("UPDATE kv SET value='neu'")
            c.commit()
            c.close()
            json.dump({"homecom_refresh_token": "aktuell", "price_per_kwh": 0.4}, open(cp, "w"))
            backup.stage(p, cp)
            r = backup.apply(cp, cfg)
            self.assertTrue(r["ok"], r)
            new = json.load(open(cp))
            self.assertEqual((new["homecom_refresh_token"], new["price_per_kwh"]), ("aktuell", 0.3))
            backup.stage(os.path.join(backup.folder(cp), r["before"]), cp)     # and back again
            self.assertTrue(backup.apply(cp, cfg, now=time.time() + 5)["ok"])
            k = sqlite3.connect(cfg["db"])
            self.assertEqual(k.execute("SELECT value FROM kv").fetchone()[0], "neu")
            k.close()

    def test_bad_files_are_refused(self):
        with tempfile.TemporaryDirectory() as d:
            c, cp, cfg = self._cfg(d)
            c.close()
            good = backup.create(cp, cfg)
            raw = open(good, "rb").read()

            def variant(fn):
                p = os.path.join(d, "v.zip")
                with zipfile.ZipFile(good) as z:
                    info, files = json.loads(z.read("info.json")), {n: z.read(n) for n in z.namelist()}
                files = fn(info, files) or files
                if "info.json" in files:
                    files["info.json"] = json.dumps(info)
                with zipfile.ZipFile(p, "w") as z:
                    for n, b in files.items():
                        z.writestr(n, b)
                return p

            def evil(info, files):
                info["files"]["../../evil.py"] = {"size": 1, "sha256": "x"}
                files["../../evil.py"] = b"x"

            def newer(info, files):
                info["format"] = 99

            def swapped(info, files):
                files["energy.db"] = files["energy.db"][:-1] + b"!"
            for name, p in (("evil", variant(evil)), ):
                with self.assertRaises(backup.BackupError, msg=name):
                    backup.stage(p, cp)
            for fn in (newer, swapped, lambda i, f: {"a.txt": b"x"}, lambda i, f: f.update({"extra": b"1"})):
                with self.assertRaises(backup.BackupError):
                    backup.stage(variant(fn), cp)
            for data in (b"", b"PK\x03\x04", raw[:len(raw) // 2], raw[:300] + b"\0" * 40 + raw[340:]):
                p = os.path.join(d, "w.zip")
                with open(p, "wb") as fh:
                    fh.write(data)
                with self.assertRaises(backup.BackupError):
                    backup.stage(p, cp)
            self.assertFalse(os.path.exists(os.path.join(d, backup.PENDING)))

    def test_missing_disk(self):
        with tempfile.TemporaryDirectory() as d:
            c, cp, cfg = self._cfg(d)
            c.close()
            p = backup.create(cp, cfg)
            with self.assertRaises(backup.BackupError):
                backup.copy_to(p, os.path.join(d, "weg"), None)
            self.assertFalse(os.path.exists(os.path.join(d, "weg")))
            for bad in ("", "relativ", os.path.join(d, "weg"), backup.folder(cp)):
                with self.assertRaises(backup.BackupError):
                    backup.check_dir(bad, cp)


class Live(unittest.TestCase):
    """A bridge without devices, over HTTP."""

    @classmethod
    def setUpClass(cls):
        cls.d = tempfile.TemporaryDirectory()
        cls.cfg = os.path.join(cls.d.name, "config.json")
        with open(cls.cfg, "w") as fh:
            json.dump({k: os.path.join(cls.d.name, v) for k, v in
                       (("db", "energy.db"), ("cert", "c.pem"), ("key", "k.pem"))}, fh)
        with socket.socket() as s:
            s.bind(("127.0.0.1", 0))
            cls.port = s.getsockname()[1]
        cls.log = open(os.path.join(cls.d.name, "log"), "w+")
        cls.proc = subprocess.Popen([sys.executable, os.path.join(ROOT, "bridge", "shc_bridge.py"), "--config", cls.cfg, "serve",
                                     "--host", "127.0.0.1", "--port", str(cls.port)], stdout=cls.log, stderr=subprocess.STDOUT)
        cls.wait_up()

    @classmethod
    def wait_up(cls):
        for _ in range(150):
            try:
                if cls.req("GET", "/api/auth/status")[0] == 200:
                    return
            except OSError:
                pass
            time.sleep(0.2)
        cls.log.seek(0)
        raise AssertionError("bridge did not start: " + cls.log.read()[-1500:])

    @classmethod
    def tearDownClass(cls):
        cls.proc.terminate()
        cls.proc.wait(30)
        cls.log.close()
        cls.d.cleanup()

    @classmethod
    def req(cls, method, path, body=None, cookie=None, headers=None, raw=None):
        c = http.client.HTTPConnection("127.0.0.1", cls.port, timeout=60)
        h = dict(headers or {})
        if cookie:
            h["Cookie"] = "andere=1; " + cookie
        data = raw if raw is not None else (json.dumps(body).encode() if body is not None else None)
        c.request(method, path, data, h)
        r = c.getresponse()
        out = r.read()
        try:
            js = json.loads(out)
        except ValueError:
            js = out
        ck = (r.getheader("Set-Cookie") or "").split(";")[0] or None
        full = r.getheader("Set-Cookie") or ""
        c.close()
        return r.status, js, ck, full

    def test_all_in_order(self):
        R = self.req
        # open as before while no password is set
        self.assertEqual(R("GET", "/api/health")[0], 200)
        self.assertFalse(R("GET", "/api/auth/status")[1]["enabled"])
        # copies: made without a password, but neither readable nor replaceable
        self.assertTrue(R("POST", "/api/backup/now", {})[1]["ok"])
        for _ in range(100):
            b = R("GET", "/api/backup")[1]
            if not b["busy"] and b["copies"]:
                break
            time.sleep(0.1)
        name = b["copies"][0]["name"]
        self.assertIsNone(b["state"]["error"])
        self.assertEqual(R("GET", "/api/backup/file?name=" + name)[0], 403)
        self.assertEqual(R("POST", "/api/backup/restore", {"name": name})[0], 403)
        # another web site cannot lock the owner out
        evil = {"Origin": "http://evil.example", "Content-Type": "text/plain"}
        self.assertEqual(R("POST", "/api/auth/set", {"password": "Angreifer-123"}, headers=evil)[0], 403)
        self.assertEqual(R("POST", "/api/backup/now", {}, headers=evil)[0], 403)
        # set the password
        self.assertFalse(R("POST", "/api/auth/set", {"password": "kurz"})[1]["ok"])
        st, js, me, full = R("POST", "/api/auth/set", {"password": PW}, headers={"User-Agent": "Mozilla/5.0 (iPhone; CPU)"})
        self.assertTrue(js["ok"])
        self.assertIn("HttpOnly", full)
        self.assertIn("SameSite=Lax", full)
        # everything closed, app shell open
        for p in ("/api/health", "/api/tv", "/api/core", "/api/settings", "/api/backup", "/api/cams", "/api/export.csv", "/api/nix",
                  "/api/homecom/helper"):
            hd = {"X-Forwarded-For": "1.2.3.4"} if "helper" in p else {}
            st, js, *_ = R("GET", p, headers=hd)
            self.assertEqual((st, js.get("auth")), (401, True), p)
        for p in ("/api/settings", "/api/switch", "/api/update", "/api/config", "/api/backup/now", "/api/ev/doc?cand=a", "/api/backup/upload"):
            self.assertEqual(R("POST", p, {"x": 1})[0], 401, p)
        self.assertEqual(R("GET", "/")[0], 200)
        self.assertEqual(R("GET", "/app.js")[0], 200)
        self.assertEqual(R("GET", "/../bridge/auth.json")[0] == 200 and b"pbkdf2" in R("GET", "/../bridge/auth.json")[1], False)
        self.assertEqual(R("POST", "/api/auth/set", {"password": "Uebernahme-1"})[0], 401)
        self.assertEqual(R("POST", "/api/auth/pair/approve", {"code": "123456"})[0], 401)
        self.assertNotIn("devices", R("GET", "/api/auth/status")[1])
        # the login helper on this computer keeps working
        self.assertEqual(R("GET", "/api/homecom/helper")[0], 200)
        # signed in
        self.assertEqual(R("GET", "/api/health", cookie=me)[0], 200)
        s = R("GET", "/api/auth/status", cookie=me)[1]
        self.assertEqual([d["name"] for d in s["devices"]], ["iPhone"])
        tok = me.split("=", 1)[1]
        self.assertEqual(R("GET", "/api/health", headers={"Authorization": "Bearer " + tok})[0], 200)
        self.assertEqual(R("POST", "/api/auth/login", {"password": "falsch-falsch"})[0], 403)
        st, js, two, _ = R("POST", "/api/auth/login", {"password": PW})
        self.assertEqual(st, 200)
        # Apple TV: code on the screen, confirmed on the phone
        p = R("POST", "/api/auth/pair/start", {"name": "Apple TV"})[1]
        self.assertEqual(R("POST", "/api/auth/pair/poll", {"id": p["id"]})[1]["state"], "wait")
        self.assertEqual(R("POST", "/api/auth/pair/find", {"code": p["code"]}, cookie=me)[1]["name"], "Apple TV")
        self.assertTrue(R("POST", "/api/auth/pair/approve", {"code": p["code"], "name": "Wohnzimmer"}, cookie=me)[1]["ok"])
        js = R("POST", "/api/auth/pair/poll", {"id": p["id"], "want_cookie": True})[1]
        tv = f"{js['cookie']['name']}={js['cookie']['value']}"
        self.assertEqual(R("GET", "/api/tv", cookie=tv)[0], 200)
        # sign the TV out from the phone
        sid = next(d["id"] for d in R("GET", "/api/auth/status", cookie=me)[1]["devices"] if d["name"] == "Wohnzimmer")
        self.assertTrue(R("POST", "/api/auth/signout", {"id": sid}, cookie=me)[1]["ok"])
        self.assertEqual(R("GET", "/api/tv", cookie=tv)[0], 401)
        # settings survive, then download – change – restore
        self.assertEqual(R("POST", "/api/settings", {"settings": {"bhe_test": "vorher"}}, cookie=me)[0], 200)
        st, zipraw, *_ = R("GET", "/api/backup/file?name=" + name, cookie=me)
        self.assertEqual((st, zipraw[:2]), (200, b"PK"))
        for bad in ("../config.json", "..%2Fauth.json", "auth.json", "energie-sicherung-x.zip"):
            self.assertEqual(R("GET", "/api/backup/file?name=" + bad, cookie=me)[0], 404)
        self.assertFalse(R("POST", "/api/backup/config", {"dir": "/gibt/es/nicht"}, cookie=me)[1]["ok"])
        extra = os.path.join(self.d.name, "usb")
        os.mkdir(extra)
        self.assertTrue(R("POST", "/api/backup/config", {"dir": extra, "hour": 5}, cookie=me)[1]["ok"])
        for _ in range(100):
            b = R("GET", "/api/backup", cookie=me)[1]
            if not b["busy"] and b["state"].get("extra_ok_ts"):
                break
            time.sleep(0.1)
        self.assertTrue(any(c["extra"] for c in b["copies"]))
        self.assertTrue(b["same_disk"])
        self.assertEqual(json.load(open(self.cfg))["backup"]["hour"], 5)
        self.assertFalse(R("POST", "/api/backup/upload", raw=b"kein zip", cookie=me)[1]["ok"])
        js = R("POST", "/api/backup/upload", raw=zipraw, cookie=me)[1]
        self.assertTrue(js["ok"], js)
        time.sleep(3)
        self.wait_up()
        b = R("GET", "/api/backup", cookie=me)          # still signed in: the password is not part of the copy
        self.assertEqual(b[0], 200)
        self.assertTrue(b[1]["restored"]["ok"], b[1]["restored"])
        self.assertTrue(any(c["before"] for c in b[1]["copies"]))
        self.assertEqual(b[1]["hour"], 5)               # the second place belongs to this computer
        self.assertFalse([n for n in os.listdir(self.d.name) if n.startswith((".hochgeladen", ".wieder", "restore-pending"))])
        self.assertNotIn("vorher", json.dumps(R("GET", "/api/settings", cookie=me)[1]))
        # a forgotten password: new one in the terminal while the bridge runs
        r = subprocess.run([sys.executable, os.path.join(ROOT, "bridge", "shc_bridge.py"), "--config", self.cfg, "password"],
                           input="Vom-Terminal-1\n", capture_output=True, text=True, timeout=60)
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertEqual(R("GET", "/api/health", cookie=me)[0], 401)
        st, js, me, _ = R("POST", "/api/auth/login", {"password": "Vom-Terminal-1"})
        self.assertEqual(st, 200)
        # guessing
        for _ in range(6):
            st, js, *_ = R("POST", "/api/auth/login", {"password": "geraten-123"})
        self.assertEqual(st, 429)
        self.assertGreater(js["wait_s"], 0)
        self.assertEqual(R("GET", "/api/health", cookie=me)[0], 200)
        self.assertTrue(R("POST", "/api/auth/logout", {}, cookie=me)[1]["ok"])
        self.assertEqual(R("GET", "/api/health", cookie=me)[0], 401)


if __name__ == "__main__":
    unittest.main()
