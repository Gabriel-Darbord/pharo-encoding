"
I say how rare each character is in Chinese, Japanese or Korean. These languages have thousands of characters, so I know the characters alone and not their pairs. The unit is a quarter of a bit, as in TextLanguageModel.

I have one byte for each code point of the blocks that these languages use: kana and punctuation, ideographs, hangul, and the wide forms. Any other character has the same high cost.

`zh-Hans` is simplified Chinese and `zh-Hant` is traditional Chinese: they have different encodings.

```smalltalk
| japanese |
japanese := TextDetectionModels current characterCosts detect: [ :each | each language = 'ja' ].
(japanese costOf: 16r306E) < (japanese costOf: 16r9F98). ""true""
```
"
Class {
	#name : 'TextCharacterCosts',
	#superclass : 'Object',
	#instVars : [
		'language',
		'costs'
	],
	#category : 'Encoding-Detection-Models',
	#package : 'Encoding-Detection',
	#tag : 'Models'
}

{ #category : 'accessing' }
TextCharacterCosts class >> blocks [
	"Answer the blocks that have a cost for each code point, in the order of the costs."

	^ {
		  (16r3000 to: 16r30FF).
		  (16r4E00 to: 16r9FFF).
		  (16rAC00 to: 16rD7A3).
		  (16rFF00 to: 16rFFEF) }
]

{ #category : 'accessing' }
TextCharacterCosts class >> costOfOthers [
	"Answer the cost of a character that is in no block."

	^ 64
]

{ #category : 'accessing' }
TextCharacterCosts class >> indexOf: codePoint [
	"Answer the place of a code point among the costs, or 0 when it is in no block."

	(codePoint between: 16r4E00 and: 16r9FFF) ifTrue: [ ^ codePoint - 16r4E00 + 257 ].
	(codePoint between: 16r3000 and: 16r30FF) ifTrue: [ ^ codePoint - 16r3000 + 1 ].
	(codePoint between: 16rAC00 and: 16rD7A3) ifTrue: [ ^ codePoint - 16rAC00 + 21249 ].
	^ (codePoint between: 16rFF00 and: 16rFFEF)
		  ifTrue: [ codePoint - 16rFF00 + 32421 ]
		  ifFalse: [ 0 ]
]

{ #category : 'instance creation' }
TextCharacterCosts class >> language: aString costs: aByteArray [

	^ self new
		  setLanguage: aString costs: aByteArray;
		  yourself
]

{ #category : 'computing' }
TextCharacterCosts >> costOf: codePoint [

	| index |
	index := self class indexOf: codePoint.
	^ index = 0
		  ifTrue: [ self class costOfOthers ]
		  ifFalse: [ costs at: index ]
]

{ #category : 'accessing' }
TextCharacterCosts >> costs [

	^ costs
]

{ #category : 'accessing' }
TextCharacterCosts >> language [

	^ language
]

{ #category : 'initialization' }
TextCharacterCosts >> setLanguage: aString costs: aByteArray [

	language := aString.
	costs := aByteArray
]
