"
I read EUC-JP, where the byte 16r8F starts a character of three bytes.
"
Class {
	#name : 'TextEUCJPReader',
	#superclass : 'TextDoubleByteReader',
	#instVars : [
		'triples'
	],
	#category : 'Encoding-Core-Reading',
	#package : 'Encoding-Core',
	#tag : 'Reading'
}

{ #category : 'reading' }
TextEUCJPReader >> readRarePair [

	| second third codePoint |
	second := bytes at: index + 1.
	((bytes at: index) = 16r8F and: [ second between: 16rA1 and: 16rFE ]) ifFalse: [ ^ super readRarePair ].
	index + 2 > stop ifTrue: [ ^ self cutAfter: 2 ].
	third := bytes at: index + 2.
	(third between: 16rA1 and: 16rFE) ifFalse: [ ^ self wrongAfter: 2 ].
	codePoint := triples at: second - 16rA1 * 94 + third - 16rA1 + 1 ifAbsent: [ 0 ].
	codePoint = 0 ifTrue: [ ^ self wrong: 3 ].
	^ self put: codePoint skip: 3
]

{ #category : 'accessing' }
TextEUCJPReader >> triples: aWordArray [

	triples := aWordArray
]
