"
I am one way to read bytes: an encoding of one byte, and a language. I say what the bytes of a text cost when they are read so. The unit is a quarter of a bit: a pair of bytes that is twice as rare costs 4 more. The reading that costs least is the most probable one.

The cost of a character has three parts:

- its class after the class of the character before, from the TextLanguageModel of the language;
- for a character that is not usual in the language, how rare it is in all languages, and 10 more; for a byte that stands for no character, 80 more;
- for a capital, what comes before it: `eÉ` is rare, `É` after a space is not.

Some signs, such as the one of copyright, are rare in the texts that the tables come from, and usual in files. TextByteReading class>>#signsOfFiles names them. They do not count as very rare where they belong: `© 2003`. Beside a letter they do: `Stra§e` is the word `Straße` in another encoding. TextByteReading class>>#signsAfterLetters, #signsBeforeLetters and #signsBeforeCapitals name the signs that can stand there.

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
		'kinds',
		'costsAfterLetter',
		'costsBeforeLetter',
		'costsBeforeCapital'
	],
	#category : 'Encoding-Detection-Models',
	#package : 'Encoding-Detection',
	#tag : 'Models'
}

{ #category : 'accessing' }
TextByteReading class >> costOfSignOfFiles [
	"Answer how rare a sign of #signsOfFiles is at most, when it stands where it belongs."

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
TextByteReading class >> signsAfterLetters [
	"Answer those of #signsOfFiles that can follow a letter with no space between: ® ° ’ ” … ™."

	^ #( 16rAE 16rB0 16r2019 16r201D 16r2026 16r2122 )
]

{ #category : 'accessing' }
TextByteReading class >> signsBeforeCapitals [
	"Answer those of #signsOfFiles that a capital can follow with no space between: also ©, as in ©Example."

	^ self signsBeforeLetters , #( 16rA9 )
]

{ #category : 'accessing' }
TextByteReading class >> signsBeforeLetters [
	"Answer those of #signsOfFiles that a letter can follow with no space between: ° µ ‘ ’ “ …."

	^ #( 16rB0 16rB5 16r2018 16r2019 16r201C 16r2026 )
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
			        + (self capitalCostOf: (kinds at: second + 1) after: (kinds at: first + 1)) + (self placeCostOf: first before: second).
			sum := sum + (cost * weight) ].
	^ sum
]

{ #category : 'private' }
TextByteReading >> costsOf: codePoints discounts: discounts allowed: signs [
	"Answer for each byte what is added when the character stands on this side of a letter."

	^ codePoints with: discounts collect: [ :codePoint :discount |
			  (signs includes: codePoint)
				  ifTrue: [ 0 ]
				  ifFalse: [ discount ] ]
]

{ #category : 'private' }
TextByteReading >> discountOf: codePoint class: aClass rarities: aDictionary [
	"Answer how much less a sign of files costs than the tables say."

	(aClass < (size - 2) or: [ (self class signsOfFiles includes: codePoint) not ]) ifTrue: [ ^ 0 ].
	^ (aDictionary at: codePoint ifAbsent: [ 60 ]) - self class costOfSignOfFiles max: 0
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

{ #category : 'private' }
TextByteReading >> placeCostOf: first before: second [
	"A sign of files that stands where it does not belong, beside a letter, is as rare as the tables say. It is mostly a letter of another encoding."

	| cost kind |
	cost := (kinds at: first + 1) > 0
		        ifTrue: [ costsAfterLetter at: second + 1 ]
		        ifFalse: [ 0 ].
	kind := kinds at: second + 1.
	kind = 0 ifTrue: [ ^ cost ].
	^ cost + ((kind = 3
		    ifTrue: [ costsBeforeCapital ]
		    ifFalse: [ costsBeforeLetter ]) at: first + 1)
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

	| codePoints discounts |
	encoding := aTextEncoding.
	language := aLanguageModel language.
	size := aLanguageModel size.
	costs := aLanguageModel costs.
	codePoints := (0 to: 127) , (aTextEncoding index collect: [ :each | each max: 128 ]).
	classes := codePoints collect: [ :each | aLanguageModel classOf: each ] as: ByteArray.
	kinds := codePoints collect: [ :each | self kindOf: each ] as: ByteArray.
	discounts := (1 to: 256) collect: [ :index |
		             self discountOf: (codePoints at: index) class: (classes at: index) rarities: aDictionary ].
	surcharges := (1 to: 256)
		              collect: [ :index |
		              (self surchargeOf: (codePoints at: index) class: (classes at: index) rarities: aDictionary)
		              - (discounts at: index) ]
		              as: ByteArray.
	costsAfterLetter := self costsOf: codePoints discounts: discounts allowed: self class signsAfterLetters.
	costsBeforeLetter := self costsOf: codePoints discounts: discounts allowed: self class signsBeforeLetters.
	costsBeforeCapital := self costsOf: codePoints discounts: discounts allowed: self class signsBeforeCapitals
]

{ #category : 'private' }
TextByteReading >> surchargeOf: codePoint class: aClass rarities: aDictionary [
	"Answer what a character costs above the cost of its class. The last two classes are for the characters that the language seldom has."

	codePoint < 128 ifTrue: [ ^ 0 ].
	codePoint < 160 ifTrue: [ ^ 80 ].
	aClass < (size - 2) ifTrue: [ ^ 0 ].
	^ 10 + (aDictionary at: codePoint ifAbsent: [ 60 ])
]
