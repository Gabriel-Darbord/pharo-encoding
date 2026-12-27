"
I read one stream of Zinc for a TextZnEncoder. I am a TextDecoder that can also read one character at a time, because the streams of Zinc do so.

A stream of Zinc takes the end of its bytes for the end of its text. So I must leave no character behind when I have read the last byte. Before I take a byte from the stream, I look at it with #peek:

- a byte that is wrong after the bytes before it, but starts a character itself, stays in the stream;
- the last byte of a character is taken only with that character. A pair of Big5 that makes two characters is an example: `waiting` has both, and `isHeld` says that the last byte is still in the stream;
- an escape sequence of ISO-2022-JP that follows a character is read with it. The bytes after the sequence stay in the stream.

I can look at one byte only, so three cases are left. They need a text that is cut or empty, and the first two are only for reading character by character. Reading many characters at once, as Zinc does for the body of an answer, loses nothing:

- a text in ISO-2022-JP that ends inside an escape sequence can lose what this sequence gives, which is U+FFFD and sometimes a `$` or a `(` after it. A strict encoder signals the error;
- a text that is only the first two bytes of the byte order mark of UTF-8 can lose its second character;
- a text with bytes but no character, such as a byte order mark alone, signals ZnIncomplete. The UTF-8 encoder of Zinc does the same.

I know my stream only weakly: `source` is a WeakArray, for an encoder that lives longer than its streams.
"
Class {
	#name : 'TextZnDecoder',
	#superclass : 'TextDecoder',
	#instVars : [
		'waiting',
		'isHeld',
		'aheadOffset',
		'source'
	],
	#category : 'Encoding-Zinc-Encoders',
	#package : 'Encoding-Zinc',
	#tag : 'Encoders'
}

