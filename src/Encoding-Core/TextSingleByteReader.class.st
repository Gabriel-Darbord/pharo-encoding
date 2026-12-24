"
I read encodings of one byte for a character. My table `singles` is the one of TextTableEncoding.
"
Class {
	#name : 'TextSingleByteReader',
	#superclass : 'TextReader',
	#instVars : [
		'singles'
	],
	#category : 'Encoding-Core-Reading',
	#package : 'Encoding-Core',
	#tag : 'Reading'
}

{ #category : 'instance creation' }
TextSingleByteReader class >> singles: anArray [

	^ self new
		  singles: anArray;
		  yourself
]

{ #category : 'reading' }
TextSingleByteReader >> readCharacters [

	| codePoint |
	[ index <= stop and: [ count < limit ] ] whileTrue: [
			codePoint := singles at: (bytes at: index) + 1.
			codePoint < 0 ifTrue: [ ^ self wrong: 1 ].
			count := count + 1.
			output wordAt: count put: codePoint.
			index := index + 1 ]
]

{ #category : 'accessing' }
TextSingleByteReader >> singles: anArray [

	singles := anArray
]
