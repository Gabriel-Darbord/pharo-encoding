"""Fetches news of Wikinews, for the second set of texts of the comparison.

    python scripts/fetch-news.py <directory> [<language>...]

Takes 25 articles at random for each language, each the start of its plain text,
and writes one file for each language. The texts in data/news come from this
script. Another run takes other articles: the set is for texts that no detector
was made with, so make a new one when a detector may have learned this one.

Each file is JSON: a list with the title, the revision and the text of each
article. data/news/README.md says which licence the texts have.
"""

import json
import random
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

# The least number of characters of a text: they make 2,000 bytes in the
# encodings of the language that are not Unicode.
LANGUAGES = dict.fromkeys("ar bg cs de el en es fa fi fr he hu it nl no pl pt ro ru sr sv th tr uk".split(), 2100)
LANGUAGES |= dict.fromkeys("ja ko zh".split(), 1400)
ARTICLES = 25
# The site gives the length of an article in bytes of UTF-8.
BYTES_OF_A_CHARACTER = dict.fromkeys("ar bg el fa he ru sr uk".split(), 2) | dict.fromkeys("ja ko th zh".split(), 3)
last_request = 0


def ask(language, **parameters):
    global last_request
    query = urllib.parse.urlencode({"action": "query", "format": "json", "formatversion": 2, "maxlag": 5, **parameters})
    request = urllib.request.Request(
        f"https://{language}.wikinews.org/w/api.php?{query}", headers={"User-Agent": "pharo-encoding-tests/1.0"}
    )
    for attempt in range(1, 8):
        # The site refuses more than ten requests in a minute.
        time.sleep(max(0, last_request + 6.5 - time.monotonic()))
        last_request = time.monotonic()
        try:
            with urllib.request.urlopen(request, timeout=30) as answer:
                result = json.load(answer)
            if "error" not in result:
                return result
        except (urllib.error.URLError, TimeoutError, json.JSONDecodeError):
            pass
        time.sleep(10 * attempt)
    raise SystemExit(f"No answer from the Wikinews in {language}")


def candidates(language, length):
    """Articles that can be long enough, by their numbers: ten lists at random, then all of them,
    because a small site has few long ones."""
    for _ in range(10):
        pages = ask(language, generator="random", grnnamespace=0, grnlimit=50, prop="info", grnfilterredir="nonredirects")
        yield from (page["pageid"] for page in pages.get("query", {}).get("pages", []) if page["length"] >= length)
    pages = ask(language, list="allpages", apminsize=length, apfilterredir="nonredirects", aplimit=500)
    numbers = [page["pageid"] for page in pages["query"]["allpages"]]
    random.shuffle(numbers)
    yield from numbers[:100]


def articles(language, size):
    found = {}
    seen = set()
    # The text in the wiki has links and templates, so it is longer.
    for number in candidates(language, int(size * 1.2 * BYTES_OF_A_CHARACTER.get(language, 1))):
        if number in seen:
            continue
        seen.add(number)
        answer = ask(language, pageids=number, prop="extracts|revisions", explaintext=1, rvprop="ids")
        page = answer["query"]["pages"][0]
        text = page.get("extract", "").strip()
        if len(text) >= size:
            found[number] = {"title": page["title"], "revision": page["revisions"][0]["revid"], "text": text[:size]}
            if len(found) == ARTICLES:
                break
    return list(found.values())


directory = Path(sys.argv[1])
directory.mkdir(parents=True, exist_ok=True)
for language in sys.argv[2:] or LANGUAGES:
    path = directory / f"{language}.json"
    if path.exists():
        continue
    found = articles(language, LANGUAGES[language])
    path.write_text(json.dumps(found, ensure_ascii=False, indent=1) + "\n", encoding="utf-8", newline="\n")
    print(language, len(found), flush=True)
