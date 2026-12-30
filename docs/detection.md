# Guessing an encoding

Old text files often do not say in which encoding they are. The package
`Encoding-Detection` guesses it from the bytes. A wrong guess gives wrong
accents and no error, so this page also says what it cannot tell.

When a page, a mail or a header may name the encoding, look there first: see
[Which encoding is it?](finding.md). Nothing in this project guesses unless your
program asks for it.

## Load

The package is not loaded by default, because it brings its tables:

```smalltalk
Metacello new
	baseline: 'Encoding';
	repository: 'github://Gabriel-Darbord/pharo-encoding:main/src';
	load: #( 'default' 'DetectionInspector' )
```

The group `Detection` has the guess alone, without the page of the inspector.
Load `CodePages` too when the files can come from DOS: see [Old files](#old-files).

## Ask

```smalltalk
| guess |
guess := TextEncodingGuesser guess: ((TextEncoding named: 'koi8-r') encode: 'Мы давно не виделись, как твои дела?').
guess encoding name. "'KOI8-R'"
guess language. "'ru'"
guess confidence > 0.9. "true"
```

`guess:` takes bytes, `guessStream:` a binary stream, and `guessFile:` a file.
To read a file at once in the guessed encoding:

```smalltalk
TextEncodingGuesser new contentsOfFile: 'old.txt' asFileReference
```

For a file of any size, take a stream of characters:

```smalltalk
TextEncodingGuesser new
	file: 'old.txt' asFileReference
	readStreamDo: [ :characters | characters linesDo: [ :line | Transcript show: line; cr ] ]
```

These two, and `decode:` for bytes, signal `TextEncodingNotGuessed` when there is
no encoding to read with, or when the confidence of the guess is below 0.5. So a
doubtful guess does not give a wrong text without an error. The error has the
guess. You can ask for another confidence, and with 0 the best candidate is
always used:

```smalltalk
[ TextEncodingGuesser new decode: #[ 202 32 207 ] ]
	on: TextEncodingNotGuessed
	do: [ :error | error guess candidates size > 1 ]. "true"
(TextEncodingGuesser new
	 minimumConfidence: 0;
	 decode: #[ 202 32 207 ]) size. "3"
```

`guess:`, `guessStream:` and `guessFile:` signal no such error: they answer the
candidates, also when the best one is doubtful.

## Old files

With the group `CodePages`, the guess also knows the
[code pages](code-pages.md): those of DOS, and four encodings of Cyrillic.
It then knows six more languages, which no encoding of the standard with one byte
can write: Bashkir, Kazakh, Kyrgyz, Mongolian, Tajik and Tatar.

```smalltalk
Metacello new
	baseline: 'Encoding';
	repository: 'github://Gabriel-Darbord/pharo-encoding:main/src';
	load: #( 'default' 'DetectionInspector' 'CodePages' )
```

This writes a French text as a program of DOS did. Then it reads the file in the
encoding that it guesses, and writes it again in UTF-8:

```smalltalk
| old new |
old := FileSystem memory / 'letter.txt'.
old binaryWriteStreamDo: [ :out |
	out nextPutAll: ((TextCodePage named: 'cp850') encode: 'Le garçon a mangé une pêche.') ].
new := FileSystem memory / 'letter-utf8.txt'.
new binaryWriteStreamDo: [ :out | out nextPutAll: (TextEncodingGuesser new contentsOfFile: old) utf8Encoded ].
new contents. "'Le garçon a mangé une pêche.'"
(TextEncodingGuesser new guessFile: old) encoding name. "'IBM850'"
```

The order in which you load the groups does not matter. Some things are particular
to these files:

- **Ties are usual.** The code pages of western Europe have most accents at the
  same bytes. The text above is the same in IBM437, IBM850, IBM863 and others, so
  `encodings` has them all.
- **Frames.** Programs drew tables, underlined titles and listings of directories
  with characters such as `║`, `═` and `├`. The guess knows which of them fit
  together, as in `├───GAMES`. It knows the signs `─`, `═`, `│` and `║` beside a
  word too.
- **Arabic and Hebrew.** IBM864 has the forms of the Arabic letters, and the guess
  counts them as the letters. It also knows a file that keeps its lines from
  left to right, as the screen showed them. It does not turn the lines round.
- **No page has these encodings.** When the bytes come from the web, give
  `encodings:` those of the standard.

Load the code pages only when you need them. A short text with one accent then
has more readings, so the confidence is lower. The measures are
[below](#files-of-dos).

## The answer

`candidates` has the possible readings, the most likely first. Each has a
confidence between 0 and 1, and a language when it is known.

- **A tie.** Several encodings often read the same text in the bytes. They are
  then one candidate, because nothing in the bytes can tell them apart.
  `encodings` has them all, and `encoding` the one that is used most.
- **Another encoding.** `encoding` is nil when the text is probably in an
  encoding that this project does not have. `otherEncodingName` names it when the
  form of the bytes shows it: UTF-32, UTF-7, HZ, EBCDIC and ISO-2022-KR.
- **Not text.** `isText` is false for a picture, an archive or a program.

```smalltalk
| guess |
guess := TextEncodingGuesser guess: ((TextEncoding named: 'windows-1252') encode: 'Le café est très bon à Orléans').
guess best isTie. "true"
(guess best encodings collect: [ :each | each name ]) includesAll: #( 'windows-1252' 'ISO-8859-15' ). "true"
```

```smalltalk
| guess |
guess := TextEncodingGuesser guess: #[ 137 80 78 71 13 10 26 10 0 0 0 13 73 72 68 82 0 0 1 0 ].
guess encoding. "nil"
guess isText. "false"
```

## Say what you know

A short text has little to tell. The guess is better when you know which
encodings or which languages are possible:

```smalltalk
| guesser |
guesser := TextEncodingGuesser new
	           encodings: #( 'windows-1250' 'iso-8859-2' );
	           languages: #( 'pl' );
	           yourself.
(guesser guess: #[ 191 243 179 119 ]) encoding name. "'windows-1250'"
```

The guess is then one of the encodings you gave, or none.
`TextEncodingGuesser languages` answers the codes of the languages it knows.

## How it decides

1. **What the form of the bytes proves.** A byte order mark, UTF-8, UTF-16 and
   UTF-32 without a mark, the escapes of ISO-2022-JP, plain ASCII, and data that
   is not text. A few control characters prove nothing, and neither do bytes of 0
   that fill the end of a file, nor the backspaces of old manual pages. Chinese,
   Japanese and Korean in UTF-16 must have characters that are usual there.
2. **The encodings of several bytes.** An encoding is out when more than one
   character in 200 is wrong in it. The others are ranked by how usual their
   characters are in Japanese, Korean and Chinese.
3. **The encodings of one byte.** Almost any bytes are valid in them. The guess
   reads the bytes in each encoding, and asks for each language how usual the
   pairs of characters are. A capital after a small letter is unusual. Signs that
   files often have, such as © and §, are not, unless they stand inside a word.
   In English they can also stand beside a word, because English words have only
   letters of ASCII. Curly quotes are as usual there as straight ones. The same
   character many times in a row counts once, because a stretched letter, as in
   `schööööön`, tells no more than one. A row of four or more that stands alone is
   a line or a row of signs such as `·····`, and not of letters. A character that
   stands alone between spaces counts once in the whole text, because it is mostly
   a sign: the one before each line of a list, or the side of a table. In a
   language with another alphabet than the Latin one, such as Russian, a text must
   have a word of two such letters. The characters of a frame are usual when their
   lines meet, as in `╔═╗`.

The confidence compares the best reading with the others, and with the case that
none is right.

A file is read in blocks of 64 KB. Plain ASCII at the start is passed over, and
the reading stops when the answer is certain, or after 256 KB of the rest.

## What it cannot tell

- **Two encodings with the same text.** This is a tie, as above.
- **Encodings with nearly the same letters.** Romanian in ISO-8859-16 is nearly
  the same bytes as in windows-1250, and the guess takes windows-1250.
  A text in a relative of an encoding is taken for that encoding, also with a high
  confidence. Without the code pages, this is so for KZ-1048 and KOI8-T, which are
  taken for windows-1251 or KOI8-R, and for IBM1125, which is taken for IBM866.
- **The code pages of DOS, when they are not loaded.** The guess then mostly
  answers that the encoding is another one, and does not say which.
- **Kazakh pages that are mostly in Russian.** They are read as windows-1251, and
  the few Kazakh letters are wrong.
- **Tables without spaces.** A text that is mostly frames, with a word right
  beside each double line, as in `║DOS║`, can get no answer. A listing of two or
  three short names can get another encoding.
- **Short lists with a sign.** In a list of two or three lines, the sign before
  each line can be all that the bytes tell. The answer can then be wrong, as for
  one accent. With the code pages it can be one of DOS, also for a text of Windows.
  The same is true for a sign that is rare in files, such as `¬`, `¶` or `¯`.
- **The signs `¤` and `€`.** `¤` in windows-1252 is the same byte as `€` in
  ISO-8859-15, so the guess can read a row of one as a row of the other.
- **Pictures made of characters.** Programs of DOS drew pictures with the
  characters of IBM437. They have no words, so the guess cannot tell much.
- **The code pages 720 and 856**, for Arabic and Hebrew. They are not here. A
  text in 720 gets no answer. The letters of 856 are at the same bytes as in
  IBM862, so that is the answer.
- **One accent.** One letter in a short text can fit in two encodings. This is
  most frequent for macintosh: `llegó` is `lleg—` in windows-1252. It also
  happens with other encodings, such as ISO-8859-2 and windows-1254. The code
  pages add more cases: the only letter ß of a German text in macintosh is the
  byte of ž in IBM852. The
  confidence can then be above 0.5, so that the text is read wrongly without an
  error. For texts of a few words, ask for `minimumConfidence: 0.9`. Wrong
  answers are rare there, but more texts are not read.
- **A sign beside a word.** In a text of two or three English words, a sign with
  no space can be taken for a letter: `Software by ACME© 1999` becomes
  `Software by ACMEŠ 1999`. In a longer English text it is mostly read as a sign.
  In other languages, a sign just before or after a letter is mostly taken for a
  letter.
- **Short data with control characters.** When a text of some 50 bytes has two or
  more control characters inside, the answer is mostly that it is not text. This
  is not so for UTF-16, where such bytes are parts of characters.
- **Short UTF-16 without a mark.** UTF-16 is found by its bytes that are control
  characters in other encodings. A line of Chinese or Japanese can have none.
  It then gets another encoding, or none.
- **A text with names of many languages.** They count as strange, and a text with
  many of them can get another encoding, or none.
- **A text in two languages.** Each reading supposes one language. An English book
  with whole passages in French can get no answer. This also happens to some long
  texts in one language that are written in an unusual way, such as old poetry.
- **Joined pieces of ISO-2022-JP**, with an escape that no character follows. The
  standard counts this as an error, so the guess does not name ISO-2022-JP.
- **A language that it does not know.** The confidence is then low, or there is no
  answer.

Look at the text before you change a file for good. The page **Encodings** of
the inspector shows it under each candidate: see
[Reading and writing](usage.md#the-inspector).

## How often it is right

An answer is right when it names the encoding, or when it reads the same text.
`scripts/compare-detectors.py` has this rule, and applies it to all detectors.
The measures are of December 2026, with the group `Tests`, so with the code pages
loaded.

### The test files of chardet

[chardet/test-data](https://github.com/chardet/test-data), at commit
`632c0af091d13dd3d81e06789dacf7255505c1e9`, has 3,139 files. They are the
tests of chardet itself. No table of this project is made from them.

| | charset-normalizer 3.5.3 | chardet 7.8.0 | This project |
|---|--:|--:|--:|
| 2,031 files in one of the 40 encodings: right | 92.3 % | 99.7 % | 98.5 % |
| of these, by name | 1,751 | 1,917 | 1,826 |
| of these, by the same text | 123 | 107 | 175 |
| 258 files in one of the 19 code pages: right | 64.7 % | 96.5 % | 94.2 % |
| 850 files in another encoding, or not text: right | 77.5 % | 99.8 % | 98.1 % |
| Answers with a confidence of 0.9 or more: right | 86.7 % | 99.9 % | 98.8 % |

For the 850 files, this project is right when it answers no encoding. The
others can also name it, because they know more encodings.

Many of the 2,031 files are in ASCII, UTF-8 or UTF-16, which are easy.
Without them, 1,053 files are left: charset-normalizer is right on 86.0 %,
chardet on 99.3 % and this project on 97.2 %.

The right answers for each encoding of the first part, with the names that the
folders have:

| Encoding of the files | Files | charset-normalizer | chardet | This project |
|---|--:|--:|--:|--:|
| ascii | 32 | 32 | 32 | 32 |
| big5 | 29 | 29 | 29 | 29 |
| cp866 | 37 | 32 | 37 | 37 |
| cp874 | 8 | 8 | 8 | 8 |
| cp932 | 9 | 7 | 9 | 8 |
| cp949 | 8 | 8 | 8 | 8 |
| euc-jp | 32 | 32 | 32 | 32 |
| euc-kr | 37 | 37 | 37 | 37 |
| gb18030 | 9 | 9 | 9 | 9 |
| gb2312 | 25 | 24 | 25 | 25 |
| iso-2022-jp | 8 | 8 | 8 | 8 |
| iso-8859-1 | 70 | 59 | 70 | 67 |
| iso-8859-10 | 8 | 4 | 8 | 7 |
| iso-8859-11 | 3 | 3 | 3 | 3 |
| iso-8859-13 | 16 | 7 | 16 | 16 |
| iso-8859-14 | 19 | 8 | 19 | 17 |
| iso-8859-15 | 42 | 25 | 38 | 39 |
| iso-8859-16 | 22 | 13 | 19 | 15 |
| iso-8859-2 | 69 | 51 | 69 | 69 |
| iso-8859-3 | 13 | 2 | 13 | 13 |
| iso-8859-4 | 15 | 10 | 15 | 12 |
| iso-8859-5 | 51 | 50 | 51 | 51 |
| iso-8859-6 | 15 | 15 | 15 | 15 |
| iso-8859-7 | 17 | 15 | 17 | 17 |
| iso-8859-8 | 3 | 3 | 3 | 3 |
| iso-8859-9 | 40 | 37 | 40 | 39 |
| koi8-r | 25 | 25 | 25 | 25 |
| koi8-u | 11 | 11 | 11 | 11 |
| maccyrillic | 38 | 37 | 38 | 38 |
| macroman | 46 | 28 | 46 | 42 |
| shift-jis | 3 | 3 | 3 | 3 |
| shift_jis | 34 | 34 | 34 | 34 |
| tis-620 | 8 | 8 | 8 | 8 |
| utf-16 | 220 | 220 | 220 | 220 |
| utf-16be | 153 | 149 | 153 | 153 |
| utf-16le | 154 | 150 | 154 | 154 |
| utf-8 | 268 | 267 | 268 | 268 |
| utf-8-sig | 151 | 150 | 151 | 151 |
| windows-1250 | 46 | 46 | 46 | 46 |
| windows-1251 | 63 | 63 | 63 | 63 |
| windows-1252 | 49 | 35 | 49 | 48 |
| windows-1253 | 8 | 8 | 8 | 8 |
| windows-1254 | 14 | 13 | 14 | 14 |
| windows-1255 | 25 | 25 | 25 | 25 |
| windows-1256 | 46 | 46 | 46 | 43 |
| windows-1257 | 18 | 14 | 18 | 17 |
| windows-1258 | 14 | 14 | 14 | 14 |
| All | 2031 | 1874 | 2024 | 2001 |

The confidence of charset-normalizer is 1 less the disorder that it reports,
because it gives no number for the confidence.

### News

No detector was made with this set. It has 664 articles of Wikinews in 27
languages, in `data/news`. Each is written in the encodings that old texts of
its language had, and cut to 50, 200 and 2,000 bytes. This makes 4,242 files,
all in one of the 40 encodings.

| Size in bytes | charset-normalizer 3.5.3 | chardet 7.8.0 | This project |
|---|--:|--:|--:|
| 50 | 63.8 % | 96.3 % | 97.8 % |
| 200 | 80.0 % | 97.8 % | 98.1 % |
| 2,000 | 81.0 % | 98.9 % | 99.0 % |
| All | 74.9 % | 97.7 % | 98.3 % |

Of the answers with a confidence of 0.9 or more, this project has 3,875, and
99.9 % are right. chardet gives such a confidence to 244 answers, all right, and
charset-normalizer to 4,202, of which 75.3 % are right.

All three also have to choose among encodings that the set does not have, such as
those of DOS. Without the code pages, this project is right on 4,174 files and not
on 4,170.

| Encoding of the files | Files | charset-normalizer | chardet | This project |
|---|--:|--:|--:|--:|
| big5 | 42 | 42 | 42 | 42 |
| cp866 | 75 | 75 | 75 | 75 |
| euc-jp | 75 | 75 | 75 | 75 |
| euc-kr | 75 | 73 | 75 | 75 |
| gb18030 | 66 | 66 | 66 | 66 |
| gbk | 66 | 66 | 66 | 66 |
| iso-2022-jp | 75 | 75 | 75 | 75 |
| iso-8859-15 | 297 | 170 | 293 | 297 |
| iso-8859-16 | 75 | 26 | 25 | 25 |
| iso-8859-2 | 297 | 177 | 297 | 297 |
| iso-8859-5 | 216 | 213 | 216 | 216 |
| iso-8859-6 | 72 | 67 | 72 | 72 |
| iso-8859-7 | 75 | 68 | 75 | 75 |
| iso-8859-8 | 75 | 59 | 75 | 75 |
| koi8-r | 150 | 127 | 150 | 150 |
| koi8-u | 75 | 68 | 75 | 75 |
| maccyrillic | 150 | 125 | 149 | 150 |
| macroman | 450 | 191 | 424 | 432 |
| shift_jis | 75 | 75 | 75 | 75 |
| windows-1250 | 297 | 257 | 293 | 296 |
| windows-1251 | 291 | 290 | 290 | 291 |
| windows-1252 | 744 | 452 | 731 | 743 |
| windows-1253 | 75 | 73 | 75 | 75 |
| windows-1254 | 75 | 36 | 75 | 74 |
| windows-1255 | 75 | 59 | 75 | 74 |
| windows-1256 | 147 | 123 | 147 | 147 |
| windows-874 | 57 | 51 | 57 | 57 |
| All | 4242 | 3179 | 4143 | 4170 |

### Files of DOS

This set has the code pages, in the languages that they were made for. The texts
are the same news. For the 16 languages that have no news here, they are the
sentences of [FLORES-200](https://github.com/facebookresearch/flores), under
[CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/). No table of this
project is made from them, and they are not in the repository. Each text is cut to
50, 200 and 2,000 bytes.

4,251 files are in a code page, 1,417 of each size:

| Size in bytes | charset-normalizer 3.5.3 | chardet 7.8.0 | This project |
|---|--:|--:|--:|
| 50 | 44.0 % | 95.9 % | 94.1 % |
| 200 | 64.7 % | 96.1 % | 99.2 % |
| 2,000 | 68.5 % | 95.2 % | 99.9 % |
| All | 59.1 % | 95.7 % | 97.7 % |

| Encoding of the files | Files | charset-normalizer | chardet | This project |
|---|--:|--:|--:|--:|
| cp1125 | 75 | 75 | 75 | 75 |
| cp437 | 522 | 226 | 510 | 493 |
| cp737 | 75 | 73 | 75 | 75 |
| cp775 | 225 | 169 | 225 | 218 |
| cp850 | 894 | 355 | 869 | 857 |
| cp852 | 522 | 336 | 520 | 516 |
| cp855 | 441 | 434 | 441 | 441 |
| cp857 | 75 | 56 | 75 | 74 |
| cp858 | 225 | 113 | 219 | 216 |
| cp860 | 75 | 5 | 75 | 72 |
| cp861 | 75 | 1 | 75 | 74 |
| cp862 | 75 | 63 | 75 | 75 |
| cp863 | 75 | 18 | 75 | 75 |
| cp864 | 72 | 0 | 5 | 72 |
| cp865 | 150 | 41 | 150 | 146 |
| cp869 | 75 | 75 | 75 | 75 |
| koi8-t | 75 | 73 | 75 | 75 |
| kz1048 | 75 | 49 | 75 | 75 |
| ptcp154 | 450 | 349 | 381 | 450 |
| All | 4251 | 2511 | 4070 | 4154 |

Most wrong answers of this project are texts of 50 bytes with one accent. They
are read as windows-1252 or macintosh, mostly with a confidence below 0.9.

750 more files have the sentences of FLORES-200 in the encodings of Windows.
charset-normalizer is right on 466 of them, chardet on 745, and this project on
747. None is taken for a code page of DOS.

Over all 5,001 files, 4,448 answers of this project have a confidence of 0.9 or
more, and four of them are wrong. chardet gives such a confidence to 157 answers,
all right, and charset-normalizer to 4,912, of which 60.6 % are right.

### Zinc

Pharo has `ZnCharacterEncoder class >> detectEncoding:`, which knows a few
cases. With the same files of chardet and the same rule, it is right on 31.5 % of
the 2,031 files. It always answers an encoder, and never says that it does not
know.

## To repeat it

Get the files of chardet. They state no licence, so do not store them in a
repository. Then ask this project, with the group `Tests` loaded:

```sh
git clone https://github.com/chardet/test-data check
git -C check checkout 632c0af091d13dd3d81e06789dacf7255505c1e9
```

```smalltalk
(TextGuessCheck on: 'check' asFileReference) writeTo: 'pharo.tsv' asFileReference
```

Ask the two others, and compare:

```sh
python -m pip install --require-hashes -r scripts/detectors.txt
python scripts/compare-detectors.py ask check chardet chardet.tsv
python scripts/compare-detectors.py ask check charset-normalizer charset-normalizer.tsv
python scripts/compare-detectors.py report check charset-normalizer.tsv chardet.tsv pharo.tsv
```

For the news, this writes the files. The rest is the same:

```sh
python scripts/compare-detectors.py news data/news news
```

For the old files, it also needs the archive of FLORES-200, and checks that it is
the same:

```sh
curl -O https://dl.fbaipublicfiles.com/nllb/flores200_dataset.tar.gz
python scripts/compare-detectors.py old-files data/news flores200_dataset.tar.gz old
```

Each pull request that changes the code runs the check with the files of
chardet. It fails when this project has fewer right answers than
charset-normalizer, or when fewer than nine in ten of its sure answers are right.
