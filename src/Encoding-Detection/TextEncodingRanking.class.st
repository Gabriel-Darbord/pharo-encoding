"
I rank the encodings of some bytes by how usual the text is that each one reads. I am for bytes that TextCertainCases cannot name.

Each hypothesis is an encoding with a language. Its cost is the sum of:

- the cost of the characters above 127, from a TextByteReading or a TextCharacterReading;
- a part of the cost of the pairs of ASCII in the language. They do not depend on the encoding, but a text that is Polish in its ASCII letters is more probable in the encodings of Polish. The part has a limit, since a text can have much English or HTML in it. The limit grows with the number of characters above 127;
- how rare the encoding and the language are.

One more hypothesis is that the text is in none of these encodings. Its cost is the same for each pair of bytes, with three exceptions. A sign such as “ costs at least what it costs in the best reading. A frame costs what it costs there, when the best encoding was made for other languages: all code pages of DOS have the same frames. And when the ASCII speaks much against the language of the best reading, as in a Turkish page with much English, this counts here too.

The costs become probabilities. Hypotheses that read the same characters are one candidate, whose confidence is their sum. Many code pages of DOS read most texts the same, and this does not make the text more probable. So in each language only the best of them counts.
"
Class {
	#name : 'TextEncodingRanking',
	#superclass : 'Object',
	#instVars : [
		'models',
		'pairs',
		'bytes',
		'encodings',
		'languages',
		'hypotheses',
		'canBeUnknown',
		'upperBytes',
		'plainCosts'
	],
	#category : 'Encoding-Detection-Guessing',
	#package : 'Encoding-Detection',
	#tag : 'Guessing'
}

