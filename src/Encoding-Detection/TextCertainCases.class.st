"
I find the encodings that the form of the bytes proves, without any knowledge of languages. In this order:

1. a byte order mark;
2. UTF-32 and UTF-16 without a mark, which have many bytes of 0 or other control characters at regular places;
3. EBCDIC, where the space is the byte 64;
4. bytes below 128 with the escape sequences of ISO-2022, or with the signs of HZ or UTF-7;
5. data that is not text: too many control characters;
6. plain ASCII;
7. UTF-8, whose sequences do not come by chance.

A few control characters prove nothing: an old text file can have some, or bytes of 0 at its end. See #canBeWideText and TextGuessSample>>#countOfControls.

#guess answers a TextEncodingGuess, or nil when the bytes are none of these. It has no candidate for UTF-32, EBCDIC, HZ, UTF-7 and the ISO-2022 of other languages: this project does not read them.

```smalltalk
(TextCertainCases on: (TextGuessSample on: #[ 195 169 ] readStream)) guess encoding name. ""'UTF-8'""
(TextCertainCases on: (TextGuessSample on: #[ 233 ] readStream)) guess. ""nil""
```
"
Class {
	#name : 'TextCertainCases',
	#superclass : 'Object',
	#instVars : [
		'sample',
		'encodings'
	],
	#category : 'Encoding-Detection-Forms',
	#package : 'Encoding-Detection',
	#tag : 'Forms'
}