{ #category : 'instance creation' }
TextZnDecoder class >> on: aTextEncoding for: aStream [

	^ (self on: aTextEncoding)
		  setSource: aStream;
		  yourself
]

{ #category : 'private' }
TextZnDecoder >> characterAt: anOffset in: aByteArray orAfter: isAfter [
	"Answer the offset where the character starts that has a byte at anOffset, or where it ends."

	| last |
	reader := actualEncoding newReader.
	reader input: aByteArray isLast: true.
	last := 0.
	[ reader index - 1 < anOffset and: [ reader isDone not ] ] whileTrue: [
			last := reader index - 1.
			reader
				limit: 1;
				run.
			reader wrongSize > 0 ifTrue: [ reader skipWrongPutting: 16rFFFD ].
			reader takeText ].
	^ (isAfter or: [ reader index - 1 = anOffset ])
		  ifTrue: [ reader index - 1 ]
		  ifFalse: [ last ]
]

{ #category : 'private' }
TextZnDecoder >> fillFrom: aStream [
	"Read until a character is waiting, or until the end."

	reader ifNil: [ self openOn: aStream ].
	[ waiting isEmpty and: [ pending isNotEmpty or: [ aStream atEnd not ] ] ] whileTrue: [ self stepOn: aStream ]
]

{ #category : 'testing' }
TextZnDecoder >> hasMoreFrom: aStream [

	^ waiting isNotEmpty or: [ pending isNotEmpty or: [ aStream atEnd not ] ]
]

{ #category : 'testing' }
TextZnDecoder >> isFor: aStream [
	"The encoder asks this for each character."

	^ source first == aStream
]

{ #category : 'private' }
TextZnDecoder >> isSilentAtNextOf: aStream [

	^ aStream peek ifNil: [ false ] ifNotNil: [ :byte | reader isSilentAt: byte ]
]

{ #category : 'private' }
TextZnDecoder >> keepRestWith: aByteOrNil of: aStream [
	"The byte is the last one that the reader had, and it is still in the stream."

	offset := offset + reader index - 1.
	pending := reader rest.
	waiting := reader takeText.
	aByteOrNil ifNil: [ ^ self ].
	waiting isEmpty ifTrue: [
			aStream next.
			^ self ].
	pending isEmpty
		ifTrue: [ isHeld := true ]
		ifFalse: [ pending := pending allButLast ]
]

{ #category : 'positioning' }
TextZnDecoder >> moveBackOn: aStream [
	"Go to the start of the last character that I gave. The pending bytes are taken from the stream, but no character has them yet."

	| position |
	position := aStream position - pending size.
	isHeld ifTrue: [ position := position + 1 ].
	aheadOffset ifNotNil: [ position := position - (offset - aheadOffset) ].
	self moveTo: position - 1 on: aStream orAfter: false
]

{ #category : 'positioning' }
TextZnDecoder >> moveTo: aPosition on: aStream orAfter: isAfter [
	"Go to the character that has a byte at the position: to its start, or to the end of it when isAfter is true and the position is not the start."

	| start bytes target |
	aStream position: 0.
	self
		reset;
		openOn: aStream.
	aPosition <= offset ifTrue: [
			self reset.
			aStream position: 0.
			^ self ].
	start := self safePositionBefore: aPosition on: aStream.
	aStream position: start.
	bytes := aStream next: aPosition - start + 8.
	target := self characterAt: aPosition - start in: bytes orAfter: isAfter.
	pending := #[  ].
	reader := actualEncoding newReader.
	reader input: (bytes first: target) isLast: false.
	self readLeniently.
	offset := start + target.
	aStream position: offset
]

{ #category : 'reading' }
TextZnDecoder >> nextFrom: aStream [
	"Answer the next code point, or nil when the bytes that are left give no character."

	| byte codePoint |
	(waiting isEmpty and: [ reader isNotNil and: [ pending isEmpty and: [ actualEncoding isASCIICompatible ] ] ]) ifTrue: [
			byte := aStream peek.
			(byte isNotNil and: [ byte < 128 ]) ifTrue: [
					offset := offset + 1.
					^ aStream next ] ].
	waiting isEmpty ifTrue: [ self fillFrom: aStream ].
	aheadOffset := nil.
	waiting isEmpty ifTrue: [ ^ nil ].
	codePoint := waiting first asInteger.
	waiting := waiting allButFirst.
	waiting isEmpty ifTrue: [ self passHeldByteOf: aStream ].
	^ codePoint
]

{ #category : 'private' }
TextZnDecoder >> nextText: count from: aStream [
	"Answer at least one of the next characters, and at most count. A text that is empty says that no character is left."

	| size bytes text |
	size := count - pending size.
	(size < 16 or: [ waiting isNotEmpty or: [ reader isNil ] ]) ifTrue: [
		^ (self nextFrom: aStream) ifNil: [ '' ] ifNotNil: [ :codePoint | (Character value: codePoint) asString ] ].
	bytes := aStream next: size.
	text := self decode: bytes isLast: aStream atEnd.
	(text isEmpty and: [ self hasMoreFrom: aStream ]) ifTrue: [ ^ self nextText: count from: aStream ].
	self passHeldByteOf: aStream.
	^ text
]

{ #category : 'private' }
TextZnDecoder >> openOn: aStream [
	"Look for a byte order mark. The bytes that are not one are pending."

	| input next |
	[
		next := aStream peek.
		input := self pendingWith: next.
		next isNotNil and: [ self isStartOfByteOrderMark: input ] ] whileTrue: [
			pending := input.
			aStream next ].
	(self openReaderFor: input) size = input size ifTrue: [ ^ self ].
	pending := #[  ].
	aStream next
]

{ #category : 'private' }
TextZnDecoder >> passHeldByteOf: aStream [
	"The waiting characters are all taken. Read the bytes after them that give no character, for the stream to be at its end when the text is. When these bytes are wrong, they do give one, which waits then: aheadOffset says where the bytes after the taken characters began."

	| start |
	isHeld ifTrue: [
			aStream next.
			isHeld := false ].
	reader ifNil: [ ^ self ].
	start := offset.
	[ waiting isEmpty and: [ pending isEmpty and: [ self isSilentAtNextOf: aStream ] ] ] whileTrue: [
			aheadOffset := start.
			[
				self stepOn: aStream.
				waiting isEmpty and: [ pending isNotEmpty ] ] whileTrue ]
]

{ #category : 'private' }
TextZnDecoder >> pendingWith: aByteOrNil [

	^ aByteOrNil ifNil: [ pending ] ifNotNil: [ pending copyWith: aByteOrNil ]
]

{ #category : 'reading' }
TextZnDecoder >> readInto: aString startingAt: start count: count from: aStream [
	"Put at most this number of characters in the string, and answer how many they are. No character needs less than one byte, or a half of a pair, so I never read too many bytes."

	| target position end |
	target := aString.
	position := start.
	end := start + count.
	[ position < end and: [ self hasMoreFrom: aStream ] ] whileTrue: [
			| text |
			text := self nextText: end - position from: aStream.
			text isEmpty ifTrue: [ ^ position - start ].
			(text isWideString and: [ target isWideString not ]) ifTrue: [ target := ZnByteStringBecameWideString convert: target ].
			target
				replaceFrom: position
				to: position + text size - 1
				with: text
				startingAt: 1.
			position := position + text size ].
	^ position - start
]

{ #category : 'private' }
TextZnDecoder >> readLeniently [
	"Bring the reader to the state that it has after its bytes."

	[ reader isDone ] whileFalse: [
			reader run.
			reader wrongSize > 0 ifTrue: [ reader skipWrongPutting: 16rFFFD ].
			reader takeText ]
]

{ #category : 'initialization' }
TextZnDecoder >> reset [

	super reset.
	waiting := ''.
	isHeld := false.
	aheadOffset := nil
]

{ #category : 'private' }
TextZnDecoder >> safePositionBefore: aPosition on: aStream [
	"Answer a place before the position where a character starts. A byte below 16r30 is always a character of its own, except in the encodings that are not compatible with ASCII. Those are read from the start."

	actualEncoding isASCIICompatible ifFalse: [ ^ offset ].
	aPosition - 1 to: offset by: -1 do: [ :position |
			aStream position: position.
			aStream next < 16r30 ifTrue: [ ^ position ] ].
	^ offset
]

{ #category : 'initialization' }
TextZnDecoder >> setSource: aStream [

	source := WeakArray with: aStream
]

{ #category : 'private' }
TextZnDecoder >> stepOn: aStream [
	"Read the pending bytes together with the next one of the stream."

	| next |
	next := aStream peek.
	reader
		input: (self pendingWith: next) isLast: next isNil;
		limit: 1;
		run.
	reader wrongSize > 0 ifTrue: [
			[ self passWrongBytes ] ifCurtailed: [
					reader skipWrongPutting: 16rFFFD.
					self keepRestWith: next of: aStream.
					waiting := ''.
					self passHeldByteOf: aStream ] ].
	self keepRestWith: next of: aStream
]
