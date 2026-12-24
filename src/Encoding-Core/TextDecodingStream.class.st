"
I am a stream of characters, over a stream of bytes in any encoding. I hold one block of the input at a time, so the size of the input does not matter.

```smalltalk
'export.csv' asFileReference binaryReadStreamDo: [ :bytes |
	| lines |
	lines := (TextEncoding named: 'shift_jis') readStreamOn: bytes.
	[ lines atEnd ] whileFalse: [ self readLine: lines nextLine ] ]
```

I read ahead: after I give a character, the stream of bytes is further than its bytes. So it is mine until I am at the end. I go forward only.

My decoder says what happens with wrong bytes and with a byte order mark: see TextDecoder.
"
Class {
	#name : 'TextDecodingStream',
	#superclass : 'Stream',
	#instVars : [
		'stream',
		'decoder',
		'buffer',
		'position',
		'isDrained'
	],
	#category : 'Encoding-Core-Streams',
	#package : 'Encoding-Core',
	#tag : 'Streams'
}

{ #category : 'accessing' }
TextDecodingStream class >> blockSize [
	"The number of bytes that I take from my stream at a time."

	^ 32768
]

{ #category : 'instance creation' }
TextDecodingStream class >> on: aBinaryStream decoder: aTextDecoder [

	^ self basicNew
		  setStream: aBinaryStream decoder: aTextDecoder;
		  yourself
]

{ #category : 'testing' }
TextDecodingStream >> atEnd [

	position < buffer size ifTrue: [ ^ false ].
	self fillBuffer.
	^ position >= buffer size
]

{ #category : 'open/close' }
TextDecodingStream >> close [

	stream close
]

{ #category : 'testing' }
TextDecodingStream >> closed [

	^ stream closed
]

{ #category : 'accessing' }
TextDecodingStream >> collectionSpecies [

	^ String
]

{ #category : 'private' }
TextDecodingStream >> copyTo: end on: aStream [
	"Answer the number of characters."

	| size |
	size := end - position.
	aStream next: size putAll: buffer startingAt: position + 1.
	position := end.
	^ size
]

{ #category : 'private' }
TextDecodingStream >> copyUntil: aBlock on: aStream [
	"Copy the characters up to the first one that aBlock accepts, and stay before it."

	[ self atEnd ] whileFalse: [
			position + 1 to: buffer size do: [ :index |
			(aBlock value: (buffer at: index)) ifTrue: [ ^ self copyTo: index - 1 on: aStream ] ].
			self copyTo: buffer size on: aStream ]
]

{ #category : 'accessing' }
TextDecodingStream >> decoder [

	^ decoder
]

{ #category : 'private' }
TextDecodingStream >> fillBuffer [
	"Take blocks of bytes until one gives a character. A block may give none, when it has only a part of one."

	[ position >= buffer size and: [ isDrained not ] ] whileTrue: [
			| bytes |
			bytes := stream next: self class blockSize.
			isDrained := stream atEnd.
			buffer := isDrained
				          ifTrue: [ decoder decodeAll: bytes ]
				          ifFalse: [ decoder decode: bytes ].
			position := 0 ]
]

{ #category : 'reading' }
TextDecodingStream >> linesDo: aBlock [

	[ self atEnd ] whileFalse: [ aBlock value: self nextLine ]
]

{ #category : 'accessing' }
TextDecodingStream >> next [
	"Answer the next character, or nil at the end."

	self atEnd ifTrue: [ ^ nil ].
	position := position + 1.
	^ buffer at: position
]

{ #category : 'accessing' }
TextDecodingStream >> next: anInteger [
	"Answer the next characters, which are fewer than anInteger at the end."

	| left |
	left := anInteger.
	^ String streamContents: [ :out |
		  [ left > 0 and: [ self atEnd not ] ] whileTrue: [ left := left - (self copyTo: (position + left min: buffer size) on: out) ] ]
]

{ #category : 'reading' }
TextDecodingStream >> nextLine [
	"Answer the characters before the end of the line, and go after it. A line ends with CR, LF or both. Answer nil at the end."

	self atEnd ifTrue: [ ^ nil ].
	^ String streamContents: [ :out |
			  self copyUntil: [ :each | each == Character cr or: [ each == Character lf ] ] on: out.
			  self next == Character cr ifTrue: [ self peekFor: Character lf ] ]
]

{ #category : 'reading' }
TextDecodingStream >> peek [
	"Answer the next character and stay before it, or answer nil at the end."

	self atEnd ifTrue: [ ^ nil ].
	^ buffer at: position + 1
]

{ #category : 'reading' }
TextDecodingStream >> peekFor: aCharacter [
	"Go after the next character when it is aCharacter. Answer whether it was."

	self peek = aCharacter ifFalse: [ ^ false ].
	position := position + 1.
	^ true
]

{ #category : 'reading' }
TextDecodingStream >> readInto: aString startingAt: start count: anInteger [
	"Put the next characters in aString from start. Answer how many there were."

	| done |
	done := 0.
	[ done < anInteger and: [ self atEnd not ] ] whileTrue: [
			| size |
			size := anInteger - done min: buffer size - position.
			aString
				replaceFrom: start + done
				to: start + done + size - 1
				with: buffer
				startingAt: position + 1.
			position := position + size.
			done := done + size ].
	^ done
]

{ #category : 'initialization' }
TextDecodingStream >> setStream: aBinaryStream decoder: aTextDecoder [

	stream := aBinaryStream.
	decoder := aTextDecoder.
	buffer := ''.
	position := 0.
	isDrained := false
]

{ #category : 'reading' }
TextDecodingStream >> skip: anInteger [
	"Go forward. I cannot go back."

	| left |
	anInteger < 0 ifTrue: [ self error: 'I go forward only' ].
	left := anInteger.
	[ left > 0 and: [ self atEnd not ] ] whileTrue: [
			| size |
			size := left min: buffer size - position.
			position := position + size.
			left := left - size ]
]

{ #category : 'reading' }
TextDecodingStream >> upTo: aCharacter [
	"Answer the characters before aCharacter, and go after it."

	^ String streamContents: [ :out |
			  self copyUntil: [ :each | each = aCharacter ] on: out.
			  self next ]
]

{ #category : 'accessing' }
TextDecodingStream >> upToEnd [

	^ String streamContents: [ :out | [ self atEnd ] whileFalse: [ self copyTo: buffer size on: out ] ]
]
