"""Writes data/codepages/encodings.json from the codecs of Python.

    python scripts/code-pages.py            # write the file
    python scripts/code-pages.py --check    # compare the file with this Python

The file has the encodings that the Encoding Standard leaves out: the code pages
of DOS, and four encodings of Cyrillic. For each: the name, the codec of Python,
the labels, and the code point of each of the 256 bytes, or null.

data/codepages/versions.json names the Python that the file is made with.
"""

import argparse
import json
import platform
import sys
from encodings.aliases import aliases
from pathlib import Path

DIRECTORY = Path(__file__).parent.parent / "data" / "codepages"

# The name is the one of IANA. IANA has none for 737, 1125 and KOI8-T: these have
# the one of Windows or of Python, in capitals like the others. The labels are the
# other names that IANA and Windows give. Those of Python come from Python itself.
# IANA: https://www.iana.org/assignments/character-sets
# Windows: the names that .NET gives to the code page.
ENCODINGS = {
    "cp437": ("IBM437", "csPC8CodePage437"),
    "cp737": ("IBM737",),
    "cp775": ("IBM775", "csPC775Baltic"),
    "cp850": ("IBM850", "csPC850Multilingual"),
    "cp852": ("IBM852", "csPCp852"),
    "cp855": ("IBM855", "csIBM855"),
    "cp857": ("IBM857", "csIBM857"),
    "cp858": ("IBM00858", "CCSID00858", "CP00858", "PC-Multilingual-850+euro", "csIBM00858"),
    "cp860": ("IBM860", "csIBM860"),
    "cp861": ("IBM861", "cp-is", "csIBM861"),
    "cp862": ("IBM862", "csPC862LatinHebrew", "DOS-862"),
    "cp863": ("IBM863", "csIBM863"),
    "cp864": ("IBM864", "csIBM864"),
    "cp865": ("IBM865", "csIBM865"),
    "cp869": ("IBM869", "cp-gr", "csIBM869"),
    "cp1125": ("IBM1125",),
    "kz1048": ("KZ-1048", "STRK1048-2002", "RK1048", "csKZ1048"),
    "ptcp154": ("PTCP154", "csPTCP154", "PT154", "CP154", "Cyrillic-Asian"),
    "koi8_t": ("KOI8-T",),
}


def labels(codec):
    """All the names in small letters. Python writes _ where the others write -."""
    names = [*ENCODINGS[codec], codec, *(alias for alias, target in aliases.items() if target == codec)]
    return sorted({name.lower() for name in names})


def code_points(codec):
    result = []
    for byte in range(256):
        try:
            result.append(ord(bytes([byte]).decode(codec)))
        except UnicodeDecodeError:
            result.append(None)
    return result


def check_writing(codec, points):
    """Python writes a character as the byte that it reads as that character, and refuses all others."""
    byte_of = {point: byte for byte, point in enumerate(points) if point is not None}
    assert len(byte_of) == 256 - points.count(None), f"{codec} has a character twice"
    written = "".join(map(chr, range(0x110000))).encode(codec, "ignore")
    assert written == bytes(byte_of[point] for point in sorted(byte_of)), f"{codec} does not write what it reads"


def content():
    entries = []
    for codec, (name, *_) in ENCODINGS.items():
        points = code_points(codec)
        check_writing(codec, points)
        rows = ",\n".join("      " + json.dumps(points[start : start + 16])[1:-1] for start in range(0, 256, 16))
        entries.append(
            f'  {{\n    "name": {json.dumps(name)},\n    "python": {json.dumps(codec)},\n'
            f'    "labels": {json.dumps(labels(codec))},\n    "codePoints": [\n{rows}\n    ]\n  }}'
        )
    return "[\n" + ",\n".join(entries) + "\n]\n"


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--check", action="store_true", help="compare the file, and write nothing")
    arguments = parser.parse_args()
    file = DIRECTORY / "encodings.json"
    versions = DIRECTORY / "versions.json"
    if arguments.check:
        expected = json.loads(versions.read_text())["python"]
        if platform.python_version() != expected:
            sys.exit(f"This is Python {platform.python_version()}, and the file is of Python {expected}")
        if file.read_bytes() != content().encode():
            sys.exit(f"{file} is not what this Python gives")
        print(f"{len(ENCODINGS)} encodings are the same as in Python {expected}")
    else:
        DIRECTORY.mkdir(exist_ok=True)
        file.write_bytes(content().encode())
        versions.write_bytes((json.dumps({"python": platform.python_version()}, indent=2) + "\n").encode())


if __name__ == "__main__":
    main()
