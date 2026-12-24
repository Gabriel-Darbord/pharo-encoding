"
I search the first bytes of an HTML page for its encoding. I follow the steps of the HTML Standard (""prescan a byte stream to determine its encoding"", https://html.spec.whatwg.org/multipage/parsing.html), and my methods are in their order. TextEncodingSniffer is the object to use.

I am not a parser of HTML. I know comments, tags and attributes well enough to skip them, and I read the attributes `charset`, `http-equiv` and `content` of `meta` elements. When I am at the end of the bytes, I look for an XML declaration at their start.

`position` is the index of the next byte. #byte signals the end of the bytes by the block `outOfBytes`, because the standard stops its steps at any place where the bytes end.
"
Class {
	#name : 'TextHTMLPrescan',
	#superclass : 'Object',
	#instVars : [
		'bytes',
		'position',
		'outOfBytes'
	],
	#category : 'Encoding-Core-Finding',
	#package : 'Encoding-Core',
	#tag : 'Finding'
}

{ #category : 'instance creation' }
TextHTMLPrescan class >> on: aByteArray [

	^ self new
		  setBytes: aByteArray;
		  yourself
]

{ #category : 'private' }
TextHTMLPrescan >> byte [

	^ bytes at: position ifAbsent: outOfBytes
]

{ #category : 'reading' }
TextHTMLPrescan >> encodingInMarkup [
	"Answer the encoding that a meta element names, or nil when the bytes end before one does."

	position := 1.
	outOfBytes := [ ^ nil ].
	(self isAt: #[ 16r3C 0 16r3F 0 16r78 0 ]) ifTrue: [ ^ TextEncoding named: 'utf-16le' ].
	(self isAt: #[ 0 16r3C 0 16r3F 0 16r78 ]) ifTrue: [ ^ TextEncoding named: 'utf-16be' ].
	[ true ] whileTrue: [
			self readMarkup ifNotNil: [ :encoding | ^ encoding ].
			position := position + 1 ]
]

{ #category : 'reading' }
TextHTMLPrescan >> encodingInXMLDeclaration [
	"Answer the encoding of an XML declaration at the start of the bytes, or nil."

	| end quote start label |
	position := 1.
	outOfBytes := [ ^ nil ].
	(self isAt: '<?xml' asByteArray) ifFalse: [ ^ nil ].
	end := bytes indexOf: 16r3E ifAbsent: [ ^ nil ].
	position := (bytes copyFrom: 1 to: end - 1) indexOfSubCollection: 'encoding' asByteArray startingAt: 1.
	position = 0 ifTrue: [ ^ nil ].
	position := position + 8.
	self skipControls.
	self byte = 16r3D ifFalse: [ ^ nil ].
	position := position + 1.
	self skipControls.
	quote := self byte.
	(#[ 16r22 16r27 ] includes: quote) ifFalse: [ ^ nil ].
	start := position + 1.
	end := bytes indexOf: quote startingAt: start ifAbsent: [ ^ nil ].
	label := (bytes copyFrom: start to: end - 1) asString.
	(label anySatisfy: [ :each | each asInteger <= 32 ]) ifTrue: [ ^ nil ].
	^ (TextEncoding named: label ifAbsent: [ ^ nil ]) encodingWhenNamedInText
]

{ #category : 'private' }
TextHTMLPrescan >> isAt: aByteArray [

	^ position + aByteArray size - 1 <= bytes size and: [
		  (1 to: aByteArray size) allSatisfy: [ :index | (bytes at: position + index - 1) = (aByteArray at: index) ] ]
]

{ #category : 'testing' }
TextHTMLPrescan >> isAtMeta [
	"Answer whether these are the bytes of `<meta` in any case, and a space or a slash."

	| name |
	position + 5 > bytes size ifTrue: [ ^ false ].
	name := (bytes copyFrom: position to: position + 4) collect: [ :each | (self lowercaseCharacter: each) asInteger ].
	^ name = '<meta' asByteArray and: [
			  | next |
			  next := bytes at: position + 5.
			  next = 16r2F or: [ self isSpace: next ] ]
]

{ #category : 'testing' }
TextHTMLPrescan >> isAtTag [
	"Answer whether a letter follows `<` or `</`."

	| index |
	index := position + 1.
	(bytes at: index ifAbsent: outOfBytes) = 16r2F ifTrue: [ index := index + 1 ].
	^ (self lowercaseCharacter: (bytes at: index ifAbsent: outOfBytes)) between: $a and: $z
]

{ #category : 'private' }
TextHTMLPrescan >> isSpace: aByte [

	^ #[ 9 10 12 13 32 ] includes: aByte
]

{ #category : 'private' }
TextHTMLPrescan >> lowercaseCharacter: aByte [

	^ Character value: ((aByte between: 16r41 and: 16r5A)
			   ifTrue: [ aByte + 32 ]
			   ifFalse: [ aByte ])
]

{ #category : 'reading' }
TextHTMLPrescan >> nextAttribute [
	"Answer the name and the value of the next attribute, in lowercase, or nil when the tag has no more."

	| name |
	[ self byte = 16r2F or: [ self isSpace: self byte ] ] whileTrue: [ position := position + 1 ].
	self byte = 16r3E ifTrue: [ ^ nil ].
	name := String streamContents: [ :out |
			        [
			        (#[ 16r2F 16r3E ] includes: self byte) or: [
				        (self isSpace: self byte) or: [ self byte = 16r3D and: [ out position > 0 ] ] ] ] whileFalse: [
					        out nextPut: (self lowercaseCharacter: self byte).
					        position := position + 1 ] ].
	self skipSpaces.
	self byte = 16r3D ifFalse: [ ^ name -> '' ].
	position := position + 1.
	self skipSpaces.
	^ name -> self nextValue
]

{ #category : 'reading' }
TextHTMLPrescan >> nextValue [

	| quote |
	quote := self byte.
	^ (#[ 16r22 16r27 ] includes: quote)
		  ifTrue: [
				  | value |
				  position := position + 1.
				  value := self textUntil: [ :byte | byte = quote ].
				  position := position + 1.
				  value ]
		  ifFalse: [ self textUntil: [ :byte | byte = 16r3E or: [ self isSpace: byte ] ] ]
]

{ #category : 'reading' }
TextHTMLPrescan >> readMarkup [
	"Read what begins at this byte, to its last byte. Answer the encoding that it names, or nil."

	self byte = 16r3C ifFalse: [ ^ nil ].
	(self isAt: '<!--' asByteArray) ifTrue: [ ^ self skipComment ].
	self isAtMeta ifTrue: [ ^ self readMeta ].
	self isAtTag ifTrue: [ ^ self skipTag ].
	('!/?' includes: (bytes at: position + 1 ifAbsent: outOfBytes) asCharacter) ifTrue: [ self skipTo: [ :byte | byte = 16r3E ] ].
	^ nil
]

{ #category : 'reading' }
TextHTMLPrescan >> readMeta [
	"Answer the encoding of the attributes, or nil. The attribute `content` counts only beside `http-equiv=content-type`. `charset` wins over it, also when its label is unknown."

	| names hasPragma needsPragma encoding attribute |
	position := position + 5.
	names := Set new.
	hasPragma := false.
	[ (attribute := self nextAttribute) isNotNil ] whileTrue: [
			| name value |
			name := attribute key.
			value := attribute value.
			(names includes: name) ifFalse: [
					names add: name.
					(name = 'http-equiv' and: [ value = 'content-type' ]) ifTrue: [ hasPragma := true ].
					(name = 'content' and: [ needsPragma isNil ]) ifTrue: [
							(TextEncodingSniffer encodingInMetaContent: value) ifNotNil: [ :found |
									encoding := found.
									needsPragma := true ] ].
					name = 'charset' ifTrue: [
							encoding := TextEncoding named: value ifAbsent: [ nil ].
							needsPragma := false ] ] ].
	(encoding isNil or: [ needsPragma and: [ hasPragma not ] ]) ifTrue: [ ^ nil ].
	encoding name = 'x-user-defined' ifTrue: [ ^ TextEncoding named: 'windows-1252' ].
	^ encoding encodingWhenNamedInText
]

{ #category : 'initialization' }
TextHTMLPrescan >> setBytes: aByteArray [

	bytes := aByteArray.
	position := 1
]

{ #category : 'reading' }
TextHTMLPrescan >> skipComment [
	"Go to the end of the comment. `<!-->` is a whole one."

	position := position + 4.
	[ self byte = 16r3E and: [ (bytes at: position - 1) = 16r2D and: [ (bytes at: position - 2) = 16r2D ] ] ] whileFalse: [
		position := position + 1 ].
	^ nil
]

{ #category : 'private' }
TextHTMLPrescan >> skipControls [

	[ self byte <= 32 ] whileTrue: [ position := position + 1 ]
]

{ #category : 'private' }
TextHTMLPrescan >> skipSpaces [

	[ self isSpace: self byte ] whileTrue: [ position := position + 1 ]
]

{ #category : 'reading' }
TextHTMLPrescan >> skipTag [

	self skipTo: [ :byte | byte = 16r3E or: [ self isSpace: byte ] ].
	[ self nextAttribute isNotNil ] whileTrue.
	^ nil
]

{ #category : 'reading' }
TextHTMLPrescan >> skipTo: aBlock [

	[ aBlock value: self byte ] whileFalse: [ position := position + 1 ]
]

{ #category : 'private' }
TextHTMLPrescan >> textUntil: aBlock [

	^ String streamContents: [ :out |
			  [ aBlock value: self byte ] whileFalse: [
					  out nextPut: (self lowercaseCharacter: self byte).
					  position := position + 1 ] ]
]
