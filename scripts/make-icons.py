#!/usr/bin/env python3
"""Draw the launcher icons to match the app cover, using only the standard library."""
import re, struct, zlib
from pathlib import Path

# The icons use the C64 theme, the default.
THEMES = (Path(__file__).resolve().parent.parent / "qml" / "js" / "Themes.js").read_text(encoding="utf-8")
C64 = dict(re.findall(r'(\w+): "#([0-9a-fA-F]{6})"', re.search(r"c64: *\{(.*?)\}", THEMES, re.S)[1]))
BORDER, PAPER, INK = ((*bytes.fromhex(C64[k]), 255) for k in ("border", "paper", "ink"))
# Our own 5 x 7 letters.
FONT = {k: v.split() for k, v in {
    "C": "01110 10001 10000 10000 10000 10001 01110", "O": "01110 10001 10001 10001 10001 10001 01110",
    "N": "10001 11001 11001 10101 10011 10011 10001", "T": "11111 00100 00100 00100 00100 00100 00100",
    "A": "01110 10001 10001 11111 10001 10001 10001", "S": "01111 10000 10000 01110 00001 00001 11110",
    "6": "00110 01000 10000 11110 10001 10001 01110",
    "4": "00010 00110 01010 10010 11111 00010 00010",
}.items()}


def icon(size):
    px = [[(0, 0, 0, 0)] * size for _ in range(size)]

    def box(x0, y0, w, h, colour, radius=0):
        for y in range(y0, y0 + h):
            for x in range(x0, x0 + w):
                dx = max(x0 + radius - x, x - (x0 + w - 1 - radius), 0)
                dy = max(y0 + radius - y, y - (y0 + h - 1 - radius), 0)
                if dx * dx + dy * dy <= radius * radius:
                    px[y][x] = colour

    edge = max(3, round(size / 18))
    box(0, 0, size, size, BORDER, size // 10)
    box(edge, edge, size - 2 * edge, size - 2 * edge, PAPER, 1)
    # Only the name, as large as each size allows.
    scale = max(1, (size - 2 * edge) // 48)

    def text(string, y, s):
        x = (size - (len(string) * 6 - 1) * s) // 2
        for i, ch in enumerate(string):
            for row, bits in enumerate(FONT[ch]):
                for col, bit in enumerate(bits):
                    if bit == "1":
                        box(x + (i * 6 + col) * s, y + row * s, s, s, INK)

    top = (size - 33 * scale) // 2
    text("CONTACTS", top, scale)
    text("64", top + 12 * scale, 3 * scale)
    raw = b"".join(b"\0" + bytes(c for p in row for c in p) for row in px)

    def chunk(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))

    return (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", size, size, 8, 6, 0, 0, 0))
            + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))


for size in (86, 108, 128, 172):
    out = Path(__file__).resolve().parent.parent / "icons" / ("%dx%d.png" % (size, size))
    out.parent.mkdir(exist_ok=True)
    out.write_bytes(icon(size))
    print(out)
