"
I let Zinc use a TextEncoding. Zinc gives me its streams, and files and answers of servers are then read in all the encodings of the standard.

A program can give an encoding itself, at each place where Zinc takes an encoder. This needs no switch:

```smalltalk
'export.csv' asFileReference readStreamEncoded: (TextEncoding named: 'shift_jis')
```

```smalltalk
#[ 147 250 150 123 ] decodeWith: (TextEncoding named: 'shift_jis'). ""'日本'""
```

Zinc also looks for an encoder by a name, for example the one in the header of an answer. For an unknown name it takes UTF-8 and says nothing. I take part in this search only when I am told to:

- `TextZnEncoder enable` adds the labels that Zinc does not know, such as shift_jis, gb18030, euc-kr, big5 and iso-2022-jp. The others stay as they are;
- `TextZnEncoder enableBeforeZinc` also gives me the labels that Zinc has with another meaning. ISO-8859-1 is then windows-1252, as in a browser. UTF-8 stays with Zinc, and so does UTF-16, which the standard does not write;
- `TextZnEncoder disable` takes me out of the search again.

The image keeps this choice when it is saved. No method of Zinc is changed.

I am strict, as every encoder of Zinc: wrong bytes signal ZnCharacterEncodingError. After #beLenient, which ZnClient sends, they give U+FFFD. A character that the encoding does not have is an error in both modes.

A byte order mark at the start of a stream wins over my encoding.

ISO-2022-JP has modes, and Zinc does not tell me when a text ends. So a stream that Zinc writes stays in the last mode, without the three bytes that go back to ASCII. #encodeString: writes them, and so does TextEncoding>>#writeStreamOn:.
"
Class {
	#name : 'TextZnEncoder',
	#superclass : 'ZnCharacterEncoder',
	#instVars : [
		'encoding',
		'isStrict',
		'decoders',
		'encoders',
		'mutex',
		'lastDecoder'
	],
	#classInstVars : [
		'mode'
	],
	#category : 'Encoding-Zinc',
	#package : 'Encoding-Zinc'
}

