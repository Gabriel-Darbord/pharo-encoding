"
I am an encoding of the Encoding Standard (https://encoding.spec.whatwg.org): a way to write characters as bytes, and to read them again. The standard has 40 encodings with 228 labels. Ask me for one by any of its labels:

```smalltalk
(TextEncoding named: 'sjis') name. ""'Shift_JIS'""
(TextEncoding named: 'sjis') decode: #[ 147 250 150 123 ]. ""'日本'""
(TextEncoding named: 'latin1') name. ""'windows-1252'""
```

A label that the standard does not have is an error, TextUnknownEncoding.

Reading takes bytes and gives a string. A byte order mark at the start wins over me, as in a browser. #decode: puts the character U+FFFD in place of wrong bytes. #decodeStrictly: signals TextMalformedBytes, which names their place:

```smalltalk
[ (TextEncoding named: 'euc-kr') decodeStrictly: #[ 65 255 ] ]
	on: TextMalformedBytes
	do: [ :error | error messageText ]. ""'EUC-KR: the byte 16rFF at offset 1 is wrong'""
```

Writing takes a string and gives bytes. #encode: signals TextUnencodableCharacter for a character that I do not have. #encodeForHTML: writes a numeric reference in its place:

```smalltalk
((TextEncoding named: 'big5') encodeForHTML: 'aé') asString. ""'a&#233;'""
```

For bytes that arrive in pieces, use #newDecoder and #newEncoder. For files, use #readStreamOn: and #writeStreamOn:. For the query of a URL, use TextPercentEncoder.

My subclasses are the families of encodings. Each makes the readers and the writers of its family. An encoding makes its tables at its first use and keeps them; TextEncoding class>>#releaseTables lets them go.
"
Class {
	#name : 'TextEncoding',
	#superclass : 'Object',
	#instVars : [
		'name',
		'labels'
	],
	#classInstVars : [
		'all',
		'byLabel'
	],
	#category : 'Encoding-Core-Encodings',
	#package : 'Encoding-Core',
	#tag : 'Encodings'
}

