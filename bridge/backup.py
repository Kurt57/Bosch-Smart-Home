"""Automatic safety copies of everything the bridge has collected.

One ZIP per copy: the database (a consistent snapshot, taken while the bridge
keeps running), config.json, the certificate for the Smart Home Controller and
the HomeKit pairing of the cameras – enough to continue on another computer.

* Every night into bridge/backups, and additionally into a folder of the
  user's choice (USB disk, NAS, a synced folder). A disk that is not plugged in
  is reported, never replaced by an empty folder of the same name.
* Each copy is opened and checked again before older ones are thinned out.
* Restoring happens at the start of the bridge, before the database is opened,
  and keeps a copy of the state it replaces.

The file contains the sign-ins (tokens) from config.json: treat it like a
password. The bridge's own password (auth.json) is deliberately not part of it.
Only the Python standard library is used.
"""
from __future__ import annotations

import hashlib
import json
import os
import re
import shutil
import sqlite3
import sys
import tempfile
import time
import zipfile
from datetime import datetime, timedelta

FORMAT = 1
PREFIX = "energie-sicherung-"
BEFORE = "vor-wiederherstellung"
NAME_RE = re.compile(r"energie-sicherung-(\d{8})-(\d{6})(-vor-wiederherstellung)?\.zip")
PENDING = "restore-pending.zip"
RESULT = "restore-result.json"
MAX_UPLOAD = 4 * 1024 ** 3
# name in the ZIP → where it belongs (relative to the folder of config.json);
# db/cert/key follow the paths in config.json
MEMBERS = ("energy.db", "config.json", "shc-client-cert.pem", "shc-client-key.pem", "camdata/homekit.yaml")
# renewed all the time and valid only once: the ones of the running installation win
ROTATING = ("homecom_refresh_token", "electrolux_refresh_token", "bmw_tokens")
KEEP_LOCAL = (3, 2, 0)          # newest per day / week / month
KEEP_EXTRA = (7, 4, 12)


class BackupError(Exception):
    """With a message for the user."""


def folder(cfg_path: str) -> str:
    return os.path.join(os.path.dirname(os.path.abspath(cfg_path)), "backups")


def file_name(ts: float, before: bool = False) -> str:
    return PREFIX + datetime.fromtimestamp(ts).strftime("%Y%m%d-%H%M%S") + (f"-{BEFORE}" if before else "") + ".zip"


def name_time(name: str) -> datetime | None:
    m = NAME_RE.fullmatch(name)
    try:
        return datetime.strptime(m.group(1) + m.group(2), "%Y%m%d%H%M%S") if m else None
    except ValueError:
        return None


def listing(d: str) -> list:
    """The copies in a folder, newest first."""
    out = []
    try:
        names = os.listdir(d)
    except OSError:
        return []
    for n in names:
        t = name_time(n)
        if not t:
            continue
        try:
            out.append({"name": n, "ts": int(t.timestamp()), "size": os.path.getsize(os.path.join(d, n)), "before": BEFORE in n})
        except OSError:
            continue
    return sorted(out, key=lambda x: (x["ts"], x["name"]), reverse=True)


def to_keep(names: list, keep: tuple) -> set:
    """Which copies stay: the newest of each of the last `days` days, `weeks`
    weeks and `months` months that have one, and the two newest that were made
    before a restore."""
    days, weeks, months = keep
    items = sorted(((name_time(n), n) for n in names if name_time(n)), reverse=True)
    normal = [(t, n) for t, n in items if BEFORE not in n]
    out = {n for t, n in [x for x in items if BEFORE in x[1]][:2]}
    if normal:
        out.add(normal[0][1])
    for limit, key in ((days, lambda t: t.date()), (weeks, lambda t: tuple(t.isocalendar())[:2]), (months, lambda t: (t.year, t.month))):
        seen = {}
        for t, n in normal:
            seen.setdefault(key(t), n)
        out |= set(list(seen.values())[:limit])
    return out


def thin_out(d: str, keep: tuple) -> int:
    names = [x["name"] for x in listing(d)]
    stay, gone = to_keep(names, keep), 0
    for n in names:
        if n not in stay:
            try:
                os.unlink(os.path.join(d, n))
                gone += 1
            except OSError:
                pass
    return gone


