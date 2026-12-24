"""Writes files of about 10 MB in several encodings, and reads them with Python.

    python scripts/speed.py <directory>

The files hold the same table, as CSV: 176,001 lines of Japanese addresses.
One file, west.windows-1252, holds a table in French and German. The times
say how long Python needs for each file, in blocks of 65536 characters: the
best of five times. docs/performance.md says how to read the same files in Pharo.
"""

import random
import sys
import time
from pathlib import Path

SIZE = 10_000_000
NAMES = ["東京都千代田区", "大阪府大阪市", "ﾎｯｶｲﾄﾞｳ", "株式会社サンプル", "Yokohama", "名古屋市中区栄"]
# The name in the standard, and the one in Python.
ENCODINGS = {"shift_jis": "shift_jis", "euc-jp": "euc_jp", "gb18030": "gb18030", "utf-8": "utf-8", "utf-16le": "utf-16-le"}


def japanese_table():
    """Lines until the table has SIZE bytes in Shift_JIS."""
    random.seed(1)
    lines = []
    size = index = 0
    while size < SIZE:
        name, number, other = random.choice(NAMES), random.randrange(10**6), random.choice(NAMES)
        date = f"2024-{index % 12 + 1:02}-{index % 28 + 1:02}"
        line = f"{index},{name},{date},{number},{other}{index % 97}番地\r\n"
        lines.append(line)
        size += len(line.encode("shift_jis"))
        index += 1
    return "".join(lines)


def read(path, encoding):
    with open(path, encoding=encoding, newline="") as file:
        while file.read(65536):
            pass


def best_time(path, encoding):
    times = []
    for _ in range(5):
        start = time.perf_counter()
        read(path, encoding)
        times.append(time.perf_counter() - start)
    return min(times)


directory = Path(sys.argv[1])
directory.mkdir(parents=True, exist_ok=True)
table = japanese_table()
files = {}
for label, encoding in ENCODINGS.items():
    files[f"japan.{label}"] = (table, encoding)
files["west.windows-1252"] = ("Prénom;Müller;12,50 €;déjà vu\r\n" * 322_581, "cp1252")
for name, (text, encoding) in files.items():
    path = directory / name
    path.write_bytes(text.encode(encoding))
    print(f"{name}: {path.stat().st_size} bytes, {best_time(path, encoding) * 1000:.0f} ms")
