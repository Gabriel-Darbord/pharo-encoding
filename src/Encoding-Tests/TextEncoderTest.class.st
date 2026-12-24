"
I test the writing of text: whole or in pieces, and the characters that an encoding does not have.
"
Class {
	#name : 'TextEncoderTest',
	#superclass : 'TestCase',
	#category : 'Encoding-Tests-Tests',
	#package : 'Encoding-Tests',
	#tag : 'Tests'
}

{ #category : 'tests' }
TextEncoderTest >> testASubstituteMayNotBeEncodableEither [

	| count |
	count := 0.
	self
		assert: ([ (TextEncoding named: 'koi8-r') encode: 'aéb' ]
				 on: TextUnencodableCharacter
				 do: [ :error |
						 count := count + 1.
						 error resume: 'xéy' ])
		equals: 'axyb' asByteArray.
	self assert: count equals: 2
]

{ #category : 'tests' }
TextEncoderTest >> testAnErrorNamesTheCharacter [

	| encoder |
	encoder := (TextEncoding named: 'euc-kr') newEncoder.
	encoder encode: '한글'.
	self should: [ encoder encode: 'né' ] raise: TextUnencodableCharacter withExceptionDo: [ :error |
			self assert: error position equals: 4.
			self assert: error codePoint equals: 233.
			self assert: error encoding name equals: 'EUC-KR'.
			self assert: error messageText equals: 'EUC-KR has no character U+00E9 (index 4 of the text)' ].
	self assert: (encoder encodeAll: 'a') equals: #[ 97 ]
]

{ #category : 'tests' }
TextEncoderTest >> testForHTML [

	self assert: ((TextEncoding named: 'windows-1251') encodeForHTML: 'Жé😀') equals: #[ 16rC6 ] , '&#233;&#128512;' asByteArray.
	self
		assert: ((TextEncoding named: 'iso-2022-jp') encodeForHTML: '日é日')
		equals:
		#[ 16r1B 16r24 16r42 16r46 16r7C 16r1B 16r28 16r42 ] , '&#233;' asByteArray
		, #[ 16r1B 16r24 16r42 16r46 16r7C 16r1B 16r28 16r42 ].
	self assert: ((TextEncoding named: 'iso-2022-jp') encodeForHTML: (String with: 16r1B asCharacter)) equals: '&#65533;' asByteArray
]

{ #category : 'tests' }
TextEncoderTest >> testISO2022JPGoesFromOneSetToAnother [

	| yen |
	yen := 16rA5 asCharacter asString.
	self
		assert: ((TextEncoding named: 'iso-2022-jp') encode: yen , 'a\' , yen , '日a')
		equals:
			#[ 16r1B 16r28 16r4A 16r5C 16r61 16r1B 16r28 16r42 16r5C 16r1B 16r28 16r4A 16r5C 16r1B 16r24 16r42 16r46 16r7C 16r1B 16r28
			   16r42 16r61 ]
]

{ #category : 'tests' }
TextEncoderTest >> testLongText [

	| text encoding |
	encoding := TextEncoding named: 'gb18030'.
	text := (String new: 40000 withAll: $a) , (String new: 40000 withAll: 16r1F600 asCharacter) , (String new: 40000 withAll: $é).
	self assert: (encoding decode: (encoding encode: text)) equals: text.
	self assert: (TextEncoding utf8 encode: text) equals: text utf8Encoded
]

{ #category : 'tests' }
TextEncoderTest >> testResumeWithoutTextLeavesTheCharacterOut [

	self
		assert: ([ (TextEncoding named: 'big5') encode: 'aéb' ]
				 on: TextUnencodableCharacter
				 do: [ :error | error resume ])
		equals: #[ 97 98 ]
]

{ #category : 'tests' }
TextEncoderTest >> testSurrogatesAreNotCharacters [

	| text |
	text := String with: 16rD83D asCharacter.
	self assert: (TextEncoding utf8 encode: text) equals: #[ 16rEF 16rBF 16rBD ].
	self assert: ((TextEncoding named: 'gb18030') encode: text) equals: #[ 16r84 16r31 16rA4 16r37 ].
	self assert: ((TextEncoding named: 'big5') encodeForHTML: text) equals: '&#65533;' asByteArray
]
