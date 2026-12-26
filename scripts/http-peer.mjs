// A server of HTTP that sends and captures exact bytes, for TextZnPeerTest. It
// does not use the module `http` of Node: it reads and writes the bytes of the
// connection itself, so that it can cut an answer anywhere and see how a
// request was framed.
//
//   npm ci --prefix scripts              get the second implementation
//   node scripts/http-peer.mjs port.txt  listen, and write the port in the file
//
// It listens on this machine only. The system gives the port. It answers:
//
//   GET /samples?encoding=     byte sequences, with the text of each and whether
//                              a strict decoder refuses it. JSON
//   GET /send?bytes=&type=&framing=&split=&stop=
//                              the bytes, which are written in hexadecimal.
//                              `framing` is length, chunked or close. `split`
//                              is where the second write, or chunk, begins.
//                              With `stop`, the connection closes after so many
//                              bytes, and the header still promises them all
//   GET /stream?encoding=&text=&mib=&chunk=
//                              the text again and again, for so many MiB, in
//                              chunks of `chunk` bytes. It waits when the client
//                              does not read
//   GET /progress              how many bytes of the last stream left Node. JSON
//   POST /receive?encoding=&text=
//                              what came: the head, the framing, the bytes, and
//                              the bytes that a second implementation writes
//                              for `text`. JSON
//
// The answers of /samples are those of @exodus/bytes, which was written from
// the Encoding Standard. Where the TextDecoder of Node differs, the sample says
// so: ICU does not follow the standard everywhere.

import { createServer } from 'node:net';
import { writeFileSync } from 'node:fs';
import { TextDecoder as StandardDecoder } from '@exodus/bytes/encoding.js';
import { createMultibyteEncoder } from '@exodus/bytes/multi-byte.js';

const file = process.argv[2];
if (!file) {
  console.error('usage: node scripts/http-peer.mjs <file for the port>');
  process.exit(2);
}

const hex = (bytes) => Buffer.from(bytes).toString('hex');
const pause = () => new Promise((resolve) => setImmediate(resolve));

// Texts with characters of one, two and four bytes, a byte 5C in second place,
// what each encoding has twice, then wrong and cut bytes.
const texts = {
  shift_jis: ['日本語、ソ表ｱa', '~\\¥‾'],
  'euc-kr': ['한국어 똠방각하a', '가힣'],
  big5: ['中文許功蓋a', '囍乂'],
  gbk: ['简体中文€镕a', '丂狛'],
  'iso-2022-jp': ['日本語a', 'aあ¥‾b', '日\n本'],
};
const wrong = {
  shift_jis: ['82', '8241', '82ff41', 'fd41', '8240', 'ef'],
  'euc-kr': ['b0', 'b041', 'b0ff41', 'ff41', 'c8fe', 'a1'],
  big5: ['a4', 'a441', 'a4ff41', '8861', '8862', '886288', 'ff41'],
  gbk: ['81', '8130', '813081', '81308130', '8130813041', '81ff41', 'ff41', '80'],
  'iso-2022-jp': [
    '1b', '1b24', '1b2442', '1b2441', '1b2842', '1b284a5c7e', '1b284931',
    '1b2442467c', '1b24424b', '1b2442467c1b', '1b2442467c1b28', '1b2442467c1b2842',
    '1b2442467c1b284241', '1b24421b2842', '1b2442461b284241', '1b244246ff41', '0e410f',
  ],
};

function decode(Decoder, encoding, bytes) {
  const text = new Decoder(encoding).decode(bytes);
  try {
    new Decoder(encoding, { fatal: true }).decode(bytes);
    return { text, refused: false };
  } catch (error) {
    if (!(error instanceof TypeError)) throw error;
    return { text, refused: true };
  }
}

function samples(encoding) {
  const encode = createMultibyteEncoder(encoding);
  const sequences = [
    // ISO-2022-JP has yen and overline in a mode of its own; the standard gives
    // Shift_JIS two of its bytes only for reading.
    ...texts[encoding].map((text) => {
      try {
        return encode(text);
      } catch {
        return encode(Array.from(text).filter((each) => {
          try { return encode(each); } catch { return false; }
        }).join(''));
      }
    }),
    ...wrong[encoding].map((each) => Buffer.from(each, 'hex')),
  ];
  return sequences.map((bytes) => {
    const standard = decode(StandardDecoder, encoding, bytes);
    const node = decode(TextDecoder, encoding, bytes);
    return { bytes: hex(bytes), ...standard, node: JSON.stringify(node) === JSON.stringify(standard) };
  });
}

