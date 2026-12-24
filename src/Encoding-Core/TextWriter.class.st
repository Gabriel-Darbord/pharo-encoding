"
I write the bytes of one family of encodings. I am the inner part of a TextEncoder, which is the object to use.

#input: gives me text. #run writes until the end of the text, until my output has `limit` bytes, or until a character that the encoding does not have. That character is then `unencodable`, and #skipUnencodable goes to the next one. #takeBytes answers what is in the output, and empties it. #finish writes the bytes that end a text.

A subclass writes #run.
"
Class {
	#name : 'TextWriter',
	#superclass : 'Object',
	#instVars : [
		'text',
		'index',
		'stop',
		'output',
		'count',
		'limit',
		'unencodable'
	],
	#category : 'Encoding-Core-Writing',
	#package : 'Encoding-Core',
	#tag : 'Writing'
}

{ #category : 'writing' }
TextWriter >> finish [
	"Write the bytes that end a text. Most encodings have none."

	
]

{ #category : 'testing' }
TextWriter >> hasOutput [

	^ count > 0
]

{ #category : 'accessing' }
TextWriter >> index [

	^ index
]

{ #category : 'initialization' }
TextWriter >> initialize [

	super initialize.
	count := 0.
	self input: ''
]

{ #category : 'writing' }
TextWriter >> input: aString [
	"Write this text from now on. The output has some places after the limit, for the longest sequence that one character needs."

	text := aString.
	index := 1.
	stop := text size.
	unencodable := nil.
	self limit: (stop * 2 min: 16384)
]

{ #category : 'testing' }
TextWriter >> isDone [

	^ index > stop
]

{ #category : 'writing' }
TextWriter >> limit: anInteger [

	limit := anInteger.
	(output isNil or: [ output size < (limit + 8) ]) ifTrue: [ output := ByteArray new: limit + 8 ]
]

{ #category : 'writing' }
TextWriter >> prepareReference [
	"Write what must come before ASCII bytes that do not go through me. A numeric reference in a URL is such bytes."

	
]

{ #category : 'private' }
TextWriter >> put: aByte [

	count := count + 1.
	output at: count put: aByte
]

{ #category : 'private' }
TextWriter >> putPair: aNumber [

	output
		at: count + 1 put: (aNumber bitShift: -8);
		at: count + 2 put: (aNumber bitAnd: 255).
	count := count + 2
]

{ #category : 'writing' }
TextWriter >> run [

	unencodable := nil.
	self writeCharacters
]

{ #category : 'writing' }
TextWriter >> skipASCII [
	"Answer the bytes of the ASCII text at the index when it is long, and go after it. Answer nil otherwise."

	| end start |
	text isByteString ifFalse: [ ^ nil ].
	end := ByteString findFirstInString: text inSet: TextReader nonASCIIBytes startingAt: index.
	end = 0 ifTrue: [ end := stop + 1 ].
	end - index < 32 ifTrue: [ ^ nil ].
	start := index.
	index := end.
	^ (ByteArray new: end - start)
		  replaceFrom: 1
		  to: end - start
		  with: text
		  startingAt: start;
		  yourself
]

{ #category : 'writing' }
TextWriter >> skipUnencodable [

	index := index + 1.
	unencodable := nil
]

{ #category : 'writing' }
TextWriter >> substitute: aString do: aBlock [
	"Evaluate aBlock to write aString in the place of the character that cannot be written. Then go on after that character."

	| savedText savedIndex |
	savedText := text.
	savedIndex := index.
	self input: aString.
	aBlock value.
	self input: savedText.
	index := savedIndex + 1
]

{ #category : 'accessing' }
TextWriter >> takeBytes [

	| result |
	result := output copyFrom: 1 to: count.
	count := 0.
	^ result
]

{ #category : 'accessing' }
TextWriter >> unencodable [
	"Answer the code point that stopped me, or nil."

	^ unencodable
]

{ #category : 'private' }
TextWriter >> unencodable: aCodePoint [
	"The next character cannot be written. Answer false, for #writeCharacters to stop. A surrogate is not a character: the standard has U+FFFD in its place."

	unencodable := (aCodePoint between: 16rD800 and: 16rDFFF)
		               ifTrue: [ 16rFFFD ]
		               ifFalse: [ aCodePoint ].
	^ false
]

{ #category : 'writing' }
TextWriter >> writeCharacters [

	self subclassResponsibility
]
