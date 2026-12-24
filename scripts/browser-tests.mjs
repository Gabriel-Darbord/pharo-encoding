// Takes the data out of the tests of the browsers: the directory `encoding/` of
// https://github.com/web-platform-tests/wpt, at the commit that `commit` names.
//
//   npm ci --prefix scripts
//   node scripts/browser-tests.mjs <directory of wpt>           write data/wpt/
//   node scripts/browser-tests.mjs <directory of wpt> --check   compare it
//
// The tests are pages and scripts for a browser. This script is a very small
// browser: it has only what these tests use. It runs each test file as it is,
// with its own assertions. @exodus/bytes does the reading and the writing. The
// script stops when an assertion fails, so what @exodus/bytes answered is what
// the tests ask for. These questions and answers are written in data/wpt/, and
// TextBrowserTest asks Pharo the same questions.
//
// A file of data/wpt/ is compressed with gzip. Each line is an array in JSON:
//
//   ["file", path, assertions]          the next lines are from this test file
//   ["same", path, label, path, label]  this file is as the second one, but for
//                                       the label of the same encoding
//   ["decoder", label, name, flags, [[bytes, more, text] ...]]
//        a TextDecoder and its calls. The name is null for a refused label. The
//        flags are "fatal" and "ignoreBOM". `more` says that the text goes on
//        after these bytes. The text is null for a TypeError.
//   ["encode", text, bytes]             a TextEncoder
//   ["page", type, default, bytes, name, text]
//        a page or an answer with this header Content-Type, read in the
//        encoding with this name; the default is for one that names none
//   ["href", name, [text ...], [query ...]]
//        texts in the query of a link, one link for each
//   ["form", label, text, query]        a text in a form that is sent
//
// Bytes are a string where each character is one byte. U+FEFF is always escaped. A text with a half of a
// surrogate pair is an array of code points.
//
// Every file of the directory is run, is used by one that is, or is in
// `notRun` with its reason. The script stops when a file is none of these.

import { execFileSync } from 'node:child_process';
import { existsSync, mkdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { posix } from 'node:path';
import vm from 'node:vm';
import { gunzipSync, gzipSync } from 'node:zlib';
import { TextDecoder as SecondDecoder, labelToName } from '@exodus/bytes/encoding.js';
import { percentEncodeAfterEncoding } from '@exodus/bytes/whatwg.js';

const commit = 'fd97e88ca51c1d3afcaa0c4084785619b47ad101';

const notRun = {
  'META.yml': 'not a test',
  'WEB_FEATURES.yml': 'not a test',
  'encodeInto.any.js': 'about writing into an array of JavaScript',
  'encodeInto-tail-unmodified.any.js': 'about writing into an array of JavaScript',
  'sharedarraybuffer.https.html': 'about memory that threads of JavaScript share',
  'sharedarraybuffer-chunk-boundaries.https.html': 'about memory that threads of JavaScript share',
  'idlharness.any.js': 'about the classes of JavaScript',
  'json-document-utf8.html': 'about how a browser shows a JSON file',
  'resources/json-charset.py': 'used only by json-document-utf8.html',
  'streams/backpressure.any.js': 'about the order of promises',
  'streams/decode-bad-chunks.any.js': 'about values of JavaScript that are not bytes',
  'streams/encode-bad-chunks.any.js': 'about values of JavaScript that are not strings',
  'streams/invalid-realm.window.js': 'about windows that are closed',
  'streams/realms.window.js': 'about objects of several windows',
  'streams/readable-writable-properties.any.js': 'about the classes of JavaScript',
  'streams/stringification-crash.html': 'only asks the browser not to crash',
  'streams/crashtests/from-cross-realm.html': 'only asks the browser not to crash',
};

// The encoding of these pages is itself what they test.
const pagesUnderTest = /^(bom-handling|sniffing|eof-.*|utf-32.*)\.html$/;

const check = process.argv.includes('--check');
const wpt = process.argv.slice(2).find((each) => !each.startsWith('--'));
if (!wpt) throw new Error('Give the directory of web-platform-tests');
const git = (...args) => execFileSync('git', ['-C', wpt, ...args], { maxBuffer: 2 ** 28 });
if (git('rev-parse', 'HEAD').toString().trim() !== commit) throw new Error(`Check out the commit ${commit}`);

const target = new URL('../data/wpt/', import.meta.url);
const paths = git('ls-files', 'encoding').toString().trim().split('\n').map((each) => each.slice('encoding/'.length));
const used = new Set();
const readBytes = (path) => {
  used.add(path);
  return git('show', `HEAD:encoding/${path}`);
};

// ---------------------------------------------------------------- the answers

let operations;
const record = (...operation) => { operations.push(operation); };
const asString = (bytes) => Buffer.from(bytes).toString('latin1');
const asText = (string) => (string.isWellFormed() ? string : Array.from(string, (each) => each.codePointAt(0)));

function byteOrderMark(bytes) {
  if (bytes[0] === 0xef && bytes[1] === 0xbb && bytes[2] === 0xbf) return 'UTF-8';
  if (bytes[0] === 0xff && bytes[1] === 0xfe) return 'UTF-16LE';
  if (bytes[0] === 0xfe && bytes[1] === 0xff) return 'UTF-16BE';
  return null;
}

// Reads a page or an answer. The tests judge this search for the encoding too.
function readPage(bytes, type, defaultName, isRecorded) {
  const labelIn = (string, pattern) => labelToName(pattern.exec(string)?.slice(1).find((each) => each !== undefined) ?? '?');
  let name = byteOrderMark(bytes) ?? labelIn(type, /charset="?([^";]*)/);
  if (!name && type.startsWith('text/html')) {
    name = labelIn(asString(bytes.subarray(0, 1024)), /<meta charset=(?:"([^"]*)"|'([^']*)'|([^\s>]*))/);
  }
  name ??= defaultName;
  let text;
  if (name === 'replacement') text = bytes.length ? '\ufffd' : '';
  else text = new SecondDecoder(name).decode(bytes);
  if (isRecorded) record('page', type, defaultName, asString(bytes), name, text);
  return { name, text, type };
}

