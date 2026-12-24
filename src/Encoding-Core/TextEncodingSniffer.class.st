"
I find the encoding that some bytes say they have. I look where a browser looks, in the same order:

1. a byte order mark at the start of the bytes;
2. the `charset` of the header Content-Type, when there is one;
3. for HTML, a `meta` element in the first 1024 bytes, or an XML declaration at the start.

```smalltalk
| sniffer |
sniffer := TextEncodingSniffer
	           bytes: '<meta charset=sjis><p>' asByteArray
	           contentType: 'text/html'.
sniffer encoding name. ""'Shift_JIS'""
sniffer origin. ""#meta""
```

#encoding answers nil when nothing says what the encoding is. I do not guess it from the characters: the program must then choose. For an old page, a browser often takes windows-1252:

```smalltalk
| bytes encoding |
bytes := '<p>Hello' asByteArray.
encoding := (TextEncodingSniffer bytes: bytes contentType: 'text/html') encoding ifNil: [ TextEncoding named: 'windows-1252' ].
encoding decode: bytes. ""'<p>Hello'""
```

A label that the standard does not have counts as no label. Bytes that are not HTML, by their type, are not searched for a `meta` element. Without a type, they are.
"
Class {
	#name : 'TextEncodingSniffer',
	#superclass : 'Object',
	#instVars : [
		'bytes',
		'contentType',
		'encoding',
		'origin'
	],
	#category : 'Encoding-Core-Finding',
	#package : 'Encoding-Core',
	#tag : 'Finding'
}

