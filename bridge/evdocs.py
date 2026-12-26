#!/usr/bin/env python3
"""E-Auto-Angebote: hochgeladene Dokumente prüfen und ihren Text lesen –
nur Standardbibliothek, alles bleibt auf diesem Rechner.

* ``doc_kind()``  erkennt PDF/PNG/JPEG/WebP/HEIC/GIF an den ersten Bytes – der
  Dateiname oder der vom Browser gemeldete Typ zählen nicht.
* ``pdf_text()``  liest den eingebetteten Text eines PDFs (Flate-komprimierte
  Inhalte, Objekt-Streams, Schriften mit ToUnicode-Tabelle oder WinAnsi/
  Differences). Text wird nach seiner Position auf der Seite zu Zeilen
  zusammengesetzt, damit „Monatliche Rate … 299,00 €“ auf einer Zeile landet.
  Verschlüsselte PDFs und reine Scans liefern keinen Text.
* ``scan()``      auf dem Mac: PDFKit (eingebetteter Text) + Vision (Texterkennung
  in Screenshots und gescannten Seiten) über ein kleines Swift-Programm
  (``ev_textscan.swift``), das beim ersten Aufruf übersetzt wird. Rein lokal –
  kein Cloud-Dienst.
"""

from __future__ import annotations

import base64
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import threading
import zlib

MAX_FILE = 15 * 1024 * 1024        # one upload
MAX_DECOMP = 64 * 1024 * 1024      # all decompressed streams of one PDF
MAX_STREAM = 16 * 1024 * 1024      # one decompressed stream
MAX_TEXT = 200_000                 # characters kept per document
MAX_PAGES = 80

HERE = os.path.dirname(os.path.abspath(__file__))
SWIFT_SRC = os.path.join(HERE, "ev_textscan.swift")


# --------------------------------------------------------------------------- #
# file type by magic bytes
# --------------------------------------------------------------------------- #
_HEIF_BRANDS = {b"heic", b"heix", b"hevc", b"hevx", b"heim", b"heis", b"mif1", b"msf1"}


def doc_kind(data: bytes) -> tuple[str, str] | None:
    """(MIME type, file extension) of an accepted document, else None."""
    if not data:
        return None
    head = data[:1024]
    if b"%PDF-" in head:
        return "application/pdf", ".pdf"
    if data.startswith(b"\x89PNG\r\n\x1a\n"):
        return "image/png", ".png"
    if data.startswith(b"\xff\xd8\xff"):
        return "image/jpeg", ".jpg"
    if data[:4] == b"RIFF" and data[8:12] == b"WEBP":
        return "image/webp", ".webp"
    if data[:6] in (b"GIF87a", b"GIF89a"):
        return "image/gif", ".gif"
    if data[4:8] == b"ftyp":
        brand = data[8:12]
        compat = {data[i:i + 4] for i in range(16, min(len(data), 64), 4)}
        if brand in _HEIF_BRANDS or compat & _HEIF_BRANDS:
            return "image/heic", ".heic"
        if brand in (b"avif", b"avis"):
            return "image/avif", ".avif"
    return None


def clean_name(name: str, ext: str = "") -> str:
    """A display file name: no path, no control characters, ≤ 120 chars."""
    n = (name or "").replace("\\", "/").split("/")[-1]
    n = "".join(ch for ch in n if ch >= " " and ch not in "\x7f<>\"")
    n = re.sub(r"\s+", " ", n).strip(" .")[:120]
    if not n:
        n = "Dokument" + ext
    return n


# --------------------------------------------------------------------------- #
# a small PDF object parser
# --------------------------------------------------------------------------- #
class Name(str):
    """A PDF name (/Foo) – a str, so comparisons with plain strings work."""


class Kw(str):
    """A bare keyword / content-stream operator (BT, Tj, true …)."""


class Ref(tuple):
    """An indirect reference (num, gen)."""
    __slots__ = ()

    def __new__(cls, num, gen=0):
        return tuple.__new__(cls, (num, gen))


_WS = frozenset(b" \t\r\n\f\x00")
_DELIM = frozenset(b"()<>[]{}/%")
_REF_RE = re.compile(rb"\s+(\d+)\s+R(?![A-Za-z0-9])")
_NUM_RE = re.compile(rb"[+-]?(?:\d+\.?\d*|\.\d+)")
_KW_RE = re.compile(rb"[A-Za-z][A-Za-z0-9*]*|'|\"")