const formSet = '!"#$%&\'()+,/:;<=>?@[\\]^`{|}~';

function writeForm(label, text) {
  const query = percentEncodeAfterEncoding(label, text, ` ${formSet}`, true);
  record('form', label, asText(text), query);
  return query;
}

function writeLink(name, text) {
  const query = percentEncodeAfterEncoding(name, text, ' "#\'<>');
  const last = operations.at(-1);
  if (last?.[0] === 'href' && last[1] === name) {
    last[2].push(asText(text));
    last[3].push(query);
  } else {
    record('href', name, [asText(text)], [query]);
  }
  return query;
}

class RecordingDecoder {
  constructor(label = 'utf-8', options = {}) {
    label = `${label}`;
    this.fatal = !!options?.fatal;
    this.ignoreBOM = !!options?.ignoreBOM;
    const name = labelToName(label);
    const flags = ['fatal', 'ignoreBOM'].filter((each) => this[each]);
    this.calls = [];
    if (!name || name === 'replacement') {
      record('decoder', asText(label), null, flags, this.calls);
      throw new RangeError(`Unknown encoding: ${label}`);
    }
    record('decoder', label, name, flags, this.calls);
    this.encoding = name.toLowerCase();
    this.start();
  }

  start() {
    this.second = new SecondDecoder(this.encoding, { fatal: this.fatal, ignoreBOM: this.ignoreBOM });
  }

  decode(input, options) {
    const stream = !!options?.stream;
    let bytes;
    if (input === undefined || (input?.buffer ?? input)?.detached) bytes = new Uint8Array();
    else if (ArrayBuffer.isView(input)) bytes = Uint8Array.from(new Uint8Array(input.buffer, input.byteOffset, input.byteLength));
    else bytes = Uint8Array.from(new Uint8Array(input));
    const call = [asString(bytes), stream, null];
    this.calls.push(call);
    try {
      call[2] = this.second.decode(bytes, { stream });
    } catch (error) {
      // @exodus/bytes 1.16.0 forgets here that a byte order mark may come again.
      this.start();
      throw error;
    }
    return call[2];
  }
}

