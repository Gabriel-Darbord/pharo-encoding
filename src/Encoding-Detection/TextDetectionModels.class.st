"
I hold what the statistics know: a model for each language, and the readings made of them. A reading is an encoding with a language that it can write. The code pages have readings when the package Encoding-CodePages is loaded.

The tables come from TextDetectionData. #current unpacks them when it is asked for the first time, and keeps them. #reset forgets them.

```smalltalk
(TextDetectionModels current languageModels detect: [ :each | each language = 'fr' ]) characters first. ""233""
```
"
Class {
	#name : 'TextDetectionModels',
	#superclass : 'Object',
	#instVars : [
		'languageModels',
		'characterCosts',
		'rarities',
		'encodingsByLanguage',
		'readings',
		'characterReadings'
	],
	#classInstVars : [
		'current'
	],
	#category : 'Encoding-Detection-Models',
	#package : 'Encoding-Detection',
	#tag : 'Models'
}

{ #category : 'accessing' }
TextDetectionModels class >> current [

	^ current ifNil: [ current := TextDetectionData models ]
]

{ #category : 'accessing' }
TextDetectionModels class >> current: aTextDetectionModels [

	current := aTextDetectionModels
]

{ #category : 'instance creation' }
TextDetectionModels class >> languageModels: models encodings: aDictionary rarities: anotherDictionary characterCosts: costs [
	"aDictionary has the names of the encodings of one byte for each language."

	^ self new
		  setLanguageModels: models
		  encodings: aDictionary
		  rarities: anotherDictionary
		  characterCosts: costs;
		  yourself
]

{ #category : 'class initialization' }
TextDetectionModels class >> reset [
	"Forget the tables. The next guess unpacks them again."

	current := nil
]

{ #category : 'accessing' }
TextDetectionModels >> characterCosts [

	^ characterCosts
]

{ #category : 'accessing' }
TextDetectionModels >> characterReadings [
	"Answer a reading for each encoding of several bytes and each language that it was made for. GBK is not here: it reads the same text as gb18030."

	^ characterReadings ifNil: [
			  characterReadings := characterCosts flatCollect: [ :costs |
				                       (self encodingsFor: costs language) collect: [ :name |
					                       TextCharacterReading encoding: (TextEncoding named: name) costs: costs ] ] ]
]

{ #category : 'accessing' }
TextDetectionModels >> encodingsByLanguage [

	^ encodingsByLanguage
]

{ #category : 'private' }
TextDetectionModels >> encodingsFor: aLanguage [

	^ {
		  ('ja' -> #( 'shift_jis' 'euc-jp' )).
		  ('ko' -> #( 'euc-kr' )).
		  ('zh-Hans' -> #( 'gb18030' )).
		  ('zh-Hant' -> #( 'big5' 'gb18030' )) } asDictionary at: aLanguage
]

{ #category : 'accessing' }
TextDetectionModels >> languageModels [

	^ languageModels
]

{ #category : 'accessing' }
TextDetectionModels >> languages [
	"Answer the codes of the languages that the statistics know. Both forms of Chinese are zh."

	^ (languageModels , characterCosts collect: [ :each | each language copyUpTo: $- ] as: Set) sorted
]

{ #category : 'accessing' }
TextDetectionModels >> rarities [
	"Answer the cost of each character among those that are not usual in the language of their text."

	^ rarities
]

{ #category : 'accessing' }
TextDetectionModels >> readings [
	"Answer a reading for each encoding of one byte and each language that it can write, and two for the code pages of DOS for Hebrew and Arabic."

	^ readings ifNil: [
			  readings := languageModels flatCollect: [ :model |
					              (encodingsByLanguage at: model language) collect: [ :name |
						              TextByteReading encoding: (TextEncodingGuesser encodingNamed: name) model: model rarities: rarities ] ].
			  readings := readings
			              ,
			              (readings
				               select: [ :each | #( 'IBM862' 'IBM864' ) includes: each encoding name ]
				               thenCollect: [ :each | each backwards ]) ]
]

{ #category : 'initialization' }
TextDetectionModels >> setLanguageModels: models encodings: aDictionary rarities: anotherDictionary characterCosts: costs [

	languageModels := models.
	encodingsByLanguage := aDictionary.
	rarities := anotherDictionary.
	characterCosts := costs
]
