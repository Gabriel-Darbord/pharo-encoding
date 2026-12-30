# Tests

Load the group `Tests` and run the packages `Encoding-Tests` and
`Encoding-Detection-Tests`:

```smalltalk
Metacello new
	baseline: 'Encoding';
	repository: 'tonel://path/to/pharo-encoding/src';
	load: 'Tests'
```

The tests read `data/`, `docs/` and the README from the repository that the
package was loaded from. When it is somewhere else, say where:

```smalltalk
TextEncodingFiles directory: 'path/to/pharo-encoding' asFileReference
```

## The tests of the browsers

The browsers share their tests in
[web-platform-tests](https://github.com/web-platform-tests/wpt). Its directory
`encoding/` has pages and scripts, which only a browser can run. So
`scripts/browser-tests.mjs` is a very small browser: it has only what these
tests use. It runs each file as it is, with its own assertions, and writes each
question and the accepted answer in `data/wpt/`. `TextBrowserTest` asks Pharo
the same questions, and the answers must be equal.

The answers come from `@exodus/bytes`, an implementation in JavaScript that was
written from the standard. An assertion of a test file judges each of them, and
the script stops when one fails.

`data/wpt/versions.json` names the commit, and counts the files and the
assertions. All files on Japanese, Korean and Chinese are there, and those on
labels, on wrong bytes, on the byte order mark, on forms and links, and on
streams. These files are not run:

| Files | Reason |
|---|---|
| `encodeInto.any.js`, `encodeInto-tail-unmodified.any.js` | They write into an array of JavaScript |
| `sharedarraybuffer.https.html`, `sharedarraybuffer-chunk-boundaries.https.html` | They are about memory that threads of JavaScript share |
| `idlharness.any.js`, `streams/readable-writable-properties.any.js` | They are about the classes of JavaScript |
| `streams/backpressure.any.js` | It is about the order of promises |
| `streams/decode-bad-chunks.any.js`, `streams/encode-bad-chunks.any.js` | They give values of JavaScript that are not bytes or strings |
| `streams/invalid-realm.window.js`, `streams/realms.window.js` | They need several windows |
| `streams/stringification-crash.html`, `streams/crashtests/from-cross-realm.html` | They only ask the browser not to crash |
| `json-document-utf8.html`, with `resources/json-charset.py` | It is about how a browser shows a file of JSON |
| `META.yml`, `WEB_FEATURES.yml` | They are not tests |

To make the files again, or to compare them with `--check`:

```sh
npm ci --prefix scripts
git clone --filter=blob:none --sparse https://github.com/web-platform-tests/wpt
git -C wpt sparse-checkout set encoding
git -C wpt checkout <commit of data/wpt/versions.json>
node scripts/browser-tests.mjs wpt
```

## Every sequence

`TextNodeComparisonTest` reads all sequences of one and two bytes in every
encoding. For gb18030, it also reads the edges of each range of the form with
four bytes, and for the others, sequences of three bytes and more where the
encoding has some. The result must be the one of `TextDecoder` in Node, both
for the text and for what is refused with `fatal`. `data/node/versions.json`
names the version of Node.

For five encodings, Node does not follow the standard. There the sequences that
differ must be exactly those where `@exodus/bytes` differs from Node, with its
answers. The page [Differences](differences.md) says what Node does.

`scripts/node-sequences.mjs` writes these files, and compares them with
`--check`.

## Every character

`TextEveryCharacterTest` writes each code point of Unicode in each encoding, and
reads it again. The same character must come back, except those that the
standard changes. The characters that an encoding refuses must be those that it
does not read, except those that the standard only reads.

## The code pages

`TextCodePageTest` compares each byte and each character of the
[code pages](code-pages.md) with `data/codepages/encodings.json`, which has what
Python answers. `scripts/code-pages.py --check` compares this file with Python
itself. It also makes sure that Python writes each character as the byte that it
reads, and refuses all others.

The same test looks for each label of a code page in a header, in a `meta`
element and in an XML declaration, and must find no encoding.

## Cut anywhere

`TextRandomPiecesTest` makes 20,000 random texts and 20,000 random sequences of
bytes, and cuts each at random places. The result must be the one of the whole
at once, with the wrong bytes at the same places.

## The search in a page

`TextEncodingSnifferTest` runs the pages of
[html5lib-tests](https://github.com/html5lib/html5lib-tests), directory
`encoding`, at commit `c5495c539ca8a79c3c5107f5f14010bcff9a35d5`. They are in
`data/html5lib`.

## With Zinc

`TextZnClientTest` starts a server in the image, and reads pages from it in
Shift_JIS, EUC-KR, Big5 and GBK with `ZnClient` and the switch.
`TextZnClientEncodingTest` is about one client. Its server sends exact bytes, in
the pieces that the test asks for.

The server of these tests is a `TextLoopbackServer`. A server of Zinc opens its
port in a process of its own. When the port is taken, the test cannot see the
error, and SUnit then says `TestFailedByForkedProcess` without its reason. So
this server takes a free port that the system gives, and opens it in the process
of the test. `TextLoopbackTestCase` checks after each test that no process, no
connection and no server is left, and that the switch is where it was. When a
process of the server fails, the test fails with the error of this process.
`TextLoopbackTest` breaks a server in several ways to check this.

`TextZnIsolationTest` sends pairs of requests at the same time, for the same
bytes: one by a client with the standard, and one by an ordinary client. Each
must have its own answer, also after a request that was cancelled. The same check
runs with a decoder that two clients share, and with an encoder that forgets the
end of a text, and must fail for both. `ENCODING_CHECK_ROUNDS` in the environment
makes this longer. With 100, it sends 1,000 pairs, and also runs the tests of
`TextZnClientTest` in 100 orders. Each order comes from a seed, so it can be
repeated.

## A server in Node

`TextZnPeerTest` talks to `scripts/http-peer.mjs`, a server that has no line of
Pharo. It sends exact bytes, cut at any place, and says which bytes came to it.
The test reads short texts of Shift_JIS, EUC-KR, Big5, GBK and ISO-2022-JP cut at
each byte, also with wrong bytes, and in the three ways that HTTP has to say where
an answer ends. The right answers are those of `@exodus/bytes`, of `data/node` and
of `data/wpt`. It also sends texts and forms, and reads 32 and 128 MiB slowly, to
see that the server waits and that the image does not grow.

Start the server. It writes its port in the file:

```sh
npm ci --prefix scripts --ignore-scripts
node scripts/http-peer.mjs port.txt
```

Then start Pharo with this port in `ENCODING_PEER_PORT`, and run the test. It is
skipped without the port.

## The examples

`TextEncodingExamplesTest` runs the examples of the README, of these pages and
of the class comments. An example that prints a result must print that result.

## The guess

The tests of `Encoding-Detection-Tests` have short texts with a known answer.
`TextOldFileGuessTest` has those of the code pages.
How often the guess is right is measured with many files, beside two other
detectors: [Guessing an encoding](detection.md#how-often-it-is-right) has the
numbers and says how to repeat them. `TextGuessCheckTest` writes the answers for
this comparison when `ENCODING_CHECK_FILES` names a directory, and is skipped
otherwise.

## Where they run

Each pull request runs the tests on Linux, in Pharo 13, 14 and 15, and compares
the files of `data/` with Node, with Python and with the tests of the browsers. In Pharo 14,
it also runs the tests with the server in Node, and `TextZnIsolationTest` with
100 rounds. It also
compares the guess with the two other detectors: on all the files of chardet in
Pharo 14, and on one of ten in Pharo 13. We ran them
on Windows by hand. Nobody ran them on macOS yet.
