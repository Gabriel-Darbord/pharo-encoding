# Reading and writing

## Find an encoding

```smalltalk
(TextEncoding named: 'sjis') name. "'Shift_JIS'"
(TextEncoding named: ' Latin1 ') name. "'windows-1252'"
(TextEncoding named: 'nonsense' ifAbsent: [ nil ]). "nil"
TextEncoding all size. "40"
```

The standard gives each encoding several names, which it calls labels. Upper
and lower case are the same, and spaces around a label do not count.

`named:` signals `TextUnknownEncoding` for a label that the standard does not
have. Some labels are a surprise: `latin1`, `iso-8859-1` and `us-ascii` are
windows-1252, because so many old pages say one and use the other. The page
[Differences](differences.md) has more.

The encoding `replacement` is for names that are not safe to read, such as
`iso-2022-kr` and `hz-gb-2312`. It reads any text as one U+FFFD.

## Read

Reading takes bytes and gives a string.

```smalltalk
(TextEncoding named: 'big5') decode: #[ 164 164 164 229 ]. "'中文'"
```

There are two answers to wrong bytes. `decode:` puts the character U+FFFD in
their place, exactly where a browser puts it:

```smalltalk
((TextEncoding named: 'euc-kr') decode: #[ 65 255 66 ]) asArray collect: [ :each | each asInteger ]. "#(65 65533 66)"
```

`decodeStrictly:` signals `TextMalformedBytes`. The error knows the wrong bytes
and their offset, which counts the bytes before them:

```smalltalk
[ (TextEncoding named: 'euc-kr') decodeStrictly: #[ 65 255 66 ] ]
	on: TextMalformedBytes
	do: [ :error | error offset -> error bytes ]. "1->#[255]"
```

A handler can resume the error with another character, or with none for U+FFFD.
The reading then goes on after the wrong bytes:

```smalltalk
[ (TextEncoding named: 'euc-kr') decodeStrictly: #[ 65 255 66 ] ]
	on: TextMalformedBytes
	do: [ :error | error resume: $? ]. "'A?B'"
```

## Write

Writing takes a string and gives bytes. The standard has three answers to a
character that the encoding does not have.

An error, `TextUnencodableCharacter`, which knows the character and its
position. A handler can resume it with a string to write instead:

```smalltalk
[ (TextEncoding named: 'shift_jis') encode: 'café' ]
	on: TextUnencodableCharacter
	do: [ :error | error position -> error codePoint ]. "4->233"
[ (TextEncoding named: 'shift_jis') encode: 'café' ]
	on: TextUnencodableCharacter
	do: [ :error | error resume: 'e' ]. "#[99 97 102 101]"
```

A numeric reference, for a page of HTML:

```smalltalk
((TextEncoding named: 'shift_jis') encodeForHTML: 'café') asString. "'caf&#233;'"
```

What a URL needs. `queryIn:` is for the query of any URL, `specialQueryIn:` for
the one of an http or https URL, and `formIn:` for a name or a value of a form:

```smalltalk
(TextPercentEncoder specialQueryIn: (TextEncoding named: 'euc-jp')) encode: 'q=日本 語'. "'q=%C6%FC%CB%DC%20%B8%EC'"
(TextPercentEncoder formIn: (TextEncoding named: 'euc-jp')) encode: '日本 語'. "'%C6%FC%CB%DC+%B8%EC'"
```

The standard reads UTF-16 and does not write it. `canEncode` tells the
encodings that can write, and `outputEncoding` answers the one that a browser
writes with, which is UTF-8 for those that cannot:

```smalltalk
(TextEncoding named: 'utf-16le') canEncode. "false"
(TextEncoding named: 'utf-16le') outputEncoding name. "'UTF-8'"
```

Half of a surrogate pair is not a character. It is written as U+FFFD.

## Text in pieces

A character may be cut between two pieces. A decoder keeps its first bytes
until the others arrive:

