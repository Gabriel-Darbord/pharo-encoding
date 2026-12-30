# Changelog

## Unreleased

- The 40 encodings of the Encoding Standard, found by any of their 228 labels.
  An unknown label is an error.
- Reading with U+FFFD in place of wrong bytes, where a browser puts it, or with
  an error that names their place.
- Writing with an error for a character that the encoding does not have, or
  with a numeric reference as in HTML, or for a URL.
- Decoders and encoders for text that arrives in pieces, and streams for files
  of any size.
- The byte order mark: it wins over the label, or is skipped, or is kept.
- The package `Encoding-CodePages`, with 19 encodings of old files that the
  standard leaves out: 15 code pages of DOS, IBM1125, KZ-1048, PTCP154 and
  KOI8-T. `TextCodePage` answers them, and no page can get them. They are not
  loaded by default.
- Encoders for Zinc. `TextZnEncoder enable` lets Zinc find them by name.
- `TextZnClientEncoding`, which lets one `ZnClient` read and write by the
  standard, while the others stay as they are. It says which encoding it used and
  why, reads and writes texts of any size, and can keep the bytes.
- The search for the encoding of a page: the byte order mark, the header
  Content-Type, the `meta` element and the XML declaration.
- A page of the inspector that shows bytes beside their characters.
- A generator that makes the tables from the files of the standard.
- The package `Encoding-Detection`, which guesses the encoding of a text that
  does not name it. It answers candidates with a confidence and a language, says
  when several encodings read the same text, and says when the bytes are not
  text. It is not loaded by default.
- With `Encoding-CodePages`, the guess also knows its 19 encodings, and Bashkir,
  Kazakh, Kyrgyz, Mongolian, Tajik and Tatar. It knows the frames of DOS, the
  letter forms of Arabic, and lines of Arabic and Hebrew from left to right.
- A page of the inspector that shows the text under each candidate, in the group
  `DetectionInspector`.
- A comparison with chardet and charset-normalizer on the same files.
