"
I compare the designs on the part `#design` of the training text, which no table is made from. For each language, I write articles in each encoding that has its letters, cut them to 50, 200 and 2,000 bytes, and count how often a design finds an encoding that reads the same text.

```smalltalk
(TextDesignComparison on: (TextTrainingCorpus on: 'training' asFileReference)) run
```
"
Class {
	#name : 'TextDesignComparison',
	#superclass : 'Object',
	#instVars : [
		'corpus',
		'languages',
		'encodings',
		'samples'
	],
	#category : 'Encoding-Detection-Generator-Designs',
	#package : 'Encoding-Detection-Generator',
	#tag : 'Designs'
}

{ #category : 'instance creation' }
TextDesignComparison class >> on: aCorpus [

	^ self new
		  corpus: aCorpus;
		  yourself
]

{ #category : 'comparing' }
TextDesignComparison >> bestOf: candidates for: bytes [
	"Answer the encoding where the pairs of bytes cost least."

	| pairs |
	pairs := (2 to: bytes size) collect: [ :index | (bytes at: index - 1) * 256 + (bytes at: index) + 1 ].
	^ (candidates detectMin: [ :each |
			   | costs |
			   costs := each value.
			   pairs inject: 0 into: [ :sum :pair | sum + (costs at: pair) ] ]) key
]

{ #category : 'initialization' }
TextDesignComparison >> corpus: aCorpus [

	corpus := aCorpus.
	languages := aCorpus singleByteLanguages.
	encodings := Dictionary new
]

{ #category : 'accessing' }
TextDesignComparison >> designs [

	^ {
		  TextBytePairDesign new.
		  TextCharacterDesign new.
		  (TextCharacterDesign new
			   countPairs;
			   yourself).
		  (TextCharacterDesign new
			   countPairs;
			   countCase;
			   yourself).
		  TextRuleDesign new }
]

{ #category : 'accessing' }
TextDesignComparison >> languages: aCollection [

	languages := aCollection
]

{ #category : 'comparing' }
TextDesignComparison >> run [
	"Answer an array for each design: the design, the size of its tables, and the number of right answers for each size of the texts. The first array has the numbers of texts."

	languages do: [ :each | encodings at: each put: (corpus encodingsOf: each) ].
	samples := languages flatCollect: [ :each | self samplesOf: each ].
	^ { {
		  'texts'.
		  0.
		  (self sizes collect: [ :size | samples count: [ :each | (each at: 1) = size ] ]) } }
	  , (self designs collect: [ :each | self runDesign: each ])
]

{ #category : 'comparing' }
TextDesignComparison >> runDesign: aDesign [

	| candidates right |
	candidates := languages flatCollect: [ :language |
			              | found |
			              found := encodings at: language.
			              found
				              with: (aDesign learn: language from: (corpus textsIn: language for: #training) in: found)
				              collect: [ :encoding :costs | encoding -> costs ] ].
	right := Bag new.
	samples do: [ :each |
			| best |
			best := self bestOf: candidates for: (each at: 3).
			(best decode: (each at: 3)) = ((each at: 2) decode: (each at: 3)) ifTrue: [ right add: (each at: 1) ] ].
	^ {
		  aDesign printString.
		  aDesign packedSize.
		  (self sizes collect: [ :size | right occurrencesOf: size ]) }
]

{ #category : 'comparing' }
TextDesignComparison >> samplesOf: aLanguage [
	"Answer an array for each text: its size, its encoding and its bytes. The first byte above 127 is in the first half of the text. Without one, all the encodings are right."

	| texts |
	texts := corpus textsIn: aLanguage for: #design.
	^ (encodings at: aLanguage) flatCollect: [ :encoding |
			  | form |
			  form := TextLegacyForm for: encoding.
			  self sizes flatCollect: [ :size |
					  (texts first: (8 min: texts size)) collect: [ :text |
							  | bytes start |
							  bytes := form encode: text.
							  start := ((bytes findFirst: [ :byte | byte > 127 ]) - (size // 2) max: 1) min: bytes size.
							  {
								  size.
								  encoding.
								  (bytes copyFrom: start to: (start + size - 1 min: bytes size)) } ] ] ]
]

{ #category : 'accessing' }
TextDesignComparison >> sizes [

	^ #( 50 200 2000 )
]
