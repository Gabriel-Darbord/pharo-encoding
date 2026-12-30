"""Compares detectors of encodings on the same files, with the same rule.

    python scripts/compare-detectors.py news <data/news> <directory>
    python scripts/compare-detectors.py old-files <data/news> <flores200_dataset.tar.gz> <directory>
    python scripts/compare-detectors.py ask <directory> <detector> <answers.tsv>
    python scripts/compare-detectors.py report <directory> <answers.tsv>... [--details] [--check]

The directory has folders named <encoding>-<language>, as chardet/test-data has.
`news` makes such a directory from the articles of data/news: each article in
the encodings that were used for its language, cut to 50, 200 and 2,000 bytes.
The name of each file starts with the size, and each part of the report then has
a table of the sizes.
`old-files` does the same with the code pages of data/codepages. Many of their
languages have no Wikinews. For these it takes the sentences of FLORES-200, from
the archive at FLORES_ADDRESS, and writes them in the encodings of Windows too.
`ask` runs a detector of Python: `chardet` or `charset-normalizer`. The class
TextGuessCheck writes the same form of file in Pharo. Each line of such a file
has the path from the directory, the encoding or nothing, and the confidence.

The rule. An answer is right by name when it names the encoding of the folder.
Two names are the same when the Encoding Standard gives both to one encoding:
iso-8859-1 is windows-1252 there. An answer is right by text when its encoding
decodes the file to the same text as the encoding of the folder, without error.
The byte order mark is not a part of the text. All else is wrong.

The report has three parts. Part one has the folders whose encoding is one of the
40 of the standard. Part two has those of data/codepages. Part three has the
others: there, no answer is right too, and the report counts it as `none`.

The files of the last answers count, so these can be a sample. `--details`
prints its wrong answers. `--check` fails when the last detector has fewer right
answers in part one than the first one, or when less than nine in ten of its
answers with a confidence of 0.9 or more are right.
"""

import codecs
import collections
import gzip
import hashlib
import json
import sys
import tarfile
import time
import unicodedata
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
# Names of Python and of the test data that are not labels of the standard,
# for an encoding that the standard has.
MORE_LABELS = {
    "cp932": "Shift_JIS",
    "cp949": "EUC-KR",
    "uhc": "EUC-KR",
    "cp874": "windows-874",
    "cp936": "GBK",
    "macroman": "macintosh",
    "mac-roman": "macintosh",
    "maccyrillic": "x-mac-cyrillic",
    "mac-cyrillic": "x-mac-cyrillic",
    "utf-8-sig": "UTF-8",
    "utf-16-le": "UTF-16LE",
    "utf-16-be": "UTF-16BE",
    "big5hkscs": "Big5",
}
# The codec of Python that is nearest to each encoding of the standard, where
# the name alone gives another one or none.
CODECS = {
    "Shift_JIS": "cp932",
    "EUC-KR": "cp949",
    "GBK": "gb18030",
    "Big5": "big5hkscs",
    "windows-874": "cp874",
    "macintosh": "mac-roman",
    "x-mac-cyrillic": "mac-cyrillic",
    "ISO-8859-8-I": "iso-8859-8",
    "UTF-8": "utf-8-sig",
}
CODE_PAGES = json.loads((ROOT / "data/codepages/encodings.json").read_text(encoding="utf-8"))
CODE_PAGE_NAMES = {each["name"] for each in CODE_PAGES}
CODECS |= {each["name"]: each["python"] for each in CODE_PAGES}


