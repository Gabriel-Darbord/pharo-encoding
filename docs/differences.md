# Differences

This project gives the result of the
[Encoding Standard](https://encoding.spec.whatwg.org/), also where another
program does otherwise. This page says where Pharo, Node and Python differ.

## Pharo

Pharo has the encoders of Zinc, `ZnCharacterEncoder` and its subclasses. These
are the encodings of Zinc in Pharo 14 beside those of the standard, by the
label with the name of the encoding.

| Encoding | In Zinc | What differs |
|---|---|---|
| UTF-8 | `ZnUTF8Encoder` | Zinc removes the character U+FEFF everywhere in a text, not only at its start. It signals an error for wrong bytes, also after `beLenient` |
| UTF-16BE, UTF-16LE | `ZnUTF16Encoder` | The label `utf-16` alone is the big-endian order in Zinc, and the little-endian one in the standard. Zinc reads a wrong half of a pair and the unit after it as one character. Zinc writes UTF-16, the standard does not |
| IBM866, KOI8-R, macintosh, windows-1256, x-mac-cyrillic | `ZnByteEncoder` | Nothing |
| KOI8-U | `ZnByteEncoder` | The bytes AE and BE are ў and Ў in the standard, and box-drawing characters in Zinc |
| ISO-8859-2 to ISO-8859-16, except ISO-8859-8-I | `ZnByteEncoder` | Zinc refuses the bytes 80 to 9F. The standard reads them as the control characters U+0080 to U+009F |
| windows-874, windows-1250 to windows-1258 | `ZnByteEncoder` | Zinc refuses the bytes between 80 and 9F that have no character. The standard reads them as control characters |
| windows-1255 | `ZnByteEncoder` | Also, Zinc refuses the byte CA, which is U+05BA in the standard |
| ISO-8859-8-I, x-user-defined, GBK, gb18030, Big5, EUC-JP, ISO-2022-JP, Shift_JIS, EUC-KR, replacement | none | Zinc answers an encoder for UTF-8 |

Some names have another meaning in the standard:

| Name | In Zinc | In the standard |
|---|---|---|
| `iso-8859-1`, `latin1` | The 256 first characters of Unicode, without 80 to 9F | windows-1252: 80 is €, 93 and 94 are the quotes “ and ” |
| `ascii` | 128 characters | windows-1252 |
| `us-ascii` | UTF-8, because Zinc does not know the name | windows-1252 |
| `tis-620` | UTF-8, because Zinc does not know the name | windows-874 |
| `gb2312` | UTF-8, because Zinc does not know the name | GBK |
| `ks_c_5601-1987` | UTF-8, because Zinc does not know the name | EUC-KR, with all the syllables of windows-949 |

Many labels of the standard are not known to Zinc, such as `l1`,
`csisolatin1` or `cp819`. Zinc then answers an encoder for UTF-8 without a
warning. This shows the labels that your image does not know:

```smalltalk
TextEncoding all flatCollect: [ :each |
	each labels reject: [ :label |
		label = 'utf-8' or: [
			ZnCharacterEncoder allSubclasses anySatisfy: [ :class | class handlesEncoding: label ] ] ] ]
```

The methods of `String` and `ByteArray` such as `utf8Decoded` use Zinc. Nothing
of this changes when you load this project, until you ask for it: see
[With Zinc](zinc.md).

## Node

`TextDecoder` in Node uses the library ICU. For UTF-8, UTF-16, GBK, gb18030,
x-user-defined and all the encodings of one byte, Node 24.15.0 answers as this
project for every sequence that we compared. For five encodings, it does not
follow the standard:

| Encoding | What Node does |
|---|---|
| Big5 | It uses the table of windows-950. The characters of Hong Kong are private characters or missing. The bytes 80 and FF are not wrong. The bytes that stand for two characters, such as 88 62, are not known |
| EUC-JP | It reads the bytes 80 to 9F as control characters. A wrong sequence of three bytes can give another number of U+FFFD |
| ISO-2022-JP | It takes a wrong escape sequence as a whole. A line end goes back to ASCII. It accepts the escape `ESC ( H`, which the standard does not have |
| Shift_JIS | The byte 80 is wrong. The control characters 1A, 1C and 7F change places. After a wrong lead byte, it drops an ASCII character that the standard keeps |
| EUC-KR | It has only the characters of the old EUC-KR, without the syllables that windows-949 added. The bytes 80 to 9F are control characters |

Browsers have their own code for these encodings, and the
[tests of the browsers](testing.md) agree with the standard. So we follow the
standard. A second implementation, written from the standard in JavaScript,
answers as this project for all these sequences.

## Python

Python 3.14 has codecs with the same names and other tables. We compared the
characters of two bytes that the standard has:

| Encoding | The codec with the same name | A better one |
|---|---|---|
| Shift_JIS | `shift_jis` refuses the 845 characters that windows added and reads six signs as others, such as ～ | `cp932` reads all of them as the standard does |
| EUC-JP | `euc_jp` refuses 457 characters and reads the same six signs as others | |
| EUC-KR | `euc_kr` refuses 8823 characters | `cp949` reads all of them as the standard does |
| GBK | `gbk` refuses 2150 characters. Most are private ones | `gb18030` reads all but 20 of them so. It refuses the byte 80, the euro sign |
| Big5 | `big5` refuses 4880 characters and reads 260 as others | `big5hkscs` refuses 192 and reads 11 as others |

The [code pages](code-pages.md) of DOS are the ones of Python, for each byte and
each character. That page also compares them with Unicode, Windows and ICU.

## What the standard itself does

These are rules of the standard, not mistakes. They can surprise:

- `shift_jis` reads the byte 5C as a backslash, not as the yen sign.
- A few characters are written as others. In the Japanese encodings, U+2212 is
  written as U+FF0D. In Shift_JIS and EUC-JP, ¥ is written as a backslash and
  the overline as a tilde. In ISO-2022-JP, half-width katakana are written as
  full-width ones.
- Big5 reads characters of Hong Kong that it does not write. EUC-JP reads the
  characters of JIS X 0212 and does not write them.
- GBK reads as gb18030 does. It writes only one and two bytes.