```smalltalk
| decoder |
decoder := (TextEncoding named: 'gb18030') newDecoder.
decoder decode: #[ 214 ]. "''"
decoder decode: #[ 208 206 ]. "'中'"
decoder decode: #[ 196 ]. "'文'"
decoder finish. "''"
```

Send `finish` at the end. A character that is cut there is wrong, and only the
decoder can know it. The decoder is lenient until it gets `beStrict`.

An encoder does the same in the other direction. Its `finish` answers the bytes
that end a text. ISO-2022-JP has some.

```smalltalk
| encoder |
encoder := (TextEncoding named: 'iso-2022-jp') newEncoder.
encoder encode: '日本'. "#[27 36 66 70 124 75 92]"
encoder finish. "#[27 40 66]"
```

A decoder and an encoder are for one text at a time, and one process.

## Streams and files

`readStreamOn:` answers a stream of characters over a binary stream. It holds
one block of the file, so a file of any size takes the same memory.

```smalltalk
| path copy |
path := 'export.csv' asFileReference.
copy := 'copy.csv' asFileReference.
path binaryReadStreamDo: [ :bytes |
	copy binaryWriteStreamDo: [ :out |
		| input output |
		input := (TextEncoding named: 'shift_jis') readStreamOn: bytes.
		output := TextEncoding utf8 writeStreamOn: out.
		[ input atEnd ] whileFalse: [ output nextPutAll: (input next: 10000) ].
		output finish ] ]
```

Send `finish` or `close` to a stream that writes: it holds the last characters
until then.

The stream understands `next`, `next:`, `peek`, `peekFor:`, `nextLine`,
`linesDo:`, `upTo:`, `upToEnd`, `skip:` and `atEnd`. It goes forward only. To
read strictly, send `beStrict` to its decoder:

```smalltalk
| stream |
stream := (TextEncoding named: 'euc-kr') readStreamOn: #[ 65 255 66 ] readStream.
stream decoder beStrict.
[ stream upToEnd ] on: TextMalformedBytes do: [ :error | error offset ]. "1"
```

## The byte order mark

Some files start with the character U+FEFF, which shows that they are UTF-8 or
UTF-16. At the start of a text, a mark **wins over the label**, as in a
browser. A page that says Shift_JIS and starts with the mark of UTF-8 is read
as UTF-8. The mark is not in the text.

```smalltalk
| decoder |
decoder := (TextEncoding named: 'shift_jis') newDecoder.
decoder decodeAll: #[ 16rEF 16rBB 16rBF 16rC3 16rA9 ]. "'é'"
```

A decoder can have another rule. `skipByteOrderMark` skips the mark of its own
encoding and no other, as the class `TextDecoder` of JavaScript does.
`keepByteOrderMark` reads the mark as a character.

No encoder writes a mark. To have one, write it first:

```smalltalk
TextEncoding utf8 byteOrderMark. "#[239 187 191]"
```

## The inspector

Inspect a `ByteArray` and open the page **Text**. It shows each character
beside its bytes. Wrong bytes are red. A list at the top chooses the encoding.
It starts with the one that the bytes name, or with UTF-8.

```smalltalk
#[ 16r41 16r82 16rA0 16r82 ] inspect
```

The fonts that come with Pharo do not have Chinese, Japanese and Korean
characters and show a box in their place. The column of code points is right
all the same. To see the characters, choose a font that has them in the
settings of Pharo.

The page shows the first bytes of a large array only. To work with the same
parts in a program:

```smalltalk
(TextSegment segmentsOf: #[ 16r41 16r82 16rA0 16r82 ] in: (TextEncoding named: 'shift_jis')) collect: [ :each | each isWrong ]. "#(false false true)"
```

With the group `DetectionInspector`, the inspector has one more page,
**Encodings**. It guesses in which encodings the bytes can be, and shows the text
under the one you select: see [Guessing an encoding](detection.md).