let connections = 0;
let progress = { sent: 0, ended: false };

const head = (headers, status = '200 OK') =>
  Buffer.from([`HTTP/1.1 ${status}`, ...Object.entries(headers).map(([name, value]) => `${name}: ${value}`), '', ''].join('\r\n'), 'latin1');

const chunk = (bytes) => Buffer.concat([Buffer.from(`${bytes.length.toString(16)}\r\n`), bytes, Buffer.from('\r\n')]);

function json(socket, value) {
  const body = Buffer.from(JSON.stringify(value));
  socket.write(Buffer.concat([head({ 'Content-Type': 'application/json;charset=utf-8', 'Content-Length': body.length }), body]));
}

async function send(socket, query) {
  const bytes = Buffer.from(query.get('bytes') ?? '', 'hex');
  const framing = query.get('framing') ?? 'length';
  const split = Number(query.get('split') ?? 0);
  const stop = query.has('stop') ? Number(query.get('stop')) : null;
  const headers = {};
  if (query.get('type')) headers['Content-Type'] = query.get('type');
  if (framing === 'length') headers['Content-Length'] = bytes.length;
  if (framing === 'chunked') headers['Transfer-Encoding'] = 'chunked';
  if (framing === 'close') headers.Connection = 'close';
  socket.write(head(headers));
  if (stop !== null) {
    if (framing === 'chunked') socket.write(`${bytes.length.toString(16)}\r\n`);
    socket.end(bytes.subarray(0, stop));
    return;
  }
  for (const part of [bytes.subarray(0, split), bytes.subarray(split)]) {
    await pause();
    if (part.length) socket.write(framing === 'chunked' ? chunk(part) : part);
  }
  if (framing === 'chunked') socket.write('0\r\n\r\n');
  if (framing === 'close') socket.end();
}

async function stream(socket, query) {
  const encoding = query.get('encoding');
  const text = Buffer.from(createMultibyteEncoder(encoding)(query.get('text')));
  const size = Number(query.get('chunk'));
  const total = Math.floor((Number(query.get('mib')) * 1024 * 1024) / text.length) * text.length;
  // So many texts that each chunk is a piece of this.
  const pages = Buffer.alloc((Math.ceil(size / text.length) + 1) * text.length);
  for (let start = 0; start < pages.length; start += text.length) text.copy(pages, start);
  const mine = { sent: 0, total, ended: false, closed: false };
  progress = mine;
  const written = socket.bytesWritten;
  const note = () => { mine.sent = socket.bytesWritten - written - socket.writableLength; };
  mine.note = note;
  socket.once('close', () => { mine.closed = true; });
  socket.write(head({ 'Content-Type': `text/plain;charset=${encoding}`, 'Transfer-Encoding': 'chunked' }));
  let done = 0;
  while (done < total && !socket.destroyed) {
    const parts = [];
    for (let count = 0; count < 16 && done < total; count++) {
      const start = done % text.length;
      const part = pages.subarray(start, start + Math.min(size, total - done));
      parts.push(chunk(part));
      done += part.length;
    }
    if (!socket.write(Buffer.concat(parts))) {
      await new Promise((resolve) => {
        const go = () => { socket.off('drain', go); socket.off('close', go); resolve(); };
        socket.on('drain', go);
        socket.on('close', go);
      });
    }
  }
  if (!socket.destroyed) socket.write('0\r\n\r\n');
  mine.ended = true;
}