class RecordingEncoder {
  encoding = 'utf-8';

  encode(input = '') {
    const bytes = new TextEncoder().encode(input);
    record('encode', asText(`${input}`), asString(bytes));
    return bytes;
  }
}

class RecordingDecoderStream extends TransformStream {
  constructor(label, options) {
    const decoder = new RecordingDecoder(label, options);
    const pass = (controller, text) => { if (text) controller.enqueue(text); };
    super({
      transform: (bytes, controller) => pass(controller, decoder.decode(bytes, { stream: true })),
      flush: (controller) => pass(controller, decoder.decode()),
    });
    this.encoding = decoder.encoding;
    this.fatal = decoder.fatal;
    this.ignoreBOM = decoder.ignoreBOM;
  }
}

class RecordingEncoderStream extends TransformStream {
  constructor() {
    const encoder = new RecordingEncoder();
    let lead = '';
    super({
      transform(chunk, controller) {
        let text = lead + chunk;
        lead = '';
        if (/[\ud800-\udbff]$/.test(text)) {
          lead = text.at(-1);
          text = text.slice(0, -1);
        }
        if (text) controller.enqueue(encoder.encode(text));
      },
      flush(controller) { if (lead) controller.enqueue(encoder.encode(lead)); },
    });
    this.encoding = 'utf-8';
  }
}

// ---------------------------------------------------------------- the browser

const headerOf = (path) => {
  if (paths.includes(`${path}.headers`)) return /Content-Type: (.*)/i.exec(readBytes(`${path}.headers`).toString())?.[1].trim();
  return undefined;
};

// Answers of the three handlers that the tests have in Python.
function fetchPath(path) {
  const [file, query] = path.split('?');
  const label = new URLSearchParams(query).get('label');
  if (file.endsWith('.py')) used.add(file);
  switch (posix.basename(file)) {
    case 'single-byte-raw.py':
      return [Uint8Array.from({ length: 255 }, (_, byte) => byte), `text/plain;charset=${label}`];
    case 'text-html-meta-charset.py':
      return [Buffer.from(`<meta charset="${label}">hello encoding`), 'text/html'];
    case 'text-plain-charset.py':
      return [Buffer.from('hello encoding'), `text/plain;charset=${label}`];
    default:
      return [readBytes(file), headerOf(file) ?? (file.endsWith('.xml') ? 'application/xml' : 'text/html')];
  }
}