{ #category : 'switching' }
TextZnEncoder class >> disable [
	"Take the encodings of the standard out of the search of Zinc."

	mode := nil
]

{ #category : 'switching' }
TextZnEncoder class >> enable [
	"Let Zinc find the encodings of the standard that it does not have itself."

	mode := #missing
]

{ #category : 'switching' }
TextZnEncoder class >> enableBeforeZinc [
	"Let Zinc find the encodings of the standard before its own ones, except UTF-8 and those that the standard does not write.
	Zinc takes the first of its subclasses that knows a name, so I go to the front."

	self moveToFront.
	mode := #all
]

{ #category : 'accessing' }
TextZnEncoder class >> handlesEncoding: aLabel [
	"Zinc asks this for the name that a header or a program gives."

	| encoding |
	mode ifNil: [ ^ false ].
	encoding := TextEncoding named: aLabel ifAbsent: [ ^ false ].
	(mode == #all and: [ encoding canEncode and: [ encoding ~~ TextEncoding utf8 ] ]) ifTrue: [ ^ true ].
	^ self isMissing: aLabel
]

{ #category : 'testing' }
TextZnEncoder class >> isEnabled [
	"Answer whether Zinc finds the encodings of the standard by their labels."

	^ mode isNotNil
]

{ #category : 'testing' }
TextZnEncoder class >> isMissing: aLabel [
	"Answer whether no encoder of Zinc knows the label."

	^ superclass allSubclasses noneSatisfy: [ :each | each ~~ self and: [ each handlesEncoding: aLabel ] ]
]

{ #category : 'accessing' }
TextZnEncoder class >> knownEncodingIdentifiers [
	"Answer the labels to try when Zinc guesses. The encoding `replacement`, which only refuses, is not among them."

	mode ifNil: [ ^ #(  ) ].
	^ (TextEncoding all select: [ :each | each canEncode ]) flatCollect: [ :each |
		  each labels select: [ :label | self handlesEncoding: label ] ]
]

{ #category : 'private' }
TextZnEncoder class >> mode [

	^ mode
]

{ #category : 'private' }
TextZnEncoder class >> mode: aSymbol [
	"nil, #missing or #all, as #disable, #enable and #enableBeforeZinc set it."

	mode := aSymbol
]

{ #category : 'private' }
TextZnEncoder class >> moveToFront [
	"Send the other subclasses behind me. The order of the subclasses means nothing else to Zinc: no other two know the same name."

	(superclass subclasses copyWithout: self) do: [ :each |
			superclass
				removeSubclass: each;
				addSubclass: each ]
]

{ #category : 'instance creation' }
TextZnEncoder class >> newForEncoding: aLabel [

	^ self on: (TextEncoding named: aLabel)
]

{ #category : 'instance creation' }
TextZnEncoder class >> on: aTextEncoding [

	^ self new
		  setEncoding: aTextEncoding;
		  yourself
]

{ #category : 'comparing' }
TextZnEncoder >> = anObject [

	^ super = anObject and: [ encoding == anObject encoding ]
]

{ #category : 'encoding - decoding' }
TextZnEncoder >> backOnStream: aStream [

	(self decoderFor: aStream) moveBackOn: aStream
]

{ #category : 'initialization' }
TextZnEncoder >> beLenient [
	"Put U+FFFD in the place of wrong bytes."

	isStrict := false
]

{ #category : 'configuring' }
TextZnEncoder >> beStrict [

	isStrict := true
]

{ #category : 'private' }
TextZnEncoder >> convertErrorsOf: aBlock [

	^ aBlock
		  on: TextEncodingError
		  do: [ :error | self error: error messageText ]
]

{ #category : 'private' }
TextZnEncoder >> decode: aBlock on: aDecoder [
	"Programs that use Zinc expect its own class of error."

	isStrict
		ifTrue: [ aDecoder beStrict ]
		ifFalse: [ aDecoder beLenient ].
	^ self convertErrorsOf: [ aBlock value: aDecoder ]
]

{ #category : 'convenience' }
TextZnEncoder >> decodeAsCodePoints: aByteArray [

	^ (self decodeBytes: aByteArray) asArray collect: [ :each | each asInteger ]
]

{ #category : 'convenience' }
TextZnEncoder >> decodeBytes: aByteArray [

	^ self decode: [ :decoder | decoder decodeAll: aByteArray ] on: encoding newDecoder
]

{ #category : 'private' }
TextZnEncoder >> decoderFor: aStream [
	"A character can be cut between two reads, so each stream has a decoder. One encoder can serve many streams, in many processes: the one of a server does. The last decoder is kept aside, because a program that reads by character asks for the same one each time."

	| last |
	last := lastDecoder.
	last key == aStream ifTrue: [ ^ last value ].
	^ mutex critical: [
			  | decoder |
			  decoder := decoders at: aStream ifAbsentPut: [ TextZnDecoder on: encoding ].
			  lastDecoder := WeakKeyAssociation key: aStream value: decoder.
			  decoder ]
]

{ #category : 'convenience' }
TextZnEncoder >> encodeCodePoints: codePoints [

	^ self encodeString: (codePoints collect: [ :each | Character value: each ] as: String)
]

{ #category : 'convenience' }
TextZnEncoder >> encodeString: aString [

	^ self convertErrorsOf: [ encoding encode: aString ]
]

{ #category : 'encoding - decoding' }
TextZnEncoder >> encodedByteCountForCodePoint: codePoint [

	^ self encodedByteCountForString: (Character value: codePoint) asString
]

{ #category : 'convenience' }
TextZnEncoder >> encodedByteCountForString: aString [
	"Answer how many bytes a stream gets for the string. See my comment about ISO-2022-JP."

	^ (self convertErrorsOf: [ encoding newEncoder encode: aString ]) size
]

{ #category : 'private' }
TextZnEncoder >> encoderFor: aStream [

	^ mutex critical: [ encoders at: aStream ifAbsentPut: [ encoding newEncoder ] ]
]

{ #category : 'accessing' }
TextZnEncoder >> encoding [

	^ encoding
]

{ #category : 'encoding - decoding' }
TextZnEncoder >> ensureAtBeginOfCodePointOnStream: aStream [

	(self decoderFor: aStream) moveTo: aStream position on: aStream orAfter: false
]

{ #category : 'encoding - decoding' }
TextZnEncoder >> forwardOnStream: aStream [

	self nextCodePointFromStream: aStream
]

{ #category : 'comparing' }
TextZnEncoder >> hash [

	^ super hash bitXor: encoding identityHash
]

{ #category : 'accessing' }
TextZnEncoder >> identifier [

	^ encoding name asLowercase
]

{ #category : 'initialization' }
TextZnEncoder >> initialize [

	super initialize.
	isStrict := true.
	mutex := Mutex new.
	lastDecoder := WeakKeyAssociation new.
	decoders := WeakIdentityKeyDictionary new.
	encoders := WeakIdentityKeyDictionary new
]

{ #category : 'testing' }
TextZnEncoder >> isFixedLength [

	^ encoding isSingleByte
]

{ #category : 'testing' }
TextZnEncoder >> isStrict [

	^ isStrict
]

{ #category : 'convenience' }
TextZnEncoder >> next: count putAll: aString startingAt: offset toStream: aStream [

	| text |
	text := (offset = 1 and: [ count = aString size ])
		        ifTrue: [ aString ]
		        ifFalse: [ aString copyFrom: offset to: offset + count - 1 ].
	aStream nextPutAll: (self convertErrorsOf: [ (self encoderFor: aStream) encode: text ])
]

{ #category : 'encoding - decoding' }
TextZnEncoder >> nextCodePointFromStream: aStream [

	^ (self decode: [ :decoder | decoder nextFrom: aStream ] on: (self decoderFor: aStream)) ifNil: [ self errorIncomplete ]
]

{ #category : 'encoding - decoding' }
TextZnEncoder >> nextPutCodePoint: codePoint toStream: aStream [

	(codePoint < 128 and: [ encoding isASCIICompatible ])
		ifTrue: [ aStream nextPut: codePoint ]
		ifFalse: [
				self
					next: 1
					putAll: (Character value: codePoint) asString
					startingAt: 1
					toStream: aStream ]
]

{ #category : 'convenience' }
TextZnEncoder >> numberOfCharactersFrom: aByteArray [

	^ (self decodeBytes: aByteArray) size
]

{ #category : 'printing' }
TextZnEncoder >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		nextPutAll: encoding name;
		nextPut: $)
]

{ #category : 'convenience' }
TextZnEncoder >> readInto: aString startingAt: offset count: requestedCount fromStream: aStream [
	"Signal ZnByteStringBecameWideString, as the other encoders do, when the string must become a wide one."

	^ self
		  decode: [ :decoder |
				  decoder
					  readInto: aString
					  startingAt: offset
					  count: requestedCount
					  from: aStream ]
		  on: (self decoderFor: aStream)
]

{ #category : 'initialization' }
TextZnEncoder >> setEncoding: aTextEncoding [

	encoding := aTextEncoding
]

{ #category : 'encoding - decoding' }
TextZnEncoder >> skipToBeginOfCodePointOnStream: aStream [

	(self decoderFor: aStream) moveTo: aStream position on: aStream orAfter: true
]
