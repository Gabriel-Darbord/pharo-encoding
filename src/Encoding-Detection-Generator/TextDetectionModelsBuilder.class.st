"
I make the TextDetectionModels from the training part of a TextTrainingCorpus:

- a TextLanguageModel for each language that an encoding of one byte has, by a TextLanguageModelBuilder;
- the rarities: how rare each character is where it does not belong to the language, counted in all languages of the standard together, so that a language of the code pages alone changes nothing for the others;
- the TextCharacterCosts of Japanese, Korean, and simplified and traditional Chinese.

```smalltalk
TextDetectionModels current: (TextDetectionModelsBuilder on: (TextTrainingCorpus on: 'training' asFileReference)) models
```

A reader of old texts wants the old forms of them too. So the texts in Romanian, Persian and Vietnamese are counted twice, as they are and with the characters that their old encodings have.
"
Class {
	#name : 'TextDetectionModelsBuilder',
	#superclass : 'Object',
	#instVars : [
		'corpus',
		'languages',
		'traditional',
		'simplified'
	],
	#category : 'Encoding-Detection-Generator-Tables',
	#package : 'Encoding-Detection-Generator',
	#tag : 'Tables'
}

{ #category : 'instance creation' }
TextDetectionModelsBuilder class >> on: aCorpus [

	^ self new
		  corpus: aCorpus;
		  yourself
]

{ #category : 'building' }
TextDetectionModelsBuilder >> characterCosts [

	| chinese |
	chinese := (corpus textsIn: 'zh' for: #training) groupedBy: [ :each | self isTraditional: each ].
	^ {
		  (self characterCostsIn: 'ja' from: (corpus textsIn: 'ja' for: #training)).
		  (self characterCostsIn: 'ko' from: (corpus textsIn: 'ko' for: #training)).
		  (self characterCostsIn: 'zh-Hans' from: (chinese at: false)).
		  (self characterCostsIn: 'zh-Hant' from: (chinese at: true)) }
]

{ #category : 'building' }
TextDetectionModelsBuilder >> characterCostsIn: aLanguage from: texts [
	"A character that never comes costs as much as one that comes at half a time, and 80 at most."

	| counts total |
	counts := Array new: 32660 withAll: 0.
	total := 0.
	texts do: [ :text |
			text do: [ :each |
					| index |
					each asInteger > 127 ifTrue: [
							total := total + 1.
							index := TextCharacterCosts indexOf: each asInteger.
							index > 0 ifTrue: [ counts at: index put: (counts at: index) + 1 ] ] ] ].
	^ TextCharacterCosts
		  language: aLanguage
		  costs: (counts collect: [ :each | (((each max: 0.5) / total log: 2) * -1) rounded * 4 min: 80 ] as: ByteArray)
]

{ #category : 'private' }
TextDetectionModelsBuilder >> charactersOf: aName first: firstBytes second: secondBytes [
	"Answer the characters that have two bytes in these ranges."

	| encoding result |
	encoding := TextEncoding named: aName.
	result := Set new.
	firstBytes do: [ :first | secondBytes do: [ :second | result addAll: (encoding decode: (ByteArray with: first with: second)) ] ].
	^ result
]

{ #category : 'initialization' }
TextDetectionModelsBuilder >> corpus: aCorpus [

	corpus := aCorpus.
	languages := aCorpus singleByteLanguages.
	traditional := self charactersOf: 'big5' first: (16rA1 to: 16rF9) second: (16r40 to: 16r7E) , (16rA1 to: 16rFE).
	simplified := self charactersOf: 'gbk' first: (16rA1 to: 16rF7) second: (16rA1 to: 16rFE)
]

{ #category : 'testing' }
TextDetectionModelsBuilder >> isTraditional: aString [
	"Many characters are the same in both forms, so ask which form has more of the text."

	^ (self shareOf: traditional in: aString) > (self shareOf: simplified in: aString)
]

{ #category : 'building' }
TextDetectionModelsBuilder >> languageModelOf: aLanguage [
	"A language that no encoding of the standard has takes its characters from the code pages."

	| builder |
	builder := TextLanguageModelBuilder language: aLanguage texts: (self textsIn: aLanguage).
	(corpus encodingsOf: aLanguage) ifEmpty: [ builder encodings: (corpus codePagesOf: aLanguage) ].
	^ builder build
]

{ #category : 'initialization' }
TextDetectionModelsBuilder >> languages: aCollection [
	"Take only these of the languages that an encoding of one byte has."

	languages := aCollection
]

{ #category : 'building' }
TextDetectionModelsBuilder >> models [

	| languageModels encodings standard |
	languageModels := languages collect: [ :each | self languageModelOf: each ].
	encodings := Dictionary new.
	languages do: [ :each |
		encodings at: each put: ((corpus encodingsOf: each) , (corpus codePagesOf: each) collect: [ :encoding | encoding name ]) ].
	standard := languageModels reject: [ :each | (corpus encodingsOf: each language) isEmpty ].
	^ TextDetectionModels
		  languageModels: languageModels
		  encodings: encodings
		  rarities: (self raritiesFor: standard)
		  characterCosts: self characterCosts
]

{ #category : 'building' }
TextDetectionModelsBuilder >> raritiesFor: languageModels [
	"Answer the cost of each character of the encodings of one byte of the standard, among those that are not usual in their language. The code pages change nothing here, so that a guess without them stays the same."

	| counts total result |
	counts := Bag new.
	languageModels do: [ :model |
			| usual |
			usual := model characters asSet.
			(corpus textsIn: model language for: #training) do: [ :text |
					text do: [ :each |
						(each asInteger > 16r9F and: [ (usual includes: each asLowercase asInteger) not ]) ifTrue: [ counts add: each asInteger ] ] ] ].
	total := counts size.
	result := Dictionary new.
	TextLanguageModelBuilder singleByteRepertoire do: [ :each |
		result at: each put: (TextLanguageModel costOfProbability: (counts occurrencesOf: each) + 0.5 / total) ].
	^ result
]

{ #category : 'private' }
TextDetectionModelsBuilder >> shareOf: characters in: aString [
	"Answer which share of the text above ASCII is in the set."

	| all known |
	all := known := 0.
	aString do: [ :each |
			each asInteger > 127 ifTrue: [
					all := all + 1.
					(characters includes: each) ifTrue: [ known := known + 1 ] ] ].
	^ known / (all max: 1)
]

{ #category : 'building' }
TextDetectionModelsBuilder >> textsIn: aLanguage [
	"The old encodings of three languages have not all the characters that are used now."

	| texts legacy |
	texts := corpus textsIn: aLanguage for: #training.
	legacy := {
		          ('ro' -> 'iso-8859-2').
		          ('fa' -> 'windows-1256').
		          ('vi' -> 'windows-1258') } asDictionary at: aLanguage ifAbsent: [ ^ texts ].
	^ texts , (texts collect: [ :each | (TextLegacyForm for: (TextEncoding named: legacy)) rewrite: each ])
]
