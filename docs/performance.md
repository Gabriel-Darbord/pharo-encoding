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

The first guess in an image also unpacks the tables, which takes about 300 ms.
[Tables of the guess](detection-tables.md) says how much memory they take.

## Memory

A stream holds one block of bytes and its characters, whatever the size of the
file. While the 10 MB in Shift_JIS were read in pieces, the old space of the
image did not grow. A test reads a long text and checks this.

## To repeat it

Write the files, with the times of Python:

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
