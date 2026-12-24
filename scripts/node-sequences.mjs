// Writes what the TextDecoder of Node answers for many byte sequences, one
// file for each encoding, in data/node/.
//
//   npm ci --prefix scripts                   get the second implementation
//   node scripts/node-sequences.mjs           write the files
//   node scripts/node-sequences.mjs --check   compare them with this Node
//
// A file is compressed with gzip. It holds seven columns, one after the
// other. Each begins with its size in four bytes, the high byte first:
//
//   1  for each sequence: its number of bytes
//   2  the first bytes of all sequences
//   3  their other bytes
//   4  for each sequence: the number of code points of its text; plus 128
//      when TextDecoder with { fatal: true } refuses the sequence
//   5  the high bytes of all code points, then 6 the middle bytes, then
//   7  the low bytes
//
// Columns make the files a third of the size that records have.
//
// Node must be built with full ICU. For some of the old encodings, ICU does
// not do what the Encoding Standard says. So a second implementation reads the
// same sequences: @exodus/bytes, which was written from the standard in
// JavaScript. Where the two differ, the sequences and the answers of the
// second one are in a file that ends with .second.gz.
//
// The versions that made the files are in data/node/versions.json.

import { existsSync, mkdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { gunzipSync, gzipSync } from 'node:zlib';
import { TextDecoder as SecondDecoder } from '@exodus/bytes/encoding.js';

const check = process.argv.includes('--check');
const root = new URL('../', import.meta.url);
const target = new URL('data/node/', root);
const read = (path) => JSON.parse(readFileSync(new URL(path, root), 'utf8'));

const encodings = read('data/whatwg/encodings.json')
  .flatMap((group) => group.encodings)
  .filter((encoding) => encoding.name !== 'replacement');
const ranges = read('data/whatwg/indexes.json')['gb18030-ranges'];

const bytes = Array.from({ length: 256 }, (_, byte) => byte);

// An encoding of one byte for a character keeps nothing from one byte to the
// next, so all bytes are enough.
const singleByte = new Set(read('data/whatwg/encodings.json')
  .find((group) => group.heading === 'Legacy single-byte encodings')
  .encodings.map((encoding) => encoding.name)
  .concat('x-user-defined'));

function* oneAndTwoBytes(prefix = []) {
  for (const first of bytes) yield [...prefix, first];
  for (const first of bytes) for (const second of bytes) yield [...prefix, first, second];
}

const fourBytes = (pointer) => [
  0x81 + Math.floor(pointer / 12600),
  0x30 + (Math.floor(pointer / 1260) % 10),
  0x81 + (Math.floor(pointer / 10) % 126),
  0x30 + (pointer % 10),
];

function* sequences(name) {
  if (singleByte.has(name)) {
    for (const byte of bytes) yield [byte];
    return;
  }
  yield* oneAndTwoBytes();
  switch (name) {
    case 'EUC-JP':
      for (const second of bytes) for (const third of bytes) yield [0x8f, second, third];
      break;
    case 'ISO-2022-JP':
      for (const second of [0x24, 0x28, 0x41]) for (const third of bytes) yield [0x1b, second, third];
      for (const mode of [[0x28, 0x4a], [0x28, 0x49]]) for (const byte of bytes) yield [0x1b, ...mode, byte];
      yield* oneAndTwoBytes([0x1b, 0x24, 0x42]);
      for (const byte of bytes) yield [0x1b, 0x24, 0x40, 0x46, 0x7c, byte];
      for (const byte of bytes) yield [0x1b, 0x28, 0x4a, 0x1b, 0x28, byte, 0x41];
      break;
    case 'GBK':
    case 'gb18030': {
      // The ranges that hold the pointers up to 39419, then the one of the
      // other planes. The two pointers on each side of each edge.
      const edges = [...ranges.map(([pointer]) => pointer), 7457, 39420, 189000 + 0x100000];
      const pointers = new Set(edges.flatMap((edge) => [edge - 2, edge - 1, edge, edge + 1]));
      for (const pointer of pointers) if (pointer >= 0) yield fourBytes(pointer);
      if (name === 'gb18030') for (let pointer = 0; pointer < 39422; pointer++) yield fourBytes(pointer);
      for (const byte of bytes) {
        yield [0x81, 0x30, byte];
        yield [0x81, 0x30, byte, 0x30];
        yield [0x81, 0x30, 0x81, byte];
        yield [0x81, byte, 0x81, 0x30];
        yield [byte, 0x30, 0x81, 0x30];
      }
      break;
    }
    case 'UTF-8': {
      const edges = [0x00, 0x7f, 0x80, 0x8f, 0x90, 0x9f, 0xa0, 0xbf, 0xc0, 0xff];
      for (let lead = 0xe0; lead < 0xf8; lead++) {
        for (const second of bytes) for (const third of edges) yield [lead, second, third];
        if (lead < 0xf0) continue;
        for (const second of edges) for (const third of edges) for (const fourth of edges) yield [lead, second, third, fourth];
      }
      break;
    }
    case 'UTF-16BE':
    case 'UTF-16LE': {
      const units = [0x0000, 0x0041, 0xd7ff, 0xd800, 0xd801, 0xdbff, 0xdc00, 0xdc01, 0xdfff, 0xe000, 0xfeff, 0xffff];
      const write = (unit) => (name === 'UTF-16BE' ? [unit >> 8, unit & 255] : [unit & 255, unit >> 8]);
      for (const first of units) {
        for (const byte of bytes) yield [...write(first), byte];
        for (const second of units) {
          yield [...write(first), ...write(second)];
          yield [...write(first), ...write(second), 0x41];
          for (const third of units) yield [...write(first), ...write(second), ...write(third)];
        }
      }
    }
  }
}

function column(values) {
  const size = Buffer.alloc(4);
  size.writeUInt32BE(values.length);
  return Buffer.concat([size, Buffer.from(values)]);
}

function reader(Decoder, name) {
  const lenient = new Decoder(name);
  const fatal = new Decoder(name, { fatal: true });
  return (input) => {
    const text = Array.from(lenient.decode(input), (character) => character.codePointAt(0));
    try {
      fatal.decode(input);
      return { text, refused: 0 };
    } catch (error) {
      if (!(error instanceof TypeError)) throw error;
      return { text, refused: 128 };
    }
  };
}

function file(answers) {
  const out = Array.from({ length: 7 }, () => []);
  for (const { sequence, text, refused } of answers) {
    out[0].push(sequence.length);
    out[1].push(sequence[0]);
    out[2].push(...sequence.slice(1));
    out[3].push(text.length + refused);
    for (const code of text) {
      out[4].push(code >> 16);
      out[5].push((code >> 8) & 255);
      out[6].push(code & 255);
    }
  }
  return Buffer.concat(out.map(column));
}

function files(name) {
  const node = reader(TextDecoder, name);
  const second = reader(SecondDecoder, name);
  const answers = [];
  const differences = [];
  for (const sequence of sequences(name)) {
    const input = Uint8Array.from(sequence);
    const answer = node(input);
    const other = second(input);
    answers.push({ sequence, ...answer });
    if (JSON.stringify(answer) !== JSON.stringify(other)) differences.push({ sequence, ...other });
  }
  const result = { [`${name.toLowerCase()}.gz`]: file(answers) };
  if (differences.length) result[`${name.toLowerCase()}.second.gz`] = file(differences);
  console.log(`${name}: ${answers.length} sequences, ${differences.length} where the second implementation differs`);
  return result;
}

if (!check) {
  rmSync(target, { recursive: true, force: true });
  mkdirSync(target, { recursive: true });
}
let failed = false;
for (const { name } of encodings) {
  for (const [path, content] of Object.entries(files(name))) {
    const url = new URL(path, target);
    if (!check) {
      writeFileSync(url, gzipSync(content, { level: 9 }));
    } else if (!existsSync(url) || !gunzipSync(readFileSync(url)).equals(content)) {
      failed = true;
      console.log(`DIFFERENT: ${path}`);
    }
  }
}

if (check) {
  if (failed) process.exit(1);
  console.log('The files are what this Node and the second implementation answer.');
} else {
  const { node, icu, unicode } = process.versions;
  const { dependencies } = read('scripts/package.json');
  const versions = { node, icu, unicode, ...dependencies };
  writeFileSync(new URL('versions.json', target), `${JSON.stringify(versions, null, 2)}\n`);
  console.log(versions);
}