class _P:
    __slots__ = ("b", "i", "n")

    def __init__(self, buf: bytes, pos: int = 0):
        self.b, self.i, self.n = buf, pos, len(buf)

    def ws(self):
        b, i, n = self.b, self.i, self.n
        while i < n:
            c = b[i]
            if c in _WS:
                i += 1
            elif c == 0x25:                                   # % comment
                while i < n and b[i] not in (0x0A, 0x0D):
                    i += 1
            else:
                break
        self.i = i

    def value(self, depth: int = 0):
        if depth > 48:
            raise ValueError("zu tief verschachtelt")
        self.ws()
        b, i = self.b, self.i
        if i >= self.n:
            raise ValueError("Ende")
        c = b[i]
        if c == 0x3C:                                         # <
            if b[i + 1:i + 2] == b"<":
                self.i = i + 2
                d = {}
                while True:
                    self.ws()
                    if self.i >= self.n:
                        raise ValueError("Ende im Dictionary")
                    if self.b[self.i:self.i + 2] == b">>":
                        self.i += 2
                        return d
                    k = self.value(depth + 1)
                    v = self.value(depth + 1)
                    if isinstance(k, Name):
                        d[str(k)] = v
            return self._hex()
        if c == 0x5B:                                         # [
            self.i = i + 1
            arr = []
            while True:
                self.ws()
                if self.i >= self.n:
                    raise ValueError("Ende im Array")
                if self.b[self.i] == 0x5D:
                    self.i += 1
                    return arr
                arr.append(self.value(depth + 1))
        if c == 0x28:
            return self._lit()
        if c == 0x2F:
            return self._name()
        if c in b"+-.0123456789":
            m = _NUM_RE.match(b, i)
            if not m:
                self.i = i + 1
                return None
            self.i = m.end()
            t = m.group(0)
            if b"." in t:
                try:
                    return float(t)
                except ValueError:
                    return 0.0
            v = int(t)
            if v >= 0:
                r = _REF_RE.match(b, self.i)
                if r:
                    self.i = r.end()
                    return Ref(v, int(r.group(1)))
            return v
        if c in (0x3E, 0x5D, 0x29, 0x7B, 0x7D):               # stray closer
            self.i = i + 1
            return None
        m = _KW_RE.match(b, i)
        if not m:
            self.i = i + 1
            return None
        self.i = m.end()
        w = m.group(0)
        if w == b"true":
            return True
        if w == b"false":
            return False
        if w == b"null":
            return None
        return Kw(w.decode("latin-1"))

    def _hex(self) -> bytes:
        j = self.b.find(b">", self.i + 1)
        if j < 0:
            j = self.n
        raw = re.sub(rb"[^0-9A-Fa-f]", b"", self.b[self.i + 1:j])
        self.i = j + 1
        if len(raw) % 2:
            raw += b"0"
        return bytes.fromhex(raw.decode("ascii"))

    def _lit(self) -> bytes:
        b, i, n = self.b, self.i + 1, self.n
        out = bytearray()
        depth = 1
        while i < n:
            c = b[i]
            if c == 0x5C:                                     # backslash escape
                i += 1
                if i >= n:
                    break
                c = b[i]
                esc = {0x6E: 10, 0x72: 13, 0x74: 9, 0x62: 8, 0x66: 12}.get(c)
                if esc is not None:
                    out.append(esc)
                    i += 1
                elif 0x30 <= c <= 0x37:
                    v, j = 0, i
                    while j < n and j < i + 3 and 0x30 <= b[j] <= 0x37:
                        v = v * 8 + (b[j] - 0x30)
                        j += 1
                    out.append(v & 0xFF)
                    i = j
                elif c == 0x0D:                               # line continuation
                    i += 1
                    if i < n and b[i] == 0x0A:
                        i += 1
                elif c == 0x0A:
                    i += 1
                else:
                    out.append(c)
                    i += 1
                continue
            if c == 0x28:
                depth += 1
            elif c == 0x29:
                depth -= 1
                if depth == 0:
                    i += 1
                    break
            out.append(c)
            i += 1
        self.i = i
        return bytes(out)

    def _name(self) -> Name:
        b, i, n = self.b, self.i + 1, self.n
        j = i
        while j < n and b[j] not in _WS and b[j] not in _DELIM:
            j += 1
        raw = b[i:j]
        self.i = j
        if b"#" in raw:
            raw = re.sub(rb"#([0-9A-Fa-f]{2})", lambda m: bytes([int(m.group(1), 16)]), raw)
        return Name(raw.decode("latin-1"))


