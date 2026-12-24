"
I read Big5, where four pairs make a letter and a combining accent.
"
Class {
	#name : 'TextBig5Reader',
	#superclass : 'TextDoubleByteReader',
	#category : 'Encoding-Core-Reading',
	#package : 'Encoding-Core',
	#tag : 'Reading'
}

{ #category : 'reading' }
TextBig5Reader >> put: aCodePoint and: anotherCodePoint [

	self put: aCodePoint.
	^ self put: anotherCodePoint skip: 2
]

{ #category : 'reading' }
TextBig5Reader >> readRarePair [

	(bytes at: index) = 16r88 ifTrue: [
			| trail |
			trail := bytes at: index + 1.
			trail = 16r62 ifTrue: [ ^ self put: 16rCA and: 16r304 ].
			trail = 16r64 ifTrue: [ ^ self put: 16rCA and: 16r30C ].
			trail = 16rA3 ifTrue: [ ^ self put: 16rEA and: 16r304 ].
			trail = 16rA5 ifTrue: [ ^ self put: 16rEA and: 16r30C ] ].
	^ super readRarePair
]
