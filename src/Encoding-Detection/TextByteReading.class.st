"
I am one way to read bytes: an encoding of one byte, and a language. I say what the bytes of a text cost when they are read so. The unit is a quarter of a bit: a pair of bytes that is twice as rare costs 4 more. The reading that costs least is the most probable one.

The cost of a character has three parts:

- its class after the class of the character before, from the TextLanguageModel of the language;
- for a character that is not usual in the language, how rare it is in all languages, and 10 more; for a byte that stands for no character, 80 more;
- for a capital, what comes before it: `eÉ` is rare, `É` after a space is not.

Some signs, such as the one of copyright, are rare in the texts that the tables come from, and usual in files. TextByteReading class>>#signsOfFiles names them. They never count as very rare.

```smalltalk
TextDetectionModels current readings size > 100. ""true""
```
"
Class {
	#name : 'TextByteReading',
	#superclass : 'Object',
	#instVars : [
		'encoding',
		'language',
		'size',
		'costs',
		'classes',
		'surcharges',
		'kinds'
	],
	#category : 'Encoding-Detection-Models',
	#package : 'Encoding-Detection',
	#tag : 'Models'
}

{ #category : 'accessing' }
TextByteReading class >> costOfSignOfFiles [
	"Answer how rare a sign of #signsOfFiles is at most."

	^ 16
]

{ #category : 'instance creation' }
TextByteReading class >> encoding: aTextEncoding model: aLanguageModel rarities: aDictionary [
	"aDictionary has the cost of each character among those that are not usual in their language."

	^ self new
		  setEncoding: aTextEncoding model: aLanguageModel rarities: aDictionary;
		  yourself
]

{ #category : 'accessing' }
TextByteReading class >> signsOfFiles [
	"Answer the code points of the signs that programs, letters and lists have. The tables come from an encyclopedia, which seldom has a copyright sign or a price. The list is an opinion, not a count."

	^ #( 16rA3 16rA7 16rA9 16rAE 16rB0 16rB1 16rB5 16rBD 16rD7 16r2013 16r2014 16r2018 16r2019 16r201C 16r201D 16r2022 16r2026
	     16r20AC 16r2122 )
]

{ #category : 'private' }
TextByteReading >> capitalCostOf: kind after: previousKind [
	"A capital is rare inside a word, but not in a word of capitals."

	kind = 3 ifFalse: [ ^ 0 ].
	^ (previousKind between: 1 and: 2)
		  ifTrue: [ 32 ]
		  ifFalse: [ 8 ]
]

{ #category : 'computing' }
TextByteReading >> costOf: aTextBytePairs [
	"Answer the cost of the pairs that have a byte above 127."

	| sum |
	sum := 0.
	aTextBytePairs upperDo: [ :first :second :weight |
			| cost |
			cost := (costs at: (classes at: first + 1) * size + (classes at: second + 1) + 1) + (surcharges at: second + 1)
			        + (self capitalCostOf: (kinds at: second + 1) after: (kinds at: first + 1)).
			sum := sum + (cost * weight) ].
	^ sum
]

{ #category : 'accessing' }
TextByteReading >> encoding [

	^ encoding
]

{ #category : 'private' }
TextByteReading >> kindOf: codePoint [
	"Answer 3 for a capital, 2 for a small letter, 1 for another part of a word, and 0 for the rest."

	| character |
	character := Character value: codePoint.
	character isUppercase ifTrue: [ ^ 3 ].
	character isLowercase ifTrue: [ ^ 2 ].
	^ (TextLanguageModel isInWord: codePoint)
		  ifTrue: [ 1 ]
		  ifFalse: [ 0 ]
]

{ #category : 'accessing' }
TextByteReading >> language [

	^ language
]

{ #category : 'printing' }
TextByteReading >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		nextPutAll: encoding name;
		space;
		nextPutAll: language;
		nextPut: $)
]

{ #category : 'initialization' }
TextByteReading >> setEncoding: aTextEncoding model: aLanguageModel rarities: aDictionary [
	"The index has 0 for a byte without a character. Take it for a control character, which is as wrong in a text."

	| codePoints |
	encoding := aTextEncoding.
	language := aLanguageModel language.
	size := aLanguageModel size.
	costs := aLanguageModel costs.
	codePoints := (0 to: 127) , (aTextEncoding index collect: [ :each | each max: 128 ]).
	classes := codePoints collect: [ :each | aLanguageModel classOf: each ] as: ByteArray.
	kinds := codePoints collect: [ :each | self kindOf: each ] as: ByteArray.
	surcharges := (1 to: 256)
		              collect: [ :index | self surchargeOf: (codePoints at: index) class: (classes at: index) rarities: aDictionary ]
		              as: ByteArray
]

{ #category : 'private' }
TextByteReading >> surchargeOf: codePoint class: aClass rarities: aDictionary [
	"Answer what a character costs above the cost of its class. The last two classes are for the characters that the language seldom has."

	| rarity |
	codePoint < 128 ifTrue: [ ^ 0 ].
	codePoint < 160 ifTrue: [ ^ 80 ].
	aClass < (size - 2) ifTrue: [ ^ 0 ].
	rarity := aDictionary at: codePoint ifAbsent: [ 60 ].
	(self class signsOfFiles includes: codePoint) ifTrue: [ rarity := rarity min: self class costOfSignOfFiles ].
	^ 10 + rarity
]