# --------------------------------------------------------------------------- #
# glyph names → characters (the part of the Adobe Glyph List an offer needs)
# --------------------------------------------------------------------------- #
_GLYPH = {
    "space": " ", "exclam": "!", "quotedbl": '"', "numbersign": "#", "dollar": "$", "percent": "%",
    "ampersand": "&", "quotesingle": "'", "quoteright": "’", "quoteleft": "‘", "parenleft": "(",
    "parenright": ")", "asterisk": "*", "plus": "+", "comma": ",", "hyphen": "-", "minus": "−",
    "period": ".", "slash": "/", "zero": "0", "one": "1", "two": "2", "three": "3", "four": "4",
    "five": "5", "six": "6", "seven": "7", "eight": "8", "nine": "9", "colon": ":",
    "semicolon": ";", "less": "<", "equal": "=", "greater": ">", "question": "?", "at": "@",
    "bracketleft": "[", "backslash": "\\", "bracketright": "]", "asciicircum": "^",
    "underscore": "_", "grave": "`", "braceleft": "{", "bar": "|", "braceright": "}",
    "asciitilde": "~", "Adieresis": "Ä", "Odieresis": "Ö", "Udieresis": "Ü", "adieresis": "ä",
    "odieresis": "ö", "udieresis": "ü", "germandbls": "ß", "Euro": "€", "euro": "€",
    "endash": "–", "emdash": "—", "quotedblleft": "“", "quotedblright": "”",
    "quotedblbase": "„", "quotesinglbase": "‚", "bullet": "•", "section": "§", "degree": "°",
    "ellipsis": "…", "multiply": "×", "periodcentered": "·", "nbspace": " ",
    "nonbreakingspace": " ", "registered": "®", "copyright": "©", "trademark": "™",
    "guillemotleft": "«", "guillemotright": "»", "sterling": "£", "cent": "¢", "mu": "µ",
    "twosuperior": "²", "threesuperior": "³", "onehalf": "½", "onequarter": "¼",
    "threequarters": "¾", "eacute": "é", "egrave": "è", "aacute": "á", "agrave": "à",
    "ccedilla": "ç", "Eacute": "É", "ecircumflex": "ê", "acircumflex": "â", "ocircumflex": "ô",
    "fi": "fi", "fl": "fl", "ff": "ff", "ffi": "ffi", "ffl": "ffl", "dagger": "†", "plusminus": "±",
    "paragraph": "¶", "ordfeminine": "ª", "ordmasculine": "º", "exclamdown": "¡",
    "questiondown": "¿", "currency": "¤", "brokenbar": "¦", "dieresis": "¨", "macron": "¯",
    "acute": "´", "cedilla": "¸", "logicalnot": "¬", "softhyphen": "­", "yen": "¥",
}


def _glyph_char(name: str) -> str:
    if name in _GLYPH:
        return _GLYPH[name]
    if len(name) == 1:
        return name
    m = re.fullmatch(r"uni([0-9A-Fa-f]{4})+", name)
    if m:
        hx = name[3:]
        try:
            return "".join(chr(int(hx[k:k + 4], 16)) for k in range(0, len(hx), 4))
        except ValueError:
            return ""
    m = re.fullmatch(r"u([0-9A-Fa-f]{4,6})", name)
    if m:
        try:
            return chr(int(m.group(1), 16))
        except ValueError:
            return ""
    base = name.split(".")[0].split("_")[0]
    if base != name and base:
        return _glyph_char(base)
    return ""


_WINANSI = [bytes([c]).decode("cp1252", "replace") if c >= 32 else " " for c in range(256)]
_MACROMAN = [bytes([c]).decode("mac_roman", "replace") if c >= 32 else " " for c in range(256)]


# --------------------------------------------------------------------------- #
# the document
# --------------------------------------------------------------------------- #
_OBJ_RE = re.compile(rb"(?<![0-9])(\d{1,8})\s+(\d{1,5})\s+obj(?![A-Za-z])")


class _Budget(Exception):
    pass


