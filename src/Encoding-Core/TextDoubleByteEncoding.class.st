"
I am the superclass of the encodings of Chinese, Japanese and Korean, where two bytes make a character: a lead byte, then a trail byte.

My table `pairs` is for reading. It has a row of 256 places for each value of the last seven bits of a lead byte. A place holds the code point of the pair, or 0 for a pair that needs more care: a wrong pair, the start of a longer sequence, or a pair that makes two characters.

A subclass says which pairs there are with #pairsDo:, and which of them are for writing with #writablePairsDo:. When several pairs make the same character, the first one is written.
"
Class {
	#name : 'TextDoubleByteEncoding',
	#superclass : 'TextTableEncoding',
	#instVars : [
		'pairs'
	],
	#category : 'Encoding-Core-Encodings',
	#package : 'Encoding-Core',
	#tag : 'Encodings'
}

{ #category : 'tables' }
TextDoubleByteEncoding >> indexNamed: aName do: aBlock [
	"Evaluate aBlock with each pointer of the index that has a code point, and the code point."

	(TextEncodingData indexNamed: aName) withIndexDo: [ :codePoint :position |
		codePoint > 0 ifTrue: [ aBlock value: position - 1 value: codePoint ] ]
]

{ #category : 'tables' }
TextDoubleByteEncoding >> leadBytes [

	^ 16r81 to: 16rFE
]

{ #category : 'tables' }
TextDoubleByteEncoding >> makePairs [

	| result |
	result := WordArray new: 128 * 256.
	self pairsDo: [ :lead :trail :codePoint | result at: ((lead bitAnd: 127) bitShift: 8) + trail + 1 put: codePoint ].
	^ result
]

{ #category : 'tables' }
TextDoubleByteEncoding >> makeSingles [

	| result |
	result := super makeSingles.
	self leadBytes do: [ :byte | result at: byte + 1 put: -2 ].
	^ result
]

{ #category : 'private' }
TextDoubleByteEncoding >> newReader [

	^ TextDoubleByteReader singles: self singles pairs: self pairs
]

{ #category : 'tables' }
TextDoubleByteEncoding >> pairs [

	^ pairs ifNil: [ pairs := self makePairs ]
]

{ #category : 'tables' }
TextDoubleByteEncoding >> pairsDo: aBlock [
	"Evaluate aBlock with the lead byte, the trail byte and the code point of each of my pairs."

	self subclassResponsibility
]

{ #category : 'releasing' }
TextDoubleByteEncoding >> releaseTables [

	super releaseTables.
	pairs := nil
]

{ #category : 'tables' }
TextDoubleByteEncoding >> writableDo: aBlock [

	self writablePairsDo: [ :lead :trail :codePoint | aBlock value: codePoint value: (lead bitShift: 8) + trail ]
]

{ #category : 'tables' }
TextDoubleByteEncoding >> writablePairsDo: aBlock [
	"Like #pairsDo:, with only the pairs that I write."

	self pairsDo: aBlock
]