{ #category : 'accessing' }
TextEncoding class >> all [
	"Answer the encodings, in the order of the standard."

	^ all ifNil: [
		  all := TextEncodingData encodings collect: [ :each | (self classFor: each first) name: each first labels: each allButFirst ] ]
]

{ #category : 'private' }
TextEncoding class >> byLabel [

	^ byLabel ifNil: [
			  | encodings |
			  encodings := Dictionary new.
			  self all do: [ :encoding | encoding labels do: [ :label | encodings at: label put: encoding ] ].
			  byLabel := encodings ]
]

{ #category : 'private' }
TextEncoding class >> classFor: aName [

	^ TextEncoding allSubclasses detect: [ :each | each encodingNames includes: aName ] ifNone: [ TextSingleByteEncoding ]
]

{ #category : 'private' }
TextEncoding class >> encodingNames [
	"Answer the names of my encodings in the standard. An encoding that no class names is one of a byte for a character."

	^ #(  )
]

{ #category : 'private' }
TextEncoding class >> lowercase: aString [
	"Change the ASCII capitals only: #asLowercase would also change the Kelvin sign to a k."

	^ aString collect: [ :each |
			  (each between: $A and: $Z)
				  ifTrue: [ each asLowercase ]
				  ifFalse: [ each ] ]
]

{ #category : 'accessing' }
TextEncoding class >> marked [
	"Answer the encodings that a byte order mark names: UTF-8, UTF-16BE and UTF-16LE."

	^ #( 'utf-8' 'utf-16be' 'utf-16le' ) collect: [ :label | self named: label ]
]

{ #category : 'accessing' }
TextEncoding class >> markedIn: aByteArray [
	"Answer the encoding that a byte order mark at the start of the bytes names, or nil."

	^ self marked detect: [ :each | aByteArray beginsWith: each byteOrderMark ] ifNone: [ nil ]
]

{ #category : 'instance creation' }
TextEncoding class >> name: aName labels: labels [

	^ self new setName: aName labels: labels
]

{ #category : 'accessing' }
TextEncoding class >> named: aLabel [
	"Answer the encoding that has the label. The case of ASCII letters and the white space around the label do not matter.
	Signal TextUnknownEncoding for a label that the standard does not have."

	^ self named: aLabel ifAbsent: [ (TextUnknownEncoding label: aLabel) signal ]
]

{ #category : 'accessing' }
TextEncoding class >> named: aLabel ifAbsent: aBlock [

	^ self byLabel at: (self normalizeLabel: aLabel) ifAbsent: aBlock
]

{ #category : 'private' }
TextEncoding class >> normalizeLabel: aLabel [

	^ self lowercase: (aLabel trimBoth: [ :each | #( 9 10 12 13 32 ) includes: each asInteger ])
]

{ #category : 'accessing' }
TextEncoding class >> releaseTables [
	"Let the tables of the encodings go. An encoding makes them again when it needs them."

	self all do: [ :each | each releaseTables ]
]

{ #category : 'class initialization' }
TextEncoding class >> reset [
	"Forget the encodings. The next one to be asked for makes them again."

	all := byLabel := nil
]

{ #category : 'accessing' }
TextEncoding class >> utf8 [

	^ self named: 'utf-8'
]

{ #category : 'private' }
TextEncoding >> byteOrderMark [
	"Answer the bytes of the byte order mark that belongs to me. Most encodings have none."

	^ #[  ]
]

{ #category : 'testing' }
TextEncoding >> canEncode [
	"Answer whether the standard writes me. It only reads UTF-16BE, UTF-16LE and replacement."

	^ true
]

{ #category : 'reading' }
TextEncoding >> decode: aByteArray [
	"Answer the text of the bytes, as a browser reads a page: a byte order mark at the start wins over me and is not in the text, and U+FFFD stands where bytes are wrong."

	^ self newDecoder decodeAll: aByteArray
]

{ #category : 'reading' }
TextEncoding >> decodeStrictly: aByteArray [
	"Like #decode:, but signal TextMalformedBytes where bytes are wrong."

	^ self newDecoder
		  beStrict;
		  decodeAll: aByteArray
]

{ #category : 'writing' }
TextEncoding >> encode: aString [
	"Answer the bytes of the text, without a byte order mark. Signal TextUnencodableCharacter for a character that I do not have."

	^ self newEncoder encodeAll: aString
]

{ #category : 'writing' }
TextEncoding >> encodeForHTML: aString [
	"Like #encode:, but write a numeric reference, such as &#233;, for a character that I do not have. A browser does this with the text of a form."

	^ self newEncoder
		  beForHTML;
		  encodeAll: aString
]

{ #category : 'accessing' }
TextEncoding >> encodingWhenNamedInText [
	"Answer the encoding of a page that names me in its own text. The text was readable as ASCII, so it is not UTF-16: the page is then taken for UTF-8."

	^ self
]

{ #category : 'testing' }
TextEncoding >> isASCIICompatible [
	"Answer whether a byte below 128, at the start of a character, is always the ASCII character of the same number."

	^ true
]

{ #category : 'testing' }
TextEncoding >> isSingleByte [
	"Answer whether each character is one byte."

	^ false
]

{ #category : 'accessing' }
TextEncoding >> labels [

	^ labels
]

{ #category : 'accessing' }
TextEncoding >> name [
	"Answer the name that the standard gives me, such as 'Shift_JIS'. In a page, 'name asLowercase' is the usual form."

	^ name
]

{ #category : 'reading' }
TextEncoding >> newDecoder [
	"Answer an object that reads bytes that arrive in pieces."

	^ TextDecoder on: self
]

{ #category : 'writing' }
TextEncoding >> newEncoder [
	"Answer an object that writes text that arrives in pieces. Signal TextNoEncoder when the standard does not write me."

	^ TextEncoder on: self
]

{ #category : 'private' }
TextEncoding >> newReader [

	^ self subclassResponsibility
]

{ #category : 'private' }
TextEncoding >> newWriter [

	^ self subclassResponsibility
]

{ #category : 'writing' }
TextEncoding >> outputEncoding [
	"Answer the encoding to write with, where a page is in my encoding: UTF-8 when the standard does not write me, and me otherwise."

	^ self canEncode
		  ifTrue: [ self ]
		  ifFalse: [ TextEncoding utf8 ]
]

{ #category : 'printing' }
TextEncoding >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		nextPutAll: name;
		nextPut: $)
]

{ #category : 'reading' }
TextEncoding >> readStreamOn: aBinaryStream [
	"Answer a stream of the characters of a stream of bytes."

	^ TextDecodingStream on: aBinaryStream decoder: self newDecoder
]

{ #category : 'accessing' }
TextEncoding >> releaseTables [
	"I have no tables. My subclasses that have some let them go."

	
]

{ #category : 'initialization' }
TextEncoding >> setName: aName labels: anArray [

	name := aName.
	labels := anArray
]

{ #category : 'writing' }
TextEncoding >> writeStreamOn: aBinaryStream [
	"Answer a stream that takes characters, and writes their bytes on a stream of bytes."

	^ TextEncodingStream on: aBinaryStream encoder: self newEncoder
]