class _Doc:
    def __init__(self, data: bytes):
        self.data = data
        self.objs: dict[int, list] = {}          # num -> [value, stream_start|None]
        self.left = MAX_DECOMP
        self._streams: dict[int, bytes | None] = {}
        self.fonts: dict = {}
        self._scan()

    # -- objects ------------------------------------------------------------ #
    def _scan(self):
        data = self.data
        for m in _OBJ_RE.finditer(data):
            num = int(m.group(1))
            p = _P(data, m.end())
            try:
                v = p.value()
            except (ValueError, IndexError, RecursionError):
                continue
            start = None
            if isinstance(v, dict):
                p.ws()
                if data.startswith(b"stream", p.i):
                    j = p.i + 6
                    if data[j:j + 2] == b"\r\n":
                        j += 2
                    elif data[j:j + 1] in (b"\n", b"\r"):
                        j += 1
                    start = j
            self.objs[num] = [v, start]
        # objects inside compressed object streams (PDF 1.5+)
        for num, (v, start) in list(self.objs.items()):
            if start is None or not isinstance(v, dict) or v.get("Type") != "ObjStm":
                continue
            s = self.stream(num)
            if not s:
                continue
            try:
                n_obj, first = int(v.get("N") or 0), int(v.get("First") or 0)
                hp = _P(s, 0)
                pairs = []
                for _ in range(min(n_obj, 100000)):
                    on, off = hp.value(), hp.value()
                    if isinstance(on, int) and isinstance(off, int):
                        pairs.append((on, off))
                for on, off in pairs:
                    if on in self.objs:
                        continue
                    try:
                        self.objs[on] = [_P(s, first + off).value(), None]
                    except (ValueError, IndexError, RecursionError):
                        pass
            except (ValueError, TypeError, IndexError):
                continue

    def get(self, x, depth: int = 0):
        while isinstance(x, Ref) and depth < 24:
            o = self.objs.get(x[0])
            x = o[0] if o else None
            depth += 1
        return x

    def stream_of(self, ref) -> bytes | None:
        """Decoded stream data of a reference (or None)."""
        if isinstance(ref, Ref):
            return self.stream(ref[0])
        return None

    def stream(self, num: int) -> bytes | None:
        if num in self._streams:
            return self._streams[num]
        o = self.objs.get(num)
        out = None
        if o and o[1] is not None and isinstance(o[0], dict):
            try:
                out = self._decode(self._raw(o[1], o[0]), o[0])
            except _Budget:
                out = None
        self._streams[num] = out
        return out

    def _raw(self, start: int, d: dict) -> bytes:
        data = self.data
        ln = self.get(d.get("Length"))
        if isinstance(ln, int) and 0 <= ln <= len(data) - start:
            k = start + ln
            while k < len(data) and data[k] in _WS:
                k += 1
            if data.startswith(b"endstream", k):
                return data[start:start + ln]
        k = data.find(b"endstream", start)
        if k < 0:
            return data[start:]
        if data[k - 2:k] == b"\r\n":
            k -= 2
        elif data[k - 1:k] in (b"\n", b"\r"):
            k -= 1
        return data[start:k]

    def _decode(self, raw: bytes, d: dict) -> bytes | None:
        f = self.get(d.get("Filter"))
        filters = f if isinstance(f, list) else ([f] if f else [])
        parms = self.get(d.get("DecodeParms"))
        out = raw
        for k, name in enumerate(filters):
            name = str(self.get(name) or "")
            if name in ("FlateDecode", "Fl"):
                out = self._inflate(out)
                pr = parms[k] if isinstance(parms, list) and k < len(parms) else parms
                pr = self.get(pr)
                if isinstance(pr, dict) and int(pr.get("Predictor") or 1) > 1:
                    return None                      # xref/image data – not text
            elif name in ("ASCIIHexDecode", "AHx"):
                hx = re.sub(rb"[^0-9A-Fa-f]", b"", out.split(b">")[0])
                out = bytes.fromhex((hx + (b"0" if len(hx) % 2 else b"")).decode("ascii"))
            elif name in ("ASCII85Decode", "A85"):
                s = re.sub(rb"\s", b"", out)
                if s.startswith(b"<~"):
                    s = s[2:]
                s = s.split(b"~>")[0]
                try:
                    out = base64.a85decode(s)
                except ValueError:
                    return None
            else:
                return None                          # images, LZW, encryption …
        return out

    def _inflate(self, raw: bytes) -> bytes:
        lim = min(MAX_STREAM, self.left)
        if lim <= 0:
            raise _Budget()
        d = zlib.decompressobj()
        out = b""
        try:
            out = d.decompress(raw, lim)
        except zlib.error:
            # a damaged stream: keep the part that decodes
            d = zlib.decompressobj()
            parts, got = [], 0
            try:
                for k in range(0, len(raw), 2048):
                    chunk = d.decompress(raw[k:k + 2048], max(1, lim - got))
                    parts.append(chunk)
                    got += len(chunk)
                    if got >= lim:
                        break
            except zlib.error:
                pass
            out = b"".join(parts)
        self.left -= len(out)
        return out

    # -- fonts --------------------------------------------------------------- #
    def font(self, res: dict, name) -> "_Font | None":
        fonts = self.get((res or {}).get("Font")) if isinstance(res, dict) else None
        if not isinstance(fonts, dict):
            return None
        ref = fonts.get(str(name))
        key = ref if isinstance(ref, Ref) else ("inline", id(ref))
        if key in self.fonts:
            return self.fonts[key]
        fd = self.get(ref)
        f = _Font(self, fd) if isinstance(fd, dict) else None
        self.fonts[key] = f
        return f

    # -- pages --------------------------------------------------------------- #
    def pages(self) -> list[tuple[dict, dict]]:
        root = None
        for num in sorted(self.objs):
            v = self.objs[num][0]
            if isinstance(v, dict) and v.get("Type") == "Catalog":
                root = v
        out: list[tuple[dict, dict]] = []
        seen: set = set()

        def walk(node, inh, depth):
            if len(out) >= MAX_PAGES or depth > 32:
                return
            if isinstance(node, Ref):
                if node[0] in seen:
                    return
                seen.add(node[0])
            nd = self.get(node)
            if not isinstance(nd, dict):
                return
            res = nd.get("Resources", inh)
            kids = self.get(nd.get("Kids"))
            if nd.get("Type") == "Pages" or isinstance(kids, list):
                for k in kids or []:
                    walk(k, res, depth + 1)
            else:
                out.append((nd, res))

        if isinstance(root, dict):
            walk(root.get("Pages"), None, 0)
        if not out:
            for num in sorted(self.objs):
                v = self.objs[num][0]
                if isinstance(v, dict) and v.get("Type") == "Page":
                    out.append((v, v.get("Resources")))
                    if len(out) >= MAX_PAGES:
                        break
        return out


