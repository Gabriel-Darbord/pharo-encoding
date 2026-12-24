"
I read the bytes of one family of encodings. I am the inner part of a TextDecoder, which is the object to use.

#input:isLast: gives me bytes. #run reads until one of these is true:

- all the bytes are read;
- my output has `limit` characters;
- the bytes at `index` are wrong: then `wrongSize` says how many they are;
- the bytes that are left are only the start of a character, and they are not the last ones: then `isIncomplete` is true.

After wrong bytes, #skipWrongPutting: puts a character in their place, and #run goes on. #takeText answers what is in the output, and empties it. The state that a text can carry from one character to another, which only ISO-2022-JP has, stays in me between two inputs.

A subclass writes #readCharacters. It must not read a byte after `stop`.
"
Class {
	#name : 'TextReader',
	#superclass : 'Object',
	#instVars : [
		'bytes',
		'index',
		'stop',
		'isLast',
		'output',
		'count',
		'limit',
		'wrongSize',
		'isIncomplete'
	],
	#category : 'Encoding-Core-Reading',
	#package : 'Encoding-Core',
	#tag : 'Reading'
}

{ #category : 'accessing' }
TextReader class >> nonASCIIBytes [
	"The set, for the primitive that looks for a byte: 1 for each byte to find."

	^ #[ 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
	     0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
	     0 0 0 0 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1
	     1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1
	     1 1 1 1 1 1 1 1 ]
]

{ #category : 'accessing' }
TextReader >> bytes [

	^ bytes
]

{ #category : 'private' }
TextReader >> cutAfter: size [
	"The next bytes are only the start of a character. Answer false, for #readCharacters to stop."

	isLast ifTrue: [ ^ self wrong: size ].
	isIncomplete := true.
	^ false
]

{ #category : 'testing' }
TextReader >> hasOutput [

	^ count > 0
]

{ #category : 'accessing' }
TextReader >> index [

	^ index
]

{ #category : 'initialization' }
TextReader >> initialize [

	super initialize.
	count := wrongSize := 0.
	isIncomplete := false.
	self input: #[  ] isLast: false
]

{ #category : 'reading' }
TextReader >> input: aByteArray isLast: aBoolean [
	"Read these bytes from now on. aBoolean says whether the text ends after them.
	The output has some places after the limit, for a pair that makes two characters and for a U+FFFD."

	bytes := aByteArray.
	index := 1.
	stop := bytes size.
	isLast := aBoolean.
	isIncomplete := false.
	self limit: (stop min: 16384)
]

{ #category : 'testing' }
TextReader >> isDone [
	"Answer whether nothing more can be read before the next input."

	^ isIncomplete or: [ index > stop ]
]

{ #category : 'testing' }
TextReader >> isSilentAt: aByte [
	"Answer whether the byte, at the start of a character, begins bytes that can give no character at all. An escape sequence does."

	^ false
]

{ #category : 'reading' }
TextReader >> limit: anInteger [
	"Read at most this number of characters in a #run. Send it only when the output is empty."

	limit := anInteger.
	(output isNil or: [ output size < (limit + 3) ]) ifTrue: [ output := WideString new: limit + 3 ]
]

{ #category : 'private' }
TextReader >> put: aCodePoint [

	count := count + 1.
	output wordAt: count put: aCodePoint
]

{ #category : 'private' }
TextReader >> put: aCodePoint skip: size [
	"Answer true, for #readCharacters to go on."

	self put: aCodePoint.
	index := index + size.
	^ true
]

{ #category : 'reading' }
TextReader >> readCharacters [

	self subclassResponsibility
]

{ #category : 'accessing' }
TextReader >> rest [
	"Answer the bytes that are not read."

	^ bytes copyFrom: index to: stop
]

{ #category : 'reading' }
TextReader >> run [

	wrongSize := 0.
	isIncomplete := false.
	self readCharacters
]

{ #category : 'reading' }
TextReader >> skipASCII [
	"Answer the ASCII text at the index when it is long, and go after it. Answer nil otherwise. Copying it at once is many times faster than reading it."

	| end start |
	end := ByteString findFirstInString: bytes inSet: self class nonASCIIBytes startingAt: index.
	end = 0 ifTrue: [ end := stop + 1 ].
	end - index < 32 ifTrue: [ ^ nil ].
	start := index.
	index := end.
	^ (ByteString new: end - start)
		  replaceFrom: 1
		  to: end - start
		  with: bytes
		  startingAt: start;
		  yourself
]

{ #category : 'reading' }
TextReader >> skipWrongPutting: aCodePoint [

	index := index + wrongSize.
	wrongSize := 0.
	self put: aCodePoint
]

{ #category : 'accessing' }
TextReader >> takeText [
	"Answer the characters read since the last time, in the smallest kind of string."

	| result size |
	size := count.
	count := 0.
	1 to: size do: [ :position | (output wordAt: position) > 255 ifTrue: [ ^ output copyFrom: 1 to: size ] ].
	result := ByteString new: size.
	1 to: size do: [ :position | result byteAt: position put: (output wordAt: position) ].
	^ result
]

{ #category : 'private' }
TextReader >> wrong: size [
	"The next bytes are wrong. Answer false, for #readCharacters to stop."

	wrongSize := size.
	^ false
]

{ #category : 'accessing' }
TextReader >> wrongBytes [

	^ bytes copyFrom: index to: index + wrongSize - 1
]

{ #category : 'accessing' }
TextReader >> wrongSize [

	^ wrongSize
]
