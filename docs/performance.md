# Speed

The files have about 10 MB. All but the last hold the same table of 176,001
lines of Japanese addresses. The times are the best of several runs, in
milliseconds, in December 2026 on a PC with Windows 11, with Pharo 14 and Python
3.14.5. They change by half and more with what else the machine does. They say
how the encodings compare; your machine gives other numbers.

| File | This project | Python |
|---|--:|--:|
| Shift_JIS | 242 | 71 |
| EUC-JP | 247 | 66 |
| gb18030 | 331 | 113 |
| UTF-8 | 292 | 34 |
| UTF-16LE | 285 | 22 |
| windows-1252 | 195 | 28 |

Python reads with code in C. The encoders of Zinc, which are in Pharo as this
project is, need 465 ms for the file in UTF-8 and 411 ms for the one in
windows-1252.

By line, `nextLine` reads the file in Shift_JIS in 494 ms.

## Through Zinc

A stream of Zinc asks its encoder for each character, when a program reads by
character or by line. This costs much more:

| How the file in Shift_JIS is read | This project's stream | Zinc's stream with this encoding |
|---|--:|--:|
| In pieces of 65536 characters | 242 | 360 |
| By line | 494 | 6523 |

Zinc reads its own UTF-8 by line in 2820 ms.

## An answer of a web server

There were two ways to make [one client](zinc.md#one-client). An adapter lets
Zinc read all the bytes into an entity, and then decodes them. A reader of the
client's own decodes the bytes while they arrive. This is an answer of 32 MiB in
Shift_JIS, in chunks of 1,000 bytes, from a server in the same image. The times
are the middle of five runs. The memory is the most that the old space of the
image held in one of them, beside what it held before, looked at every 20 ms.

| Way | Time in ms | Memory in MiB |
|---|--:|--:|
| Adapter for the bytes of Zinc | 1135 | 222 |
| Reader of the client, the whole text | 756 | 187 |
| Reader of the client, as a stream with `read:do:` | 625 | 3 |

The project has the reader, because only it can give an answer as a stream. Both
keep clients apart: each answer has its own decoder. A whole text needs four bytes
for each character, and is copied while it grows.

`TextZnPeerTest` reads 128 MiB slowly from a server in Node. This server was at
most about 1 MB ahead of the reader on Windows, and 5 MB on Linux. These bytes are
in the buffers of the system.

## The guess

The guess of an encoding reads the start of a file and stops when it is certain.
So a large file does not cost more than a middle one. The times are in
milliseconds.

| Text | 1 KB | 100 KB | 10 MB |
|---|--:|--:|--:|
| Russian, windows-1251 | 7 to 9 | 77 | 60 |
| French, windows-1252 | 7 to 9 | 98 | 328 |
| Japanese, Shift_JIS | 7 to 9 | 130 | 118 |

French is slower in a large file: two encodings read the same text, so the
guess reads on, up to 256 KB, to tell them apart. 95 KB of UTF-8 need 3 ms, and
10 MB of plain ASCII 73 ms, because it is read to its end.

These times are without the group `CodePages`. With it, a guess takes about a
quarter longer, and a long Russian text needs more than twice the time, because
KZ-1048 reads most of it the same as windows-1251.

The first guess in an image also unpacks the tables, which takes about 300 ms.
[Tables of the guess](detection-tables.md) says how much memory they take.

## Memory

A stream holds one block of bytes and its characters, whatever the size of the
file. While the 10 MB in Shift_JIS were read in pieces, the old space of the
image did not grow. A test reads a long text and checks this.

## To repeat it

For the files, write them first, with the times of Python:

```sh
python scripts/speed.py /tmp/encoding-speed
```

Then read them in Pharo:

```smalltalk
#( 'shift_jis' 'euc-jp' 'gb18030' 'utf-8' 'utf-16le' 'windows-1252' ) collect: [ :label |
	| file |
	file := ('/tmp/encoding-speed' asFileReference childrenMatching: '*.' , label) first.
	label -> ((1 to: 5) collect: [ :each |
		 [ file binaryReadStreamDo: [ :bytes |
			   | text |
			   text := (TextEncoding named: label) readStreamOn: bytes.
			   [ text atEnd ] whileFalse: [ text next: 65536 ] ] ] timeToRun ]) min ]
```

The answer of a web server needs the group `Tests`. The class `TextZnClientSpeed`
has the adapter, the server and the measure. It answers for each way the time in
milliseconds and the memory in MiB:

```smalltalk
TextZnClientSpeed new run
```

`TextZnPeerTest` prints how far the server in Node was ahead. The page
[Tests](testing.md) says how to start this server.
