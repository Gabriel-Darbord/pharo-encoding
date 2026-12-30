Class {
	#name : 'TextDetectionDataTest',
	#superclass : 'TestCase',
	#category : 'Encoding-Detection-Tests',
	#package : 'Encoding-Detection-Tests'
}

{ #category : 'support' }
TextDetectionDataTest >> models [

	^ TextDetectionModels current
]

{ #category : 'tests' }
TextDetectionDataTest >> testEveryEncodingOfOneByteHasALanguage [

	| known |
	known := self models readings collect: [ :each | each encoding ] as: Set.
	self assert: known equals: (TextEncodingGuesser encodings select: [ :each | each isSingleByte ]) asSet
]

{ #category : 'tests' }
TextDetectionDataTest >> testEveryLanguageHasAnEncoding [

	self models languageModels do: [ :each | self denyEmpty: (self models encodingsByLanguage at: each language) ]
]

{ #category : 'tests' }
TextDetectionDataTest >> testGeneratorPacksWhatTheDataUnpacks [

	| tables |
	tables := (TextDetectionDataGenerator on: self models) tables.
	tables keysAndValuesDo: [ :name :bytes | self assert: name -> (TextDetectionData tableNamed: name) equals: name -> bytes ].
	self assert: tables size equals: self models languageModels size + 1 + TextDetectionData characterLanguages size
]

{ #category : 'tests' }
TextDetectionDataTest >> testIndexOfCharacterCosts [

	| place |
	place := 0.
	TextCharacterCosts blocks do: [ :block |
			block do: [ :codePoint |
					place := place + 1.
					(TextCharacterCosts indexOf: codePoint) = place ifFalse: [
						self assert: codePoint -> (TextCharacterCosts indexOf: codePoint) equals: codePoint -> place ] ] ].
	self assert: (TextCharacterCosts indexOf: 16r2FFF) equals: 0
]

{ #category : 'tests' }
TextDetectionDataTest >> testLanguagesWithOtherAlphabets [

	| models |
	models := TextDetectionModels current languageModels select: #hasOtherAlphabet.
	self
		assertCollection: (models collect: #language)
		hasSameElements: #( 'ar' 'ba' 'be' 'bg' 'el' 'fa' 'he' 'kk' 'ky' 'mk' 'mn' 'ru' 'sr' 'tg' 'th' 'tt' 'uk' )
]

{ #category : 'tests' }
TextDetectionDataTest >> testReset [

	| models |
	models := self models.
	self assert: TextDetectionModels current identicalTo: models.
	TextDetectionModels reset.
	self deny: TextDetectionModels current identicalTo: models
]

{ #category : 'tests' }
TextDetectionDataTest >> testSizeOfTheCosts [
	"There is a cost for each pair of classes, and for each character of the blocks."

	self models languageModels do: [ :each | self assert: each costs size equals: each size * each size ].
	self models characterCosts do: [ :each |
		self assert: each costs size equals: (TextCharacterCosts blocks sum: [ :block | block size ]) ]
]