# The encodings that old texts have in each language of data/news.
NEWS_ENCODINGS = {
    "ar": ["windows-1256", "iso-8859-6"],
    "bg": ["windows-1251", "iso-8859-5", "koi8-r", "maccyrillic"],
    "cs": ["windows-1250", "iso-8859-2"],
    "de": ["windows-1252", "macroman"],
    "el": ["windows-1253", "iso-8859-7"],
    "en": ["windows-1252", "macroman"],
    "es": ["windows-1252", "iso-8859-15", "macroman"],
    "fa": ["windows-1256"],
    "fi": ["windows-1252", "iso-8859-15"],
    "fr": ["windows-1252", "iso-8859-15", "macroman"],
    "he": ["windows-1255", "iso-8859-8"],
    "hu": ["windows-1250", "iso-8859-2"],
    "it": ["windows-1252", "macroman"],
    "ja": ["shift_jis", "euc-jp", "iso-2022-jp"],
    "ko": ["euc-kr"],
    "nl": ["windows-1252"],
    "no": ["windows-1252"],
    "pl": ["windows-1250", "iso-8859-2"],
    "pt": ["windows-1252", "macroman"],
    "ro": ["windows-1250", "iso-8859-2", "iso-8859-16"],
    "ru": ["windows-1251", "koi8-r", "cp866", "iso-8859-5", "maccyrillic"],
    "sr": ["windows-1251", "iso-8859-5"],
    "sv": ["windows-1252", "iso-8859-15"],
    "th": ["windows-874"],
    "tr": ["windows-1254"],
    "uk": ["windows-1251", "koi8-u"],
    "zh": ["gbk", "gb18030", "big5"],
}
# The code pages that old texts have in each language of data/news.
OLD_ENCODINGS = {
    "ar": ["cp864"],
    "bg": ["cp855"],
    "cs": ["cp852"],
    "de": ["cp850", "cp437", "cp858"],
    "el": ["cp737", "cp869"],
    "en": ["cp850", "cp437"],
    "es": ["cp850", "cp437", "cp858"],
    "fi": ["cp850", "cp437"],
    "fr": ["cp850", "cp437", "cp858", "cp863"],
    "he": ["cp862"],
    "hu": ["cp852"],
    "it": ["cp850", "cp437"],
    "nl": ["cp850"],
    "no": ["cp850", "cp865"],
    "pl": ["cp852"],
    "pt": ["cp850", "cp860"],
    "ro": ["cp852"],
    "ru": ["cp855"],
    "sr": ["cp855"],
    "sv": ["cp850", "cp437"],
    "tr": ["cp857"],
    "uk": ["cp1125", "cp855"],
}
FLORES_ADDRESS = "https://dl.fbaipublicfiles.com/nllb/flores200_dataset.tar.gz"
FLORES_SHA256 = "b8b0b76783024b85797e5cc75064eb83fc5288b41e9654dabc7be6ae944011f6"
# The name of a language in FLORES-200, and the encodings that old texts have in it.
FLORES_ENCODINGS = {
    "ba": ("bak_Cyrl", ["ptcp154"]),
    "be": ("bel_Cyrl", ["cp855", "windows-1251"]),
    "da": ("dan_Latn", ["cp850", "cp865", "windows-1252"]),
    "et": ("est_Latn", ["cp775", "windows-1257"]),
    "hr": ("hrv_Latn", ["cp852", "windows-1250"]),
    "is": ("isl_Latn", ["cp850", "cp861", "windows-1252"]),
    "kk": ("kaz_Cyrl", ["kz1048", "ptcp154"]),
    "ky": ("kir_Cyrl", ["ptcp154"]),
    "lt": ("lit_Latn", ["cp775", "windows-1257"]),
    "lv": ("lvs_Latn", ["cp775", "windows-1257"]),
    "mk": ("mkd_Cyrl", ["cp855", "windows-1251"]),
    "mn": ("khk_Cyrl", ["ptcp154"]),
    "sk": ("slk_Latn", ["cp852", "windows-1250"]),
    "sl": ("slv_Latn", ["cp852", "windows-1250"]),
    "tg": ("tgk_Cyrl", ["koi8-t", "ptcp154"]),
    "tt": ("tat_Cyrl", ["ptcp154"]),
}
NEWS_SIZES = (50, 200, 2000)
# The verdicts that are right in each part of the report.
RIGHT_IN_PART = [("name", "text"), ("name", "text"), ("name", "text", "none")]
# What a program writes for a sign that its encoding does not have.
SIMPLER_SIGNS = str.maketrans(
    {
        **dict.fromkeys("\u2018\u2019\u201a", "'"),
        **dict.fromkeys("\u201c\u201d\u201e\u00ab\u00bb", '"'),
        **dict.fromkeys("\u2010\u2011\u2013\u2014\u2212", "-"),
        **dict.fromkeys("\u00a0\u2009\u202f", " "),
        "\u2026": "...",
        "\u0218": "\u015e",
        "\u0219": "\u015f",
        "\u021a": "\u0162",
        "\u021b": "\u0163",
        "\u06a9": "\u0643",
        "\u06cc": "\u064a",
    }
)


