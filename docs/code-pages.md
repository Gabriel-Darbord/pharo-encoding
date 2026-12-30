# Code pages

Old files can be in an encoding that the
[Encoding Standard](https://encoding.spec.whatwg.org/) does not have. The group
`CodePages` reads and writes 19 of them: the code pages of DOS, and four
encodings of Cyrillic. The class `TextCodePage` answers them by name:

```smalltalk
(TextCodePage named: 'cp850') decode: #[ 71 129 116 101 114 32 154 98 101 114 ]. "'Güter Über'"
(TextCodePage named: 'cp850') encode: 'Güter'. "#[71 129 116 101 114]"
```

They do all that the other encodings do: files, texts in pieces, and wrong
bytes. See [Reading and writing](usage.md).

## Turn an old file into UTF-8

This writes a text of DOS to a file, as an old program would. Then it reads the
file in the code page 850 and writes it again in UTF-8:

```smalltalk
| old new |
old := FileSystem memory / 'letter.txt'.
old binaryWriteStreamDo: [ :out | out nextPutAll: #[ 80 131 116 130 32 133 32 53 32 70 ] ].
new := FileSystem memory / 'letter-utf8.txt'.
old binaryReadStreamDo: [ :in |
	new binaryWriteStreamDo: [ :out |
		| text |
		text := TextEncoding utf8 writeStreamOn: out.
		text nextPutAll: ((TextCodePage named: 'cp850') readStreamOn: in) upToEnd.
		text close ] ].
new contents. "'Pâté à 5 F'"
```

When you do not know the encoding, [the guess](detection.md#old-files) can tell
it.

## The encodings

| Name | Other names | For |
|---|---|---|
| IBM437 | `cp437` | The first PC: English and some of western Europe |
| IBM737 | `cp737` | Greek |
| IBM775 | `cp775` | Estonian, Latvian, Lithuanian |
| IBM850 | `cp850` | Western Europe |
| IBM852 | `cp852` | Central Europe |
| IBM855 | `cp855` | Cyrillic, most in Serbia, Macedonia and Bulgaria |
| IBM857 | `cp857` | Turkish |
| IBM00858 | `cp858` | IBM850 with the euro sign in the place of ı |
| IBM860 | `cp860` | Portuguese |
| IBM861 | `cp861`, `cp-is` | Icelandic |
| IBM862 | `cp862`, `dos-862` | Hebrew |
| IBM863 | `cp863` | French in Canada |
| IBM864 | `cp864` | Arabic |
| IBM865 | `cp865` | Danish, Norwegian |
| IBM869 | `cp869`, `cp-gr` | Greek |
| IBM1125 | `cp1125`, `cp866u`, `ruscii` | Ukrainian |
| KZ-1048 | `kz1048`, `rk1048`, `strk1048-2002` | Kazakh, for Windows |
| PTCP154 | `pt154`, `cp154`, `cyrillic-asian` | Cyrillic of Asia: Kazakh, Kyrgyz, Tatar, Bashkir |
| KOI8-T | `koi8_t` | Tajik |

The labels are all the names that IANA, Python and Windows give, and
`(TextCodePage named: 'cp850') labels` answers them.

The code page 866, for Russian, is in the standard:
`TextEncoding named: 'cp866'` answers it. The Asian ones, such as 932, are the
encodings of the standard with one or two bytes. DOS had more code pages, such as
720 for Arabic and 856 for Hebrew. They are not here.

## Apart from the standard

A browser does not know these encodings. So a page or a server that names one
must not get it, and `TextEncoding` does not answer them, also when the group is
loaded:

```smalltalk
TextEncoding named: 'cp850' ifAbsent: [ 'unknown' ]. "'unknown'"
(TextEncodingSniffer bytes: '<meta charset=cp850>' asByteArray) encoding. "nil"
```

The search for the encoding of a page, the encoders for Zinc and
`TextZnClientEncoding` all ask `TextEncoding`. A program can still choose a code
page itself, by giving the object in the place of a label. For example,
`TextZnClientEncoding >> defaultEncoding:` takes one.

## Bytes and characters

Each byte and each character gives the same as in Python 3.14. The tables come
from its codecs: see [Tables](tables.md).

- **The bytes of a byte order mark are characters.** EF BB BF is a frame drawn
  around a word in DOS, `´╗┐`. Send `followByteOrderMark` to a decoder for the
  other rule.
- **Some bytes have no character.** They are 3 in IBM857, 6 in IBM864, 9 in
  IBM869, 1 in KZ-1048 and 19 in KOI8-T. They are read as U+FFFD, as wrong bytes
  are.
- **The bytes below 32 are control characters.** DOS showed them as pictures,
  such as ☺ for the byte 1.
- **IBM864 has the forms of the Arabic letters**, and not the letters
  themselves. It writes no text with plain letters. Its byte 25 is the Arabic
  percent sign, so it does not write `%`.
- **IBM862 has only letters**: no vowel points. Old programs often kept the
  lines of Hebrew in the order of the screen, from left to right. The text then
  comes out in this order.

## Other tables

We compared the tables with others, and the ones of Python are here in each case.

| Table | Encodings | What differs |
|---|---|---|
| [Unicode](https://www.unicode.org/Public/MAPPINGS/VENDORS/MICSFT/PC/), from Microsoft | All of DOS except 858 and 1125 | Nothing |
| [Unicode](https://www.unicode.org/Public/MAPPINGS/VENDORS/MISC/KZ1048.TXT) | KZ-1048 | Nothing |
| [IANA](https://www.iana.org/assignments/charset-reg/PTCP154) | PTCP154 | Nothing |
| GNU C Library 2.40 | KOI8-T | Nothing |
| Windows, by .NET | All of DOS except 1125 | See below |
| ICU, `ibm-1125_P100-1997` | IBM1125 | The bytes FA and FB are ÷ and ± in ICU, and · and √ here, as in IBM866. ICU also changes the places of the control characters 1A, 1C and 7F |

Windows 11 differs from the table of Microsoft that Unicode publishes. This
project follows the table of Unicode:

| Encoding | Bytes | In Windows | Here |
|---|---|---|---|
| IBM857 | D5, E7, F2 | Private characters U+F8BB to U+F8BD | No character |
| IBM864 | 25 | `%` | U+066A, the Arabic percent sign |
| IBM864 | 9B, 9C, 9F, A6, A7, FF | Control or private characters | No character |
| IBM869 | 80 to 85, 87, 93, 94 | Control characters | No character |

Zinc has the code page 850, with the same characters.
