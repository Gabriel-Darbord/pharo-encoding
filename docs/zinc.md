# With Zinc

Zinc is the part of Pharo that reads files and talks to web servers. It asks an
encoder for the characters of a stream. This project gives it encoders for the
encodings of the standard. It does not change a method of Zinc.

There are three ways, and each works without the others:

| You want | Use |
|---|---|
| One stream or one file in a known encoding | [Give an encoding](#give-an-encoding) |
| One `ZnClient` that reads and writes as a browser does | [One client](#one-client) |
| All of Zinc to know the names of the standard | [The switch](#let-zinc-find-the-encodings) |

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

## One client

`TextZnClientEncoding on:` changes one client. The other clients of the image,
and the switch below, stay as they are:

```smalltalk
| client |
client := ZnClient new.
TextZnClientEncoding on: client.
client get: 'http://www.example.com/a-page-in-shift-jis'.
client entity encoding.
client entity label.
client entity reason
```

`encoding` is the encoding that was used, and `label` is the name in the header.
`reason` says why:

| Reason | The encoding comes from |
|---|---|
| `#byteOrderMark` | The first bytes. They win over all others, as in a browser |
| `#chosen` | `encoding:` or `readEncoding:`, which the program sent |
| `#contentType` | The label in the header Content-Type |
| `#default` | `defaultEncoding:`, or UTF-8 when the header has no label |
| `#unknownLabel` | Nothing: the standard does not have this label. The contents are an error, `TextUnknownEncoding`, unless there is a `defaultEncoding:` |
| `#binary` | Nothing: the answer is not a text, and stays bytes |

Nothing is guessed, and the client does not look into a page. The page
[Which encoding is it?](finding.md) shows how to do that. JSON is always in
UTF-8, and its header has no label. So a `defaultEncoding:` is wrong for a client
that also reads JSON.

A `ZnClient` is for one process at a time, and so is its `TextZnClientEncoding`.

### Two clients at the same time

Each answer has a decoder of its own. Here two clients ask at the same time for
the byte 80 hex, in a text whose header says ISO-8859-1. The first client reads
it as a browser does, and has the euro sign. The second one is an ordinary
client, and has the control character that Zinc gives. The server of the example
is in the group `Tests`.

```smalltalk
| server browser ordinary answers done |
server := TextLoopbackServer answering: [ :request |
	ZnResponse ok: (ZnByteArrayEntity with: #[ 128 ] type: 'text/plain;charset=iso-8859-1') ].
browser := ZnClient new.
TextZnClientEncoding on: browser.
ordinary := ZnClient new.
answers := Array new: 2.
done := Semaphore new.
[ [ answers at: 1 put: (browser get: server localUrl) ] ensure: [ done signal ] ] fork.
[ [ answers at: 2 put: (ordinary get: server localUrl) ] ensure: [ done signal ] ] fork.
done wait; wait.
{ browser. ordinary } do: [ :each | each close ].
server stop.
answers collect: [ :each | each first codePoint printStringHex ]. "#('20AC' '80')"
```

### Wrong bytes

Wrong bytes give U+FFFD. After `beStrict` they are an error,
`TextMalformedBytes`. The client signals it when the program asks for the
contents, so the connection can still be used, and `entity reason` can be asked.

`keepBytes` keeps the bytes of each answer beside its text. `entity bytes` then
answers them, so that the program can read them again in another encoding:

```smalltalk
| client |
client := ZnClient new.
(TextZnClientEncoding on: client) keepBytes.
client get: 'http://www.example.com/'.
(TextEncoding named: 'euc-kr') decode: client entity bytes
```

An answer that ends too early is an error too, `ConnectionClosed`.

### A large answer

`read:do:` gives the text while it arrives. It holds one block of bytes, whatever
the size of the answer, and a slow reader makes the server wait:

```smalltalk
| client |
client := ZnClient new.
(TextZnClientEncoding on: client) read: [ client get: 'http://www.example.com/export' ] do: [ :text |
	text linesDo: [ :line | Transcript show: line; cr ] ]
```

A character whose bytes come in two pieces is read as one. When the block stops
before the end of the text, or an error stops it, the client closes the
connection and opens another one for its next request. This is also so when the
client signals an error before the block runs, as with `enforceHttpSuccess: true`
and an answer 404. `keepBytes` has no effect here, because nothing is kept. A
client with `beOneShot` cannot do this: Zinc refuses it before the request.

`downloadTo:` writes the bytes of an answer into a file as they come, without the
compression. It does not decode them, also when they are a text. As with every
`ZnClient`, the client stays `streaming` after it. When the answer is no success,
`downloadTo:` answers false and leaves the content on the connection. Send
`close` to the client then.

### Requests

A string that is the content of a request, as in `contents:` or
`post:contents:`, is written in the encoding of `writeEncoding:`, or in UTF-8. The
header has its name and the number of bytes. A character that the encoding does not have
is an error before anything is sent. After `beForHTML`, it is a numeric
reference, as in the form of a page.

`encoding:` chooses for both directions. The header of the answers then has no
effect.

A text of any size goes to the server in chunks, while it is read:

```smalltalk
| client |
client := ZnClient new.
client url: 'http://www.example.com/import'.
'export.txt' asFileReference readStreamDo: [ :text |
	(TextZnClientEncoding on: client)
		writeEncoding: 'iso-2022-jp';
		write: text type: 'text/plain' during: [ client post ] ]
```

The server must know requests in chunks, which some old ones do not. A string has
its length in the header, and works with all of them. A text in ISO-2022-JP ends
in ASCII, and the bytes for this are written once. It can be sent once only: a
redirect that asks for the same content again, 307, is an error. After 301, 302
or 303, the client sends a GET without content, as always.

### Forms

`writeEncoding:` has no effect on what Zinc writes itself. `formAt:put:` and
`queryAt:put:` always write UTF-8, and so does `addPart:` for the text of a part.
For a form in another encoding, write its fields with `TextPercentEncoder` and
send them as a string:

```smalltalk
| client form |
client := ZnClient new.
(TextZnClientEncoding on: client) writeEncoding: 'shift_jis'.
form := TextPercentEncoder formIn: (TextEncoding named: 'shift_jis').
client
	url: 'http://www.example.com/form';
	contents: 'name=' , (form encode: '日本') , '&town=' , (form encode: '東京');
	contentType: 'application/x-www-form-urlencoded';
	post
```

The header then also names the encoding, which a browser does not do. There is no
such way for the query of a URL: the `ZnUrl` of Zinc reads and writes a query in
UTF-8 only.

## Let Zinc find the encodings

This switch is for the whole image. A program that needs the encodings for one
server should use [one client](#one-client).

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

## Where the streams of Zinc differ

This is about `ZnCharacterReadStream`, `ZnCharacterWriteStream` and a `ZnClient`
without `TextZnClientEncoding`, also when they use an encoding of this project.
The streams of this project, and one client as above, do not have these limits.

- **The end of a text.** Zinc does not say to an encoder when a text ends. A
  stream that Zinc writes in ISO-2022-JP can stop without the three bytes that go
  back to ASCII. `encodeString:` writes them, and so does the `writeStreamOn:` of
  this project.
- **A text that is cut.** A stream of Zinc that is read by character, as
  `upToEnd` and `nextLine` do, can lose the end of it. This needs a text in
  ISO-2022-JP that stops inside an escape sequence: the last U+FFFD is then
  missing, and sometimes a `$` or a `(` after it. A strict encoder signals an
  error there. The other case is a text of two bytes, the first two of the byte
  order mark of UTF-8. `decodeBytes:` and `readStreamOn:` lose nothing.
- **An answer that is cut.** When the server closes the connection inside a
  chunk, an ordinary client says nothing, and has the character U+0000 for each
  byte that did not come.
- **An unknown name.** Zinc takes UTF-8 and says nothing.
- **U+FEFF.** The UTF-8 of Zinc removes this character everywhere in a text. The
  page [Differences](differences.md) has more of these.
- **Speed.** Reading by character or by line is slow. The page
  [Speed](performance.md) has the numbers. For a large file, use
  `readStreamOn:`.

## What to know of the encoders

- They are strict, as those of Zinc: wrong bytes signal
  `ZnCharacterEncodingError`. After `beLenient`, which `ZnClient` sends, they
  give U+FFFD.
- A character that the encoding does not have is an error in both modes.
- A byte order mark at the start of a stream wins over the encoding.
- `ZnClient` looks at the header of an answer, not into the page.