def snapshot_db(db_path: str, dest: str, conn=None, lock=None, pages: int = 2000):
    """A consistent copy of the database. With the bridge's own connection and
    lock it goes in small steps, and the bridge keeps working in between."""
    out = sqlite3.connect(dest)
    own = None
    try:
        if conn is not None and lock is not None:
            def step(_status, remaining, _total):
                if remaining:
                    lock.release()
                    time.sleep(0.004)
                    lock.acquire()
            with lock:
                conn.backup(out, pages=pages, progress=step, sleep=0)
        else:
            own = sqlite3.connect(f"file:{_uri(db_path)}?mode=ro", uri=True, timeout=30)
            own.backup(out)
    finally:
        out.close()
        if own is not None:
            own.close()


def _uri(p: str) -> str:
    return os.path.abspath(p).replace("%", "%25").replace("?", "%3f").replace("#", "%23")


def check_db(path: str):
    try:
        c = sqlite3.connect(f"file:{_uri(path)}?mode=ro", uri=True)
        try:
            ok = c.execute("PRAGMA quick_check(1)").fetchone()[0]
            tables = {r[0] for r in c.execute("SELECT name FROM sqlite_master WHERE type='table'")}
        finally:
            c.close()
    except sqlite3.Error as exc:
        raise BackupError(f"Die Datenbank ist nicht lesbar ({exc}).") from exc
    if ok != "ok":
        raise BackupError(f"Die Datenbank ist beschädigt ({ok}).")
    if not {"kv", "devices"} <= tables:
        raise BackupError("Das ist keine Datenbank dieser Bridge.")


def _sha(path: str) -> str:
    h = hashlib.sha256()
    with open(path, "rb") as fh:
        for b in iter(lambda: fh.read(1 << 20), b""):
            h.update(b)
    return h.hexdigest()


def _paths(cfg_path: str, cfg: dict) -> dict:
    base = os.path.dirname(os.path.abspath(cfg_path))
    return {"energy.db": cfg["db"], "config.json": cfg_path, "shc-client-cert.pem": cfg["cert"],
            "shc-client-key.pem": cfg["key"], "camdata/homekit.yaml": os.path.join(base, "camdata", "homekit.yaml")}


def _need(size: int) -> int:
    return size + (64 << 20)


def create(cfg_path: str, cfg: dict, conn=None, lock=None, version: str = "", now: float | None = None,
           before: bool = False, dest: str | None = None) -> str:
    """Writes one copy into `dest` (default: bridge/backups); returns its path."""
    now = time.time() if now is None else now
    dest = dest or folder(cfg_path)
    os.makedirs(dest, mode=0o700, exist_ok=True)
    src = _paths(cfg_path, cfg)
    if not os.path.exists(src["energy.db"]):
        raise BackupError("Es gibt noch keine Datenbank zum Sichern.")
    size = os.path.getsize(src["energy.db"])
    if shutil.disk_usage(dest).free < _need(int(size * 1.6)):
        raise BackupError(f"Zu wenig Platz: Die Sicherung braucht vorübergehend etwa {int(size * 1.6 / 1e6) + 64} MB.")
    for n in os.listdir(dest):                          # left over from a run that was cut off
        p = os.path.join(dest, n)
        if n.startswith(".sicherung-") and os.path.isdir(p) and time.time() - os.path.getmtime(p) > 86400:
            shutil.rmtree(p, ignore_errors=True)
    final = os.path.join(dest, file_name(now, before))
    tmpd = tempfile.mkdtemp(prefix=".sicherung-", dir=dest)
    try:
        snap = os.path.join(tmpd, "energy.db")
        snapshot_db(src["energy.db"], snap, conn, lock)
        check_db(snap)
        files = {n: (snap if n == "energy.db" else p) for n, p in src.items() if n == "energy.db" or os.path.isfile(p)}
        part = os.path.join(tmpd, "part.zip")
        fd = os.open(part, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)      # tokens inside: only for this user
        info = {"format": FORMAT, "app": "energie-bridge", "version": version, "created": int(now), "files": {}}
        with open(fd, "wb") as fh, zipfile.ZipFile(fh, "w", zipfile.ZIP_DEFLATED, allowZip64=True, compresslevel=5) as z:
            for n, p in files.items():
                if n != "energy.db":
                    with open(p, "rb") as f:
                        data = f.read()
                    info["files"][n] = {"size": len(data), "sha256": hashlib.sha256(data).hexdigest()}
                    z.writestr(n, data)
                else:
                    info["files"][n] = {"size": os.path.getsize(p), "sha256": _sha(p)}
                    z.write(p, n)
            z.writestr("info.json", json.dumps(info, ensure_ascii=False, indent=1))
        with open(part, "rb") as fh:
            try:
                os.fsync(fh.fileno())
            except OSError:
                pass
        inspect(part, deep=True)
        os.replace(part, final)
    finally:
        shutil.rmtree(tmpd, ignore_errors=True)
    return final


