# Encoding

[![Pharo](https://img.shields.io/badge/Pharo-13--15-%23aac9ff.svg)](https://github.com/pharo-project/Pharo)
[![CI](https://github.com/Gabriel-Darbord/pharo-encoding/actions/workflows/ci.yml/badge.svg?branch=main&event=push)](https://github.com/Gabriel-Darbord/pharo-encoding/actions/workflows/ci.yml?query=branch%3Amain+event%3Apush)

Encoding reads and writes text in the encodings of the web: Shift_JIS, EUC-JP,
ISO-2022-JP, GBK, GB18030, Big5, EUC-KR, the windows and ISO-8859 families,
UTF-8 and UTF-16. Old files, old pages and old mail use them.

It follows the [Encoding Standard](https://encoding.spec.whatwg.org/), as
browsers do: all its 40 encodings, by any of their 228 names. It is written in
Pharo only, and needs no other project, no network and no data file.

## Example

```smalltalk
(TextEncoding named: 'Shift_JIS') decode: #[ 147 250 150 123 ]. "'日本'"
(TextEncoding named: 'euc-kr') encode: '한글'. "#[199 209 177 219]"
```

A file of any size, line by line:

```smalltalk
'export.csv' asFileReference binaryReadStreamDo: [ :bytes |
	((TextEncoding named: 'windows-1252') readStreamOn: bytes) linesDo: [ :line | Transcript show: line; cr ] ]
```

An old web service, with one `ZnClient` that reads and writes as a browser does:

```smalltalk
| client |
client := ZnClient new.
(TextZnClientEncoding on: client) writeEncoding: 'shift_jis'.
client get: 'http://www.example.com/page'.
client post: 'http://www.example.com/notes' contents: '日本'
```

This is for a string that is the content of a request. The fields that Zinc
writes for a form stay in UTF-8: [Forms](docs/zinc.md#forms) shows what to do.

An old file that says nothing of its encoding, with the group `Detection`:

```smalltalk
TextEncodingGuesser new contentsOfFile: 'old.txt' asFileReference
```

A file of DOS, with the group `CodePages`, for encodings that no page may have:

```smalltalk
(TextCodePage named: 'cp850') decode: #[ 80 131 116 130 ]. "'Pâté'"
```

A name that the standard does not have is an error. Pharo alone answers an
encoder for UTF-8, and says nothing.

## Load

```smalltalk
Metacello new
	baseline: 'Encoding';
	repository: 'github://Gabriel-Darbord/pharo-encoding:main/src';
	load
```

This loads three packages. To load only the encodings, without the encoders for
Zinc and the page of the inspector, load the group `Core`. To guess encodings
too, load the group `Detection`, or `DetectionInspector` for its page in the
inspector. To read the code pages of DOS, load the group `CodePages`. With both,
[the guess knows them too](docs/detection.md#old-files).

Pharo and Zinc work as before until you ask for more. `TextZnClientEncoding`
changes one client. This line lets all of Zinc, so also each `ZnClient` and each
file, find the encodings by their names:

```smalltalk
TextZnEncoder enable
```

## What it does not cover

- It does not guess an encoding unless you ask it to. The guess can be wrong, and
  its page says [what it cannot tell](docs/detection.md#what-it-cannot-tell).
- It has the encodings of the Encoding Standard, and
  [19 others](docs/code-pages.md) in a group of their own. For example, it does
  not have UTF-7, UTF-32 or EBCDIC.
- It does not write UTF-16, because the standard does not. Zinc does.
- It is no HTTP client. Zinc opens the connections, sends the requests and has
  streams of characters of its own. This project gives it the encodings, and
  another reader for the clients that you choose. The streams of Zinc
  [stay as they are](docs/zinc.md#where-the-streams-of-zinc-differ).
- It does not normalize text and does not change its line ends.

## Documentation

- [Reading and writing](docs/usage.md): wrong bytes, characters that an
  encoding does not have, streams, files, the byte order mark, the inspector
- [With Zinc](docs/zinc.md): files, one `ZnClient` or all of them, answers and
  requests of any size, and how to switch the encodings on and off
- [Which encoding is it?](docs/finding.md): what a page or an answer says of
  itself
- [Code pages](docs/code-pages.md): the encodings of DOS and four of Cyrillic,
  how to turn an old file into UTF-8, and why no page gets them
- [Guessing an encoding](docs/detection.md): when nothing names it, how sure the
  guess is, and how often it is right
- [Differences](docs/differences.md): what Pharo, Node and Python do otherwise
- [Tables](docs/tables.md): where they come from, their size, and how to make
  them again
- [Tables of the guess](docs/detection-tables.md): the texts they are made from,
  and why they have this form
- [Speed](docs/performance.md): measures, and how to repeat them
- [Tests](docs/testing.md): the tests of the browsers, and the comparison with
  other implementations, and the server in Node
- [Changelog](CHANGELOG.md)

## Licence

The code is under the [MIT licence](LICENSE). The files in `data/` come from
other projects and have their licence beside them. The tables in the class
`TextEncodingData` are made from files of the Encoding Standard, under the
[BSD 3-Clause licence](data/whatwg/LICENSE). Those in `TextCodePageData` are made
from the codecs of Python, under the [PSF licence](data/codepages/LICENSE). Those
in `TextDetectionData` are counts made from articles of Wikipedia: see
[Tables of the guess](docs/detection-tables.md).
