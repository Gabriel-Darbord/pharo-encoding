"
I decode the bytes and count characters. I have one table for each language, whatever the number of its encodings.

With #countPairs, I count the pairs of characters, as TextLanguageModel does. Without it, I count each character alone. With #countCase, a capital costs more after a small letter than after a space.
"
Class {
	#name : 'TextCharacterDesign',
	#superclass : 'TextDetectionDesign',
	#instVars : [
		'withPairs',
		'withCase'
	],
	#category : 'Encoding-Detection-Generator-Designs',
	#package : 'Encoding-Detection-Generator',
	#tag : 'Designs'
}

{ #category : 'learning' }
TextCharacterDesign >> bytesOf: characters and: costs [
	"Answer the table of a language as the image would keep it: its characters have two bytes each."

	^ ByteArray streamContents: [ :stream |
			  characters do: [ :each |
					  stream
						  nextPut: each // 256;
						  nextPut: each \\ 256 ].
			  stream nextPutAll: costs ]
]

{ #category : 'initialization' }
TextCharacterDesign >> countCase [

	withCase := true
]

{ #category : 'initialization' }
TextCharacterDesign >> countPairs [

	withPairs := true
]

{ #category : 'initialization' }
TextCharacterDesign >> initialize [

	super initialize.
	withPairs := withCase := false
]

{ #category : 'learning' }
TextCharacterDesign >> learn: aLanguage from: texts in: encodings [

	| builder model |
	builder := TextLanguageModelBuilder language: aLanguage texts: texts.
	model := builder build.
	withPairs ifFalse: [ model := self withoutPairs: model counts: (builder countPairsWith: model) ].
	tables add: (self bytesOf: model characters and: (withPairs
				  ifTrue: [ model costs ]
				  ifFalse: [ model costs first: model size ])).
	^ encodings collect: [ :each | self pairCostsOf: each with: model ]
]

{ #category : 'learning' }
TextCharacterDesign >> pairCostsOf: anEncoding with: aModel [

	| codePoints classes |
	codePoints := (0 to: 127) , anEncoding index.
	classes := codePoints collect: [ :each | aModel classOf: each ].
	^ self pairCostsFrom: [ :first :second |
			  | codePoint |
			  codePoint := codePoints at: second + 1.
			  (second > 127 and: [ codePoint < 160 ])
				  ifTrue: [ self missingCost ]
				  ifFalse: [
						  (aModel costOf: (classes at: second + 1) after: (classes at: first + 1)) + ((classes at: second + 1) >= (aModel size - 2)
							   ifTrue: [ 30 ]
							   ifFalse: [ 0 ]) + (withCase
							   ifTrue: [ TextLanguageModel caseCostOf: codePoint after: (codePoints at: first + 1) ]
							   ifFalse: [ 0 ]) ] ]
]

{ #category : 'printing' }
TextCharacterDesign >> printOn: aStream [

	withPairs ifTrue: [ aStream nextPutAll: 'pairs of ' ].
	aStream nextPutAll: 'characters'.
	withCase ifTrue: [ aStream nextPutAll: ' and case' ]
]

{ #category : 'learning' }
TextCharacterDesign >> withoutPairs: aModel counts: counts [
	"Answer a model where a character costs the same after any other."

	| size single total row |
	size := aModel size.
	single := (1 to: size) collect: [ :class | (0 to: size - 1) sum: [ :each | counts at: each * size + class ] ].
	total := single sum.
	row := single collect: [ :each | TextLanguageModel costOfProbability: (each + 1) asFloat / (total + size) ].
	^ TextLanguageModel
		  language: aModel language
		  characters: aModel characters
		  costs: (ByteArray streamContents: [ :stream | size timesRepeat: [ stream nextPutAll: row ] ])
]
