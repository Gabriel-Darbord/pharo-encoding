"
I write ISO-2022-JP. My mode, #ascii, #roman or #jis0208, is the one that the last escape sequence set. I come back to ASCII at the end of a text.

A character that I cannot write does not change my mode. So a text where such characters are left out has no two escape sequences in a row, which a reader takes for wrong. The standard comes back to ASCII before it says that a character cannot be written; the bytes are the same when a numeric reference follows.
"
Class {
	#name : 'TextISO2022JPWriter',
	#superclass : 'TextTableWriter',
	#instVars : [
		'mode'
	],
	#category : 'Encoding-Core-Writing',
	#package : 'Encoding-Core',
	#tag : 'Writing'
}

{ #category : 'writing' }
TextISO2022JPWriter >> enter: aMode escape: aNumber [

	self
		put: 16r1B;
		putPair: aNumber.
	mode := aMode
]

{ #category : 'writing' }
TextISO2022JPWriter >> finish [

	mode == #ascii ifFalse: [ self enter: #ascii escape: 16r2842 ]
]

{ #category : 'initialization' }
TextISO2022JPWriter >> initialize [

	super initialize.
	mode := #ascii
]

{ #category : 'writing' }
TextISO2022JPWriter >> prepareReference [

	mode == #jis0208 ifTrue: [ self enter: #ascii escape: 16r2842 ]
]

{ #category : 'writing' }
TextISO2022JPWriter >> writeASCII: aCodePoint [
	"The Roman set differs from ASCII at two places. The characters that change the mode are never written: a reader would take the next bytes for something else."

	(#( 16r0E 16r0F 16r1B ) includes: aCodePoint) ifTrue: [ ^ self unencodable: 16rFFFD ].
	(mode == #ascii or: [ mode == #roman and: [ aCodePoint ~= 16r5C and: [ aCodePoint ~= 16r7E ] ] ]) ifFalse: [
		self enter: #ascii escape: 16r2842 ].
	self put: aCodePoint.
	^ true
]

{ #category : 'writing' }
TextISO2022JPWriter >> writeCharacters [

	| codePoint |
	[ index <= stop and: [ count < limit ] ] whileTrue: [
			codePoint := (text at: index) asInteger.
			(codePoint < 128
				 ifTrue: [ self writeASCII: codePoint ]
				 ifFalse: [
						 (codePoint = 16rA5 or: [ codePoint = 16r203E ])
							 ifTrue: [ self writeRoman: codePoint ]
							 ifFalse: [ self writePair: codePoint ] ]) ifFalse: [ ^ self ].
			index := index + 1 ]
]

{ #category : 'writing' }
TextISO2022JPWriter >> writePair: aCodePoint [

	| number |
	number := self numberOf: aCodePoint.
	number = 0 ifTrue: [ ^ self unencodable: aCodePoint ].
	mode == #jis0208 ifFalse: [ self enter: #jis0208 escape: 16r2442 ].
	self putPair: number.
	^ true
]

{ #category : 'writing' }
TextISO2022JPWriter >> writeRoman: aCodePoint [

	mode == #roman ifFalse: [ self enter: #roman escape: 16r284A ].
	self put: (aCodePoint = 16rA5
			 ifTrue: [ 16r5C ]
			 ifFalse: [ 16r7E ]).
	^ true
]
