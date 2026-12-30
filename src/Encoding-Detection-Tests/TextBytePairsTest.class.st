"
I test how the pairs of bytes of a text are counted.
"
Class {
	#name : 'TextBytePairsTest',
	#superclass : 'TestCase',
	#category : 'Encoding-Detection-Tests',
	#package : 'Encoding-Detection-Tests'
}

{ #category : 'running' }
TextBytePairsTest >> rowsOf: aByteArray [

	| pairs rows |
	pairs := TextBytePairs new.
	pairs addAll: aByteArray.
	rows := OrderedCollection new.
	pairs rowsDo: [ :byte :weight | rows add: byte -> weight ].
	^ rows asArray
]

{ #category : 'tests' }
TextBytePairsTest >> testOneRowIsOnePair [

	| pairs upper |
	pairs := TextBytePairs new.
	pairs addAll: #[ 97 196 196 196 196 196 98 196 196 ].
	upper := OrderedCollection new.
	pairs upperDo: [ :first :second :weight |
			upper add: {
					first.
					second.
					weight } ].
	self assertCollection: upper hasSameElements: #( #( 97 196 1 ) #( 196 196 2 ) #( 196 98 1 ) #( 98 196 1 ) )
]

{ #category : 'tests' }
TextBytePairsTest >> testRowInTwoPieces [

	| pairs count |
	pairs := TextBytePairs new.
	pairs addAll: #[ 32 196 196 196 196 196 ].
	pairs addAll: #[ 196 196 196 32 ].
	count := 0.
	pairs rowsDo: [ :byte :weight | count := count + weight ].
	self assert: count equals: 1
]

{ #category : 'tests' }
TextBytePairsTest >> testRowsStandAlone [

	| row |
	row := ByteArray new: TextBytePairs sizeOfRow withAll: 196.
	self assert: (self rowsOf: row) equals: { (196 -> 1) }.
	self assert: (self rowsOf: row , #[ 13 10 ] , row , #[ 32 97 ]) equals: { (196 -> 2) }.
	self assertEmpty: (self rowsOf: row allButFirst).
	self assertEmpty: (self rowsOf: #[ 97 ] , row).
	self assertEmpty: (self rowsOf: row , #[ 97 ])
]