def standard_labels():
    groups = json.loads((ROOT / "data/whatwg/encodings.json").read_text(encoding="utf-8"))
    labels = {label: each["name"] for group in groups for each in group["encodings"] for label in each["labels"]}
    # The standard gives these names to `replacement`, which decodes nothing.
    labels = {label: name for label, name in labels.items() if name not in ("replacement", "x-user-defined")}
    return labels | MORE_LABELS


LABELS = standard_labels() | {label: each["name"] for each in CODE_PAGES for label in each["labels"]}


def standard_name(name):
    """The encoding of the standard, or else of data/codepages, that has the name, or None."""
    name = name.lower()
    return LABELS.get(name) or LABELS.get(name.replace("_", "-")) or LABELS.get(name.replace("-", "_"))


def texts(content, name):
    """The texts that the encoding reads in the content: none when it is not able to. The name may
    stand for the encoding of the standard, or for the one of the same name in Python."""
    found = set()
    standard = standard_name(name)
    for codec in {name, CODECS.get(standard, standard or name)}:
        try:
            found.add(content.decode(codec).removeprefix("\ufeff"))
        except (LookupError, UnicodeError):
            pass
    return found


def judge(content, folder_encoding, answer):
    """`name`, `text`, `none` or `wrong`."""
    if not answer:
        return "none"
    expected = standard_name(folder_encoding)
    if expected and expected == standard_name(answer):
        return "name"
    try:
        if codecs.lookup(folder_encoding).name == codecs.lookup(answer).name:
            return "name"
    except LookupError:
        pass
    return "text" if texts(content, folder_encoding) & texts(content, answer) else "wrong"


def codec_of(name):
    return CODECS.get(standard_name(name), name)


def arabic_forms():
    """The forms of each letter of Arabic by their kind, such as `<initial>`. The two letters of
    lam with alef have forms together."""
    forms = collections.defaultdict(dict)
    for code_point in range(0xFE80, 0xFEFD):
        kind, *letters = unicodedata.decomposition(chr(code_point)).split()
        forms["".join(chr(int(letter, 16)) for letter in letters)][kind] = chr(code_point)
    return forms


def shape(text, codec):
    """The text with the forms of the Arabic letters, for a code page that has these and not the
    letters. A page does not have all forms: the nearest one stands for the others, first the one
    that joins the letter after it as the right one does."""
    available = {chr(code_point) for each in CODE_PAGES if each["python"] == codec for code_point in each["codePoints"] if code_point}
    forms = arabic_forms()
    joins_next = lambda letter: "<initial>" in forms.get(letter, {})
    result = []
    text = "".join(each for each in text.replace("\u0625", "\u0627") if not unicodedata.combining(each))
    place = 0
    while place < len(text):
        letter = text[place : place + 2] if text[place : place + 2] in forms else text[place]
        previous = text[place - 1] if place else ""
        following = text[place + len(letter) : place + len(letter) + 1]
        place += len(letter)
        if letter not in forms:
            result.append(letter)
            continue
        after = joins_next(letter) and following in forms and len(forms[following]) > 1
        kinds = ["<initial>", "<medial>"] if after else ["<isolated>", "<final>"]
        others = ["<isolated>", "<final>"] if after else ["<initial>", "<medial>"]
        if joins_next(previous):
            kinds.reverse()
            others.reverse()
        found = [forms[letter][kind] for kind in kinds + others if forms[letter].get(kind) in available]
        result.append(found[0] if found else letter)
    return "".join(result)


def in_encoding(text, codec):
    """The bytes of the text, without the few characters that the encoding does not have. None when
    they are more than one letter in 50: such a text was never in the encoding."""
    if codec == "cp864":
        text = shape(text.translate({0x06CC: 0x064A, 0x06A9: 0x0643}), codec)
    parts = []
    letters = lost = 0
    for character in text:
        letters += character.isalpha()
        for form in (character, character.translate(SIMPLER_SIGNS), unicodedata.normalize("NFKC", character)):
            try:
                form.encode(codec)
                parts.append(form)
                break
            except UnicodeError:
                pass
        else:
            lost += character.isalpha()
    return None if lost * 50 > letters else "".join(parts).encode(codec)


