"
I am a stream that takes characters, and writes their bytes in any encoding on a stream of bytes.

```smalltalk
ByteArray streamContents: [ :bytes |
	((TextEncoding named: 'euc-kr') writeStreamOn: bytes)
		nextPutAll: '한글';
		finish ] ""#[ 199 209 177 219 ]""
```

I hold characters until I have a block of them. #flush writes them. At the end of the text, send me #finish, which also writes the bytes that end the text, or #close, which closes the stream of bytes too.

My encoder says what happens with a character that the encoding does not have: see TextEncoder.
"
Class {
	#name : 'TextEncodingStream',
	#superclass : 'Stream',
	#instVars : [
		'stream',
		'encoder',
		'buffer',
		'position'
	],
	#category : 'Encoding-Core-Streams',
	#package : 'Encoding-Core',
	#tag : 'Streams'
}

{ #category : 'accessing' }
TextEncodingStream class >> blockSize [
	"The number of characters that I write at a time."

	^ 16384
]

{ #category : 'instance creation' }
TextEncodingStream class >> on: aBinaryStream encoder: aTextEncoder [

	^ self basicNew
		  setStream: aBinaryStream encoder: aTextEncoder;
		  yourself
]

{ #category : 'open/close' }
TextEncodingStream >> close [

	[ self finish ] ensure: [ stream close ]
]

{ #category : 'testing' }
TextEncodingStream >> closed [

	^ stream closed
]

{ #category : 'accessing' }
TextEncodingStream >> collectionSpecies [

	^ String
]

{ #category : 'writing' }
TextEncodingStream >> cr [

	self nextPut: Character cr
]

{ #category : 'writing' }
TextEncodingStream >> crlf [

	self
		cr;
		lf
]

{ #category : 'accessing' }
TextEncodingStream >> encoder [

	^ encoder
]

{ #category : 'closing' }
TextEncodingStream >> finish [
	"The text ends here: write the characters that I hold, and the bytes that end the text. The stream of bytes stays open."

	self writeBuffer.
	stream
		nextPutAll: encoder finish;
		flush
]

{ #category : 'flushing' }
TextEncodingStream >> flush [
	"Write the characters that I hold."

	self writeBuffer.
	stream flush
]

{ #category : 'writing' }
TextEncodingStream >> lf [

	self nextPut: Character lf
]

{ #category : 'accessing' }
TextEncodingStream >> next: anInteger putAll: aString startingAt: start [

	| done |
	done := 0.
	[ done < anInteger ] whileTrue: [
			| size |
			position = buffer size ifTrue: [ self writeBuffer ].
			size := anInteger - done min: buffer size - position.
			self put: aString from: start + done size: size.
			done := done + size ].
	^ aString
]

{ #category : 'accessing' }
TextEncodingStream >> nextPut: aCharacter [

	position = buffer size ifTrue: [ self writeBuffer ].
	position := position + 1.
	buffer at: position put: aCharacter.
	^ aCharacter
]

{ #category : 'accessing' }
TextEncodingStream >> nextPutAll: aString [

	self next: aString size putAll: aString startingAt: 1.
	^ aString
]

{ #category : 'private' }
TextEncodingStream >> put: aString from: start size: size [
	"Pharo makes a wide string from a small one when it gets one wide character, but not when it gets many at once."

	(aString isWideString and: [ buffer isWideString not ]) ifTrue: [ buffer := buffer asWideString ].
	buffer
		replaceFrom: position + 1
		to: position + size
		with: aString
		startingAt: start.
	position := position + size
]

{ #category : 'initialization' }
TextEncodingStream >> setStream: aBinaryStream encoder: aTextEncoder [

	stream := aBinaryStream.
	encoder := aTextEncoder.
	buffer := String new: self class blockSize.
	position := 0
]

{ #category : 'writing' }
TextEncodingStream >> space [

	self nextPut: Character space
]

{ #category : 'writing' }
TextEncodingStream >> tab [

	self nextPut: Character tab
]

{ #category : 'private' }
TextEncodingStream >> writeBuffer [

	| text |
	position = 0 ifTrue: [ ^ self ].
	text := buffer copyFrom: 1 to: position.
	position := 0.
	stream nextPutAll: (encoder encode: text)
]
