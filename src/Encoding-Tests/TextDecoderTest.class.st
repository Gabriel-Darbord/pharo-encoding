"
I test the reading of text: whole or in pieces, with wrong bytes, and with a byte order mark.
"
Class {
	#name : 'TextDecoderTest',
	#superclass : 'TestCase',
	#category : 'Encoding-Tests-Tests',
	#package : 'Encoding-Tests',
	#tag : 'Tests'
}

{ #category : 'asserting' }
TextDecoderTest >> assert: aName reads: aByteArray as: codePoints [

	self assert: ((TextEncoding named: aName) decode: aByteArray) equals: (self text: codePoints)
]

{ #category : 'tests' }
TextDecoderTest >> testAByteOrderMarkMayArriveInPieces [

	| decoder |
	decoder := (TextEncoding named: 'shift_jis') newDecoder.
	self assert: (decoder decode: #[ 16rEF ]) equals: ''.
	self assert: (decoder decode: #[ 16rBB ]) equals: ''.
	self assert: (decoder decode: #[ 16rBF 16rC3 ]) equals: ''.
	self assert: (decoder decode: #[ 16rA9 ]) equals: 'é'.
	self assert: decoder actualEncoding name equals: 'UTF-8'.
	self assert: decoder finish equals: ''
]

{ #category : 'tests' }
TextDecoderTest >> testAStartOfAByteOrderMarkIsText [
	"The first byte of a mark can be a character, or the lead byte of one."

	| decoder |
	decoder := (TextEncoding named: 'windows-1252') newDecoder.
	self assert: (decoder decode: #[ 16rEF ]) equals: ''.
	self assert: (decoder decode: #[ 16r40 ]) equals: 'ï@'.
	self assert: (decoder decode: #[ 16rEF ]) equals: 'ï'.
	self assert: decoder finish equals: ''.
	self assert: (decoder decode: #[ 16rFF ]) equals: ''.
	self assert: decoder finish equals: 'ÿ'
]

{ #category : 'tests' }
TextDecoderTest >> testByteOrderMarkWins [

	self assert: 'windows-1252' reads: #[ 16rEF 16rBB 16rBF 16rC3 16rA9 ] as: #( 16rE9 ).
	self assert: 'utf-8' reads: #[ 16rFE 16rFF 0 65 ] as: #( 65 ).
	self assert: 'utf-16be' reads: #[ 16rFF 16rFE 65 0 ] as: #( 65 ).
	self assert: 'replacement' reads: #[ 16rFF 16rFE 65 0 ] as: #( 65 )
]

{ #category : 'tests' }
TextDecoderTest >> testKeepByteOrderMark [

	| decoder |
	decoder := TextEncoding utf8 newDecoder
		           keepByteOrderMark;
		           yourself.
	self assert: (decoder decodeAll: #[ 16rEF 16rBB 16rBF 65 ]) equals: (self text: #( 16rFEFF 65 ))
]

{ #category : 'tests' }
TextDecoderTest >> testLongTextGoesThroughTheOutputSeveralTimes [
	"The output of a reader has 16384 places. Errors, and pairs that make two characters, fall on its end."

	| text |
	16381 to: 16384 do: [ :size |
			text := (TextEncoding named: 'big5') decode: (ByteArray streamContents: [ :out |
						         size timesRepeat: [ out nextPutAll: #[ 16rA4 16r40 ] ].
						         3 timesRepeat: [ out nextPutAll: #[ 16r88 16r62 16rFF ] ] ]).
			self assert: text size equals: size + 9.
			self assert: (text last: 9) equals: (self text: #( 16rCA 16r304 16rFFFD 16rCA 16r304 16rFFFD 16rCA 16r304 16rFFFD )) ].
	self
		assert: ((TextEncoding named: 'windows-1252') decode: (ByteArray new: 50000 withAll: 233))
		equals: (String new: 50000 withAll: $é)
]

{ #category : 'tests' }
TextDecoderTest >> testLongTextOfASCIIAndOthers [

	| ascii text |
	ascii := String new: 20000 withAll: $a.
	text := ascii , '日本' , ascii , 'é' , ascii.
	self assert: (TextEncoding utf8 decode: text utf8Encoded) equals: text.
	self assert: (TextEncoding utf8 decode: ascii utf8Encoded) isByteString
]

{ #category : 'tests' }
TextDecoderTest >> testSkipByteOrderMark [

	| decoder |
	decoder := TextEncoding utf8 newDecoder
		           skipByteOrderMark;
		           yourself.
	self assert: (decoder decodeAll: #[ 16rEF 16rBB 16rBF 65 ]) equals: 'A'.
	self assert: (decoder decodeAll: #[ 16rFE 16rFF 0 65 ]) equals: (self text: #( 16rFFFD 16rFFFD 0 65 )).
	decoder := (TextEncoding named: 'windows-1252') newDecoder
		           skipByteOrderMark;
		           yourself.
	self assert: (decoder decodeAll: #[ 16rEF 16rBB 16rBF ]) equals: 'ï»¿'
]

{ #category : 'tests' }
TextDecoderTest >> testStrictBeginsAgainAfterAnError [

	| decoder |
	decoder := (TextEncoding named: 'iso-2022-jp') newDecoder
		           beStrict;
		           yourself.
	decoder decode: #[ 16r1B 16r24 16r42 ].
	self should: [ decoder decode: #[ 16rFF ] ] raise: TextMalformedBytes.
	self assert: (decoder decodeAll: #[ 65 66 ]) equals: 'AB'
]

{ #category : 'tests' }
TextDecoderTest >> testStrictCanGoOn [

	self
		assert: ([ TextEncoding utf8 decodeStrictly: #[ 65 16rFF 66 16rC3 ] ]
				 on: TextMalformedBytes
				 do: [ :error |
						 error offset = 1
							 ifTrue: [ error resume: $? ]
							 ifFalse: [ error resume ] ])
		equals: (self text: #( 65 63 66 16rFFFD ))
]

{ #category : 'tests' }
TextDecoderTest >> testStrictNamesThePlace [

	| decoder |
	self
		should: [ (TextEncoding named: 'gb18030') decodeStrictly: #[ 65 16r81 16r30 16r81 16r30 16r84 16r32 16rA4 16r30 ] ]
		raise: TextMalformedBytes
		withExceptionDo: [ :error |
				self assert: error offset equals: 5.
				self assert: error bytes equals: #[ 16r84 16r32 16rA4 16r30 ].
				self assert: error encoding name equals: 'gb18030' ].
	decoder := TextEncoding utf8 newDecoder
		           beStrict;
		           yourself.
	decoder
		decode: #[ 16rEF 16rBB 16rBF 65 ];
		decode: #[ 65 16rE2 ];
		decode: #[ 16r82 ].
	self should: [ decoder decode: #[ 65 ] ] raise: TextMalformedBytes withExceptionDo: [ :error |
			self assert: error offset equals: 5.
			self assert: error bytes equals: #[ 16rE2 16r82 ].
			self assert: error messageText equals: 'UTF-8: the bytes 16rE2 16r82 at offset 5 are wrong' ]
]

{ #category : 'tests' }
TextDecoderTest >> testTheEndOfATextIsNotTheStartOfTheNext [

	| decoder |
	decoder := (TextEncoding named: 'shift_jis') newDecoder.
	self assert: (decoder decode: #[ 16r93 ]) equals: ''.
	self assert: decoder finish equals: (self text: #( 16rFFFD )).
	self assert: (decoder decodeAll: #[ 16rFA ]) equals: (self text: #( 16rFFFD )).
	self assert: decoder finish equals: ''
]

{ #category : 'private' }
TextDecoderTest >> text: codePoints [

	^ codePoints collect: [ :each | each asCharacter ] as: String
]
