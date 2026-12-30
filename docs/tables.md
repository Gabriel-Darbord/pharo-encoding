# Tables

This page is about the tables of the encodings. The guess of an encoding has
others: see [Tables of the guess](detection-tables.md).

## Where they come from

`data/whatwg/encodings.json` has the names and the labels, and
`data/whatwg/indexes.json` has the characters of each encoding. Both are copies
of files in [whatwg/encoding](https://github.com/whatwg/encoding).
`TextEncodingData class >> sourceCommit` names the commit.

`TextEncodingDataGenerator` writes them as methods of the class
`TextEncodingData`. So the package needs no file and no network when it is
loaded. A test reads the two files again and compares them with the methods.

The [code pages](code-pages.md) have a file of their own,
`data/codepages/encodings.json`, and `TextCodePageDataGenerator` writes it as
methods of `TextCodePageData`. `scripts/code-pages.py` makes the file from the
codecs of Python. `data/codepages/versions.json` names the version.

## Form and size

An index is a list of code points. The generator cuts each one into three
lists: the high bytes, the middle bytes and the low bytes. It compresses them
with zlib and writes them in base64. This makes about 110 kB of strings in the
image for all encodings, from 530 kB of JSON.

An encoding unpacks its index when it is first used, and makes from it one
table to read and one to write. It keeps both.

| Encoding | In memory after its first use |
|---|--:|
| Each encoding of one byte | 10 to 20 kB |
| Shift_JIS, ISO-2022-JP | 240 kB each |
| GBK, gb18030, EUC-JP, EUC-KR | 270 to 290 kB each |
| Big5 | 380 kB |
| UTF-8, UTF-16BE, UTF-16LE, replacement | nothing |

All 40 together take 2.4 MB. The first use of a large one takes some tens of
milliseconds. `TextEncoding releaseTables` lets all these tables go, for
example before an image is saved. They come back when they are needed.

The families of the standard are not in packages of their own. The packed tables are small, and
an encoding that a program does not use costs nothing more.

## Make the code pages again

Run the script with the Python that the tables shall come from. Then load the
group `Generator`, and make the methods:

```bash
python scripts/code-pages.py
```

```smalltalk
(TextCodePageDataGenerator on: 'path/to/pharo-encoding/data/codepages' asFileReference) generate
```

With `--check`, the script compares the file with Python and writes nothing.

## Move to a newer version of the standard

Copy the two files from one commit into `data/whatwg`, load the group
`Generator`, and give the full number of the commit:

```smalltalk
(TextEncodingDataGenerator on: 'path/to/pharo-encoding/data/whatwg' asFileReference) generateFromCommit: '12e5ae955f719d0cbb597547af9e1c68b28db923'
```

Then send `TextEncoding reset`, run the tests, and read what changed in the
rules of the standard. The tables follow the files, but the rules are methods
of the readers and writers.