class _Font:
    def __init__(self, doc: _Doc, d: dict):
        self.cmap: dict[int, str] | None = None
        self.two = str(doc.get(d.get("Subtype")) or "") == "Type0"
        self.enc = None
        tu = d.get("ToUnicode")
        if isinstance(tu, Ref):
            s = doc.stream_of(tu)
            if s:
                self._cmap(s)
        enc = doc.get(d.get("Encoding"))
        if not self.two:
            table = list(_WINANSI)
            diffs = None
            if isinstance(enc, Name) or isinstance(enc, str):
                if str(enc) == "MacRomanEncoding":
                    table = list(_MACROMAN)
            elif isinstance(enc, dict):
                if str(enc.get("BaseEncoding") or "") == "MacRomanEncoding":
                    table = list(_MACROMAN)
                diffs = doc.get(enc.get("Differences"))
            if isinstance(diffs, list):
                code = 0
                for item in diffs:
                    item = doc.get(item)
                    if isinstance(item, int):
                        code = item
                    elif isinstance(item, Name) and 0 <= code < 256:
                        ch = _glyph_char(str(item))
                        if ch:
                            table[code] = ch
                        code += 1
            self.enc = table

    def _cmap(self, s: bytes):
        cmap: dict[int, str] = {}
        nbytes = None
        for sec in re.findall(rb"begincodespacerange(.*?)endcodespacerange", s, re.S):
            p = _P(sec)
            try:
                lo = p.value()
                if isinstance(lo, bytes) and lo:
                    nbytes = len(lo)
            except ValueError:
                pass
            if nbytes:
                break
        for sec in re.findall(rb"beginbfchar(.*?)endbfchar", s, re.S):
            p = _P(sec)
            while True:
                try:
                    src, dst = p.value(), p.value()
                except ValueError:
                    break
                if isinstance(src, bytes) and isinstance(dst, bytes):
                    cmap[int.from_bytes(src, "big")] = _u16(dst)
                    nbytes = nbytes or len(src)
        for sec in re.findall(rb"beginbfrange(.*?)endbfrange", s, re.S):
            p = _P(sec)
            while True:
                try:
                    lo, hi, dst = p.value(), p.value(), p.value()
                except ValueError:
                    break
                if not (isinstance(lo, bytes) and isinstance(hi, bytes)):
                    continue
                a, b = int.from_bytes(lo, "big"), int.from_bytes(hi, "big")
                if b < a or b - a > 65535:
                    continue
                nbytes = nbytes or len(lo)
                if isinstance(dst, bytes) and dst:
                    base = bytearray(dst)
                    for k, code in enumerate(range(a, b + 1)):
                        cur = bytearray(base)
                        last = int.from_bytes(cur[-2:], "big") + k if len(cur) >= 2 else cur[-1] + k
                        if len(cur) >= 2:
                            cur[-2:] = (last & 0xFFFF).to_bytes(2, "big")
                        else:
                            cur[-1] = last & 0xFF
                        cmap[code] = _u16(bytes(cur))
                elif isinstance(dst, list):
                    for k, code in enumerate(range(a, b + 1)):
                        if k < len(dst) and isinstance(dst[k], bytes):
                            cmap[code] = _u16(dst[k])
        if cmap:
            self.cmap = cmap
            if nbytes == 2:
                self.two = True
            elif nbytes == 1:
                self.two = False

    def decode(self, s: bytes) -> str:
        if self.cmap is not None:
            if self.two:
                return "".join(self.cmap.get((s[k] << 8) | s[k + 1], "")
                               for k in range(0, len(s) - 1, 2))
            enc = self.enc or _WINANSI
            return "".join(self.cmap.get(c, enc[c]) for c in s)
        if self.two:
            return ""                     # composite font without a ToUnicode table
        enc = self.enc or _WINANSI
        return "".join(enc[c] for c in s)


