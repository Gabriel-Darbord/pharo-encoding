"
I read GBK and gb18030, where a digit after a lead byte makes a sequence of four bytes. My encoding answers the character of a sequence.
"
Class {
	#name : 'TextGB18030Reader',
	#superclass : 'TextDoubleByteReader',
	#instVars : [
		'encoding'
	],
	#category : 'Encoding-Core-Reading',
	#package : 'Encoding-Core',
	#tag : 'Reading'
}

{ #category : 'accessing' }
TextGB18030Reader >> encoding: aTextEncoding [

	encoding := aTextEncoding
]

{ #category : 'reading' }
TextGB18030Reader >> readRarePair [
	"In a wrong sequence of four bytes, only the first byte is wrong, and the others are read again. A right sequence without a character is wrong as a whole."

	| second third fourth codePoint |
	second := bytes at: index + 1.
	(second between: 16r30 and: 16r39) ifFalse: [ ^ super readRarePair ].
	index + 2 > stop ifTrue: [ ^ self cutAfter: 2 ].
	third := bytes at: index + 2.
	(third between: 16r81 and: 16rFE) ifFalse: [ ^ self wrong: 1 ].
	index + 3 > stop ifTrue: [ ^ self cutAfter: 3 ].
	fourth := bytes at: index + 3.
	(fourth between: 16r30 and: 16r39) ifFalse: [ ^ self wrong: 1 ].
	codePoint := encoding codePointOfPointer:
		             (bytes at: index) - 16r81 * 10 + second - 16r30 * 126 + third - 16r81 * 10 + fourth - 16r30.
	codePoint = 0 ifTrue: [ ^ self wrong: 4 ].
	^ self put: codePoint skip: 4
]
