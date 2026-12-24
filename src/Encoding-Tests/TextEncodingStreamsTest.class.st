"
I test the streams that read and write a text of any size.
"
Class {
	#name : 'TextEncodingStreamsTest',
	#superclass : 'TestCase',
	#category : 'Encoding-Tests-Tests',
	#package : 'Encoding-Tests',
	#tag : 'Tests'
}

{ #category : 'private' }
TextEncodingStreamsTest >> bytesOf: aFileReference [

	^ aFileReference binaryReadStreamDo: [ :in | in upToEnd ]
]

{ #category : 'private' }
TextEncodingStreamsTest >> streamOf: aString in: aName [

	| encoding |
	encoding := TextEncoding named: aName.
	^ encoding readStreamOn: (encoding encode: aString) readStream
]

{ #category : 'tests' }
TextEncodingStreamsTest >> testAFileIsWrittenAndReadAgain [

	| file text encoding |
	encoding := TextEncoding named: 'iso-2022-jp'.
	file := FileSystem memory / 'letter.txt'.
	text := '拝啓' , String crlf , 'Hello'.
	file binaryWriteStreamDo: [ :out |
			(encoding writeStreamOn: out)
				nextPutAll: text;
				finish ].
	self assert: (self bytesOf: file) equals: (encoding encode: text).
	file binaryReadStreamDo: [ :in | self assert: (encoding readStreamOn: in) upToEnd equals: text ]
]

{ #category : 'tests' }
TextEncodingStreamsTest >> testASCIIAndWideCharactersGoIntoTheSameBuffer [

	| bytes |
	bytes := ByteArray streamContents: [ :out |
			         (TextEncoding utf8 writeStreamOn: out)
				         nextPutAll: 'a';
				         nextPutAll: '日本';
				         nextPut: $b;
				         space;
				         tab;
				         crlf;
				         nextPut: $語;
				         print: 42;
				         finish ].
	self assert: bytes equals: ('a日本b ' , String tab , String crlf , '語42') utf8Encoded
]

{ #category : 'tests' }
TextEncodingStreamsTest >> testCloseEndsTheText [

	| file stream |
	file := FileSystem memory / 'letter.txt'.
	stream := (TextEncoding named: 'iso-2022-jp') writeStreamOn: file binaryWriteStream.
	stream
		nextPutAll: '日';
		close.
	self assert: (self bytesOf: file) equals: #[ 16r1B 16r24 16r42 16r46 16r7C 16r1B 16r28 16r42 ]
]

{ #category : 'tests' }
TextEncodingStreamsTest >> testCutsBetweenBlocks [
	"A text longer than several blocks, with characters of two bytes that begin at an odd offset."

	| text stream lines |
	text := String streamContents: [ :out |
			        out nextPut: $x.
			        1 to: 12000 do: [ :index |
					        out
						        print: index;
						        nextPutAll: ',東京都';
						        crlf ] ].
	self assert: (self streamOf: text in: 'shift_jis') upToEnd equals: text.
	stream := self streamOf: text in: 'shift_jis'.
	self assert: (stream next: 50000) equals: (text first: 50000).
	stream skip: 40000.
	self assert: stream upToEnd equals: (text allButFirst: 90000).
	lines := OrderedCollection new.
	(self streamOf: text in: 'shift_jis') linesDo: [ :line | lines add: line ].
	self assert: lines equals: text lines asOrderedCollection.
	self
		assert: (ByteArray streamContents: [ :out |
					 ((TextEncoding named: 'shift_jis') writeStreamOn: out)
						 nextPutAll: text;
						 finish ])
		equals: ((TextEncoding named: 'shift_jis') encode: text)
]

{ #category : 'tests' }
TextEncodingStreamsTest >> testLines [

	| stream |
	stream := self streamOf: 'a' , String cr , 'b' , String lf , String crlf , 'c' in: 'utf-8'.
	self assert: (Array streamContents: [ :out | stream linesDo: [ :line | out nextPut: line ] ]) equals: #( 'a' 'b' '' 'c' ).
	self assert: stream nextLine isNil
]

{ #category : 'tests' }
TextEncodingStreamsTest >> testMemoryStaysFlat [
	"The file has 10 MB. The old space of the image must not grow by a tenth of it."

	| line file |
	line := #[ 16r93 16rFA 16r96 16r7B 16r8C 16rEA 44 49 50 51 13 10 ].
	file := FileReference newTempFilePrefix: 'lines' suffix: '.csv'.
	[
		| lines before |
		file binaryWriteStreamDo: [ :out |
			| block |
			block := ByteArray streamContents: [ :blockStream | 1000 timesRepeat: [ blockStream nextPutAll: line ] ].
			834 timesRepeat: [ out nextPutAll: block ] ].
		self assert: file size > 10000000.
		(TextEncoding named: 'shift_jis') decode: line.
		Smalltalk garbageCollect.
		before := Smalltalk vm oldSpaceEnd.
		lines := 0.
		file binaryReadStreamDo: [ :in |
				| stream |
				stream := (TextEncoding named: 'shift_jis') readStreamOn: in.
				[ stream atEnd ] whileFalse: [
						stream nextLine.
						lines := lines + 1 ] ].
		self assert: lines equals: 834000.
		self assert: Smalltalk vm oldSpaceEnd - before < 1000000 ] ensure: [ file ensureDelete ]
]

{ #category : 'tests' }
TextEncodingStreamsTest >> testReadInto [

	| stream text |
	stream := self streamOf: '日本語abc' in: 'euc-jp'.
	text := '----------' asWideString.
	self assert: (stream readInto: text startingAt: 2 count: 4) equals: 4.
	self assert: text equals: '-日本語a-----'.
	self assert: (stream readInto: text startingAt: 1 count: 4) equals: 2.
	self assert: (stream readInto: text startingAt: 1 count: 4) equals: 0
]

{ #category : 'tests' }
TextEncodingStreamsTest >> testReadingByCharacter [

	| stream |
	stream := self streamOf: '日本,語' in: 'big5'.
	self assert: stream peek equals: $日.
	self assert: stream next equals: $日.
	self deny: (stream peekFor: $日).
	self assert: (stream peekFor: $本).
	self assert: (stream upTo: $,) equals: ''.
	self assert: (stream upTo: $,) equals: '語'.
	self assert: stream atEnd.
	self assert: stream next isNil.
	self assert: stream peek isNil.
	self assert: (stream next: 3) equals: ''.
	self assert: stream upToEnd equals: ''
]

{ #category : 'tests' }
TextEncodingStreamsTest >> testTheEndOfACutCharacter [

	| stream |
	stream := (TextEncoding named: 'shift_jis') readStreamOn: #[ 65 16r93 ] readStream.
	self assert: stream upToEnd equals: (String with: $A with: 16rFFFD asCharacter).
	stream := (TextEncoding named: 'shift_jis') readStreamOn: #[ 65 16r93 ] readStream.
	stream decoder beStrict.
	self should: [ stream upToEnd ] raise: TextMalformedBytes
]