def _u16(b: bytes) -> str:
    if len(b) % 2:
        b = b"\x00" + b
    return b.decode("utf-16-be", "replace").replace("\x00", "")


def _mul(a, b):
    """3×3 affine matrices as [a b c d e f]: a × b."""
    return [a[0] * b[0] + a[1] * b[2], a[0] * b[1] + a[1] * b[3],
            a[2] * b[0] + a[3] * b[2], a[2] * b[1] + a[3] * b[3],
            a[4] * b[0] + a[5] * b[2] + b[4], a[4] * b[1] + a[5] * b[3] + b[5]]


def _nums(ops, n):
    vals = ops[-n:]
    if len(vals) < n or not all(isinstance(v, (int, float)) and not isinstance(v, bool) for v in vals):
        return None
    return [float(v) for v in vals]


_IMG_END = re.compile(rb"\sEI(?=[\s]|$)")


# Rough glyph widths in em (Helvetica-like) – PDFs here carry no width tables we read, and a flat
# 0.5 em per character puts gaps into words set in single glyph runs („U ltim ate D iesel“).
_EM_NARROW = set("iljI.,:;!|'`")
_EM_SEMI = set("ftr()[]{}-/\\ ")
_EM_WIDE = set("mwMW@%")


def _em(txt: str) -> float:
    w = 0.0
    for ch in txt:
        if ch in _EM_NARROW:
            w += 0.26
        elif ch in _EM_SEMI:
            w += 0.32
        elif ch in _EM_WIDE:
            w += 0.85
        elif ch.isupper():
            w += 0.69
        elif ch.isdigit():
            w += 0.556
        else:
            w += 0.53
    return w


class _Runs:
    def __init__(self):
        self.items: list[tuple] = []     # (page, y, x, seq, text, size)
        self.seq = 0
        self.chars = 0

    def add(self, page, x, y, text, size):
        if not text or self.chars > MAX_TEXT:
            return
        self.items.append((page, y, x, self.seq, text, size))
        self.seq += 1
        self.chars += len(text)