def inspect(path: str, deep: bool = False) -> dict:
    """The info of a copy; raises BackupError if it is not one or damaged."""
    try:
        with zipfile.ZipFile(path) as z:
            names = z.namelist()
            if "info.json" not in names or z.getinfo("info.json").file_size > 100_000:
                raise BackupError("Das ist keine Sicherung dieser Bridge.")
            info = json.loads(z.read("info.json"))
            files = info.get("files") if isinstance(info, dict) else None
            if not isinstance(files, dict) or info.get("app") != "energie-bridge" or "energy.db" not in files:
                raise BackupError("Das ist keine Sicherung dieser Bridge.")
            if not isinstance(info.get("format"), int) or info["format"] > FORMAT:
                raise BackupError("Die Sicherung stammt von einer neueren Version – bitte zuerst die Bridge aktualisieren.")
            if set(files) - set(MEMBERS) or set(names) != set(files) | {"info.json"} or len(names) != len(set(names)):
                raise BackupError("Die Sicherung enthält unerwartete Dateien.")
            for n, f in files.items():
                if z.getinfo(n).file_size != f.get("size"):
                    raise BackupError("Die Sicherung ist unvollständig.")
            if deep:
                for n, f in files.items():
                    h = hashlib.sha256()
                    with z.open(n) as fh:
                        for b in iter(lambda: fh.read(1 << 20), b""):
                            h.update(b)
                    if h.hexdigest() != f.get("sha256"):
                        raise BackupError("Die Sicherung ist beschädigt (Prüfsumme stimmt nicht).")
            return info
    except (zipfile.BadZipFile, zipfile.LargeZipFile, OSError, EOFError, ValueError, KeyError, AttributeError,
            NotImplementedError, RuntimeError) as exc:
        raise BackupError("Die Datei ist keine lesbare Sicherung.") from exc
    except Exception as exc:
        if isinstance(exc, BackupError):
            raise
        raise BackupError("Die Datei ist beschädigt.") from exc     # zlib.error


# --------------------------------------------------------------------------- #
# The second place (USB disk, NAS …)
# --------------------------------------------------------------------------- #
def drives() -> list:
    """Folders of disks that are plugged in right now, to choose from."""
    out = []
    if sys.platform == "darwin":
        roots = ["/Volumes"]
    else:
        user = os.path.basename(os.path.expanduser("~"))
        roots = [f"/media/{user}", f"/run/media/{user}", "/mnt", "/media"]
    for r in roots:
        try:
            names = sorted(os.listdir(r))
        except OSError:
            continue
        for n in names:
            p = os.path.join(r, n)
            if n.startswith(".") or p in out or os.path.realpath(p) == "/" or not os.path.ismount(p):
                continue
            if os.access(p, os.W_OK):
                out.append(p)
    return out[:12]


def _mount_of(p: str) -> str:
    p = os.path.realpath(p)
    while not os.path.ismount(p):
        p = os.path.dirname(p)
    return p


