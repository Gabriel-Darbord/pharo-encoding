"
I know which characters follow each other in the texts of a language. I say what a pair of characters costs: little for a usual pair, much for a strange one. The unit is a quarter of a bit: a pair that comes once in 16 times costs 16.

I put the characters in classes, from 0. First come 32 classes of ASCII: spaces, digits, each letter, and some signs. Then each of my own `characters` has a class: they are the other characters that are usual in the language. The last two classes are for all the other letters, and for all the other signs. A capital is in the class of its small letter.

My table `costs` has a row for each class, and in it a place for each class that follows.
"
Class {
	#name : 'TextLanguageModel',
	#superclass : 'Object',
	#instVars : [
		'language',
		'characters',
		'classes',
		'size',
		'costs'
	],
	#category : 'Encoding-Detection-Models',
	#package : 'Encoding-Detection',
	#tag : 'Models'
}

{ #category : 'accessing' }
TextLanguageModel class >> asciiClassCount [

	^ 32
]

{ #category : 'accessing' }
TextLanguageModel class >> asciiClassOf: codePoint [
	"Answer 0 for a space or a control character, 1 for a digit, 2 to 27 for a letter, 28 to 30 for the signs that stand in or beside words, and 31 for the other signs."

	| character |
	character := Character value: codePoint.
	codePoint <= 32 ifTrue: [ ^ 0 ].
	character isDigit ifTrue: [ ^ 1 ].
	character isLetter ifTrue: [ ^ character asLowercase asInteger - 95 ].
	^ ('''"-' indexOf: character ifAbsent: [ 4 ]) + 27
]

{ #category : 'accessing' }
TextLanguageModel class >> caseCostOf: codePoint after: previousCodePoint [
	"Answer what a capital costs after another character. It is rare after a small letter."

	| previous |
	(Character value: codePoint) isUppercase ifFalse: [ ^ 0 ].
	previous := Character value: previousCodePoint.
	previous isLowercase ifTrue: [ ^ 32 ].
	previous isUppercase ifTrue: [ ^ 8 ].
	^ (self isInWord: previousCodePoint)
		  ifTrue: [ 32 ]
		  ifFalse: [ 8 ]
]

{ #category : 'accessing' }
TextLanguageModel class >> costOfProbability: aNumber [
	"Answer the cost, in quarters of a bit. It is 64 at most. It is a whole number of bits: a finer one makes the tables larger and the answers no better."

	^ (((aNumber log: 2) * -1) rounded min: 16) * 4
]

{ #category : 'testing' }
TextLanguageModel class >> isInWord: codePoint [
	"Answer whether the character is a part of a word: a letter, or a mark that goes with one, as in Thai, Hebrew, Arabic and Vietnamese."

	^ (Character value: codePoint) isLetter or: [
			  (codePoint between: 16r300 and: 16r36F) or: [
					  (codePoint between: 16r591 and: 16r5C7) or: [
						  (codePoint between: 16r64B and: 16r655) or: [ (codePoint between: 16rE31 and: 16rE4E) and: [ codePoint ~= 16rE3F ] ] ] ] ]
]

{ #category : 'instance creation' }
TextLanguageModel class >> language: aString characters: characters costs: aByteArray [

	^ self new
		  setLanguage: aString characters: characters costs: aByteArray;
		  yourself
]

{ #category : 'accessing' }
TextLanguageModel >> characters [
	"Answer the code points of my own characters."

	^ characters
]

{ #category : 'accessing' }
TextLanguageModel >> classOf: codePoint [
	"Answer the class of a character. The last class is for the signs that are not usual, and the one before it for such letters."

	codePoint < 128 ifTrue: [ ^ self class asciiClassOf: codePoint ].
	^ classes at: (Character value: codePoint) asLowercase asInteger ifAbsent: [
			  size - ((self class isInWord: codePoint)
				   ifTrue: [ 2 ]
				   ifFalse: [ 1 ]) ]
]

{ #category : 'accessing' }
TextLanguageModel >> costOf: aClass after: previousClass [

	^ costs at: previousClass * size + aClass + 1
]

{ #category : 'accessing' }
TextLanguageModel >> costs [

	^ costs
]

{ #category : 'testing' }
TextLanguageModel >> hasOtherAlphabet [
	"Answer whether my letters are of another alphabet than the Latin one, such as the one of Greek. My first character is the one I use most."

	^ characters first between: 16r370 and: 16r1DFF
]

{ #category : 'accessing' }
TextLanguageModel >> language [
	"Answer the code of ISO 639-1, such as 'fr'."

	^ language
]

{ #category : 'initialization' }
TextLanguageModel >> setLanguage: aString characters: codePoints costs: aByteArray [

	language := aString.
	characters := codePoints.
	costs := aByteArray.
	size := self class asciiClassCount + codePoints size + 2.
	classes := Dictionary new.
	codePoints withIndexDo: [ :each :index | classes at: each put: self class asciiClassCount + index - 1 ]
]

{ #category : 'accessing' }
TextLanguageModel >> size [
	"Answer how many classes of characters I have."

	^ size
]