def _content(doc: _Doc, data: bytes, res, ctm, page: int, runs: _Runs, depth: int, seen: set):
    p = _P(data)
    ops: list = []
    font, fsize, tl = None, 1.0, 0.0
    tm = [1.0, 0, 0, 1.0, 0, 0]
    tlm = list(tm)
    cur = list(ctm)
    stack: list = []

    def show(text_obj):
        nonlocal tm
        if font is None:
            parts = [text_obj] if isinstance(text_obj, bytes) else [x for x in text_obj if isinstance(x, bytes)]
            txt = "".join(_WINANSI[c] for part in parts for c in part)
        elif isinstance(text_obj, bytes):
            txt = font.decode(text_obj)
        else:
            out = []
            for el in text_obj:
                if isinstance(el, bytes):
                    out.append(font.decode(el))
                elif isinstance(el, (int, float)) and not isinstance(el, bool) and el < -180:
                    out.append(" ")
            txt = "".join(out)
        txt = txt.replace(" ", " ").replace("\x00", "")
        if not txt.strip():
            if txt:
                tm = _mul([1, 0, 0, 1, _em(txt) * fsize, 0], tm)
            return
        m = _mul(tm, cur)
        size = abs(fsize) * (m[2] ** 2 + m[3] ** 2) ** 0.5          # glyph height in page units
        runs.add(page, m[4], m[5], txt, size)
        tm = _mul([1, 0, 0, 1, _em(txt) * fsize, 0], tm)   # rough advance (estimated glyph widths)

    while True:
        try:
            tok = p.value()
        except (ValueError, IndexError, RecursionError):
            break
        if not isinstance(tok, Kw):
            ops.append(tok)
            if len(ops) > 64:
                del ops[:-64]
            continue
        op = str(tok)
        try:
            if op == "BT":
                tm = [1.0, 0, 0, 1.0, 0, 0]
                tlm = list(tm)
            elif op == "q":
                if len(stack) < 64:
                    stack.append(list(cur))
            elif op == "Q":
                cur = stack.pop() if stack else list(ctm)
            elif op == "cm":
                v = _nums(ops, 6)
                if v:
                    cur = _mul(v, cur)
            elif op == "Tf" and len(ops) >= 2:
                font = doc.font(res, ops[-2]) if isinstance(ops[-2], Name) else None
                if isinstance(ops[-1], (int, float)):
                    fsize = float(ops[-1]) or 1.0
            elif op == "TL":
                v = _nums(ops, 1)
                if v:
                    tl = v[0]
            elif op in ("Td", "TD"):
                v = _nums(ops, 2)
                if v:
                    if op == "TD":
                        tl = -v[1]
                    tlm = _mul([1, 0, 0, 1, v[0], v[1]], tlm)
                    tm = list(tlm)
            elif op == "Tm":
                v = _nums(ops, 6)
                if v:
                    tlm = v
                    tm = list(tlm)
            elif op == "T*":
                tlm = _mul([1, 0, 0, 1, 0, -tl], tlm)
                tm = list(tlm)
            elif op in ("Tj", "TJ", "'", '"'):
                if op in ("'", '"'):
                    tlm = _mul([1, 0, 0, 1, 0, -tl], tlm)
                    tm = list(tlm)
                if ops and isinstance(ops[-1], (bytes, list)):
                    show(ops[-1])
            elif op == "Do" and ops and isinstance(ops[-1], Name) and depth < 6 and isinstance(res, dict):
                xobjs = doc.get(res.get("XObject"))
                ref = xobjs.get(str(ops[-1])) if isinstance(xobjs, dict) else None
                xo = doc.get(ref)
                if isinstance(ref, Ref) and ref[0] not in seen and isinstance(xo, dict) \
                        and xo.get("Subtype") == "Form":
                    s = doc.stream(ref[0])
                    if s:
                        mtx = doc.get(xo.get("Matrix"))
                        mm = [float(x) for x in mtx] if isinstance(mtx, list) and len(mtx) == 6 \
                            and all(isinstance(x, (int, float)) for x in mtx) else [1, 0, 0, 1, 0, 0]
                        _content(doc, s, doc.get(xo.get("Resources")) or res, _mul(mm, cur), page, runs,
                                 depth + 1, seen | {ref[0]})
            elif op == "BI":
                k = data.find(b"ID", p.i)
                if k >= 0:
                    e = _IMG_END.search(data, k + 2)
                    p.i = e.end() if e else len(data)
        except (TypeError, ValueError, IndexError, ZeroDivisionError, OverflowError):
            pass
        ops = []


def _lines(runs: _Runs) -> str:
    pages: dict[int, list] = {}
    for it in runs.items:
        pages.setdefault(it[0], []).append(it)
    out_pages = []
    for pg in sorted(pages):
        items = sorted(pages[pg], key=lambda t: (-t[1], t[2], t[3]))
        lines: list[list] = []
        ref_y, tol = None, 0.0
        for it in items:
            size = it[5] if it[5] and it[5] > 0.5 else 10.0
            if ref_y is not None and abs(it[1] - ref_y) <= tol:
                lines[-1].append(it)
            else:
                lines.append([it])
                ref_y, tol = it[1], max(1.0, 0.45 * size)
        text_lines = []
        for ln in lines:
            ln.sort(key=lambda t: (t[2], t[3]))
            buf, end_x = "", None
            for _pg, _y, x, _s, txt, size in ln:
                size = size if size and size > 0.5 else 10.0
                if end_x is not None:
                    gap = x - end_x
                    if gap > 3.5 * size:
                        buf = buf.rstrip() + "  "
                    elif gap > 0.22 * size and not buf.endswith(" ") and not txt.startswith(" ") \
                            and txt[:1] not in ".,;:!?)%":
                        buf += " "
                buf += txt
                end_x = max(end_x or x, x + _em(txt) * size)
            buf = re.sub(r"[ \t]{3,}", "  ", buf).strip()
            if buf:
                text_lines.append(buf)
        if text_lines:
            out_pages.append("\n".join(text_lines))
    return "\n\n".join(out_pages)


_ENC_RE = re.compile(rb"/Encrypt\s*(?:\d+\s+\d+\s+R|<<)")


def pdf_text(data: bytes) -> tuple[str, dict]:
    """(text, info) – info: pages, encrypted, chars."""
    info = {"pages": 0, "encrypted": False, "chars": 0}
    if not data or b"%PDF-" not in data[:1024]:
        return "", info
    if _ENC_RE.search(data):
        info["encrypted"] = True
        return "", info
    try:
        doc = _Doc(data)
        runs = _Runs()
        pages = doc.pages()
        info["pages"] = len(pages)
        for k, (pg, res) in enumerate(pages):
            res = doc.get(res)
            cont = pg.get("Contents")                  # a stream, or an array of streams
            if isinstance(cont, Ref) and isinstance(doc.get(cont), list):
                cont = doc.get(cont)
            refs = cont if isinstance(cont, list) else [cont]
            parts = [doc.stream_of(r) for r in refs]
            body = b"\n".join(x for x in parts if x)
            if body:
                _content(doc, body, res if isinstance(res, dict) else {}, [1, 0, 0, 1, 0, 0], k, runs, 0, set())
            if runs.chars > MAX_TEXT:
                break
        text = _lines(runs)[:MAX_TEXT]
    except (RecursionError, MemoryError):
        text = ""
    info["chars"] = len(text)
    return text, info


