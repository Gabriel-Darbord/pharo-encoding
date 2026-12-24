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
- Encoders for Zinc. `TextZnEncoder enable` lets Zinc find them by name.
- The search for the encoding of a page: the byte order mark, the header
  Content-Type, the `meta` element and the XML declaration.
- A page of the inspector that shows bytes beside their characters.
- A generator that makes the tables from the files of the standard.
