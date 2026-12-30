# Code pages

`encodings.json` has the encodings that the Encoding Standard leaves out: the
code pages of DOS, and four encodings of Cyrillic. For each, it has the name, the
labels, and the character of each of the 256 bytes, or `null` for a byte without
a character.

`scripts/code-pages.py` makes the file from the codecs of
[Python](https://www.python.org/). `versions.json` names the version of Python.
The names that IANA and Windows give are in the script.

The codecs are Copyright © Python Software Foundation, under the
[PSF License Version 2](LICENSE).
[Code pages](../../docs/code-pages.md) says how these tables compare with those
of Unicode and of Windows.
