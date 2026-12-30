# Tables of the guess

[Guessing an encoding](detection.md) needs to know which characters are usual in
a language. This page says where this knowledge comes from.

## Where they come from

The tables are counted from articles of Wikipedia in 54 languages, as they were
on 1 November 2023. Six of these are here only for the
[code pages](code-pages.md): Bashkir, Kazakh, Kyrgyz, Mongolian, Tajik and Tatar. The texts come from the dataset
[wikimedia/wikipedia](https://huggingface.co/datasets/wikimedia/wikipedia),
revision `b04c8d1ceb2f5cd4588862100d08de323dccfbaa`. Their licences are
[CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/) and
[GFDL](https://www.gnu.org/licenses/fdl-1.3.html). The texts are not in the
repository: it has only the numbers that were counted, and the SHA-256 of each
file in `data/detection/training.tsv`.

The generator encodes the texts itself. No table and no code comes from another
detector. The files of chardet and the news that measure the guess are not used
to make the tables.

The articles are in three parts, which share none: 8 of 10 make the tables, 1 of
10 compared the designs, and 1 of 10 set the confidence.

## What they hold

- For each language with an encoding of one byte: its usual characters, and what
  each pair of them costs. A usual pair costs little.
- For Japanese, Korean and Chinese: what each character costs.
- How rare each other character is in all languages together.

Some rules are an opinion and not a count. An encyclopedia seldom has signs such as
© and £, but programs and letters have them. `TextByteReading class >> signsOfFiles`
lists these signs. They do not count as very rare, unless they stand beside a
letter where they do not belong.

English has three more rules of this kind. A sign can stand beside a letter. A
curly quote is as usual as a straight one, because the encyclopedia has only
straight ones. And a letter that ISO-8859-1 does not have counts as strange: the
encyclopedia has many names with such letters, and other English texts have few.

Two rules are for the files of DOS. The characters that draw lines cost little
beside each other. And the forms of the Arabic letters in IBM864 count as the
letters, so the same table of Arabic is good for all its encodings.

The tables do not depend on the encodings. The guess joins a language with an
encoding when it is first used. Two lists say which encodings a language has:
`TextDetectionData class >> encodingsByLanguage` for the standard, and
`codePagesByLanguage` for the code pages. The second one, and the six languages,
count only when the group `CodePages` is loaded. Without it, the guess is the same
as if they were not there.

The first list is counted: a language has each encoding with its letters. The
second is an opinion, in `TextTrainingCorpus class >> languagesOfCodePages`: a code
page counts for the languages that it was made for. Else a
language of western Europe would have nearly all of them, and most read the same
text.
`TextEncodingRanking class >> rareEncodings` says how rare each encoding is, and is
an opinion too.

`TextDetectionData` keeps them packed, as strings of base64: 179 kB in the image.
The first guess unpacks them, which takes about 0.3 seconds. They then take
about 3 MB, and 3.7 MB with the code pages, until this lets them go:

```smalltalk
TextDetectionModels reset
```

## Why this design

We compared five ways to tell the encodings of one byte apart. The texts
were of the second part, in 20 languages: 856 for each size. The numbers are the
right answers.

| Design | 50 bytes | 200 bytes | 2,000 bytes | Size of the packed tables |
|---|--:|--:|--:|--:|
| Pairs of bytes, for each language and encoding | 841 | 837 | 831 | 737,895 |
| Characters | 803 | 815 | 815 | 2,769 |
| Pairs of characters | 840 | 830 | 827 | 45,625 |
| Pairs of characters, and capitals | 840 | 838 | 836 | 45,625 |
| Rules on letters and capitals, without counts | 635 | 686 | 756 | 1,432 |

Pairs of bytes need a table for each encoding of each language, and are not
better. So we took the pairs of characters with the rule on capitals.
`TextDesignComparison` repeats this:

```smalltalk
(TextDesignComparison on: (TextTrainingCorpus on: 'training' asFileReference)) run
```

## Make them again

Load the group `DetectionGenerator`. This gets the texts, checks that they are
the same, and writes the methods of `TextDetectionData`:

```smalltalk
| corpus |
corpus := TextTrainingCorpus on: 'training' asFileReference.
corpus download; check: 'data/detection/training.tsv' asFileReference.
(TextDetectionDataGenerator on: (TextDetectionModelsBuilder on: corpus) models) generate
```

To add a language, add it to `TextTrainingCorpus class >> languages`, and say in
`TextTrainingCorpus >> encodingsOf:` when an encoding is not for it. For a code
page, add it to `TextTrainingCorpus class >> languagesOfCodePages`. Then
run the tests and both comparisons of [Guessing an encoding](detection.md).

## The news

`data/news` has the articles that measure the guess, and its
[README](../data/news/README.md) has their licences. They were chosen at random by
`scripts/fetch-news.py`. When you change the tables or the rules after you
looked at the wrong answers in this set, it is no longer new: get another one.
