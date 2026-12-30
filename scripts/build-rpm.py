#!/usr/bin/env python3
"""Package the QML app as a noarch RPM, using only the Python standard library."""
import gzip, hashlib, re, struct, time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
INFO = dict(re.findall(r'^var (\w+) = "([^"]*)"', (ROOT / "qml/js/AppInfo.js").read_text(encoding="utf-8"), re.M))
NAME, VERSION, RELEASE = INFO["name"], INFO["version"], "1"
INT16, INT32, STRING, BIN, ARRAY, I18N = 3, 4, 6, 7, 8, 9


def header(region, tags):
    """Serialize an RPM header with its immutable region tag."""
    index, store = [], b""
    for tag, kind, value in sorted(tags):
        if kind in (INT16, INT32):
            size = 2 if kind == INT16 else 4
            store += b"\0" * (-len(store) % size)
            data = struct.pack(">%d%s" % (len(value), "H" if kind == INT16 else "I"), *value)
            count = len(value)
        elif kind == STRING:
            data, count = value.encode() + b"\0", 1
        elif kind == BIN:
            data, count = value, len(value)
        else:
            data, count = b"".join(v.encode() + b"\0" for v in value), len(value)
        index.append(struct.pack(">iiii", tag, kind, len(store), count))
        store += data
    total = len(index) + 1
    index.insert(0, struct.pack(">iiii", region, BIN, len(store), 16))
    store += struct.pack(">iiii", region, BIN, -total * 16, 16)
    return b"\x8e\xad\xe8\x01\0\0\0\0" + struct.pack(">ii", total, len(store)) + b"".join(index) + store


def cpio(entries):
    out = b""
    for inode, (path, mode, data) in enumerate(entries + [("TRAILER!!!", 0, b"")], 1):
        name = (path if path == "TRAILER!!!" else "." + path).encode() + b"\0"
        fields = [inode, mode, 0, 0, 1, 0, len(data), 0, 0, 0, 0, len(name), 0]
        out += b"070701" + b"".join(b"%08x" % f for f in fields) + name
        out += b"\0" * (-len(out) % 4) + data
        out += b"\0" * (-len(out) % 4)
    return out


app = "/usr/share/" + NAME
entries = [
    ("/usr/share/applications/%s.desktop" % NAME, 0o100644, (ROOT / (NAME + ".desktop")).read_bytes()),
    (app, 0o040755, b""),
    (app + "/qml", 0o040755, b""),
    *[(app + "/qml/" + f.relative_to(ROOT / "qml").as_posix(),
       0o040755 if f.is_dir() else 0o100644, b"" if f.is_dir() else f.read_bytes())
      for f in sorted((ROOT / "qml").rglob("*"), key=lambda p: p.as_posix()) if f.is_dir() or f.suffix in (".qml", ".js")],
]
# Compiled translations, if there are any. The phone loads <name>-<language>.qm by itself.
translations = sorted((ROOT / "translations").glob(NAME + "-*.qm"))
if translations:
    entries.append((app + "/translations", 0o040755, b""))
    entries += [(app + "/translations/" + f.name, 0o100644, f.read_bytes()) for f in translations]
entries += [("/usr/share/icons/hicolor/%dx%d/apps/%s.png" % (n, n, NAME), 0o100644,
             (ROOT / "icons" / ("%dx%d.png" % (n, n))).read_bytes()) for n in (86, 108, 128, 172)]
paths = [e[0] for e in entries]
dirs = sorted({p.rsplit("/", 1)[0] + "/" for p in paths})
n, now = len(entries), int(time.time())
raw = cpio(entries)
payload = gzip.compress(raw, 9, mtime=0)

main = header(63, [
    (100, ARRAY, ["C"]),
    (1000, STRING, NAME), (1001, STRING, VERSION), (1002, STRING, RELEASE),
    (1004, I18N, ["Contacts64"]), (1005, I18N, ["A text-only contacts app in the style of the Commodore 64."]),
    (1006, INT32, [now]), (1009, INT32, [sum(len(e[2]) for e in entries)]),
    (1014, STRING, "MIT"), (1016, I18N, ["Applications"]),
    (1021, STRING, "linux"), (1022, STRING, "noarch"),
    (1028, INT32, [len(e[2]) for e in entries]),
    (1030, INT16, [e[1] for e in entries]),
    (1033, INT16, [0] * n),
    (1034, INT32, [now] * n),
    (1035, ARRAY, [hashlib.sha256(e[2]).hexdigest() if e[1] & 0o100000 else "" for e in entries]),
    (1036, ARRAY, [""] * n),
    (1037, INT32, [0] * n),
    (1039, ARRAY, ["root"] * n), (1040, ARRAY, ["root"] * n),
    (1044, STRING, "%s-%s-%s.src.rpm" % (NAME, VERSION, RELEASE)),
    (1047, ARRAY, [NAME]),
    (1048, INT32, [0]), (1049, ARRAY, ["libsailfishapp-launcher"]), (1050, ARRAY, [""]),
    (1095, INT32, [1] * n), (1096, INT32, list(range(1, n + 1))), (1097, ARRAY, [""] * n),
    (1112, INT32, [8]), (1113, ARRAY, ["%s-%s" % (VERSION, RELEASE)]),
    (1116, INT32, [dirs.index(p.rsplit("/", 1)[0] + "/") for p in paths]),
    (1117, ARRAY, [p.rsplit("/", 1)[1] for p in paths]),
    (1118, ARRAY, dirs),
    (1124, STRING, "cpio"), (1125, STRING, "gzip"), (1126, STRING, "9"),
    (5011, INT32, [8]),
    (5092, ARRAY, [hashlib.sha256(payload).hexdigest()]), (5093, INT32, [8]),
])
signature = header(62, [
    (269, STRING, hashlib.sha1(main).hexdigest()),
    (273, STRING, hashlib.sha256(main).hexdigest()),
    (1000, INT32, [len(main) + len(payload)]),
    (1004, BIN, hashlib.md5(main + payload).digest()),
    (1007, INT32, [len(raw)]),
])
signature += b"\0" * (-len(signature) % 8)
lead = struct.pack(">4sBBhh66shh16s", b"\xed\xab\xee\xdb", 3, 0, 0, 1,
                   ("%s-%s-%s" % (NAME, VERSION, RELEASE)).encode(), 1, 5, b"")

out = ROOT / "RPMS" / ("%s-%s-%s.noarch.rpm" % (NAME, VERSION, RELEASE))
out.parent.mkdir(exist_ok=True)
out.write_bytes(lead + signature + main + payload)
print(out)
