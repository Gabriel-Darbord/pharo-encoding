"
I say whether bytes below 128 are text in UTF-7. This project does not read UTF-7, but plain ASCII would be a wrong answer for it.

UTF-7 writes a character that is not ASCII as a plus sign, then UTF-16 in base64. A plus sign of an ordinary text is followed by something else, or by letters that make no text: then the answer is no at once. I ask for more than one character that goes with its neighbours, because one can come by chance.

```smalltalk
(TextUTF7Judge accepts: 'Pr+AOk-nom et d+AOk-j+AOA-' asByteArray). ""true""
(TextUTF7Judge accepts: '1+1=2, user+tag@example.com' asByteArray). ""false""
```
"
Class {
	#name : 'TextUTF7Judge',
	#superclass : 'Object',
	#instVars : [
		'bytes',
		'index',
		'evidence'
	],
	#category : 'Encoding-Detection-Forms',
	#package : 'Encoding-Detection',
	#tag : 'Forms'
}

{ #category : 'testing' }
TextUTF7Judge class >> accepts: aByteArray [

	^ self new accepts: aByteArray
]

{ #category : 'accessing' }
TextUTF7Judge class >> valueOf: aByte [
	"Answer what the byte is worth in base64, or nil."

	| place |
	place := 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/' indexOf: (Character value: aByte).
	^ place = 0
		  ifTrue: [ nil ]
		  ifFalse: [ place - 1 ]
]

{ #category : 'private' }
TextUTF7Judge >> accept: unit after: previous [
	"Answer whether a run can have the unit. ASCII letters and digits never are in one. A unit that is alone in its run is a proof only when it is a letter of Latin or a usual sign."

	| isCommon |
	unit < 32 ifTrue: [ ^ #( 9 10 13 ) includes: unit ].
	(unit < 128 and: [ (Character value: unit) isAlphaNumeric ]) ifTrue: [ ^ false ].
	isCommon := (unit between: 160 and: 591) or: [ (unit between: 16r2010 and: 16r2044) or: [ unit = 16r20AC ] ].
	isCommon ifTrue: [ evidence := evidence + 1 ].
	previous ifNil: [ ^ (unit between: 16rE000 and: 16rF8FF) not ].
	(unit // 256 = (previous // 256) or: [ (self isEastAsian: unit) and: [ self isEastAsian: previous ] ]) ifTrue: [
			evidence := evidence + 1.
			^ true ].
	^ isCommon or: [
			  unit < 128 or: [
					  previous < 591 or: [
						  (previous between: 16r2000 and: 16r2BFF) or: [
							  (unit between: 16r2000 and: 16r2BFF) or: [ unit between: 16rD800 and: 16rDFFF ] ] ] ] ]
]

{ #category : 'testing' }
TextUTF7Judge >> accepts: aByteArray [

	bytes := aByteArray.
	evidence := 0.
	index := 1.
	[ (index := bytes indexOf: 43 startingAt: index) > 0 ] whileTrue: [
			index := index + 1.
			self readRun ifFalse: [ ^ false ] ].
	^ evidence >= 2
]

{ #category : 'private' }
TextUTF7Judge >> isEastAsian: unit [

	^ (unit between: 16r3000 and: 16r9FFF) or: [ (unit between: 16rAC00 and: 16rD7A3) or: [ unit between: 16rFF00 and: 16rFFEF ] ]
]

{ #category : 'private' }
TextUTF7Judge >> readRun [
	"Read what follows a plus sign. Answer whether UTF-7 can have it. A run at the end may be cut. A plus sign itself is written with a minus sign after it."

	| bits count previous |
	index > bytes size ifTrue: [ ^ true ].
	(bytes at: index) = 45 ifTrue: [ ^ true ].
	bits := count := 0.
	previous := nil.
	[ index <= bytes size and: [ (self class valueOf: (bytes at: index)) isNotNil ] ] whileTrue: [
			bits := (bits bitShift: 6) + (self class valueOf: (bytes at: index)).
			count := count + 6.
			index := index + 1.
			count >= 16 ifTrue: [
					| unit |
					count := count - 16.
					unit := bits bitShift: count negated.
					bits := bits bitAnd: (1 bitShift: count) - 1.
					(self accept: unit after: previous) ifFalse: [ ^ false ].
					previous := unit ] ].
	index > bytes size ifTrue: [ ^ true ].
	^ previous isNotNil and: [ count < 6 and: [ bits = 0 ] ]
]
