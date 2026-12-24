"
I read encodings of one or two bytes for a character. My tables are those of TextDoubleByteEncoding.

#run reads what the tables hold. It sends #readRare for all the rest: wrong bytes, a pair that is cut, and in my subclasses the longer sequences.

When the second byte of a wrong pair is below 128, only the first byte is wrong, and the second is read again. In this way a wrong byte cannot hide a quote or a < of a page.
"
Class {
	#name : 'TextDoubleByteReader',
	#superclass : 'TextSingleByteReader',
	#instVars : [
		'pairs'
	],
	#category : 'Encoding-Core-Reading',
	#package : 'Encoding-Core',
	#tag : 'Reading'
}

{ #category : 'instance creation' }
TextDoubleByteReader class >> singles: anArray pairs: aWordArray [

	^ (self singles: anArray)
		  pairs: aWordArray;
		  yourself
]

{ #category : 'accessing' }
TextDoubleByteReader >> pairs: aWordArray [

	pairs := aWordArray
]

{ #category : 'reading' }
TextDoubleByteReader >> readCharacters [

	| byte codePoint |
	[ index <= stop and: [ count < limit ] ] whileTrue: [
			byte := bytes at: index.
			codePoint := singles at: byte + 1.
			codePoint >= 0
				ifTrue: [
						count := count + 1.
						output wordAt: count put: codePoint.
						index := index + 1 ]
				ifFalse: [
						codePoint := index < stop
							             ifTrue: [ pairs at: ((byte bitAnd: 127) bitShift: 8) + (bytes at: index + 1) + 1 ]
							             ifFalse: [ 0 ].
						codePoint > 0
							ifTrue: [
									count := count + 1.
									output wordAt: count put: codePoint.
									index := index + 2 ]
							ifFalse: [ self readRare ifFalse: [ ^ self ] ] ] ]
]

{ #category : 'reading' }
TextDoubleByteReader >> readRare [
	"Read what the tables do not hold. Answer whether the reading goes on."

	(singles at: (bytes at: index) + 1) = -1 ifTrue: [ ^ self wrong: 1 ].
	index = stop ifTrue: [ ^ self cutAfter: 1 ].
	^ self readRarePair
]

{ #category : 'reading' }
TextDoubleByteReader >> readRarePair [

	^ self wrongAfter: 1
]

{ #category : 'private' }
TextDoubleByteReader >> wrongAfter: size [
	"The sequence is wrong at the byte that follows its first bytes. An ASCII byte is read again."

	^ self wrong: ((bytes at: index + size) < 128
			   ifTrue: [ size ]
			   ifFalse: [ size + 1 ])
]
