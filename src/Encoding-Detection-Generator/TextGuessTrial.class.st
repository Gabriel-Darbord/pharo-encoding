"
I measure the present TextDetectionModels on texts that they were not made from: a part of the corpus that the training does not read. I write each text in each encoding that has its letters, cut it to 50, 200 and 2,000 bytes, and ask for the encoding.

```smalltalk
(TextGuessTrial on: (TextTrainingCorpus on: 'training' asFileReference)) run; report
```

The report has the share of right answers for each encoding and size, and how many answers of each level of confidence are right. An answer is right when it reads the same text.

I am for the work on the models. The numbers of the documentation come from other texts, by TextGuessCheck.
"
Class {
	#name : 'TextGuessTrial',
	#superclass : 'Object',
	#instVars : [
		'corpus',
		'part',
		'perSize',
		'samples',
		'results'
	],
	#category : 'Encoding-Detection-Generator-Measures',
	#package : 'Encoding-Detection-Generator',
	#tag : 'Measures'
}

{ #category : 'instance creation' }
TextGuessTrial class >> on: aCorpus [

	^ self new
		  corpus: aCorpus;
		  yourself
]

{ #category : 'private' }
TextGuessTrial >> byteSamples [

	| models |
	models := TextDetectionModels current.
	^ models languageModels flatCollect: [ :model |
			  | texts |
			  texts := corpus textsIn: model language for: part.
			  (models encodingsByLanguage at: model language) flatCollect: [ :name |
					  | form encoding |
					  encoding := TextEncodingGuesser encodingNamed: name.
					  form := TextLegacyForm for: encoding.
					  self
						  samplesOf: texts
						  in: encoding
						  language: model language
						  with: [ :text | form encode: text ] ] ]
]

{ #category : 'private' }
TextGuessTrial >> characterSamples [

	^ TextDetectionModels current characterReadings flatCollect: [ :reading |
			  | texts |
			  texts := corpus textsIn: (reading language copyUpTo: $-) for: part.
			  self
				  samplesOf: texts
				  in: reading encoding
				  language: reading language
				  with: [ :text | self encode: text in: reading encoding ] ]
]

{ #category : 'initialization' }
TextGuessTrial >> corpus: aCorpus [

	corpus := aCorpus
]

{ #category : 'private' }
TextGuessTrial >> encode: aString in: aTextEncoding [
	"Leave out the characters that the encoding does not have."

	^ ByteArray streamContents: [ :stream |
			  (aString first: (4000 min: aString size)) do: [ :each |
					  [ stream nextPutAll: (aTextEncoding encode: each asString) ]
						  on: TextUnencodableCharacter
						  do: [ :error | error return: nil ] ] ]
]

{ #category : 'initialization' }
TextGuessTrial >> initialize [

	super initialize.
	part := #calibration.
	perSize := 4
]

{ #category : 'initialization' }
TextGuessTrial >> part: aSymbol [
	"Take the texts of this part of the corpus."

	part := aSymbol
]

{ #category : 'initialization' }
TextGuessTrial >> perSize: aNumber [
	"Take so many texts for each language, encoding and size."

	perSize := aNumber
]

{ #category : 'reporting' }
TextGuessTrial >> report [

	^ String streamContents: [ :stream |
			  self sizes do: [ :size | self reportOf: (results select: [ :each | (each at: 3) = size ]) named: size printString on: stream ].
			  stream cr.
			  self reportOfEncodingsOn: stream.
			  stream cr.
			  self reportOfConfidenceOn: stream ]
]

{ #category : 'reporting' }
TextGuessTrial >> reportOf: someResults named: aString on: aStream [

	| right |
	someResults ifEmpty: [ ^ self ].
	right := someResults count: [ :each | each at: 4 ].
	aStream
		nextPutAll: aString;
		nextPutAll: ': ';
		print: right;
		nextPutAll: ' of ';
		print: someResults size;
		space.
	right / someResults size * 100 printOn: aStream showingDecimalPlaces: 1.
	aStream
		nextPutAll: ' %';
		cr
]

{ #category : 'reporting' }
TextGuessTrial >> reportOfConfidenceOn: aStream [

	0 to: 9 do: [ :tenth |
			self
				reportOf:
				(results select: [ :each |
					 ((each at: 5) confidence * 10) floor = tenth or: [ tenth = 9 and: [ (each at: 5) confidence = 1 ] ] ])
				named: ('confidence from {1}' format: { (tenth / 10.0) })
				on: aStream ]
]

{ #category : 'reporting' }
TextGuessTrial >> reportOfEncodingsOn: aStream [

	((results collect: [ :each | (each at: 2) name ] as: Set) sorted: [ :each | each asLowercase ] ascending) do: [ :name |
		self reportOf: (results select: [ :each | (each at: 2) name = name ]) named: name on: aStream ]
]

{ #category : 'accessing' }
TextGuessTrial >> results [

	^ results
]

{ #category : 'running' }
TextGuessTrial >> run [
	"Keep an array for each text: its language, its encoding, its size, whether the answer is right, and the answer."

	results := self samples collect: [ :each |
			           | guess |
			           guess := TextEncodingGuesser guess: (each at: 4).
			           {
				           (each at: 1).
				           (each at: 2).
				           (each at: 3).
				           (guess encoding isNotNil and: [ (guess encoding decode: (each at: 4)) = ((each at: 2) decode: (each at: 4)) ]).
				           guess } ]
]

{ #category : 'accessing' }
TextGuessTrial >> samples [
	"Answer an array for each text: its language, its encoding, its size and its bytes."

	^ samples ifNil: [ samples := self byteSamples , self characterSamples ]
]

{ #category : 'private' }
TextGuessTrial >> samplesOf: texts in: anEncoding language: aLanguage with: aBlock [
	"The first byte above 127 is in the first half of the text. Without one, all the encodings are right."

	^ (texts first: (perSize min: texts size)) flatCollect: [ :text |
			  | bytes |
			  bytes := aBlock value: text.
			  self sizes collect: [ :size |
					  | start |
					  start := ((bytes findFirst: [ :byte | byte > 127 ]) - (size // 2) max: 1) min: bytes size.
					  {
						  aLanguage.
						  anEncoding.
						  size.
						  (bytes copyFrom: start to: (start + size - 1 min: bytes size)) } ] ]
]

{ #category : 'accessing' }
TextGuessTrial >> sizes [

	^ #( 50 200 2000 )
]

{ #category : 'accessing' }
TextGuessTrial >> wrongResults [

	^ results reject: [ :each | each at: 4 ]
]