def check_dir(path: str, cfg_path: str) -> str:
    """The folder as an absolute path, if copies can be written there."""
    p = os.path.expanduser(str(path or "").strip())
    if not p or len(p) > 500 or "\0" in p:
        raise BackupError("Bitte einen Ordner angeben.")
    if not os.path.isabs(p):
        raise BackupError("Bitte den vollständigen Pfad angeben, er beginnt mit „/“ (z. B. /Volumes/USB-Platte).")
    p = os.path.normpath(p)
    if not os.path.isdir(p):
        raise BackupError("Diesen Ordner gibt es auf dem Rechner der Bridge nicht – ist die Festplatte angeschlossen?")
    if os.path.realpath(p) == os.path.realpath(folder(cfg_path)):
        raise BackupError("Dort liegt schon die erste Sicherung – bitte einen anderen Ort nehmen.")
    try:
        with tempfile.NamedTemporaryFile(prefix=".sicherung-test-", dir=p):
            pass
    except OSError as exc:
        raise BackupError(f"In diesen Ordner darf die Bridge nicht schreiben ({exc.strerror or exc}).") from exc
    return p


def same_disk(path: str, cfg_path: str) -> bool:
    try:
        return os.stat(path).st_dev == os.stat(os.path.dirname(os.path.abspath(cfg_path))).st_dev
    except OSError:
        return False


def copy_to(path: str, extra: str, mount: str | None):
    """Copies a finished backup to the second place and checks it there."""
    if not os.path.isdir(extra) or (mount and mount != "/" and _mount_of(extra) != mount):
        raise BackupError(f"„{extra}“ ist nicht erreichbar – ist die Festplatte angeschlossen?")
    if shutil.disk_usage(extra).free < _need(os.path.getsize(path)):
        raise BackupError(f"„{extra}“ ist voll.")
    dst = os.path.join(extra, os.path.basename(path))
    tmp = os.path.join(extra, ".teil-" + os.path.basename(path))
    try:
        try:
            shutil.copyfile(path, tmp)
            try:
                os.chmod(tmp, 0o600)
            except OSError:
                pass                                    # FAT/exFAT knows no permissions
            if _sha(tmp) != _sha(path):
                raise BackupError(f"Die Kopie auf „{extra}“ ist fehlerhaft.")
            os.replace(tmp, dst)
        except OSError as exc:
            raise BackupError(f"Kopieren nach „{extra}“ ging nicht ({exc.strerror or exc}).") from exc
    finally:
        try:
            os.unlink(tmp)
        except OSError:
            pass
    return dst


def due(last_ok: float | None, hour: int, now: float) -> bool:
    """Once a night at `hour`; a night that was missed (computer off) is made up for."""
    n = datetime.fromtimestamp(now)
    slot = n.replace(hour=hour, minute=0, second=0, microsecond=0)
    if slot > n:
        slot -= timedelta(days=1)
    return not last_ok or last_ok < slot.timestamp()