{ #category : 'instance creation' }
TextEncodingSniffer class >> bytes: aByteArray [

	^ self bytes: aByteArray contentType: nil
]

{ #category : 'instance creation' }
TextEncodingSniffer class >> bytes: aByteArray contentType: aStringOrNil [
	"The type is the value of the header Content-Type. It is nil when there is no header, as for a file."

	^ self new
		  setBytes: aByteArray contentType: aStringOrNil;
		  yourself
]

{ #category : 'finding' }
TextEncodingSniffer class >> encodingInContentType: aString [
	"Answer the encoding that the parameter `charset` of a header Content-Type names, or nil."

	^ (self parametersOf: aString)
		  at: 'charset'
		  ifPresent: [ :label | TextEncoding named: label ifAbsent: [ nil ] ]
		  ifAbsent: [ nil ]
]

{ #category : 'finding' }
TextEncodingSniffer class >> encodingInMetaContent: aString [
	"Answer the encoding that the attribute `content` of a meta element names, or nil. This is not the syntax of the header: `charset` can stand anywhere, and nothing escapes a quote."

	| stream |
	stream := (TextEncoding lowercase: aString) readStream.
	[ stream match: 'charset' ] whileTrue: [
			self skipSpacesOf: stream.
			(stream peekFor: $=) ifTrue: [
					self skipSpacesOf: stream.
					^ (self metaLabelFrom: stream) ifNotNil: [ :label | TextEncoding named: label ifAbsent: [ nil ] ] ] ].
	^ nil
]

{ #category : 'private' }
TextEncodingSniffer class >> isSpace: aCharacter [

	^ #( 9 10 12 13 32 ) includes: aCharacter asInteger
]

{ #category : 'private' }
TextEncodingSniffer class >> isToken: aString [
	"Answer whether HTTP allows the string as a name."

	^ aString isNotEmpty and: [
		  aString allSatisfy: [ :each | each asInteger < 128 and: [ each isAlphaNumeric or: [ '!#$%&''*+-.^_`|~' includes: each ] ] ] ]
]

{ #category : 'private' }
TextEncodingSniffer class >> metaLabelFrom: aStream [
	"Answer the label up to the closing quote, or to a space or a semicolon when there is no quote. Answer nil when the quote is not closed."

	| quote rest |
	aStream atEnd ifTrue: [ ^ nil ].
	quote := aStream peek.
	(quote = $" or: [ quote = $' ]) ifFalse: [
			^ String streamContents: [ :out |
				  [ aStream atEnd or: [ aStream peek = $; or: [ self isSpace: aStream peek ] ] ] whileFalse: [ out nextPut: aStream next ] ] ].
	aStream next.
	rest := aStream upToEnd.
	^ (rest includes: quote)
		  ifTrue: [ rest copyUpTo: quote ]
		  ifFalse: [ nil ]
]

{ #category : 'private' }
TextEncodingSniffer class >> parameterValueFrom: aStream [
	"Answer nil for an empty value without quotes."

	| value |
	(aStream peekFor: $") ifFalse: [
			value := (self read: aStream until: ';') trimRight: [ :each | self isSpace: each ].
			^ value ifNotEmpty: [ value ] ifEmpty: [ nil ] ].
	^ String streamContents: [ :out |
			  [ aStream atEnd or: [ aStream peekFor: $" ] ] whileFalse: [
					  | character |
					  character := aStream next.
					  out nextPut: (character = $\
							   ifTrue: [ aStream next ifNil: [ character ] ]
							   ifFalse: [ character ]) ] ]
]

{ #category : 'finding' }
TextEncodingSniffer class >> parametersOf: aString [
	"Answer the parameters of a media type, by the rules of the MIME Sniffing Standard. A string without a type has none."

	| parameters stream type |
	parameters := Dictionary new.
	stream := aString readStream.
	type := (stream upTo: $;) trimBoth: [ :each | self isSpace: each ].
	((type occurrencesOf: $/) = 1 and: [ (type splitOn: $/) allSatisfy: [ :part | self isToken: part ] ]) ifFalse: [ ^ parameters ].
	[ stream atEnd ] whileFalse: [
			| parameter value |
			self skipSpacesOf: stream.
			parameter := TextEncoding lowercase: (self read: stream until: ';=').
			(stream peekFor: $=) ifTrue: [
					value := self parameterValueFrom: stream.
					((self isToken: parameter) and: [ value isNotNil ]) ifTrue: [ parameters at: parameter ifAbsentPut: [ value ] ] ].
			stream upTo: $; ].
	^ parameters
]

{ #category : 'private' }
TextEncodingSniffer class >> read: aStream until: delimiters [
	"The delimiter stays in the stream."

	^ String streamContents: [ :out |
		  [ aStream atEnd or: [ delimiters includes: aStream peek ] ] whileFalse: [ out nextPut: aStream next ] ]
]

{ #category : 'private' }
TextEncodingSniffer class >> skipSpacesOf: aStream [

	[ aStream atEnd not and: [ self isSpace: aStream peek ] ] whileTrue: [ aStream next ]
]

{ #category : 'finding' }
TextEncodingSniffer >> canBeHTML [

	| type |
	type := (contentType copyUpTo: $;) trimBoth asLowercase.
	^ type isEmpty or: [ type = 'text/html' ]
]

{ #category : 'accessing' }
TextEncodingSniffer >> encoding [
	"Answer the encoding, or nil when nothing says what it is."

	^ encoding
]

{ #category : 'finding' }
TextEncodingSniffer >> find [

	self take: (TextEncoding markedIn: bytes) from: #byteOrderMark.
	encoding ifNil: [ self take: (self class encodingInContentType: contentType) from: #contentType ].
	(encoding isNil and: [ self canBeHTML ]) ifTrue: [ self findInHTML ]
]

{ #category : 'finding' }
TextEncodingSniffer >> findInHTML [
	"1024 bytes are what the HTML Standard asks authors to put the element in, and what browsers wait for."

	| prescan |
	prescan := TextHTMLPrescan on: (bytes first: (bytes size min: 1024)).
	self take: prescan encodingInMarkup from: #meta.
	encoding ifNil: [ self take: prescan encodingInXMLDeclaration from: #xmlDeclaration ]
]

{ #category : 'accessing' }
TextEncodingSniffer >> origin [
	"Answer what named the encoding: #byteOrderMark, #contentType, #meta or #xmlDeclaration. Answer nil when nothing did."

	^ origin
]

{ #category : 'initialization' }
TextEncodingSniffer >> setBytes: aByteArray contentType: aStringOrNil [

	bytes := aByteArray.
	contentType := aStringOrNil ifNil: [ '' ].
	self find
]

{ #category : 'private' }
TextEncodingSniffer >> take: anEncodingOrNil from: aSymbol [

	anEncodingOrNil ifNil: [ ^ self ].
	encoding := anEncodingOrNil.
	origin := aSymbol
]
