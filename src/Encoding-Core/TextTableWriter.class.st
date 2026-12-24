"
I write the encodings that have tables. ASCII characters are their own bytes, and my table `pages`, which is the one of TextTableEncoding, gives the others.
"
Class {
	#name : 'TextTableWriter',
	#superclass : 'TextWriter',
	#instVars : [
		'pages'
	],
	#category : 'Encoding-Core-Writing',
	#package : 'Encoding-Core',
	#tag : 'Writing'
}

{ #category : 'instance creation' }
TextTableWriter class >> pages: anArray [

	^ self new
		  pages: anArray;
		  yourself
]

{ #category : 'private' }
TextTableWriter >> numberOf: aCodePoint [
	"Answer the number that the bytes of the character make, or 0."

	aCodePoint > 16r2FFFF ifTrue: [ ^ 0 ].
	^ (pages at: (aCodePoint bitShift: -8) + 1) at: (aCodePoint bitAnd: 255) + 1
]

{ #category : 'accessing' }
TextTableWriter >> pages: anArray [

	pages := anArray
]

{ #category : 'writing' }
TextTableWriter >> writeCharacters [

	| codePoint number |
	[ index <= stop and: [ count < limit ] ] whileTrue: [
			codePoint := (text at: index) asInteger.
			codePoint < 128
				ifTrue: [ self put: codePoint ]
				ifFalse: [
						number := self numberOf: codePoint.
						number > 255
							ifTrue: [ self putPair: number ]
							ifFalse: [
									number > 0
										ifTrue: [ self put: number ]
										ifFalse: [ (self writeRare: codePoint) ifFalse: [ ^ self ] ] ] ].
			index := index + 1 ]
]

{ #category : 'writing' }
TextTableWriter >> writeRare: aCodePoint [
	"Write a character that the table does not have. Answer whether the writing goes on."

	^ self unencodable: aCodePoint
]
