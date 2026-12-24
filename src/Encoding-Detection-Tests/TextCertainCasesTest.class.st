Class {
	#name : 'TextCertainCasesTest',
	#superclass : 'TestCase',
	#category : 'Encoding-Detection-Tests',
	#package : 'Encoding-Detection-Tests'
}

{ #category : 'asserting' }
TextCertainCasesTest >> assert: aByteArray isIn: aName [

	self assert: (self guess: aByteArray) encoding name equals: aName
]

{ #category : 'asserting' }
TextCertainCasesTest >> assert: aByteArray isInOther: aName [

	| guess |
	guess := self guess: aByteArray.
	self assert: guess encoding isNil.
	self assert: guess isText.
	self assert: guess otherEncodingName equals: aName
]

{ #category : 'asserting' }
TextCertainCasesTest >> guess: aByteArray [

	^ (TextCertainCases on: (TextGuessSample on: aByteArray readStream)) guess
]

{ #category : 'tests' }
TextCertainCasesTest >> testASCIIIsATieOfAllEncodings [

	| guess |
	guess := self guess: 'Hello' asByteArray.
	self assert: guess encoding equals: TextEncoding utf8.
	self assert: guess confidence equals: 1.
	self assert: guess best isTie.
	self assert: (guess best encodings includes: (TextEncoding named: 'shift_jis')).
	self deny: (guess best encodings includes: (TextEncoding named: 'utf-16le'))
]

{ #category : 'tests' }
TextCertainCasesTest >> testByteOrderMarks [

	self assert: #[ 239 187 191 97 ] isIn: 'UTF-8'.
	self assert: #[ 254 255 0 97 ] isIn: 'UTF-16BE'.
	self assert: #[ 255 254 97 0 ] isIn: 'UTF-16LE'.
	self assert: #[ 255 254 0 0 97 0 0 0 ] isInOther: 'UTF-32LE'.
	self assert: #[ 0 0 254 255 0 0 0 97 ] isInOther: 'UTF-32BE'
]

{ #category : 'tests' }
TextCertainCasesTest >> testColoursOfATerminalAreASCII [

	self assert: #[ 27 91 51 49 109 101 114 114 111 114 27 91 48 109 ] isIn: 'UTF-8'
]

{ #category : 'tests' }
TextCertainCasesTest >> testDamagedUTF8 [

	| bytes |
	bytes := (String new: 30 withAll: $é) utf8Encoded.
	self assert: bytes , #[ 233 32 ] , bytes isIn: 'UTF-8'.
	self assert: (self guess: bytes , #[ 233 32 ] , bytes) confidence < 1.
	self assert: (self guess: #[ 195 169 32 233 32 ]) isNil
]

{ #category : 'tests' }
TextCertainCasesTest >> testEBCDIC [
	"The bytes are 'Hello world, how are you today?' in the code page 37."

	self
		assert:
		#[ 200 133 147 147 150 64 166 150 153 147 132 107 64 136 150 166 64 129 153 133 64 168 150 164 64 163 150 132 129 168 111 ]
		isInOther: 'EBCDIC'
]

{ #category : 'tests' }
TextCertainCasesTest >> testHZ [

	self assert: 'This is ~{<:Ky2;S{~}.' asByteArray isInOther: 'HZ-GB-2312'.
	self assert: 'In ~{ and ~} are signs' asByteArray isIn: 'UTF-8'
]

{ #category : 'tests' }
TextCertainCasesTest >> testISO2022 [

	self assert: ((TextEncoding named: 'iso-2022-jp') encode: '日本語') isIn: 'ISO-2022-JP'.
	self assert: #[ 27 36 41 67 14 72 81 15 ] isInOther: 'ISO-2022-KR'.
	self assert: #[ 27 36 41 65 14 72 81 15 ] isInOther: 'ISO-2022'
]

{ #category : 'tests' }
TextCertainCasesTest >> testLimits [
	"The user knows better than the bytes: a case is not named when it is not one of the possible encodings."

	| sample |
	sample := TextGuessSample on: 'été' utf8Encoded readStream.
	self assert: (TextCertainCases on: sample encodings: { (TextEncoding named: 'windows-1252') }) guess isNil
]

{ #category : 'tests' }
TextCertainCasesTest >> testMoreSequencesOfUTF8AreMoreCertain [

	self assert: (self guess: 'é' utf8Encoded) confidence < (self guess: 'éàù' utf8Encoded) confidence.
	self assert: (self guess: 'éàùç' utf8Encoded) confidence equals: 1
]

{ #category : 'tests' }
TextCertainCasesTest >> testNoBytes [

	self assert: (self guess: #[  ]) encoding equals: TextEncoding utf8
]

{ #category : 'tests' }
TextCertainCasesTest >> testNotText [

	| guess |
	guess := self guess: (ByteArray readHexFrom: '89504E470D0A1A0A0000000D4948445200000001000000010802').
	self deny: guess isText.
	self assert: guess encoding isNil.
	self assertEmpty: guess candidates
]

{ #category : 'tests' }
TextCertainCasesTest >> testOnlyCharactersCanTell [

	self assert: (self guess: #[ 99 97 102 233 ]) isNil
]

{ #category : 'tests' }
TextCertainCasesTest >> testUTF16WithoutMark [

	#( 'Hello world, how are you?' 'Привет, как дела?' '日本語の文字です。 どうぞ' 'שלום לכולם' ) do: [ :text |
			self assert: (self utf16: text order: #big) isIn: 'UTF-16BE'.
			self assert: (self utf16: text order: #little) isIn: 'UTF-16LE' ]
]

{ #category : 'tests' }
TextCertainCasesTest >> testUTF32WithoutMark [

	self assert: #[ 0 0 0 72 0 0 0 105 ] isInOther: 'UTF-32BE'.
	self assert: #[ 72 0 0 0 105 0 0 0 ] isInOther: 'UTF-32LE'.
	self assert: #[ 0 1 246 0 0 0 0 105 ] isInOther: 'UTF-32BE'
]

{ #category : 'tests' }
TextCertainCasesTest >> testUTF7 [
	"One character in base64 can come by chance."

	self assert: 'Pr+AOk-nom et d+AOk-j+AOA-' asByteArray isInOther: 'UTF-7'.
	self assert: 'Hi Mom -+Jjo--!' asByteArray isIn: 'UTF-8'.
	self assert: '1+1=2 and a+b' asByteArray isIn: 'UTF-8'
]

{ #category : 'tests' }
TextCertainCasesTest >> testUTF8 [

	self assert: 'Où est l''été ?' utf8Encoded isIn: 'UTF-8'.
	self assert: '日本' utf8Encoded isIn: 'UTF-8'.
	self assert: ('日本' utf8Encoded allButLast: 1) isIn: 'UTF-8'
]

{ #category : 'asserting' }
TextCertainCasesTest >> utf16: aString order: aSymbol [

	^ ByteArray streamContents: [ :stream |
			  aString do: [ :each |
					  | bytes |
					  bytes := {
						           (each asInteger // 256).
						           (each asInteger \\ 256) }.
					  stream nextPutAll: (aSymbol = #big
							   ifTrue: [ bytes ]
							   ifFalse: [ bytes reversed ]) ] ]
]
