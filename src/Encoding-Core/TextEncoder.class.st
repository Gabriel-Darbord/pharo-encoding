"
I write text that arrives in pieces, and answer bytes.

```smalltalk
| encoder |
encoder := (TextEncoding named: 'iso-2022-jp') newEncoder.
encoder encode: '日'. ""#[ 27 36 66 70 124 ]""
encoder encode: '本'. ""#[ 75 92 ]""
encoder finish ""#[ 27 40 66 ], which goes back to ASCII""
```

#finish answers the bytes that end the text, and makes me ready for another. Only ISO-2022-JP has such bytes, but a program should not count on that. #encodeAll: writes a whole text at once.

For a character that the encoding does not have, I signal TextUnencodableCharacter. After #beForHTML, I write a numeric reference, such as &#233;, in its place.
"
Class {
	#name : 'TextEncoder',
	#superclass : 'Object',
	#instVars : [
		'encoding',
		'isForHTML',
		'writer',
		'position'
	],
	#category : 'Encoding-Core-Writing',
	#package : 'Encoding-Core',
	#tag : 'Writing'
}

{ #category : 'instance creation' }
TextEncoder class >> on: aTextEncoding [

	^ self new
		  setEncoding: aTextEncoding;
		  yourself
]

{ #category : 'configuring' }
TextEncoder >> beForHTML [
	"Write a numeric reference in the place of a character that the encoding does not have."

	isForHTML := true
]

{ #category : 'encoding' }
TextEncoder >> encode: aString [
	"Answer the bytes of this text, which follows the texts before it. More may follow."

	aString isString ifFalse: [ self error: 'I write text, and this is not a string' ].
	^ [
		  | pieces |
		  pieces := OrderedCollection new.
		  writer input: aString.
		  self writeOn: pieces nested: false.
		  position := position + aString size.
		  self join: pieces ] ifCurtailed: [ self reset ]
]

{ #category : 'encoding' }
TextEncoder >> encodeAll: aString [
	"Answer the bytes of the text that ends with this one."

	| bytes end |
	bytes := self encode: aString.
	end := self finish.
	^ end isEmpty
		  ifTrue: [ bytes ]
		  ifFalse: [ bytes , end ]
]

{ #category : 'accessing' }
TextEncoder >> encoding [

	^ encoding
]

{ #category : 'encoding' }
TextEncoder >> finish [
	"The text ends here. Answer the bytes that end it, which may be none."

	| bytes |
	writer finish.
	bytes := writer takeBytes.
	self reset.
	^ bytes
]

{ #category : 'initialization' }
TextEncoder >> initialize [

	super initialize.
	isForHTML := false
]

{ #category : 'private' }
TextEncoder >> join: pieces [

	| result position |
	pieces size = 1 ifTrue: [ ^ pieces first ].
	result := ByteArray new: (pieces sumNumbers: [ :each | each size ]).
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

{ #category : 'private' }
TextEncoder >> passUnencodable: codePoint on: pieces nested: isNested [
	"A text that a handler gives in the place of a character may have characters that cannot be written either. Those are left out when the handler resumes again, so that this always ends."

	| substitute |
	substitute := isForHTML
		              ifTrue: [ '&#' , codePoint printString , ';' ]
		              ifFalse: [
				              (TextUnencodableCharacter
					               encoding: encoding
					               position: position + (isNested
							                ifTrue: [ 0 ]
							                ifFalse: [ writer index ])
					               codePoint: codePoint) signal ].
	(isNested or: [ substitute isNil ]) ifTrue: [ ^ writer skipUnencodable ].
	writer substitute: substitute asString do: [ self writeOn: pieces nested: true ]
]

{ #category : 'initialization' }
TextEncoder >> reset [
	"Begin a new text."

	writer := encoding newWriter.
	position := 0
]

{ #category : 'initialization' }
TextEncoder >> setEncoding: aTextEncoding [

	encoding := aTextEncoding.
	self reset
]

{ #category : 'private' }
TextEncoder >> writeOn: pieces nested: isNested [

	[ writer isDone ] whileFalse: [
			encoding isASCIICompatible ifTrue: [ writer skipASCII ifNotNil: [ :ascii | pieces add: ascii ] ].
			writer run.
			writer hasOutput ifTrue: [ pieces add: writer takeBytes ].
			writer unencodable ifNotNil: [ :codePoint | self passUnencodable: codePoint on: pieces nested: isNested ] ]
]
