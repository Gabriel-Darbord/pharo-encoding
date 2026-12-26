# Which encoding is it?

A program can know the encoding of some bytes without guessing, when something
names it. `TextEncodingSniffer` looks where a browser looks, in this order:

1. a byte order mark at the start of the bytes;
2. the `charset` of the header Content-Type;
3. for a page of HTML, a `meta` element in the first 1024 bytes, or an XML
   declaration at the start.

```smalltalk
| sniffer |
sniffer := TextEncodingSniffer bytes: '<meta charset="euc-jp">' asByteArray contentType: 'text/html'.
sniffer encoding name. "'EUC-JP'"
sniffer origin. "#meta"
```

The first that names an encoding of the standard wins. A name that the standard
does not have counts as nothing, and the search goes on:

```smalltalk
| sniffer |
sniffer := TextEncodingSniffer bytes: '<meta charset="euc-jp">' asByteArray contentType: 'text/html; charset=nonsense'.
sniffer encoding name. "'EUC-JP'"
```

`origin` answers `#byteOrderMark`, `#contentType`, `#meta`, `#xmlDeclaration` or
nil.

## A page from a server

`ZnClient` reads the text of an answer with the header alone, and so does
[a client with the standard](zinc.md#one-client). To look into the page too, ask
for the bytes:

```smalltalk
| client bytes encoding |
client := ZnClient new
	          beBinary;
	          url: 'http://www.example.com/';
	          yourself.
bytes := client get.
encoding := (TextEncodingSniffer
	             bytes: bytes
	             contentType: (client response headers at: 'Content-Type' ifAbsent: [ nil ])) encoding
	            ifNil: [ TextEncoding named: 'windows-1252' ].
encoding decode: bytes
```

The text can then go to any parser of HTML that takes a string. A page can
still have its old `meta` element, which no longer says the truth about the
string: tell the parser not to follow it, if it does.

## When nothing names it

`encoding` is then nil, and `TextEncodingSniffer` does not guess. What to do
depends on the text:

- For an old page, browsers often take windows-1252. In some countries they
  take another one.
- For XML without a declaration, the answer is UTF-8.
- For JSON, the answer is always UTF-8. Its standard says so, and a `charset` in
  the header of JSON has no meaning. Do not ask `TextEncodingSniffer`:
  use `TextEncoding utf8`.
- For an old file of a person or a program, ask who made it. When nobody knows,
  another package can guess from the characters: see
  [Guessing an encoding](detection.md). The pages of the inspector show if an
  encoding fits: see [Reading and writing](usage.md#the-inspector).

## Names with care

- A page that names UTF-16 in a `meta` element is read as UTF-8: the search
  could not have found the name in a page of UTF-16.
- A page that names `x-user-defined` in a `meta` element is read as
  windows-1252.

Both rules are of the [HTML Standard](https://html.spec.whatwg.org/multipage/parsing.html#determining-the-character-encoding).