const later = (action) => setImmediate(action);
const resolvePath = (from, path) => (path.startsWith('/encoding/') ? path.slice('/encoding/'.length) : posix.join(posix.dirname(from), path));
const unescapeHTML = (text) => text
  .replace(/&#x([0-9a-f]+);/gi, (_, hex) => String.fromCodePoint(parseInt(hex, 16)))
  .replace(/&lt;/g, '<').replace(/&gt;/g, '>').replace(/&amp;/g, '&');
const attributesOf = (tag) => Object.fromEntries(Array.from(
  tag.matchAll(/([\w-]+)=(?:"([^"]*)"|'([^']*)'|([^\s>]*))/g),
  ([, name, ...values]) => [name, values.find((each) => each !== undefined)],
));

// A page that is loaded. It is not parsed: patterns find what the tests use.
class Page {
  constructor(path, { name, text, type }) {
    this.path = path;
    this.source = text;
    this.characterSet = this.inputEncoding = name;
    this.contentType = type.split(';')[0];
    this.documentElement = {};
    this.readyState = 'loading';
    this.elements = [];
    this.body = {
      appendChild: (element) => this.add(element),
      append: (element) => this.add(element),
      insertBefore: (element) => this.add(element),
      removeChild() {},
      textContent: unescapeHTML(text.replace(/<(script|title)[^>]*>.*?<\/\1>/gs, '').replace(/<[^>]*>/g, '')).replace(/\n$/, ''),
    };
  }

  add(element) {
    this.elements.push(element);
    if (element.kind === 'iframe') element.load(this);
  }

  createElement(kind) {
    return new { iframe: Frame, form: Form, a: Link, input: Element }[kind](kind, this);
  }

  getElementsByTagName(kind) {
    return this.elements.flatMap((each) => [each, ...each.children]).filter((each) => each.kind === kind);
  }

  getElementById(id) {
    const element = this.elements.find((each) => each.id === id);
    if (element) return element;
    const [, content] = new RegExp(`<\\w+[^>]*\\bid=["']?${id}\\b[^>]*>([^<]*)`).exec(this.source);
    return { textContent: unescapeHTML(content) };
  }

  querySelector() {
    const charset = /<meta charset=["']?([^"'\s>]+)/.exec(this.source)[1];
    return { getAttribute: () => charset };
  }

  querySelectorAll() {
    return Array.from(this.source.matchAll(/<span([^>]*)>(.*?)<\/span>/gs), ([, tag, content]) => {
      const { 'data-cp': cp, 'data-bytes': bytes } = attributesOf(tag);
      return { dataset: { cp, bytes }, textContent: unescapeHTML(content) };
    });
  }
}

class Element {
  constructor(kind, page) {
    this.kind = kind;
    this.page = page;
    this.children = [];
  }

  appendChild(element) { this.children.push(element); }

  append(element) { this.children.push(element); }

  remove() {}
}

class Frame extends Element {
  load(parent) {
    if (!this.src) return;
    const path = resolvePath(parent.path, this.src);
    const [bytes, type] = fetchPath(path);
    // A page that names no encoding has the one of the page around it.
    const defaultName = type.startsWith('text/html') ? parent.characterSet : 'UTF-8';
    this.contentDocument = new Page(path, readPage(bytes, type, defaultName, true));
    this.contentWindow = { document: this.contentDocument };
    this.contentWindow.window = this.contentWindow;
    later(() => this.onload?.());
  }
}

class Link extends Element {
  set href(url) { this.search = `?${writeLink(this.page.characterSet, url.slice(url.indexOf('?') + 1))}`; }
}

class Form extends Element {
  submit() {
    const [input] = this.children.length ? this.children : this.page.getElementsByTagName('input');
    const query = writeForm(this.acceptCharset, input.value);
    if (this.action.startsWith('data:')) {
      // The page that opens sends back its address and its text.
      const bytes = Buffer.from(unescape(query), 'latin1');
      const { text } = readPage(bytes, `text/html;charset=${this.acceptCharset}`, 'UTF-8', true);
      later(() => this.page.window.fire('message', { data: { utf16: text, iso2022jp: asString(bytes) } }));
      return;
    }
    const frame = this.page.getElementsByTagName('iframe').find((each) => each.id === this.target || each.name === this.target);
    frame.contentWindow = { location: { search: `?${input.name}=${query}` } };
    later(() => frame.onload());
  }
}

class Request {
  open(method, url) { this.url = url; }

  overrideMimeType(type) { this.type = type; }

  send() {
    let bytes;
    let type;
    if (this.url.startsWith('data:')) {
      bytes = Buffer.from(unescape(this.url.slice(this.url.indexOf(',') + 1)), 'latin1');
    } else {
      [bytes, type] = fetchPath(this.url);
    }
    this.responseText = readPage(bytes, this.type ?? type, 'UTF-8', true).text;
    later(() => this.onload());
  }
}

// ---------------------------------------------------------------- testharness.js

function harness() {
  const state = { count: 0, promises: [], open: 0, failures: [] };
  const fail = (message) => { throw new Error(message); };
  const show = (value) => JSON.stringify(value) ?? String(value);
  const run = (name, action) => {
    try {
      return action();
    } catch (error) {
      state.failures.push(`${name}: ${error.message}`);
      return undefined;
    }
  };
  const newTest = (name) => {
    const cleanups = [];
    const test = {
      step: (action, ...args) => run(name, () => action(...args)),
      step_func: (action) => (...args) => test.step(action, ...args),
      step_func_done: (action) => (...args) => { test.step(action, ...args); test.done(); },
      done() { state.open -= 1; state.count += 1; cleanups.splice(0).forEach((each) => each()); },
      add_cleanup: (action) => cleanups.push(action),
    };
    state.open += 1;
    return test;
  };
  const isError = (type, error) => error?.name === type.name || type.name === 'Error' || fail(`${error} is not a ${type.name}`);
  const api = {
    setup: (action) => { if (typeof action === 'function') action(); },
    done() {},
    test(action, name) {
      const test = newTest(name);
      test.step(action, test);
      test.done();
    },
    async_test(action, name) {
      const test = newTest(name ?? action);
      if (typeof action === 'function') test.step(action, test);
      return test;
    },
    promise_test(action, name) { state.promises.push([action, name]); },
    subsetTest: (kind, ...args) => kind(...args),
    step_timeout: setTimeout,
    format_value: show,
    createBuffer: (kind, size) => (kind === 'ArrayBuffer' ? new ArrayBuffer(size) : new SharedArrayBuffer(size)),
    assert_true: (value, message) => value === true || fail(message ?? `${show(value)} is not true`),
    assert_false: (value, message) => value === false || fail(message ?? `${show(value)} is not false`),
    assert_equals: (one, other, message = '') => Object.is(one, other) || fail(`${message} ${show(one)} is not ${show(other)}`),
    assert_not_equals: (one, other, message) => !Object.is(one, other) || fail(message),
    assert_array_equals: (one, other, message = '') => show(Array.from(one)) === show(Array.from(other)) || fail(`${message} ${show(one)} is not ${show(other)}`),
    assert_throws_js(type, action) {
      let error;
      try { action(); } catch (caught) { error = caught; }
      isError(type, error);
    },
    promise_rejects_js: (test, type, promise) => promise.then(() => fail('is not refused'), (error) => { isError(type, error); }),
  };
  const finish = async () => {
    for (const [action, name] of state.promises) {
      const test = newTest(name);
      try {
        await action(test);
      } catch (error) {
        state.failures.push(`${name}: ${error.message}`);
      }
      test.done();
    }
    while (state.open > 0) await new Promise((resolve) => later(resolve));
    return state;
  };
  return { api, finish };
}

function newWindow(path, page, api) {
  const listeners = [];
  let ownFrames;
  const window = {
    ...api,
    document: page,
    location: { search: '' },
    TextDecoder: RecordingDecoder,
    TextEncoder: RecordingEncoder,
    TextDecoderStream: RecordingDecoderStream,
    TextEncoderStream: RecordingEncoderStream,
    XMLHttpRequest: Request,
    // Only takes the memory of a chunk away.
    MessageChannel: class { port1 = { postMessage: (message, transfer) => structuredClone(message, { transfer }) }; },
    ReadableStream,
    WritableStream,
    escape,
    unescape,
    console,
    addEventListener: (kind, action) => listeners.push([kind, action]),
    fire: (kind, event) => listeners.filter(([each]) => each === kind).forEach(([, action]) => action(event)),
    // A test may put its own value there, as in a browser.
    get frames() { return ownFrames ?? page.getElementsByTagName('iframe').map((each) => each.contentWindow); },
    set frames(value) { ownFrames = value; },
  };
  window.window = window.self = window;
  page.window = window;
  vm.createContext(window);
  const include = (source) => {
    if (source.startsWith('/')) return;
    const file = resolvePath(path, source);
    vm.runInContext(readBytes(file).toString(), window, { filename: file });
  };
  return { window, include };
}

async function runFile(path) {
  const { api, finish } = harness();
  let bytes = readBytes(path);
  let type = headerOf(path) ?? 'text/html';
  if (path.endsWith('.js')) {
    // These run in a page that is in UTF-8.
    [bytes, type] = [bytes, 'text/html;charset=utf-8'];
  }
  const page = new Page(path, readPage(bytes, type, 'windows-1252', pagesUnderTest.test(path)));
  const { window, include } = newWindow(path, page, api);
  if (path.endsWith('.js')) {
    for (const [, source] of page.source.matchAll(/^\/\/ META: script=(.*)$/gm)) include(source.trim());
    vm.runInContext(page.source, window, { filename: path });
  } else {
    const match = /<link rel=match href="?([^">]*)/.exec(page.source)?.[1];
    if (match) {
      const other = resolvePath(path, match);
      const expected = new Page(other, readPage(readBytes(other), 'text/html', 'windows-1252', true));
      // What a reader sees of the two pages is the same: a browser shows several spaces as one.
      const [shown, wanted] = [page, expected].map((each) => each.body.textContent.replace(/\s+/g, ' ').trim());
      api.test(() => api.assert_equals(shown, wanted), path);
    }
    for (const [, kind, tag, content] of page.source.matchAll(/<(script|iframe)\b([^>]*)>(.*?)<\/\1>/gs)) {
      const attributes = attributesOf(tag);
      if (kind === 'iframe') page.add(Object.assign(page.createElement('iframe'), attributes));
      else if (attributes.src) include(attributes.src);
      else vm.runInContext(content, window, { filename: path });
    }
    page.readyState = 'complete';
    window.fire('load');
    const onload = /^<body onload="([^"]*)"/m.exec(page.source)?.[1];
    if (onload) vm.runInContext(onload, window, { filename: path });
  }
  const { count, failures } = await finish();
  if (failures.length) throw new Error(`${path}: ${failures.length} of ${count} fail, such as ${failures.slice(0, 3).join('\n')}`);
  if (!count) throw new Error(`${path} has no test`);
  return count;
}