function receive(socket, query, request, connection) {
  const encoding = query.get('encoding');
  const answer = {
    connection,
    request: request.number,
    head: request.head,
    framing: request.chunks ? 'chunked' : 'length',
    chunks: request.chunks ?? [],
    size: request.body.length,
    bytes: request.body.length < 65536 ? hex(request.body) : null,
  };
  if (encoding) {
    const fatal = (Decoder) => {
      try {
        return new Decoder(encoding, { fatal: true }).decode(request.body);
      } catch {
        return null;
      }
    };
    const expected = Buffer.from(createMultibyteEncoder(encoding)(query.get('text').repeat(Number(query.get('times') ?? 1))));
    answer.expected = expected.length < 65536 ? hex(expected) : null;
    answer.isExpected = expected.equals(request.body);
    answer.nodeReadsTheSame = fatal(TextDecoder) === fatal(StandardDecoder);
    // After the last byte, a decoder must be where it is at the start of a text.
    const next = new StandardDecoder(encoding).decode(Buffer.concat([request.body, Buffer.from('A(B')]));
    answer.isBackAtStart = next.endsWith('A(B');
  }
  json(socket, answer);
}

// Take one request from the bytes, or answer null when it is not complete.
function parse(bytes) {
  const end = bytes.indexOf('\r\n\r\n');
  if (end < 0) return null;
  const text = bytes.subarray(0, end).toString('latin1');
  const [line, ...lines] = text.split('\r\n');
  const headers = new Map(lines.map((each) => [each.slice(0, each.indexOf(':')).toLowerCase(), each.slice(each.indexOf(':') + 1).trim()]));
  const [method, path] = line.split(' ');
  let at = end + 4;
  if ((headers.get('transfer-encoding') ?? '').toLowerCase() !== 'chunked') {
    const size = Number(headers.get('content-length') ?? 0);
    if (!Number.isInteger(size)) throw new Error(`Content-Length: ${headers.get('content-length')}`);
    if (bytes.length < at + size) return null;
    return { method, path, head: text, chunks: null, body: bytes.subarray(at, at + size), rest: bytes.subarray(at + size) };
  }
  if (headers.has('content-length')) throw new Error('Content-Length beside Transfer-Encoding');
  const parts = [];
  for (;;) {
    const lineEnd = bytes.indexOf('\r\n', at);
    if (lineEnd < 0) return null;
    const size = Number.parseInt(bytes.subarray(at, lineEnd).toString('latin1'), 16);
    at = lineEnd + 2;
    if (bytes.length < at + size + 2) return null;
    if (bytes.toString('latin1', at + size, at + size + 2) !== '\r\n') throw new Error('A chunk without its end');
    if (size === 0) break;
    parts.push(bytes.subarray(at, at + size));
    at += size + 2;
  }
  return { method, path, head: text, chunks: parts.map((part) => part.length), body: Buffer.concat(parts), rest: bytes.subarray(at + 2) };
}

async function answer(socket, request, connection) {
  const url = new URL(request.path, 'http://127.0.0.1');
  const query = url.searchParams;
  switch (url.pathname) {
    case '/samples': return json(socket, samples(query.get('encoding')));
    case '/send': return send(socket, query);
    case '/stream': return stream(socket, query);
    case '/progress': {
      progress.note?.();
      return json(socket, progress);
    }
    case '/receive': return receive(socket, query, request, connection);
    default: return socket.write(head({ 'Content-Length': 0 }, '404 Not Found'));
  }
}

const server = createServer({ noDelay: true }, (socket) => {
  const connection = ++connections;
  let pieces = [];
  let number = 0;
  let last = Promise.resolve();
  // A client that goes away in the middle is one of the tests.
  socket.on('error', () => {});
  socket.on('data', (data) => {
    pieces.push(data);
    try {
      for (;;) {
        const all = Buffer.concat(pieces);
        const request = parse(all);
        pieces = [request ? request.rest : all];
        if (!request) return;
        request.number = ++number;
        last = last.then(() => answer(socket, request, connection)).catch((error) => {
          console.error(error);
          socket.destroy();
        });
      }
    } catch (error) {
      socket.end(Buffer.concat([head({ 'Content-Type': 'text/plain', 'Content-Length': Buffer.byteLength(error.message), Connection: 'close' }, '400 Bad Request'), Buffer.from(error.message)]));
    }
  });
});

server.listen(0, '127.0.0.1', () => {
  writeFileSync(file, String(server.address().port));
  console.log(`listening on port ${server.address().port}`);
});