# --------------------------------------------------------------------------- #
# Restore
# --------------------------------------------------------------------------- #
def stage(src: str, cfg_path: str) -> dict:
    """Checks a copy and puts it in place for the next start."""
    info = inspect(src, deep=True)
    base = os.path.dirname(os.path.abspath(cfg_path))
    dst = os.path.join(base, PENDING)
    if shutil.disk_usage(base).free < _need(os.path.getsize(src) + 2 * info["files"]["energy.db"]["size"]):
        raise BackupError("Zu wenig Platz zum Wiederherstellen.")
    if os.path.abspath(src) != dst:
        tmp = dst + ".tmp"
        fd = os.open(tmp, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
        with open(src, "rb") as a, open(fd, "wb") as b:
            shutil.copyfileobj(a, b, 1 << 20)
        os.replace(tmp, dst)
    return info


def merge_config(old: dict, new: dict, paths: dict) -> dict:
    """The restored settings on this computer: its own file locations, and the
    sign-ins that are renewed all the time stay the current ones."""
    out = dict(new)
    out.update(paths)
    for k in ROTATING:
        if old.get(k):
            out[k] = old[k]
            if k == "homecom_refresh_token" and old.get("homecom_gateway"):
                out["homecom_gateway"] = old["homecom_gateway"]
            if k == "electrolux_refresh_token" and old.get("electrolux_api_key"):
                out["electrolux_api_key"] = old["electrolux_api_key"]
            if k == "bmw_tokens":
                for b in ("bmw_client_id", "bmw_vin", "bmw_container", "bmw_container_keys"):
                    if old.get(b):
                        out[b] = old[b]
    # the second place belongs to this computer, not to the one the copy is from
    if isinstance(old.get("backup"), dict):
        out["backup"] = old["backup"]
    elif isinstance(out.get("backup"), dict) and not os.path.isdir(str(out["backup"].get("dir") or "")):
        out["backup"] = {k: v for k, v in out["backup"].items() if k not in ("dir", "mount")}
    return out


def apply(cfg_path: str, cfg: dict, now: float | None = None, version: str = "") -> dict | None:
    """Called at the start, before the database is opened: restores a staged
    copy. Returns the result for the app, or None when nothing was waiting."""
    base = os.path.dirname(os.path.abspath(cfg_path))
    pending = os.path.join(base, PENDING)
    if not os.path.exists(pending):
        return None
    now = time.time() if now is None else now
    res = {"ts": int(now), "ok": False}
    tmpd = None
    try:
        info = inspect(pending, deep=True)
        res["created"] = info.get("created")
        dst = _paths(cfg_path, cfg)
        if os.path.exists(cfg["db"]):
            try:
                res["before"] = os.path.basename(create(cfg_path, cfg, version=version, now=now, before=True))
            except BackupError as exc:
                # a damaged database is a reason to restore, not to refuse – set it aside
                aside = f"{cfg['db']}.defekt-{datetime.fromtimestamp(now):%Y%m%d-%H%M%S}"
                shutil.copyfile(cfg["db"], aside)
                res["before"] = os.path.basename(aside)
                res["note"] = str(exc)
        tmpd = tempfile.mkdtemp(prefix=".wiederherstellung-", dir=base)
        with zipfile.ZipFile(pending) as z:
            for n in info["files"]:
                p = os.path.join(tmpd, n.replace("/", "_"))
                fd = os.open(p, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
                with z.open(n) as a, open(fd, "wb") as b:
                    shutil.copyfileobj(a, b, 1 << 20)
        check_db(os.path.join(tmpd, "energy.db"))
        newcfg = None
        if "config.json" in info["files"]:
            with open(os.path.join(tmpd, "config.json"), encoding="utf-8") as fh:
                newcfg = json.load(fh)
            if not isinstance(newcfg, dict):
                raise BackupError("Die Einstellungen in der Sicherung sind nicht lesbar.")
            old = {}
            try:
                with open(cfg_path, encoding="utf-8") as fh:
                    old = json.load(fh)
            except (OSError, ValueError):
                pass
            newcfg = merge_config(old if isinstance(old, dict) else {}, newcfg, {k: cfg[k] for k in ("db", "cert", "key")})
            with open(os.path.join(tmpd, "config.json"), "w", encoding="utf-8") as fh:
                json.dump(newcfg, fh, indent=2, ensure_ascii=False)
        # everything is checked and ready: now swap the files, the database last
        for n in sorted(info["files"], key=lambda n: n == "energy.db"):
            target = dst[n]
            os.makedirs(os.path.dirname(os.path.abspath(target)), exist_ok=True)
            if n == "energy.db":
                for ext in ("-journal", "-wal", "-shm"):
                    try:
                        os.unlink(target + ext)
                    except FileNotFoundError:
                        pass
            _move(os.path.join(tmpd, n.replace("/", "_")), target)
        res["ok"] = True
        os.unlink(pending)
    except (BackupError, OSError, ValueError, sqlite3.Error, zipfile.BadZipFile) as exc:
        res["error"] = str(exc)
        try:                                            # never try the same broken file at every start
            os.replace(pending, pending + ".fehler")
        except OSError:
            pass
    finally:
        if tmpd:
            shutil.rmtree(tmpd, ignore_errors=True)
    try:
        with open(os.path.join(base, RESULT), "w", encoding="utf-8") as fh:
            json.dump(res, fh, ensure_ascii=False)
    except OSError:
        pass
    return res


def _move(src: str, dst: str):
    tmp = f"{dst}.neu"
    shutil.copyfile(src, tmp) if os.stat(src).st_dev != os.stat(os.path.dirname(os.path.abspath(dst))).st_dev else os.replace(src, tmp)
    os.chmod(tmp, 0o600)
    os.replace(tmp, dst)


def last_result(cfg_path: str) -> dict | None:
    try:
        with open(os.path.join(os.path.dirname(os.path.abspath(cfg_path)), RESULT), encoding="utf-8") as fh:
            d = json.load(fh)
        return d if isinstance(d, dict) else None
    except (OSError, ValueError):
        return None
