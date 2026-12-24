"
I am an encoding of one byte for a character, such as windows-1252 or KOI8-R. The first 128 characters are those of ASCII, and an index gives the others.

```smalltalk
(TextEncoding named: 'windows-1252') decode: #[ 53 32 128 ]. ""'5 €'""
```
"
Class {
	#name : 'TextSingleByteEncoding',
	#superclass : 'TextTableEncoding',
	#category : 'Encoding-Core-Encodings',
	#package : 'Encoding-Core',
	#tag : 'Encodings'
}

{ #category : 'tables' }
TextSingleByteEncoding >> index [
	"Answer the code points of the bytes from 128. ISO-8859-8-I has the characters of ISO-8859-8, and differs in the direction of the text on a page."

	^ TextEncodingData indexNamed: (name = 'ISO-8859-8-I'
			   ifTrue: [ 'iso-8859-8' ]
			   ifFalse: [ name asLowercase ])
]

{ #category : 'testing' }
TextSingleByteEncoding >> isSingleByte [

	^ true
]

{ #category : 'tables' }
TextSingleByteEncoding >> makeSingles [

	| result |
	result := super makeSingles.
	self index withIndexDo: [ :codePoint :position | codePoint > 0 ifTrue: [ result at: 128 + position put: codePoint ] ].
	^ result
]

{ #category : 'private' }
TextSingleByteEncoding >> newReader [

	^ TextSingleByteReader singles: self singles
]

{ #category : 'tables' }
TextSingleByteEncoding >> writableDo: aBlock [

	129 to: 256 do: [ :position |
			| codePoint |
			codePoint := self singles at: position.
			codePoint > 0 ifTrue: [ aBlock value: codePoint value: position - 1 ] ]
]