def cut(content, start, size, codec):
    """At most this number of bytes, without a part of a character at the end."""
    for end in range(start + size, start, -1):
        try:
            content[start:end].decode(codec)
            return content[start:end]
        except UnicodeError:
            pass
    return b""


def news_texts(news, language):
    return [article["text"] for article in json.loads(gzip.decompress((news / f"{language}.json.gz").read_bytes()))]


def flores_texts(archive, name):
    """25 texts, each of 20 sentences that follow each other."""
    lines = archive.extractfile(f"./flores200_dataset/devtest/{name}.devtest").read().decode("utf-8").splitlines()
    return [" ".join(lines[start : start + 20]) for start in range(0, 500, 20)]


def write_news(news, directory):
    write_files({language: (news_texts(news, language), encodings) for language, encodings in NEWS_ENCODINGS.items()}, directory)


def write_old_files(news, flores, directory):
    if hashlib.sha256(flores.read_bytes()).hexdigest() != FLORES_SHA256:
        raise SystemExit(f"{flores} is not the file of {FLORES_ADDRESS} that the measures have")
    with tarfile.open(flores) as archive:
        samples = {language: (news_texts(news, language), encodings) for language, encodings in OLD_ENCODINGS.items()}
        samples |= {language: (flores_texts(archive, name), encodings) for language, (name, encodings) in FLORES_ENCODINGS.items()}
    write_files(samples, directory)