{ #category : 'instance creation' }
TextEncodingRanking class >> bytes: aByteArray encodings: encodings languages: languages [
	"Rank these encodings only, and suppose these languages only. A nil is all of them. The bytes are never in an unknown encoding when the encodings are given."

	^ self new
		  setBytes: aByteArray encodings: encodings languages: languages;
		  yourself
]

{ #category : 'accessing' }
TextEncodingRanking class >> costOfEncoding: aTextEncoding [

	^ self rareEncodings at: aTextEncoding name ifAbsent: [ 2 ]
]

{ #category : 'accessing' }
TextEncodingRanking class >> costOfForeignEncoding [
	"Answer what it costs to read a language of Western Europe in an encoding for other languages. Such a text comes with letters that decide, or it reads the same in windows-1252."

	^ 16
]

{ #category : 'accessing' }
TextEncodingRanking class >> costOfUnknown [
	"Answer what an encoding that is not here costs before its text is read. One or two signs must not be enough to prefer it: a text can have a rare sign."

	^ 90
]

{ #category : 'accessing' }
TextEncodingRanking class >> costOfUnknownPair [
	"Answer what a pair of bytes costs in an encoding that is not here. A text in its own encoding costs about 20 for each pair, and in a wrong one 40 and more."

	^ 32
]

{ #category : 'accessing' }
TextEncodingRanking class >> rareEncodings [
	"Answer what an encoding costs before its text is read. The numbers are an opinion, not a count: Windows wrote most old files, and few programs ever wrote ISO-8859-10. They decide only between texts that are about as usual. The code pages of DOS for Western Europe cost most among the code pages: a short text there has often one accent, which can also be a letter of macintosh or windows-1252."

	^ {
		  ('windows-1252' -> 0).
		  ('ISO-8859-15' -> 10).
		  ('macintosh' -> 16).
		  ('ISO-8859-2' -> 6).
		  ('ISO-8859-5' -> 10).
		  ('ISO-8859-6' -> 10).
		  ('ISO-8859-7' -> 6).
		  ('ISO-8859-8' -> 6).
		  ('ISO-8859-8-I' -> 7).
		  ('KOI8-R' -> 4).
		  ('KOI8-U' -> 8).
		  ('IBM866' -> 8).
		  ('x-mac-cyrillic' -> 16).
		  ('ISO-8859-3' -> 20).
		  ('ISO-8859-4' -> 20).
		  ('ISO-8859-10' -> 24).
		  ('ISO-8859-13' -> 18).
		  ('ISO-8859-14' -> 20).
		  ('ISO-8859-16' -> 20).
		  ('IBM850' -> 20).
		  ('IBM437' -> 21).
		  ('IBM00858' -> 23).
		  ('IBM860' -> 22).
		  ('IBM861' -> 22).
		  ('IBM863' -> 22).
		  ('IBM865' -> 22).
		  ('IBM852' -> 10).
		  ('IBM737' -> 10).
		  ('IBM857' -> 12).
		  ('IBM862' -> 12).
		  ('IBM775' -> 14).
		  ('IBM855' -> 16).
		  ('IBM864' -> 14).
		  ('IBM869' -> 14).
		  ('IBM1125' -> 14).
		  ('KZ-1048' -> 12).
		  ('PTCP154' -> 16).
		  ('KOI8-T' -> 14) } asDictionary
]

{ #category : 'accessing' }
TextEncodingRanking class >> sharpness [
	"Answer how much a difference of the costs says. A difference of 4 would make a hypothesis twice as probable if the characters of a text did not depend on each other. They do, so it says less."

	^ 0.3
]

{ #category : 'accessing' }
TextEncodingRanking class >> usualPlainCost [
	"Answer how much the pairs of ASCII can speak against a language when it is compared with an encoding that is not here. A text in any language can have much English or HTML in it."

	^ 100
]

{ #category : 'accessing' }
TextEncodingRanking class >> westernEncodings [
	"Answer the encodings of the standard where a language of Western Europe costs nothing more."

	^ #( 'windows-1252' 'ISO-8859-15' 'macintosh' )
]

{ #category : 'testing' }
TextEncodingRanking >> allows: aReading [

	^ (self allowsEncoding: aReading encoding) and: [ languages isNil or: [ languages includes: (aReading language copyUpTo: $-) ] ]
]

{ #category : 'testing' }
TextEncodingRanking >> allowsEncoding: aTextEncoding [
	"There is no reading for GBK: the one for gb18030 stands for both, because they read the same text."

	^ (encodings includes: aTextEncoding) or: [
		  aTextEncoding name = 'gb18030' and: [ encodings anySatisfy: [ :each | each name = 'GBK' ] ] ]
]

{ #category : 'computing' }
TextEncodingRanking >> byteHypotheses [

	^ models readings
		  select: [ :each | self allows: each ]
		  thenCollect: [ :each | each -> ((each costOf: pairs) + (self plainCosts at: each language) + (self costBefore: each)) ]
]

{ #category : 'private' }
TextEncodingRanking >> candidateFrom: shares total: total [
	"The shares belong to one text, in several languages and encodings. The language is known when it has most of the sum."

	| sum byLanguage best |
	sum := shares sum: [ :each | each value ].
	byLanguage := Dictionary new.
	shares do: [ :each | byLanguage at: each key language put: (byLanguage at: each key language ifAbsent: [ 0 ]) + each value ].
	best := byLanguage associations detectMax: [ :each | each value ].
	^ TextEncodingCandidate
		  encodings: (self encodingsLike: shares first key encoding in: best key)
		  confidence: sum / total
		  language: (best value * 3 > (sum * 2) ifTrue: [ best key ])
]

{ #category : 'computing' }
TextEncodingRanking >> characterHypotheses [

	^ Array streamContents: [ :stream |
			  models characterReadings do: [ :each |
					  (self allows: each) ifTrue: [
						  (each costOf: bytes) ifNotNil: [ :cost | stream nextPut: each -> (cost + (self class costOfEncoding: each encoding)) ] ] ] ]
]

{ #category : 'computing' }
TextEncodingRanking >> costBefore: aReading [
	"Answer what a reading costs before its text is read. Who wrote a language of Western Europe had seldom an encoding made for another part of the world."

	| cost |
	cost := self class costOfEncoding: aReading encoding.
	^ (self is: aReading encoding foreignTo: aReading language)
		  ifTrue: [ cost + self class costOfForeignEncoding ]
		  ifFalse: [ cost ]
]

{ #category : 'private' }
TextEncodingRanking >> encodingsLike: aTextEncoding in: aLanguage [
	"Answer all encodings that read the same text, the most usual first. Those that were made for other languages come last."

	| key |
	key := self textKeyOf: aTextEncoding.
	aTextEncoding isSingleByte ifFalse: [
		^ encodings select: [ :each | each = aTextEncoding or: [ each name = 'GBK' and: [ aTextEncoding name = 'gb18030' ] ] ] ].
	^ (encodings select: [ :each | each isSingleByte and: [ (self textKeyOf: each) = key ] ]) asArray sorted: [ :each |
			  (self class costOfEncoding: each) + ((self is: each foreignTo: aLanguage)
				   ifTrue: [ 100 ]
				   ifFalse: [ 0 ]) ] ascending
]

{ #category : 'accessing' }
TextEncodingRanking >> guess [
	"Answer the candidates whose confidence is one in a hundred or more, the best one first."

	| shares total unknown candidates |
	self hypotheses ifEmpty: [ ^ TextEncodingGuess candidates: #(  ) ].
	shares := self shares.
	total := shares sum: [ :each | each value ].
	unknown := shares detect: [ :each | each key isNil ] ifNone: [ nil -> 0 ].
	candidates := ((shares copyWithout: unknown) groupedBy: [ :each | self textKeyOf: each key encoding ]) values collect: [ :each |
		              self candidateFrom: each total: total ].
	^ TextEncodingGuess
		  candidates: ((candidates select: [ :each | each confidence >= 0.01 ]) sorted: [ :each | each confidence ] descending)
		  otherConfidence: unknown value / total
]

{ #category : 'accessing' }
TextEncodingRanking >> hypotheses [
	"Answer an association from each reading to its cost. A reading of nil is an encoding that is not here."

	hypotheses ifNil: [
			| ofBytes |
			ofBytes := self byteHypotheses.
			hypotheses := ofBytes , self characterHypotheses , (canBeUnknown
				               ifTrue: [ { (nil -> (self unknownCostWith: ofBytes)) } ]
				               ifFalse: [ #(  ) ]) ].
	^ hypotheses
]

{ #category : 'testing' }
TextEncodingRanking >> is: aTextEncoding foreignTo: aLanguage [
	"Answer whether the language is one of Western Europe, and the encoding was made for others. The tables have a code page only for the languages that it was made for."

	| names |
	names := models encodingsByLanguage at: aLanguage ifAbsent: [ ^ false ].
	(names includes: 'windows-1252') ifFalse: [ ^ false ].
	(self class westernEncodings includes: aTextEncoding name) ifTrue: [ ^ false ].
	^ ((TextEncodingGuesser codePages includes: aTextEncoding) and: [ names includes: aTextEncoding name ]) not
]

{ #category : 'testing' }
TextEncodingRanking >> is: aShare in: codePages [

	^ aShare key isNotNil and: [ codePages includes: aShare key encoding ]
]

{ #category : 'private' }
TextEncodingRanking >> plainCostIn: aModel orIn: english [

	| sum |
	sum := 0.
	pairs plainDo: [ :first :second :weight |
			| previousClass class |
			previousClass := TextLanguageModel asciiClassOf: first.
			class := TextLanguageModel asciiClassOf: second.
			sum := ((aModel costOf: class after: previousClass) min: (english costOf: class after: previousClass) + 8) * weight + sum ].
	^ sum
]

{ #category : 'computing' }
TextEncodingRanking >> plainCosts [
	"Answer for each language a part of what the pairs of ASCII cost in it, above the language where they cost least. A pair costs little more than in English at most: a text in any language can have English words. The limit grows with the other pairs, or in a long English text a few foreign words would count more than all the English ones."

	^ plainCosts ifNil: [
			  | english costs least limit |
			  english := models languageModels detect: [ :each | each language = 'en' ].
			  costs := Dictionary new.
			  models languageModels do: [ :each | costs at: each language put: (self plainCostIn: each orIn: english) ].
			  least := costs min.
			  limit := pairs upperWeight * 8 max: self class usualPlainCost.
			  plainCosts := costs collect: [ :each | each - least // 4 min: limit ] ]
]

{ #category : 'private' }
TextEncodingRanking >> repeatKeyOf: aShare [

	^ {
		  (self textKeyOf: aShare key encoding).
		  aShare key language }
]

{ #category : 'initialization' }
TextEncodingRanking >> setBytes: aByteArray encodings: encodingsOrNil languages: languagesOrNil [

	models := TextDetectionModels current.
	bytes := aByteArray.
	canBeUnknown := encodingsOrNil isNil.
	encodings := encodingsOrNil ifNil: [ TextEncodingGuesser encodings ].
	languages := languagesOrNil.
	pairs := TextBytePairs new.
	pairs addAll: bytes
]

{ #category : 'computing' }
TextEncodingRanking >> shares [
	"Answer an association from each reading to its probability, in parts of the most probable one. Leave out those that are nearly impossible."

	| least |
	least := (self hypotheses collect: [ :each | each value ]) min.
	^ self withoutRepeats:
		  ((self hypotheses collect: [ :each | each key -> (2 raisedTo: least - each value / 4.0 * self class sharpness) ]) select: [
			   :each | each value > 0.00001 ])
]

{ #category : 'private' }
TextEncodingRanking >> textKeyOf: aTextEncoding [
	"Answer a value that two encodings share when they read the same text."

	aTextEncoding isSingleByte ifFalse: [ ^ aTextEncoding ].
	^ aTextEncoding decode: (upperBytes ifNil: [ upperBytes := pairs upperBytes sorted asByteArray ])
]

{ #category : 'computing' }
TextEncodingRanking >> unknownCostWith: byteHypotheses [
	"Answer what the text costs in an encoding that is not here. When the ASCII speaks much against the language of the best reading, this counts here too: it only helps to choose between the languages."

	| best |
	byteHypotheses ifEmpty: [ ^ self class costOfUnknown + (pairs upperWeight * self class costOfUnknownPair) ].
	best := (byteHypotheses detectMin: [ :each | each value ]) key.
	^ self class costOfUnknown + (self unknownPairsCostBeside: best)
	  + ((self plainCosts at: best language) - self class usualPlainCost max: 0)
]

{ #category : 'computing' }
TextEncodingRanking >> unknownPairsCostBeside: aReading [
	"A sign such as “ or • is usual in files and rare in the tables. So its pairs cost at least what they cost in the best reading, when the sign stands where it belongs there. Else a long text with many signs would seem to be in an unknown encoding. All code pages of DOS have the same frames. So a frame says little for a code page that was made for other languages: its pairs cost here what they cost there."

	| signs isForeign sum |
	signs := aReading signsIn: pairs.
	isForeign := self is: aReading encoding foreignTo: aReading language.
	sum := 0.
	pairs upperDo: [ :first :second :weight |
			| cost |
			cost := self class costOfUnknownPair.
			(isForeign and: [ aReading hasFrameIn: first and: second ])
				ifTrue: [ cost := aReading costOfPair: first and: second ]
				ifFalse: [
				((signs includes: first) or: [ signs includes: second ]) ifTrue: [ cost := cost max: (aReading costOfPair: first and: second) ] ].
			sum := cost * weight + sum ].
	^ sum
]

{ #category : 'private' }
TextEncodingRanking >> withoutRepeats: shares [
	"Many code pages read the same text. That makes the text no more probable, so a code page counts only when no better reading in the same language reads that text."

	| codePages seen |
	codePages := TextEncodingGuesser codePages.
	codePages ifEmpty: [ ^ shares ].
	seen := Set new.
	shares
		reject: [ :each | each key isNil or: [ self is: each in: codePages ] ]
		thenDo: [ :each | seen add: (self repeatKeyOf: each) ].
	^ (shares sorted: [ :each | each value ] descending) reject: [ :each |
			  (self is: each in: codePages) and: [
					  | key |
					  key := self repeatKeyOf: each.
					  (seen includes: key) or: [
							  seen add: key.
							  false ] ] ]
]
