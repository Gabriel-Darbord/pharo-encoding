"
I read UTF-16 in both orders. `high` and `low` say which byte of a unit is the high one: 0 for the first, 1 for the second.
"
Class {
	#name : 'TextUTF16Reader',
	#superclass : 'TextReader',
	#instVars : [
		'high',
		'low'
	],
	#category : 'Encoding-Core-Reading',
	#package : 'Encoding-Core',
	#tag : 'Reading'
}

{ #category : 'instance creation' }
TextUTF16Reader class >> bigEndian: aBoolean [

	^ self new
		  setBigEndian: aBoolean;
		  yourself
]

{ #category : 'reading' }
TextUTF16Reader >> readCharacters [

	| unit |
	[ index <= stop and: [ count < limit ] ] whileTrue: [
			index = stop ifTrue: [ ^ self cutAfter: 1 ].
			unit := ((bytes at: index + high) bitShift: 8) + (bytes at: index + low).
			(unit bitAnd: 16rF800) = 16rD800
				ifTrue: [ (self readSurrogate: unit) ifFalse: [ ^ self ] ]
				ifFalse: [
						count := count + 1.
						output wordAt: count put: unit.
						index := index + 2 ] ]
]

{ #category : 'reading' }
TextUTF16Reader >> readSurrogate: lead [

	| trail |
	lead >= 16rDC00 ifTrue: [ ^ self wrong: 2 ].
	index + 3 > stop ifTrue: [ ^ self cutAfter: stop - index + 1 ].
	trail := ((bytes at: index + 2 + high) bitShift: 8) + (bytes at: index + 2 + low).
	(trail between: 16rDC00 and: 16rDFFF) ifFalse: [ ^ self wrong: 2 ].
	^ self put: (lead - 16rD800 bitShift: 10) + trail - 16rDC00 + 16r10000 skip: 4
]

{ #category : 'initialization' }
TextUTF16Reader >> setBigEndian: aBoolean [

	high := aBoolean
		        ifTrue: [ 0 ]
		        ifFalse: [ 1 ].
	low := 1 - high
]