{ #category : 'instance creation' }
TextCertainCases class >> on: aTextGuessSample [

	^ self new
		  sample: aTextGuessSample;
		  yourself
]

{ #category : 'instance creation' }
TextCertainCases class >> on: aTextGuessSample encodings: aCollection [
	"Look only for these encodings, and for data that is not text."

	^ (self on: aTextGuessSample)
		  encodings: aCollection;
		  yourself
]

{ #category : 'private' }
TextCertainCases >> allow: aGuess [
	"Answer the guess with only the encodings that I may name, or nil when it has none of them."

	| candidate allowed |
	(encodings isNil or: [ aGuess isText not ]) ifTrue: [ ^ aGuess ].
	candidate := aGuess best ifNil: [ ^ nil ].
	allowed := candidate encodings select: [ :each | encodings includes: each ].
	allowed ifEmpty: [ ^ nil ].
	^ TextEncodingGuess candidates: { (TextEncodingCandidate encodings: allowed confidence: candidate confidence language: nil) }
]

{ #category : 'testing' }
TextCertainCases >> canBeWideText [
	"Answer whether the bytes can be Chinese, Japanese or Korean in UTF-16. Two letters of ASCII make a Chinese character too, and so do the pairs of Shift_JIS and GBK. But the second bytes of UTF-16 have all values: more of them are control characters than a text in another encoding has, some are above 127, and together they are not UTF-8."

	| controls |
	controls := sample countOfControls.
	^ controls > 1 and: [
			  controls * 50 > sample bytes size and: [
				  sample countOfUpperBytes * 10 > sample bytes size and: [ (self strictTextIn: TextEncoding utf8 ifNone: [ nil ]) isNil ] ] ]
]

{ #category : 'initialization' }
TextCertainCases >> encodings: aCollection [

	encodings := aCollection
]

{ #category : 'guessing' }
TextCertainCases >> guess [
	"Answer a guess, or nil when only the characters can tell."

	#( guessMarked guessUTF32 guessUTF16 guessEBCDIC guessSevenBits guessNotText guessASCII guessUTF8 guessDamagedUTF8 ) do: [
		:selector | (self perform: selector) ifNotNil: [ :guess | (self allow: guess) ifNotNil: [ :allowed | ^ allowed ] ] ].
	^ nil
]

{ #category : 'guessing' }
TextCertainCases >> guessASCII [
	"All the encodings but UTF-16 read the same text in it. So the answer is a tie, with the encoding that new files have first."

	sample hasUpperBytes ifTrue: [ ^ nil ].
	^ TextEncodingGuess candidates:
		  { (TextEncodingCandidate encodings: (TextEncoding all select: [ :each | each isASCIICompatible ]) confidence: 1 language: nil) }
]

{ #category : 'guessing' }
TextCertainCases >> guessDamagedUTF8 [
	"A log can have some lines in another encoding, or a character that was cut in two. The other encodings have no such number of right sequences."

	| sequences wrong |
	sequences := wrong := 0.
	(TextEncoding utf8 newDecoder decode: sample bytes) do: [ :each |
			each asInteger > 127 ifTrue: [
					each asInteger = 16rFFFD
						ifTrue: [ wrong := wrong + 1 ]
						ifFalse: [ sequences := sequences + 1 ] ] ].
	(sequences < 20 or: [ wrong * 20 > sequences ]) ifTrue: [ ^ nil ].
	^ TextEncodingGuess encoding: TextEncoding utf8 confidence: 0.95
]

{ #category : 'guessing' }
TextCertainCases >> guessEBCDIC [
	"The space of EBCDIC is the sign @ of ASCII. The encodings of Chinese and Japanese have the byte too, but as the second one of their wide space: then its first byte comes as often."

	| spaces |
	spaces := sample countOf: 16r40.
	(sample bytes size < 20 or: [ sample hasUpperBytes not ]) ifTrue: [ ^ nil ].
	(spaces * 15 < sample bytes size or: [ (sample countOf: 16r20) * 20 > spaces ]) ifTrue: [ ^ nil ].
	(sample countOf: 16r81) + (sample countOf: 16rA1) >= spaces ifTrue: [ ^ nil ].
	^ TextEncodingGuess otherEncodingNamed: 'EBCDIC'
]

{ #category : 'guessing' }
TextCertainCases >> guessHZ [
	"HZ writes Chinese between ~{ and ~}, with two bytes for a character."

	| bytes start end |
	bytes := sample bytes.
	start := 1.
	[ (start := bytes indexOfSubCollection: #[ 126 123 ] startingAt: start) > 0 ] whileTrue: [
			start := start + 2.
			end := bytes indexOfSubCollection: #[ 126 125 ] startingAt: start.
			end = 0 ifTrue: [ end := bytes size + 1 - (bytes size + 1 - start \\ 2) ].
			(end > start and: [
				 (end - start) even and: [ (start to: end - 1) allSatisfy: [ :index | (bytes at: index) between: 33 and: 126 ] ] ]) ifFalse: [
				^ nil ].
			start := end ].
	^ TextEncodingGuess otherEncodingNamed: 'HZ-GB-2312'
]

{ #category : 'guessing' }
TextCertainCases >> guessISO2022 [
	"ESC $ chooses a set of characters with two bytes. ISO-2022-JP reads only those of Japanese. An escape sequence that colours a terminal has no $."

	| japanese |
	(self has: #[ 27 36 ]) ifFalse: [ ^ nil ].
	japanese := TextEncoding named: 'iso-2022-jp'.
	(self strictTextIn: japanese ifNone: [ nil ]) ifNotNil: [ ^ TextEncodingGuess encoding: japanese confidence: 0.99 ].
	^ TextEncodingGuess otherEncodingNamed: ((self has: #[ 27 36 41 67 ])
			   ifTrue: [ 'ISO-2022-KR' ]
			   ifFalse: [ 'ISO-2022' ])
]

{ #category : 'guessing' }
TextCertainCases >> guessMarked [
	"The mark of UTF-32LE begins with the one of UTF-16LE."

	| bytes |
	bytes := sample bytes.
	(bytes beginsWith: #[ 255 254 0 0 ]) ifTrue: [ ^ TextEncodingGuess otherEncodingNamed: 'UTF-32LE' ].
	(bytes beginsWith: #[ 0 0 254 255 ]) ifTrue: [ ^ TextEncodingGuess otherEncodingNamed: 'UTF-32BE' ].
	^ (TextEncoding markedIn: bytes) ifNotNil: [ :encoding | TextEncodingGuess encoding: encoding confidence: 1 ]
]

{ #category : 'guessing' }
TextCertainCases >> guessNotText [
	"One control character in 50 bytes is too much for a text. Compressed data has five."

	| controls |
	controls := sample countOfControls.
	(controls <= 1 or: [ controls * 50 <= sample bytes size ]) ifTrue: [ ^ nil ].
	^ TextEncodingGuess notText
]

{ #category : 'guessing' }
TextCertainCases >> guessSevenBits [
	"These encodings have only bytes below 128, and say with signs of ASCII where other characters are."

	sample hasUpperBytes ifTrue: [ ^ nil ].
	(sample countOf: 27) > 0 ifTrue: [ self guessISO2022 ifNotNil: [ :guess | ^ guess ] ].
	(self has: #[ 126 123 ]) ifTrue: [ self guessHZ ifNotNil: [ :guess | ^ guess ] ].
	((sample countOf: 43) = 0 or: [ (TextUTF7Judge accepts: sample bytes) not ]) ifTrue: [ ^ nil ].
	^ TextEncodingGuess otherEncodingNamed: 'UTF-7'
]

{ #category : 'guessing' }
TextCertainCases >> guessUTF16 [
	"A text in UTF-16 has many bytes that are control characters in all the other encodings. A few of them can be in any old file."

	| judge |
	(sample bytes size < 2 or: [ sample countOfControls = 0 ]) ifTrue: [ ^ nil ].
	judge := TextUTF16Judge bestFor: sample bytes.
	(judge isNil or: [ judge isInSmallScript not and: [ self canBeWideText not ] ]) ifTrue: [ ^ nil ].
	^ TextEncodingGuess encoding: judge encoding confidence: (sample bytes size < 8
			   ifTrue: [ 0.9 ]
			   ifFalse: [ 0.99 ])
]

{ #category : 'guessing' }
TextCertainCases >> guessUTF32 [
	"No code point is above 16r10FFFF, so in each group of four bytes one is 0 and the one beside it is 16 at most."

	(sample bytes size < 8 or: [ (sample countOf: 0) * 5 < sample bytes size ]) ifTrue: [ ^ nil ].
	(self isUTF32At: 1 and: 2) ifTrue: [ ^ TextEncodingGuess otherEncodingNamed: 'UTF-32BE' ].
	(self isUTF32At: 4 and: 3) ifTrue: [ ^ TextEncodingGuess otherEncodingNamed: 'UTF-32LE' ].
	^ nil
]

{ #category : 'guessing' }
TextCertainCases >> guessUTF8 [
	"Two bytes of another encoding can be a sequence of UTF-8 by chance. Several are not."

	| text sequences |
	text := self strictTextIn: TextEncoding utf8 ifNone: [ ^ nil ].
	sequences := text count: [ :each | each asInteger > 127 ].
	sequences = 0 ifTrue: [ ^ nil ].
	^ TextEncodingGuess encoding: TextEncoding utf8 confidence: (sequences > 3
			   ifTrue: [ 1 ]
			   ifFalse: [ #( 0.95 0.98 0.99 ) at: sequences ])
]

{ #category : 'private' }
TextCertainCases >> has: aByteArray [
	"Answer whether these bytes follow each other somewhere in the sample."

	^ (sample bytes indexOfSubCollection: aByteArray startingAt: 1) > 0
]

{ #category : 'private' }
TextCertainCases >> isUTF32At: highest and: second [
	"The arguments are the places of the two high bytes in a group of four. A group of zeros is no character of a text."

	| bytes |
	bytes := sample bytes.
	^ (0 to: (bytes size min: 4096) // 4 - 1) allSatisfy: [ :group |
			  | start |
			  start := group * 4.
			  (bytes at: start + highest) = 0 and: [
				  (bytes at: start + second) <= 16 and: [ (1 to: 4) anySatisfy: [ :place | (bytes at: start + place) > 0 ] ] ] ]
]

{ #category : 'initialization' }
TextCertainCases >> sample: aTextGuessSample [

	sample := aTextGuessSample
]

{ #category : 'private' }
TextCertainCases >> strictTextIn: aTextEncoding ifNone: aBlock [
	"Answer the sample as text, or the value of aBlock when a byte is wrong. The last character may be cut."

	^ [
		  aTextEncoding newDecoder
			  beStrict;
			  decode: sample bytes ]
		  on: TextMalformedBytes
		  do: [ :error | aBlock value ]
]
