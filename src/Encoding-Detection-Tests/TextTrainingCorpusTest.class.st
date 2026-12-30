Class {
	#name : 'TextTrainingCorpusTest',
	#superclass : 'TestCase',
	#category : 'Encoding-Detection-Tests',
	#package : 'Encoding-Detection-Tests'
}

{ #category : 'support' }
TextTrainingCorpusTest >> corpusOf: aString in: aLanguage [

	| directory |
	directory := FileSystem memory root / 'training'.
	directory ensureCreateDirectory.
	directory / (aLanguage , '.txt') writeStreamDo: [ :stream | stream nextPutAll: aString ].
	^ TextTrainingCorpus on: directory
]

{ #category : 'tests' }
TextTrainingCorpusTest >> testCodePagesOfALanguage [
	"A code page counts for the languages that it was made for, when it has their letters."

	| corpus names |
	corpus := self corpusOf: (TextTrainingCorpus separator asString join: ((1 to: 10) collect: [ :each | 'Привіт, їжак і ґава' ])) in: 'uk'.
	names := (corpus codePagesOf: 'uk') collect: [ :each | each name ].
	self assertCollection: names hasSameElements: #( 'IBM1125' 'IBM866' )
]

{ #category : 'tests' }
TextTrainingCorpusTest >> testEncodingsOfALanguage [

	| corpus names |
	corpus := self corpusOf: (TextTrainingCorpus separator asString join: ((1 to: 10) collect: [ :each | 'Привет мир' ])) in: 'ru'.
	names := (corpus encodingsOf: 'ru') collect: [ :each | each name ].
	self assertCollection: names hasSameElements: #( 'IBM866' 'ISO-8859-5' 'KOI8-R' 'KOI8-U' 'windows-1251' 'x-mac-cyrillic' )
]

{ #category : 'tests' }
TextTrainingCorpusTest >> testLanguageModel [

	| model |
	model := (TextLanguageModelBuilder language: 'fr' texts: { ('l''été est là ' repeat: 100) }) build.
	self assert: model characters equals: #( 233 224 ).
	self assert: (model costOf: (model classOf: 233) after: (model classOf: $t asInteger))
		< (model costOf: (model classOf: 224) after: (model classOf: $t asInteger)).
	self assert: (model classOf: 201) equals: (model classOf: 233)
]

{ #category : 'tests' }
TextTrainingCorpusTest >> testLegacyForm [

	| form |
	form := TextLegacyForm for: (TextEncoding named: 'iso-8859-2').
	self assert: (form encode: 'a↛’') equals: #[ 97 39 ].
	self assert: (form encode: 'și') equals: #[ 186 105 ].
	self assert: (form covers: 'și țara').
	self deny: (form covers: 'à la façade')
]

{ #category : 'tests' }
TextTrainingCorpusTest >> testLegacyFormOfArabic [
	"The code page 864 has the forms of the letters, and the ye of Arabic but not the one of Persian."

	| codePage form |
	codePage := TextCodePage named: 'cp864'.
	form := TextLegacyForm for: codePage.
	self assert: (form covers: 'فارسی و عربي').
	self assert: ((form rewrite: 'بی') collect: [ :each | (TextByteReading letterOf: each asInteger) asCharacter ]) equals: 'بي'
]

{ #category : 'tests' }
TextTrainingCorpusTest >> testPartsShareNoText [

	| texts corpus parts |
	texts := (1 to: 30) collect: [ :each | each printString ].
	corpus := self corpusOf: (TextTrainingCorpus separator asString join: texts) in: 'fr'.
	parts := #( #training #design #calibration ) collect: [ :each | corpus textsIn: 'fr' for: each ].
	self assert: (parts collect: [ :each | each size ]) equals: #( 24 3 3 ).
	self assertCollection: (parts flatCollect: [ :each | each ]) hasSameElements: texts
]
