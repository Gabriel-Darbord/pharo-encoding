"
I count the characters of the texts of a language, and make its TextLanguageModel.

A character is one of the model's own when it is usual enough in the texts and when one of my encodings has it. These are the encodings of one byte of the standard, unless #encodings: gives others. The probability of a pair is smoothed: a pair that never comes costs more than the others of its row, but it is not impossible.
"
Class {
	#name : 'TextLanguageModelBuilder',
	#superclass : 'Object',
	#instVars : [
		'language',
		'texts',
		'encodings'
	],
	#category : 'Encoding-Detection-Generator-Tables',
	#package : 'Encoding-Detection-Generator',
	#tag : 'Tables'
}

{ #category : 'instance creation' }
TextLanguageModelBuilder class >> language: aString texts: aCollection [

	^ self new
		  setLanguage: aString texts: aCollection;
		  yourself
]

{ #category : 'accessing' }
TextLanguageModelBuilder class >> repertoireOf: encodings [
	"Answer the code points above U+009F that one of these encodings of one byte has."

	^ encodings inject: Set new into: [ :all :each |
			  all
				  addAll: (each index select: [ :codePoint | codePoint > 16r9F ]);
				  yourself ]
]

{ #category : 'accessing' }
TextLanguageModelBuilder class >> singleByteEncodings [
	"Answer the encodings of one byte of the standard that the models tell apart."

	^ TextEncoding all select: [ :each | each isSingleByte and: [ each name ~= 'x-user-defined' ] ]
]

{ #category : 'accessing' }
TextLanguageModelBuilder class >> singleByteRepertoire [
	"Answer the code points above U+009F that an encoding of one byte of the standard has."

	^ self repertoireOf: self singleByteEncodings
]

{ #category : 'building' }
TextLanguageModelBuilder >> build [

	| characters model |
	characters := self usualCharacters.
	model := TextLanguageModel language: language characters: characters costs: #[  ].
	^ TextLanguageModel
		  language: language
		  characters: characters
		  costs: (self costsFrom: (self countPairsWith: model) size: model size)
]

{ #category : 'building' }
TextLanguageModelBuilder >> costsFrom: counts size: size [
	"Each row is mixed with the frequencies of the characters alone, as if these had come five times more after the first character of the row."

	| single total |
	single := (1 to: size) collect: [ :class | (0 to: size - 1) sum: [ :row | counts at: row * size + class ] ].
	total := single sum.
	^ ByteArray streamContents: [ :stream |
			  0 to: size - 1 do: [ :row |
					  | rowTotal |
					  rowTotal := (1 to: size) sum: [ :class | counts at: row * size + class ].
					  1 to: size do: [ :class |
							  | alone |
							  alone := ((single at: class) + 1) asFloat / (total + size).
							  stream nextPut: (TextLanguageModel costOfProbability: (counts at: row * size + class) + (5 * alone) / (rowTotal + 5)) ] ] ]
]

{ #category : 'building' }
TextLanguageModelBuilder >> countPairsWith: aModel [
	"Answer a count for each pair of classes, in the order of the costs. A text starts after a space."

	| counts size |
	size := aModel size.
	counts := Array new: size * size withAll: 0.
	texts do: [ :text |
			| previous |
			previous := 0.
			text do: [ :each |
					| class index |
					class := aModel classOf: each asInteger.
					index := previous * size + class + 1.
					counts at: index put: (counts at: index) + 1.
					previous := class ] ].
	^ counts
]

{ #category : 'initialization' }
TextLanguageModelBuilder >> encodings: aCollection [
	"Take the characters of these encodings of one byte."

	encodings := aCollection
]

{ #category : 'initialization' }
TextLanguageModelBuilder >> initialize [

	super initialize.
	encodings := self class singleByteEncodings
]

{ #category : 'initialization' }
TextLanguageModelBuilder >> setLanguage: aString texts: aCollection [

	language := aString.
	texts := aCollection
]

{ #category : 'building' }
TextLanguageModelBuilder >> usualCharacters [
	"Answer the code points that come at least once in 50,000 characters, the most usual first, up to 90."

	| counts repertoire total |
	counts := Bag new.
	texts do: [ :text | text do: [ :each | each asInteger > 16r9F ifTrue: [ counts add: each asLowercase asInteger ] ] ].
	total := texts sum: [ :each | each size ].
	repertoire := (self class repertoireOf: encodings) collect: [ :each | (Character value: each) asLowercase asInteger ].
	^ ((counts asSet select: [ :each | (repertoire includes: each) and: [ (counts occurrencesOf: each) * 50000 >= total ] ]) sorted: [
			   :a
			   :b |
			   | countA countB |
			   countA := counts occurrencesOf: a.
			   countB := counts occurrencesOf: b.
			   countA > countB or: [ countA = countB and: [ a < b ] ] ]) in: [ :sorted | (sorted first: (sorted size min: 90)) asArray ]
]
