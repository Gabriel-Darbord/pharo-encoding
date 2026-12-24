# News

These texts measure the guess of an encoding: see
[Guessing an encoding](../../docs/detection.md#news). No table is made from them.

Each file has articles of [Wikinews](https://www.wikinews.org/) in one language,
as JSON compressed with gzip: the title, the number of the revision, and the
start of the plain text. `scripts/fetch-news.py` chose them at random in December
2026. The only change is that the wiki markup is gone and the end is cut off.

The authors are the contributors of Wikinews. This address shows a revision, and
its history names them:
`https://<language>.wikinews.org/w/index.php?oldid=<revision>`.

## Licences

Each text is under the licence that its site states. These are the ones of
December 2026:

| Languages | Licence |
|---|---|
| ar, fa, fr, sv | [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/) |
| bg, cs, el, en, es, fi, he, it, ja, ko, nl, no, pl, pt, ro, ru, sr, th, tr, uk, zh | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) |
| hu | [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/) |
| de | [CC BY 2.5](https://creativecommons.org/licenses/by/2.5/) |

Many sites had CC BY 2.5 for their older articles. The page of an article then
says so.
