"
I am some bytes of a text, beside the characters that they give. I am for people who want to see how bytes are read, or where a text is broken.

```smalltalk
| segments |
segments := TextSegment segmentsOf: #[ 16r41 16r82 16rA0 16r82 ] in: (TextEncoding named: 'shift_jis').
segments collect: [ :each | each bytesText ]. ""#('41' '82 A0' '82')""
segments collect: [ :each | each codePointsText ]. ""#('U+0041' 'U+3042' 'U+FFFD')""
(segments select: [ :each | each isWrong ]) collect: [ :each | each offset ]. ""#(3)""
```

Most often I have one character. Two bytes of Big5 can give two. A byte order mark and an escape sequence at the end give none. The escape sequence of ISO-2022-JP is with the character that follows it. Wrong bytes have U+FFFD, as in a browser.
"
Class {
	#name : 'TextSegment',
	#superclass : 'Object',
	#instVars : [
		'offset',
		'bytes',
		'characters',
		'isWrong'
	],
	#category : 'Encoding-Inspector',
	#package : 'Encoding-Inspector'
}

{ #category : 'instance creation' }
TextSegment class >> offset: anInteger bytes: aByteArray characters: aString isWrong: aBoolean [

	^ self new
		  setOffset: anInteger
		  bytes: aByteArray
		  characters: aString
		  isWrong: aBoolean;
		  yourself
]

{ #category : 'instance creation' }
TextSegment class >> segmentsOf: aByteArray in: aTextEncoding [
	"Answer the segments of all the bytes, in their order. A byte order mark wins over the encoding, as it does in #decode:."

	| encoding mark |
	encoding := (TextEncoding markedIn: aByteArray) ifNil: [ aTextEncoding ] ifNotNil: [ :marked |
			            mark := marked byteOrderMark.
			            marked ].
	^ Array streamContents: [ :out |
			  mark ifNotNil: [
					  out nextPut: (self
							   offset: 0
							   bytes: mark
							   characters: ''
							   isWrong: false) ].
			  self
				  write: aByteArray
				  from: (mark ifNil: [ 0 ] ifNotNil: [ mark size ])
				  in: encoding
				  on: out ]
]

{ #category : 'private' }
TextSegment class >> write: aByteArray from: start in: aTextEncoding on: out [

	| reader offset take |
	reader := aTextEncoding newReader.
	reader input: (aByteArray allButFirst: start) isLast: true.
	offset := start.
	take := [ :end :isWrong |
		        out nextPut: (self
				         offset: offset
				         bytes: (aByteArray copyFrom: offset + 1 to: end)
				         characters: reader takeText
				         isWrong: isWrong).
		        offset := end ].
	[ reader isDone ] whileFalse: [
			reader
				limit: 1;
				run.
			start + reader index - 1 > offset ifTrue: [ take value: start + reader index - 1 value: false ].
			reader wrongSize > 0 ifTrue: [
					reader skipWrongPutting: 16rFFFD.
					take value: start + reader index - 1 value: true ] ]
]

{ #category : 'accessing' }
TextSegment >> bytes [

	^ bytes
]

{ #category : 'printing' }
TextSegment >> bytesText [

	^ String streamContents: [ :out | bytes do: [ :each | each printOn: out base: 16 nDigits: 2 ] separatedBy: [ out space ] ]
]

{ #category : 'accessing' }
TextSegment >> characters [

	^ characters
]

{ #category : 'printing' }
TextSegment >> codePointsText [

	^ String streamContents: [ :out |
			  characters
				  do: [ :each |
						  out nextPutAll: 'U+'.
						  each asInteger printOn: out base: 16 nDigits: 4 ]
				  separatedBy: [ out space ] ]
]

{ #category : 'testing' }
TextSegment >> isWrong [
	"Answer whether my bytes are not a character of the encoding."

	^ isWrong
]

{ #category : 'accessing' }
TextSegment >> offset [
	"Answer how many bytes are before me."

	^ offset
]

{ #category : 'printing' }
TextSegment >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		print: offset;
		nextPutAll: ': ';
		nextPutAll: self bytesText;
		space;
		nextPutAll: self codePointsText.
	isWrong ifTrue: [ aStream nextPutAll: ' wrong' ].
	aStream nextPut: $)
]

{ #category : 'initialization' }
TextSegment >> setOffset: anInteger bytes: aByteArray characters: aString isWrong: aBoolean [

	offset := anInteger.
	bytes := aByteArray.
	characters := aString.
	isWrong := aBoolean
]

{ #category : 'printing' }
TextSegment >> visibleCharacters [
	"Answer my characters without the control characters, which a table cannot show."

	^ characters reject: [ :each | each asInteger < 32 or: [ each asInteger between: 127 and: 159 ] ]
]
