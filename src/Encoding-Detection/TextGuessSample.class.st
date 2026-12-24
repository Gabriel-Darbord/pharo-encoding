"
I am the part of a stream of bytes that a guess looks at. I read the stream in blocks, and only as many as I am asked for with #readMore.

A block of plain ASCII says nothing of the encoding. So I keep the first block, skip the plain blocks after it, and keep the blocks from the first one that has something else. I hold #maximumSize bytes at most.

```smalltalk
| sample |
sample := TextGuessSample on: #[ 99 97 102 233 ] readStream.
sample isPlain. ""false""
sample bytesRead. ""4""
sample isWhole. ""true""
```
"
Class {
	#name : 'TextGuessSample',
	#superclass : 'Object',
	#instVars : [
		'stream',
		'bytes',
		'bytesRead',
		'isWhole',
		'byteCounts'
	],
	#classInstVars : [
		'unusualBytes'
	],
	#category : 'Encoding-Detection-Guessing',
	#package : 'Encoding-Detection',
	#tag : 'Guessing'
}

{ #category : 'accessing' }
TextGuessSample class >> blockSize [
	"Answer how many bytes to read at a time."

	^ 65536
]

{ #category : 'accessing' }
TextGuessSample class >> maximumSize [
	"Answer how many bytes to keep. The answer of a text does not change much after some thousands."

	^ self blockSize * 4
]

{ #category : 'instance creation' }
TextGuessSample class >> on: aBinaryStream [

	^ self new
		  setStream: aBinaryStream;
		  yourself
]

{ #category : 'accessing' }
TextGuessSample class >> unusualBytes [
	"Answer a table that says, for each byte, whether it is none of the text in plain ASCII."

	^ unusualBytes ifNil: [
		  unusualBytes := (0 to: 255) collect: [ :each | ((each between: 32 and: 126) or: [ #( 9 10 12 13 ) includes: each ]) not ] ]
]

{ #category : 'accessing' }
TextGuessSample >> byteCounts [
	"Answer an array that says at 1 how often the byte 0 comes, and so on."

	^ byteCounts ifNil: [ byteCounts := self countBytes ]
]

{ #category : 'accessing' }
TextGuessSample >> bytes [

	^ bytes
]

{ #category : 'accessing' }
TextGuessSample >> bytesRead [
	"Answer how many bytes of the stream were read, those that I do not hold included."

	^ bytesRead
]

{ #category : 'private' }
TextGuessSample >> countBytes [

	| result |
	result := Array new: 256 withAll: 0.
	1 to: bytes size do: [ :index |
			| place |
			place := (bytes at: index) + 1.
			result at: place put: (result at: place) + 1 ].
	^ result
]

{ #category : 'accessing' }
TextGuessSample >> countOf: aByte [

	^ self byteCounts at: aByte + 1
]

{ #category : 'accessing' }
TextGuessSample >> countOfControls [
	"Answer how many bytes are control characters that a text does not have. ESC may start a sequence of ISO-2022, byte 26 ends some files of DOS, and old programs wrote a backspace to print a letter twice or to underline it. The bytes of 0 that fill the end do not count."

	^ ((0 to: 31) , #( 127 ) sum: [ :each |
			   (#( 8 9 10 12 13 26 27 ) includes: each)
				   ifTrue: [ 0 ]
				   ifFalse: [ self countOf: each ] ]) - self countOfPadding
]

{ #category : 'accessing' }
TextGuessSample >> countOfPadding [
	"Answer how many bytes of 0 are at the end, where an old file or a record is filled up. When they are more than the bytes before them, this is no text with a filled end."

	| size |
	size := bytes size - (bytes findLast: [ :each | each > 0 ]).
	^ size * 2 > bytes size
		  ifTrue: [ 0 ]
		  ifFalse: [ size ]
]

{ #category : 'testing' }
TextGuessSample >> hasControls [
	"Answer whether there is a control character that plain text does not need. Unlike #countOfControls, this sees a backspace and the bytes of 0 at the end."

	^ self countOfControls > 0 or: [ (self countOf: 0) > 0 or: [ (self countOf: 8) > 0 ] ]
]

{ #category : 'testing' }
TextGuessSample >> hasUpperBytes [
	"Answer whether a byte is above 127."

	^ (129 to: 256) anySatisfy: [ :index | (self byteCounts at: index) > 0 ]
]

{ #category : 'testing' }
TextGuessSample >> isFull [
	"Answer whether I hold as much as I may."

	^ bytes size >= self class maximumSize
]

{ #category : 'testing' }
TextGuessSample >> isPlain [
	"Answer whether all bytes that I hold are printable ASCII, tabulators and line ends."

	^ (1 to: 256) allSatisfy: [ :index | (self byteCounts at: index) = 0 or: [ (self class unusualBytes at: index) not ] ]
]

{ #category : 'testing' }
TextGuessSample >> isPlain: aByteArray [

	| unusual |
	unusual := self class unusualBytes.
	1 to: aByteArray size do: [ :index | (unusual at: (aByteArray at: index) + 1) ifTrue: [ ^ false ] ].
	^ true
]

{ #category : 'testing' }
TextGuessSample >> isWhole [
	"Answer whether the stream is at its end."

	^ isWhole
]

{ #category : 'reading' }
TextGuessSample >> nextBlock [

	| block |
	block := (stream next: self class blockSize) asByteArray.
	bytesRead := (bytesRead ifNil: [ 0 ]) + block size.
	^ block
]

{ #category : 'reading' }
TextGuessSample >> readMore [
	"Read a block that is not plain ASCII, if there is one. Forget the counts made from fewer bytes."

	| block |
	[ stream atEnd ] whileFalse: [
			block := self nextBlock.
			(self isPlain and: [ self isPlain: block ]) ifFalse: [
					bytes := bytes , block.
					byteCounts := nil.
					isWhole := stream atEnd.
					^ self ] ].
	isWhole := true
]

{ #category : 'initialization' }
TextGuessSample >> setStream: aBinaryStream [

	stream := aBinaryStream.
	bytes := self nextBlock.
	isWhole := stream atEnd
]
