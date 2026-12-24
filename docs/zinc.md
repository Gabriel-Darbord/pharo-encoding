# With Zinc

Zinc is the part of Pharo that reads files and talks to web servers. It asks an
encoder for the characters of a stream. This project gives it encoders for the
encodings of the standard. It does not change a method of Zinc.

## Give an encoding

Where Zinc takes an encoder, a program can give an encoding. This needs no
switch:

```smalltalk
#[ 147 250 150 123 ] decodeWith: (TextEncoding named: 'shift_jis'). "'日本'"
'日本' encodeWith: (TextEncoding named: 'shift_jis'). "#[147 250 150 123]"
(ZnCharacterReadStream on: #[ 147 250 150 123 ] readStream encoding: (TextEncoding named: 'shift_jis')) upToEnd. "'日本'"
```

```smalltalk
'export.csv' asFileReference readStreamEncoded: (TextEncoding named: 'shift_jis') do: [ :stream | stream upToEnd ]
```

## Let Zinc find the encodings

`ZnClient` looks for an encoder by the name in the header of an answer. When
Zinc does not know the name, it takes UTF-8 and says nothing. The page is then
an error, or wrong text. This is how Zinc is without the switch, also when this
project is loaded:

```smalltalk
TextZnEncoder isEnabled. "false"
(ZnCharacterEncoder newForEncoding: 'shift_jis') class. "ZnUTF8Encoder"
```

There are three positions:

| Message | Effect |
|---|---|
| `TextZnEncoder enable` | Zinc finds the labels of the standard that it does not know. All others stay as they are |
| `TextZnEncoder enableBeforeZinc` | The labels that Zinc knows have the meaning of the standard too. ISO-8859-1 is then windows-1252, as in a browser |
| `TextZnEncoder disable` | Zinc is as it was before |

After `enable`, a page in Shift_JIS is read as such:

```smalltalk
TextZnEncoder enable.
ZnClient new get: 'http://www.example.com/a-page-in-shift-jis'
```

The image keeps the choice when it is saved. To unload the project, send
`disable` first.

The names of UTF-8 and UTF-16 that Zinc knows stay with it in every position.

With `enableBeforeZinc`, three of Zinc's own tests in `ZnCharacterEncoderTest`
fail, because they ask for the meaning that Zinc gives: `testBeLenient`,
`testDetectEncoding` and `testAllByteEncoderDomains`. With `enable`, all pass.

## What to know

- The encoders are strict, as those of Zinc: wrong bytes signal
  `ZnCharacterEncodingError`. After `beLenient`, which `ZnClient` sends, they
  give U+FFFD.
- A character that the encoding does not have is an error in both modes.
- A byte order mark at the start of a stream wins over the encoding.
- ISO-2022-JP has modes, and Zinc does not say when a text ends. So a stream
  that Zinc writes in ISO-2022-JP can stop without the three bytes that go back
  to ASCII. `encodeString:` writes them, and so does the `writeStreamOn:` of
  this project.
- A stream of Zinc that is read by character, as `upToEnd` and `nextLine` do,
  can lose the end of a text that is cut. This needs a text in ISO-2022-JP that
  stops inside an escape sequence: the last U+FFFD is then missing, and
  sometimes a `$` or a `(` after it. A strict encoder signals an error there.
  The other case is a text of two bytes, the first two of the byte order mark
  of UTF-8. `decodeBytes:` and `readStreamOn:` lose nothing.
- `ZnClient` looks at the header of an answer, not into the page. The page
  [Which encoding is it?](finding.md) shows how to do as a browser does.
- Reading by character or by line through a stream of Zinc is slow. The page
  [Speed](performance.md) has the numbers. For a large file, use `readStreamOn:`.