def write_files(samples, directory):
    """Write the texts of each language in each of its encodings."""
    count = 0
    for language, (texts_of_language, encodings) in samples.items():
        for encoding in encodings:
            folder = directory / f"{encoding}-{language}"
            for index, text in enumerate(texts_of_language):
                content = in_encoding(text, codec_of(encoding))
                if content is None:
                    continue
                # A cut without a byte above 127 is plain ASCII, which all detectors know. So put
                # the first such byte in the middle, if there is one.
                first = next((place for place, byte in enumerate(content) if byte > 127 or byte == 27), 0)
                for size in NEWS_SIZES:
                    start = min(max(0, first - size // 2), max(0, len(content) - size))
                    # Begin at the start of a character of several bytes.
                    while start and content[start - 1] > 32:
                        start -= 1
                    folder.mkdir(parents=True, exist_ok=True)
                    (folder / f"{size:04}-{index:02}.txt").write_bytes(cut(content, start, size, codec_of(encoding)))
                    count += 1
    print(f"{count} files")


def files_of(directory):
    """Each file with its path and its encoding, from the folders <encoding>-<language>."""
    for folder in sorted(directory.iterdir()):
        encoding = folder.name.rpartition("-")[0]
        if not folder.is_dir() or not encoding:
            continue
        for path in sorted(folder.rglob("*")):
            if path.is_file():
                yield path.relative_to(directory).as_posix(), encoding


def detector(name):
    if name == "chardet":
        import chardet

        def ask(content):
            answer = chardet.detect(content)
            return answer["encoding"], answer["confidence"]
    else:
        import charset_normalizer

        def ask(content):
            best = charset_normalizer.from_bytes(content).best()
            return (best.encoding, 1 - best.chaos) if best else (None, 0)
    return ask


def ask(directory, name, answers):
    function = detector(name)
    start = time.perf_counter()
    lines = []
    for path, _ in files_of(directory):
        encoding, confidence = function((directory / path).read_bytes())
        lines.append(f"{path}\t{encoding or ''}\t{confidence or 0:.4f}\n")
    Path(answers).write_text("".join(lines), encoding="utf-8", newline="\n")
    print(f"{name}: {len(lines)} files, {time.perf_counter() - start:.0f} s")


def read_answers(path):
    answers = {}
    for line in Path(path).read_text(encoding="utf-8").splitlines():
        file, encoding, confidence = line.split("\t")
        answers[file] = (encoding, float(confidence))
    return answers


def share(part, whole):
    return f"{100 * part / whole:.1f} %" if whole else "-"


def print_table(rows):
    print("| " + " | ".join(rows[0]) + " |")
    print("|---" + "|--:" * (len(rows[0]) - 1) + "|")
    for row in rows[1:]:
        print("| " + " | ".join(str(each) for each in row) + " |")
    print()


def report(directory, paths, details, check):
    names = [Path(path).stem for path in paths]
    answers = [read_answers(path) for path in paths]
    # verdicts[part][encoding][detector] counts the verdicts.
    verdicts = [collections.defaultdict(lambda: [collections.Counter() for _ in names]) for _ in range(3)]
    sure = [collections.Counter() for _ in names]
    # sizes[part][size][detector] counts the files and the right answers.
    sizes = [collections.defaultdict(lambda: [collections.Counter() for _ in names]) for _ in range(3)]
    asked = answers[-1]
    for file, encoding in files_of(directory):
        if file not in asked:
            continue
        content = (directory / file).read_bytes()
        standard = standard_name(encoding)
        part = 2 if not standard else 1 if standard in CODE_PAGE_NAMES else 0
        for index, each in enumerate(answers):
            answer, confidence = each[file]
            verdict = judge(content, encoding, answer)
            verdicts[part][encoding][index][verdict] += 1
            size = Path(file).name.partition("-")[0]
            if size.isdigit() and int(size) in NEWS_SIZES:
                sizes[part][int(size)][index]["all"] += 1
                sizes[part][int(size)][index]["right"] += verdict in RIGHT_IN_PART[part]
            if answer and confidence >= 0.9:
                sure[index]["all"] += 1
                sure[index]["right"] += verdict in ("name", "text")
            if details and index == len(names) - 1 and (verdict == "wrong" or part < 2 and verdict == "none"):
                print(f"{file}\t{answer}\t{confidence}\t{verdict}", file=sys.stderr)
    right_in_part_one = [0 for _ in names]
    for part, title in enumerate(("One of the 40 encodings", "One of the code pages", "Another encoding, or no text")):
        right = RIGHT_IN_PART[part]
        rows = [["Encoding of the folder", "Files"] + names]
        total = [collections.Counter() for _ in names]
        for encoding in sorted(verdicts[part]):
            counters = verdicts[part][encoding]
            rows.append([encoding, sum(counters[0].values())] + [sum(each[kind] for kind in right) for each in counters])
            for sum_, each in zip(total, counters):
                sum_.update(each)
        files = sum(total[0].values())
        if not files:
            continue
        if part == 0:
            right_in_part_one = [sum(each[kind] for kind in right) for each in total]
        rows.append(["All", files] + [sum(each[kind] for kind in right) for each in total])
        print(f"### {title}\n")
        print_table([["", *names]] + [["Right by " + kind if kind != "none" else "No answer", *(each[kind] for each in total)] for kind in ("name", "text", "none")] + [["Wrong", *(each["wrong"] for each in total)], ["Share of right answers", *(share(sum(each[kind] for kind in right), files) for each in total)]])
        print_table(rows)
        if sizes[part]:
            rows = [[size, counters[0]["all"], *(share(each["right"], each["all"]) for each in counters)] for size, counters in sorted(sizes[part].items())]
            print_table([["Size in bytes", "Files", *names], *rows])
    print("### Answers with a confidence of 0.9 or more\n")
    print_table([["", *names], ["Answers", *(each["all"] for each in sure)], ["Right", *(share(each["right"], each["all"]) for each in sure)]])
    if check:
        if right_in_part_one[-1] < right_in_part_one[0]:
            raise SystemExit(f"{names[-1]} has fewer right answers than {names[0]}")
        if sure[-1]["right"] * 10 < sure[-1]["all"] * 9:
            raise SystemExit(f"Too many of the sure answers of {names[-1]} are wrong")


if __name__ == "__main__":
    if sys.argv[1] == "news":
        write_news(Path(sys.argv[2]), Path(sys.argv[3]))
    elif sys.argv[1] == "old-files":
        write_old_files(Path(sys.argv[2]), Path(sys.argv[3]), Path(sys.argv[4]))
    elif sys.argv[1] == "ask":
        ask(Path(sys.argv[2]), sys.argv[3], sys.argv[4])
    else:
        report(Path(sys.argv[2]), [each for each in sys.argv[3:] if not each.startswith("--")], "--details" in sys.argv, "--check" in sys.argv)
