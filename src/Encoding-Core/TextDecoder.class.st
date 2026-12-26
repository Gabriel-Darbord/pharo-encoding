"
I read bytes that arrive in pieces, and answer text. A character may be cut between two pieces: I keep its first bytes for the next one.

```smalltalk
| decoder |
decoder := (TextEncoding named: 'shift_jis') newDecoder.
decoder decode: #[ 147 250 150 ]. ""'日'""
decoder decode: #[ 123 ]. ""'本'""
decoder finish. ""''""
```

#finish answers what the last bytes give: U+FFFD for a character that is cut at the end. It makes me ready for another text. #decodeAll: reads a whole text at once.

## Wrong bytes

I put U+FFFD where a browser puts it. After #beStrict, I signal TextMalformedBytes. When its handler does not resume it, I drop what I kept, and the next bytes are the start of a new text.

## The byte order mark

At the start of a text:

- #followByteOrderMark, which is how I begin, is the rule for pages and files: the mark of UTF-8 or UTF-16 wins over my encoding, and is not in the text. #actualEncoding answers which encoding won.
- #skipByteOrderMark removes only the mark of my own encoding. The class TextDecoder of JavaScript does so.
- #keepByteOrderMark reads the mark as the character U+FEFF.

An instance is for one text at a time, and for one process.
"
Class {
	#name : 'TextDecoder',
	#superclass : 'Object',
	#instVars : [
		'encoding',
		'isStrict',
		'byteOrderMark',
		'reader',
		'actualEncoding',
		'pending',
		'offset',
		'markedEncoding'
	],
	#category : 'Encoding-Core-Reading',
	#package : 'Encoding-Core',
	#tag : 'Reading'
}

