"
I test the encodings as encoders of Zinc: the switch, and the streams that read and write one character at a time or many. I leave the switch as I found it.
"
Class {
	#name : 'TextZnEncoderTest',
	#superclass : 'TestCase',
	#instVars : [
		'mode'
	],
	#category : 'Encoding-Tests-Tests',
	#package : 'Encoding-Tests',
	#tag : 'Tests'
}

{ #category : 'accessing' }
TextZnEncoderTest >> defaultTimeLimit [

	^ 2 minutes
]

{ #category : 'private' }
TextZnEncoderTest >> encoderFor: aLabel [

	^ (TextEncoding named: aLabel) asZnCharacterEncoder
]

{ #category : 'private' }
TextZnEncoderTest >> read: aByteArray by: aLabel [

	^ ZnCharacterReadStream on: aByteArray readStream encoding: (TextEncoding named: aLabel)
]

{ #category : 'running' }
TextZnEncoderTest >> readWith: anEncoder keepingStreamIn: aWeakArray [
	"No variable of the test itself has the stream."

	aWeakArray at: 1 put: #[ 147 250 150 123 ] readStream.
	self assert: (ZnCharacterReadStream on: aWeakArray first encoding: anEncoder) upToEnd equals: '日本'
]

{ #category : 'running' }
TextZnEncoderTest >> setUp [

	super setUp.
	mode := TextZnEncoder mode.
	TextZnEncoder disable
]

{ #category : 'running' }
TextZnEncoderTest >> tearDown [

	TextZnEncoder mode: mode.
	super tearDown
]

{ #category : 'tests' }
TextZnEncoderTest >> testBack [
	"The second byte of a pair can look like a character of its own."

	| text |
	text := 'aソ表b日'.
	#( 'shift_jis' 'gb18030' 'big5' 'euc-jp' 'iso-2022-jp' 'utf-16le' 'utf-8' ) do: [ :label |
			| encoding stream bytes |
			encoding := TextEncoding named: label.
			bytes := encoding canEncode
				         ifTrue: [ encoding encode: text ]
				         ifFalse: [
						         ZnUTF16Encoder new
							         beLittleEndian;
							         encodeString: text ].
			stream := self read: bytes by: label.
			text do: [ :character |
					stream next.
					stream back.
					self assert: label -> stream next equals: label -> character ].
			stream
				back;
				back;
				back.
			self assert: label -> stream upToEnd equals: label -> '表b日' ]
]

{ #category : 'tests' }
TextZnEncoderTest >> testBackBeforeWrongBytes [
	"The bytes after the character are taken from the stream already."

	#( 'iso-2022-jp' #[ 49 27 36 65 66 ] 'gbk' #[ 161 27 40 ] 'gb18030' #[ 163 48 129 64 ] ) pairsDo: [ :label :bytes |
			| encoder stream first |
			encoder := self encoderFor: label.
			encoder beLenient.
			stream := bytes readStream.
			first := encoder nextCodePointFromStream: stream.
			encoder backOnStream: stream.
			self assert: label -> (encoder nextCodePointFromStream: stream) equals: label -> first ]
]

{ #category : 'tests' }
TextZnEncoderTest >> testByteOrderMark [

	self assert: (self read: #[ 16rEF 16rBB 16rBF 16rE6 16r97 16rA5 ] by: 'shift_jis') upToEnd equals: '日'.
	self assert: (self read: #[ 16rFF 16rFE 65 0 66 0 ] by: 'big5') upToEnd equals: 'AB'.
	self assert: (self read: #[ 16rEF 16rBB 65 ] by: 'windows-1252') upToEnd equals: 'ï»A'
]

{ #category : 'tests' }
TextZnEncoderTest >> testCodePoints [

	| encoder |
	encoder := self encoderFor: 'gb18030'.
	self assert: (encoder encodeCodePoints: #( 65 16r1F600 )) equals: #[ 65 148 57 252 54 ].
	self assert: (encoder decodeAsCodePoints: #[ 65 148 57 252 54 ]) equals: #( 65 16r1F600 ).
	self assert: (encoder numberOfCharactersFrom: #[ 65 148 57 252 54 ]) equals: 2.
	self assert: (encoder encodedByteCountForCodePoint: 16r1F600) equals: 4
]

{ #category : 'tests' }
TextZnEncoderTest >> testCutAfterAnEscapeSequence [
	"The bytes after an escape sequence are read with the next character, not with the one before."

	#( #[ 65 27 36 64 56 ] #[ 65 27 40 66 27 ] #[ 65 27 36 66 128 ] #[ 27 36 66 70 124 27 40 66 128 ] ) do: [ :bytes |
			| encoder |
			encoder := self encoderFor: 'iso-2022-jp'.
			self should: [ (ZnCharacterReadStream on: bytes readStream encoding: encoder) upToEnd ] raise: ZnCharacterEncodingError.
			encoder beLenient.
			self
				assert: bytes -> (ZnCharacterReadStream on: bytes readStream encoding: encoder) upToEnd
				equals: bytes -> (encoder encoding decode: bytes) ]
]

{ #category : 'tests' }
TextZnEncoderTest >> testCutInsideAnEscapeSequence [
	"By character, what the cut sequence gives is lost, but a strict encoder still signals. See the comment of TextZnDecoder."

	| encoder bytes |
	bytes := #[ 49 78 55 81 27 36 ].
	encoder := self encoderFor: 'iso-2022-jp'.
	self should: [ (ZnCharacterReadStream on: bytes readStream encoding: encoder) upToEnd ] raise: ZnCharacterEncodingError.
	encoder beLenient.
	self assert: (ZnCharacterReadStream on: bytes readStream encoding: encoder) upToEnd equals: '1N7Q'.
	self assert: ((ZnCharacterReadStream on: bytes readStream encoding: encoder) next: 100) equals: (encoder encoding decode: bytes)
]

{ #category : 'tests - switch' }
TextZnEncoderTest >> testDisabled [
	"Zinc has no such encoder. Without the switch, it takes UTF-8."

	self deny: TextZnEncoder isEnabled.
	self assertEmpty: TextZnEncoder knownEncodingIdentifiers.
	self assert: (ZnCharacterEncoder newForEncoding: 'shift_jis') class equals: ZnUTF8Encoder
]

{ #category : 'tests - switch' }
TextZnEncoderTest >> testEnable [

	TextZnEncoder enable.
	#( 'Shift_JIS' 'gb18030' 'euc-kr' 'big5' 'iso-2022-jp' 'EUC-JP' 'gb2312' 'x-user-defined' ) do: [ :label |
		self assert: label asZnCharacterEncoder equals: (self encoderFor: label) ].
	#( 'utf-8' 'iso-8859-1' 'windows-1252' 'ascii' 'utf-16' 'utf-16le' ) do: [ :label |
		self deny: label asZnCharacterEncoder class equals: TextZnEncoder ].
	TextZnEncoder disable.
	self deny: 'big5' asZnCharacterEncoder class equals: TextZnEncoder
]

{ #category : 'tests - switch' }
TextZnEncoderTest >> testEnableBeforeZinc [

	TextZnEncoder enableBeforeZinc.
	self assert: 'iso-8859-1' asZnCharacterEncoder equals: (self encoderFor: 'windows-1252').
	self assert: 'big5' asZnCharacterEncoder equals: (self encoderFor: 'big5').
	#( 'utf-8' 'utf8' 'utf-16' 'utf-16be' 'null' ) do: [ :label | self deny: label asZnCharacterEncoder class equals: TextZnEncoder ].
	TextZnEncoder disable.
	self deny: 'iso-8859-1' asZnCharacterEncoder class equals: TextZnEncoder
]

{ #category : 'tests - switch' }
TextZnEncoderTest >> testEnableGivesNoCodePage [
	"Zinc keeps the encoder that it has for such a name. Most of them it does not know, and it then takes UTF-8."

	TextZnEncoder enable.
	TextCodePage all do: [ :encoding |
		encoding labels do: [ :label | self deny: (ZnCharacterEncoder newForEncoding: label) class equals: TextZnEncoder ] ].
	self assert: (TextCodePage named: 'cp437') asZnCharacterEncoder class equals: TextZnEncoder
]

{ #category : 'tests' }
TextZnEncoderTest >> testEncoderOutlivesItsStreams [
	"An error while the image forgets a stream has no handler: a headless image quits on it. The stream is gone after the second collection, because the first one only tells the dictionary."

	| encoder streams |
	encoder := self encoderFor: 'shift_jis'.
	streams := WeakArray new: 1.
	self readWith: encoder keepingStreamIn: streams.
	2 timesRepeat: [
			Smalltalk garbageCollect.
			100 milliSeconds wait ].
	self assert: streams first isNil.
	self readWith: encoder keepingStreamIn: streams
]

{ #category : 'tests' }
TextZnEncoderTest >> testEscapeSequenceAtTheEnd [

	| stream |
	stream := self read: #[ 27 36 66 70 124 27 40 66 ] by: 'iso-2022-jp'.
	self assert: stream next equals: $日.
	self assert: stream atEnd.
	stream := self read: #[ 27 36 66 70 124 27 40 66 ] by: 'iso-2022-jp'.
	self assert: (stream next: 100) equals: '日'
]

{ #category : 'tests' }
TextZnEncoderTest >> testFile [

	| file |
	file := FileSystem memory / 'export.csv'.
	file writeStreamEncoded: (TextEncoding named: 'shift_jis') do: [ :out |
			out
				nextPutAll: '日本語;';
				nextPut: $ｱ;
				cr ].
	self assert: file binaryReadStream upToEnd equals: #[ 147 250 150 123 140 234 59 177 13 ].
	self assert: (file readStreamEncoded: (TextEncoding named: 'shift_jis') do: [ :in | in nextLine ]) equals: '日本語;ｱ'
]

{ #category : 'tests - switch' }
TextZnEncoderTest >> testKnownEncodingIdentifiers [
	"Each name must give an encoder that reads and writes, as a test of Zinc asks."

	TextZnEncoder enable.
	self assert: (TextZnEncoder knownEncodingIdentifiers includes: 'big5').
	self deny: (TextZnEncoder knownEncodingIdentifiers includes: 'utf-8').
	TextZnEncoder knownEncodingIdentifiers do: [ :label |
			| encoder |
			encoder := ZnCharacterEncoder newForEncoding: label.
			self assert: (encoder decodeBytes: (encoder encodeString: 'Abc 123')) equals: 'Abc 123' ]
]

{ #category : 'tests' }
TextZnEncoderTest >> testOneEncoderForManyStreams [
	"A server has one encoder for all its answers."

	| encoder first second |
	encoder := self encoderFor: 'iso-2022-jp'.
	first := ZnCharacterReadStream on: #[ 27 36 66 70 124 75 92 ] readStream encoding: encoder.
	second := ZnCharacterReadStream on: #[ 70 124 75 92 ] readStream encoding: encoder.
	self assert: first next equals: $日.
	self assert: second next equals: $F.
	self assert: first next equals: $本.
	self assert: second upToEnd equals: '|K\'
]

{ #category : 'tests' }
TextZnEncoderTest >> testPieceOfISO2022JP [
	"Two escape sequences in a row are wrong bytes, so the stream does not go back to ASCII after each write."

	| bytes encoder |
	encoder := self encoderFor: 'iso-2022-jp'.
	bytes := ByteArray streamContents: [ :out |
			         | stream |
			         stream := ZnCharacterWriteStream on: out encoding: encoder.
			         stream
				         nextPutAll: '日';
				         nextPut: $本;
				         nextPutAll: 'ab';
				         nextPutAll: '語' ].
	self assert: (encoder decodeBytes: bytes) equals: '日本ab語'.
	self assert: bytes size equals: (encoder encodedByteCountForString: '日本ab語').
	self assert: (encoder encodeString: '日') equals: #[ 27 36 66 70 124 27 40 66 ]
]

{ #category : 'tests' }
TextZnEncoderTest >> testPosition [
	"Zinc goes back to the start of the character that has the byte, or forward to the end of it."

	| stream |
	stream := self read: #[ 97 131 92 149 92 98 ] by: 'shift_jis'.
	self
		assert: (stream
				 position: 2;
				 next)
		equals: $ソ.
	self
		assert: (stream
				 positionForward: 2;
				 next)
		equals: $表.
	self
		assert: (stream
				 position: 3;
				 upToEnd)
		equals: '表b'.
	self
		assert: (stream
				 position: 0;
				 upToEnd)
		equals: 'aソ表b'
]

{ #category : 'tests' }
TextZnEncoderTest >> testRandomBytes [
	"Read one by one, or some at a time, or all at once, the characters are the same."

	| random kinds |
	random := Random seed: 66.
	kinds := #[ 16r41 16r30 16r81 16r82 16r88 16r62 16rA3 16r3C 16rEF 16rBB 16rBF 16r8F 16rA1 16rB0 16r80 16r20 16rD8 16rDC 0 ].
	TextEncoding all do: [ :encoding |
			100 timesRepeat: [
					| bytes encoder text |
					bytes := ByteArray streamContents: [ :out |
							         out nextPut: 97.
							         (random nextInteger: 60) timesRepeat: [ out nextPut: (kinds atRandom: random) ] ].
					encoder := encoding asZnCharacterEncoder
						           beLenient;
						           yourself.
					text := encoding decode: bytes.
					self assert: (encoder decodeBytes: bytes) equals: text.
					self assert: bytes -> (ZnCharacterReadStream on: bytes readStream encoding: encoder) upToEnd equals: bytes -> text.
					self
						assert: bytes -> (String streamContents: [ :out |
									 | stream |
									 stream := ZnCharacterReadStream on: (ZnBufferedReadStream on: bytes readStream) encoding: encoder.
									 [ stream atEnd ] whileFalse: [
											 stream peek.
											 out nextPutAll: (stream next: (random nextInteger: 40)) ] ])
						equals: bytes -> text ] ]
]

{ #category : 'tests' }
TextZnEncoderTest >> testReadingGoesOnAfterAnError [

	| stream |
	stream := self read: #[ 65 255 66 129 32 67 ] by: 'euc-kr'.
	self assert: stream next equals: $A.
	self should: [ stream next ] raise: ZnCharacterEncodingError.
	self assert: stream next equals: $B.
	self should: [ stream next ] raise: ZnCharacterEncodingError.
	self assert: stream upToEnd equals: ' C'
]

{ #category : 'tests' }
TextZnEncoderTest >> testStrictAndLenient [

	| encoder |
	encoder := self encoderFor: 'euc-kr'.
	self assert: encoder isStrict.
	self
		should: [ encoder decodeBytes: #[ 65 255 66 ] ]
		raise: ZnCharacterEncodingError
		whoseDescriptionIncludes: 'EUC-KR: the byte 16rFF at offset 1 is wrong'
		description: 'It names the place'.
	encoder beLenient.
	self assert: (encoder decodeBytes: #[ 65 255 66 ]) equals: 'A�B'
]

{ #category : 'tests' }
TextZnEncoderTest >> testTextIsNotBytes [
	"A character that is not in the encoding is an error in both modes. Zinc does not write a wrong byte for it either."

	| encoder |
	encoder := self encoderFor: 'shift_jis'.
	self should: [ encoder encodeString: 'é' ] raise: ZnCharacterEncodingError.
	encoder beLenient.
	self should: [ encoder encodeString: 'é' ] raise: ZnCharacterEncodingError
]

{ #category : 'tests' }
TextZnEncoderTest >> testTwoCharactersFromOnePair [
	"The stream must not be at its end before the second one is read."

	| stream |
	stream := self read: #[ 16r88 16r62 ] by: 'big5'.
	self assert: stream next equals: 16rCA asCharacter.
	self deny: stream atEnd.
	self assert: stream next equals: 16r304 asCharacter.
	self assert: stream atEnd.
	self assert: ((self read: #[ 16r88 16r62 ] by: 'big5') next: 1) equals: 'Ê'
]
