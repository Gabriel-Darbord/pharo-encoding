"
I read and write random texts and random bytes in random pieces. The result must be the one of the whole at once, and the wrong bytes must be at the same places.
"
Class {
	#name : 'TextRandomPiecesTest',
	#superclass : 'TestCase',
	#instVars : [
		'random'
	],
	#category : 'Encoding-Tests-Tests',
	#package : 'Encoding-Tests',
	#tag : 'Tests'
}

{ #category : 'private' }
TextRandomPiecesTest >> cut: aCollection [
	"Answer aCollection in random pieces, some of them empty."

	^ Array streamContents: [ :out |
			  | start |
			  start := 1.
			  [ start <= aCollection size ] whileTrue: [
					  | end |
					  end := start + (random nextInteger: 6) - 2 min: aCollection size.
					  out nextPut: (aCollection copyFrom: start to: end).
					  start := end + 1 ] ]
]

{ #category : 'accessing' }
TextRandomPiecesTest >> defaultTimeLimit [

	^ 5 minutes
]

{ #category : 'private' }
TextRandomPiecesTest >> randomBytes [
	"Answer some bytes. Many are of the kinds that begin or end a sequence, and sometimes there is a long run of ASCII."

	| kinds |
	kinds := #( #[ 16r1B 16r1B 16r24 16r28 16r42 16r40 16r4A 16r49 ] #[ 16r81 16r30 16r84 16r35 16r90 16r39 16rFE ]
	            #[ 16r8E 16r8F 16rA1 16rB0 16rDF 16rFE 16r88 16r62 16rA3 ] #[ 16rEF 16rBB 16rBF 16rE3 16r81 16r82 16rF0 16r9F 16r98 ]
	            #[ 16rFE 16rFF 0 16rD8 16r3D 16rDC 65 ] #[ 16r21 16r30 16r46 16r7C 16r7E 32 13 10 ] ) copyWith:
		         ((0 to: 255) as: ByteArray).
	^ ByteArray streamContents: [ :out |
			  (random nextInteger: 30) timesRepeat: [ out nextPut: ((kinds atRandom: random) atRandom: random) ].
			  (random nextInteger: 10) = 1 ifTrue: [ 40 timesRepeat: [ out nextPut: 97 ] ] ]
]

{ #category : 'private' }
TextRandomPiecesTest >> randomTextFor: anEncoding [
	"Answer some characters: those that random bytes give in the encoding, and some that it may not have."

	^ String streamContents: [ :out |
			  out nextPutAll: (anEncoding decode: self randomBytes).
			  (random nextInteger: 5) timesRepeat: [
					  out nextPut: ((#( 16r7F 16r7FF 16rFFFF 16r2FFFF 16r10FFFF ) atRandom: random) atRandom: random) asCharacter.
					  out nextPutAll: (anEncoding decode: self randomBytes) ] ]
]

{ #category : 'private' }
TextRandomPiecesTest >> read: pieces with: aDecoder [
	"Answer the text, and the place and the bytes of each error."

	| errors text |
	errors := OrderedCollection new.
	text := [
		        String streamContents: [ :out |
				        pieces do: [ :piece | out nextPutAll: (aDecoder decode: piece) ].
				        out nextPutAll: aDecoder finish ] ]
		        on: TextMalformedBytes
		        do: [ :error |
				        errors add: error offset -> error bytes.
				        error resume ].
	^ text -> errors
]

{ #category : 'running' }
TextRandomPiecesTest >> setUp [
	"The seed is fixed, so that a failure comes again."

	super setUp.
	random := Random seed: 66
]

{ #category : 'tests' }
TextRandomPiecesTest >> testRandomBytes [

	20000 timesRepeat: [
			| bytes encoding decoder whole pieces |
			bytes := self randomBytes.
			encoding := TextEncoding all atRandom: random.
			decoder := encoding newDecoder.
			self assert: (encoding decode: bytes) equals: (decoder decodeAll: bytes).
			decoder beStrict.
			whole := self read: { bytes } with: decoder.
			self assert: whole key equals: (encoding decode: bytes).
			pieces := self cut: bytes.
			self assert: encoding -> pieces -> (self read: pieces with: decoder) equals: encoding -> pieces -> whole.
			self assert: (encoding readStreamOn: bytes readStream) upToEnd equals: whole key ]
]

{ #category : 'tests' }
TextRandomPiecesTest >> testRandomTexts [

	20000 timesRepeat: [
			| encoding text bytes pieces encoder decoder |
			encoding := (TextEncoding all atRandom: random) outputEncoding.
			text := self randomTextFor: encoding.
			bytes := encoding encodeForHTML: text.
			pieces := self cut: text.
			encoder := encoding newEncoder
				           beForHTML;
				           yourself.
			self
				assert: encoding -> pieces -> (ByteArray streamContents: [ :out |
							 pieces do: [ :piece | out nextPutAll: (encoder encode: piece) ].
							 out nextPutAll: encoder finish ])
				equals: encoding -> pieces -> bytes.
			decoder := encoding newDecoder
				           keepByteOrderMark;
				           beStrict;
				           yourself.
			self assert: (self read: (self cut: bytes) with: decoder) equals: (self read: { bytes } with: decoder) ]
]