{ #category : 'instance creation' }
TextDecoder class >> on: aTextEncoding [

	^ self new
		  setEncoding: aTextEncoding;
		  yourself
]

{ #category : 'accessing' }
TextDecoder >> actualEncoding [
	"Answer the encoding that read the last bytes. It is not the one I was asked for when a byte order mark won."

	^ actualEncoding
]

{ #category : 'configuring' }
TextDecoder >> beLenient [
	"Put U+FFFD in the place of wrong bytes."

	isStrict := false
]

{ #category : 'configuring' }
TextDecoder >> beStrict [
	"Signal TextMalformedBytes for wrong bytes."

	isStrict := true
]

{ #category : 'decoding' }
TextDecoder >> decode: aByteArray [
	"Answer the text that these bytes give after the bytes before them. More bytes may follow."

	^ self decode: aByteArray isLast: false
]

{ #category : 'private' }
TextDecoder >> decode: aByteArray isLast: isLast [

	| input |
	aByteArray isString ifTrue: [ self error: 'I read bytes, and this is text' ].
	input := pending isEmpty
		         ifTrue: [ aByteArray ]
		         ifFalse: [ pending , aByteArray ].
	reader ifNil: [
			(isLast not and: [ self isStartOfByteOrderMark: input ]) ifTrue: [
					pending := input copy.
					^ '' ].
			input := self openReaderFor: input ].
	^ [
		  | text |
		  reader input: input isLast: isLast.
		  text := self readText.
		  isLast
			  ifTrue: [ self reset ]
			  ifFalse: [
					  offset := offset + reader index - 1.
					  pending := reader rest ].
		  text ] ifCurtailed: [ self reset ]
]

{ #category : 'decoding' }
TextDecoder >> decodeAll: aByteArray [
	"Answer the text that ends with these bytes."

	^ self decode: aByteArray isLast: true
]

{ #category : 'accessing' }
TextDecoder >> encoding [
	"Answer the encoding that I was asked for."

	^ encoding
]

{ #category : 'decoding' }
TextDecoder >> finish [
	"The text ends here. Answer what the bytes that I keep give: they are the start of a character, so they are wrong."

	^ self decodeAll: #[  ]
]

{ #category : 'configuring' }
TextDecoder >> followByteOrderMark [
	"A byte order mark of UTF-8 or UTF-16 at the start says what the encoding is, and is not in the text."

	byteOrderMark := #follow
]

{ #category : 'initialization' }
TextDecoder >> initialize [

	super initialize.
	isStrict := false.
	self
		followByteOrderMark;
		reset
]

{ #category : 'byte order mark' }
TextDecoder >> isStartOfByteOrderMark: aByteArray [
	"Answer whether more bytes are needed to know if there is a byte order mark."

	^ self markedEncodings anySatisfy: [ :each |
			  each byteOrderMark size > aByteArray size and: [
				  (1 to: aByteArray size) allSatisfy: [ :position | (each byteOrderMark at: position) = (aByteArray at: position) ] ] ]
]

{ #category : 'accessing' }
TextDecoder >> isStrict [

	^ isStrict
]

{ #category : 'strings' }
TextDecoder >> join: pieces [
	"Answer one string, which is a ByteString when all the pieces are."

	| result position |
	pieces size = 1 ifTrue: [ ^ pieces first ].
	result := ((pieces allSatisfy: [ :each | each isByteString ])
		           ifTrue: [ ByteString ]
		           ifFalse: [ WideString ]) new: (pieces sumNumbers: [ :each | each size ]).
	position := 1.
	pieces do: [ :each |
			result
				replaceFrom: position
				to: position + each size - 1
				with: each
				startingAt: 1.
			position := position + each size ].
	^ result
]

{ #category : 'configuring' }
TextDecoder >> keepByteOrderMark [
	"A byte order mark is a character of the text."

	byteOrderMark := #keep
]

{ #category : 'accessing' }
TextDecoder >> markedEncoding [
	"Answer the encoding that the byte order mark of the last text named, or nil when no mark decided. It can be the one that I was asked for."

	^ byteOrderMark == #follow ifTrue: [ markedEncoding ]
]

{ #category : 'byte order mark' }
TextDecoder >> markedEncodings [
	"Answer the encodings whose byte order mark has a meaning at the start."

	byteOrderMark == #follow ifTrue: [ ^ TextEncoding marked ].
	^ (byteOrderMark == #skip and: [ encoding byteOrderMark isNotEmpty ])
		  ifTrue: [ { encoding } ]
		  ifFalse: [ #(  ) ]
]

{ #category : 'byte order mark' }
TextDecoder >> openReaderFor: aByteArray [
	"Choose the encoding from the first bytes. Answer the bytes without their byte order mark."

	| mark |
	markedEncoding := self markedEncodings detect: [ :each | aByteArray beginsWith: each byteOrderMark ] ifNone: [ nil ].
	actualEncoding := markedEncoding ifNil: [ encoding ].
	reader := actualEncoding newReader.
	markedEncoding ifNil: [ ^ aByteArray ].
	mark := markedEncoding byteOrderMark.
	offset := mark size.
	^ aByteArray copyFrom: mark size + 1 to: aByteArray size
]

{ #category : 'private' }
TextDecoder >> passWrongBytes [

	| character |
	isStrict ifTrue: [
		character := (TextMalformedBytes encoding: actualEncoding offset: offset + reader index - 1 bytes: reader wrongBytes) signal ].
	reader skipWrongPutting: (character ifNil: [ 16rFFFD ] ifNotNil: [ character asInteger ])
]

{ #category : 'private' }
TextDecoder >> readText [

	| pieces |
	pieces := OrderedCollection new.
	[ reader isDone ] whileFalse: [
			(actualEncoding isASCIICompatible and: [ reader hasOutput not ]) ifTrue: [
				reader skipASCII ifNotNil: [ :ascii | pieces add: ascii ] ].
			reader run.
			reader wrongSize > 0
				ifTrue: [ self passWrongBytes ]
				ifFalse: [ reader hasOutput ifTrue: [ pieces add: reader takeText ] ] ].
	reader hasOutput ifTrue: [ pieces add: reader takeText ].
	^ self join: pieces
]

{ #category : 'initialization' }
TextDecoder >> reset [
	"Forget the bytes that I keep, and begin a new text."

	reader := nil.
	pending := #[  ].
	offset := 0
]

{ #category : 'initialization' }
TextDecoder >> setEncoding: aTextEncoding [

	encoding := actualEncoding := aTextEncoding
]

{ #category : 'configuring' }
TextDecoder >> skipByteOrderMark [
	"Leave the byte order mark of my encoding out of the text. The mark of another encoding has no meaning."

	byteOrderMark := #skip
]