# --------------------------------------------------------------------------- #
# macOS: PDFKit + Vision via a small Swift program (compiled once, cached)
# --------------------------------------------------------------------------- #
_scan_lock = threading.Lock()
_scan_state: dict = {"xcode": None, "err": None}


def _cache_dir() -> str:
    d = os.path.expanduser("~/Library/Caches/bosch-energie")
    os.makedirs(d, exist_ok=True)
    return d


def scan_status() -> dict:
    """Whether the Mac text recognition can run here, and why not."""
    if sys.platform != "darwin":
        return {"available": False, "reason": "Texterkennung für Screenshots gibt es nur, wenn die Bridge auf einem Mac läuft."}
    if not os.path.exists(SWIFT_SRC):
        return {"available": False, "reason": "ev_textscan.swift fehlt neben der Bridge."}
    if _scan_state["xcode"] is None:
        ok = False
        try:
            ok = subprocess.run(["xcode-select", "-p"], capture_output=True, timeout=8).returncode == 0
        except (OSError, subprocess.SubprocessError):
            ok = False
        _scan_state["xcode"] = ok and bool(shutil.which("swiftc"))
    if not _scan_state["xcode"]:
        return {"available": False,
                "reason": "Für die Texterkennung braucht der Mac die Xcode-Befehlszeilenwerkzeuge "
                          "(Terminal: xcode-select --install)."}
    if _scan_state["err"]:
        return {"available": False, "reason": _scan_state["err"]}
    return {"available": True, "reason": ""}


def _scan_binary() -> str:
    with _scan_lock:
        src = open(SWIFT_SRC, "rb").read()
        tag = hashlib.sha256(src).hexdigest()[:12]
        out = os.path.join(_cache_dir(), f"ev_textscan-{tag}")
        if os.path.exists(out) and os.access(out, os.X_OK):
            return out
        tmp = out + ".tmp"
        try:
            r = subprocess.run(["swiftc", "-O", "-o", tmp, SWIFT_SRC], capture_output=True, timeout=600)
        except (OSError, subprocess.SubprocessError) as exc:
            _scan_state["err"] = f"Swift-Programm ließ sich nicht übersetzen: {exc}"
            raise RuntimeError(_scan_state["err"])
        if r.returncode != 0 or not os.path.exists(tmp):
            msg = (r.stderr or b"").decode("utf-8", "replace").strip().splitlines()
            _scan_state["err"] = "Swift-Programm ließ sich nicht übersetzen: " + (msg[-1] if msg else "unbekannt")
            raise RuntimeError(_scan_state["err"])
        os.replace(tmp, out)
        return out


def scan(data: bytes, ext: str, timeout: float = 180.0) -> tuple[str, str]:
    """(text, source) read on this Mac – source 'pdf', 'ocr' or 'pdf+ocr'."""
    st = scan_status()
    if not st["available"]:
        raise RuntimeError(st["reason"])
    exe = _scan_binary()
    with tempfile.TemporaryDirectory(prefix="evscan-") as td:
        fp = os.path.join(td, "dokument" + (ext if re.fullmatch(r"\.[a-z0-9]{2,5}", ext or "") else ".bin"))
        with open(fp, "wb") as f:
            f.write(data)
        try:
            r = subprocess.run([exe, fp], capture_output=True, timeout=timeout)
        except subprocess.TimeoutExpired:
            raise RuntimeError("Texterkennung dauerte zu lange.")
    if r.returncode != 0:
        msg = (r.stderr or b"").decode("utf-8", "replace").strip()
        raise RuntimeError("Texterkennung fehlgeschlagen" + (f": {msg[-200:]}" if msg else "."))
    try:
        j = json.loads((r.stdout or b"{}").decode("utf-8", "replace") or "{}")
    except ValueError:
        raise RuntimeError("Texterkennung lieferte keine lesbare Antwort.")
    if j.get("error") and not j.get("text"):
        raise RuntimeError(str(j.get("error")))
    return str(j.get("text") or "")[:MAX_TEXT], str(j.get("source") or "ocr")