// ---------------------------------------------------------------- all files

const isTest = (path) => !(path in notRun)
  && (/\.(any|window)\.js$/.test(path)
    || (path.endsWith('.html') && !/^resources\/|-ref\.html$|_chars|_errors/.test(path)));

const labelOf = (list) => {
  for (const operation of list) {
    if (operation[0] === 'form') return operation[1];
    if (operation[0] === 'page') return /<meta charset="([^"]*)"/.exec(operation[3])?.[1];
  }
  return undefined;
};

const groups = {};
const seen = new Map();
let total = 0;
for (const path of paths.filter(isTest)) {
  operations = [];
  const count = await runFile(path);
  total += count;
  const lines = groups[/^legacy-mb-(\w+)/.exec(path)?.[1] ?? 'api'] ??= [];
  const label = path.startsWith('legacy-mb') ? labelOf(operations) : undefined;
  const key = label && labelToName(label) + JSON.stringify(operations).replaceAll(label, '\0');
  if (key && seen.has(key)) {
    lines.push(['same', path, label, ...seen.get(key)]);
  } else {
    if (key) seen.set(key, [path, label]);
    lines.push(['file', path, count], ...operations);
  }
  console.log(`${path}: ${count} tests, ${operations.length} questions`);
}

const lost = paths.filter((path) => !used.has(path) && !(path.replace(/\.headers$/, '') in notRun));
if (lost.length) throw new Error(`Not run and without a reason: ${lost.join(' ')}`);

const files = {
  'versions.json': `${JSON.stringify({ commit, files: paths.length, tests: total, notRun }, null, 2)}\n`,
  LICENSE: git('show', 'HEAD:LICENSE.md').toString(),
};
for (const [name, lines] of Object.entries(groups)) {
  files[`${name}.gz`] = lines.map((each) => `${JSON.stringify(each).replaceAll('\ufeff', '\\ufeff')}\n`).join('');
}
if (!check) {
  rmSync(target, { recursive: true, force: true });
  mkdirSync(target, { recursive: true });
}
let failed = false;
for (const [name, content] of Object.entries(files)) {
  const url = new URL(name, target);
  const isPacked = name.endsWith('.gz');
  if (!check) {
    writeFileSync(url, isPacked ? gzipSync(content, { level: 9 }) : content);
  } else if (!existsSync(url) || (isPacked ? gunzipSync(readFileSync(url)) : readFileSync(url)).toString() !== content) {
    failed = true;
    console.log(`DIFFERENT: ${name}`);
  }
}
if (failed) process.exit(1);
console.log(`${paths.length} files, ${Object.keys(notRun).length} of them not run, ${total} tests pass`);
if (check) console.log('The files are what the tests of the browsers ask for.');
