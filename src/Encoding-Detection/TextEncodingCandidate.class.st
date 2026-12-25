"
I am one way to read some bytes: an encoding, how sure it is, and the language of the text when it is known. A TextEncodingGuess has a list of me.

Several encodings can read the same text in the bytes. Then I have them all, and I am a tie: nothing in the bytes says which one the author had. #encoding answers the one that is used most.

```smalltalk
| candidate |
candidate := TextEncodingCandidate encodings: { (TextEncoding named: 'windows-1252'). (TextEncoding named: 'iso-8859-15') } confidence: 0.8 language: 'fr'.
candidate encoding name. ""'windows-1252'""
candidate isTie. ""true""
candidate confidence. ""0.8""
```

The confidence is between 0 and 1. It says how likely it is that the text is right, so a tie does not lower it.
"
Class {
	#name : 'TextEncodingCandidate',
	#superclass : 'Object',
	#instVars : [
		'encodings',
		'confidence',
		'language'
	],
	#category : 'Encoding-Detection-Guessing',
	#package : 'Encoding-Detection',
	#tag : 'Guessing'
}

{ #category : 'instance creation' }
TextEncodingCandidate class >> encodings: encodings confidence: aNumber language: aStringOrNil [
	"The first encoding is the one to prefer."

	^ self new
		  setEncodings: encodings confidence: aNumber language: aStringOrNil;
		  yourself
]

{ #category : 'accessing' }
TextEncodingCandidate >> confidence [
	"Answer a number between 0 and 1: how likely it is that my encoding reads the right text."

	^ confidence
]

{ #category : 'accessing' }
TextEncodingCandidate >> encoding [
	"Answer the encoding to read the bytes with."

	^ encodings first
]

{ #category : 'accessing' }
TextEncodingCandidate >> encodings [
	"Answer all the encodings that read the same text in the bytes, the one to prefer first."

	^ encodings
]

{ #category : 'testing' }
TextEncodingCandidate >> isTie [
	"Answer whether several encodings read the same text in the bytes."

	^ encodings size > 1
]

{ #category : 'accessing' }
TextEncodingCandidate >> language [
	"Answer the code of the language in ISO 639-1, such as 'fr', or nil when it is not known."

	^ language
]

{ #category : 'printing' }
TextEncodingCandidate >> printOn: aStream [
	"All encodings read plain ASCII, so a tie can be long: write the first three."

	super printOn: aStream.
	aStream nextPut: $(.
	(encodings first: (encodings size min: 3))
		do: [ :each | aStream nextPutAll: each name ]
		separatedBy: [ aStream nextPutAll: ' = ' ].
	encodings size > 3 ifTrue: [
			aStream
				nextPutAll: ' and ';
				print: encodings size - 3;
				nextPutAll: ' more' ].
	aStream nextPutAll: ', '.
	confidence printOn: aStream showingDecimalPlaces: 2.
	language ifNotNil: [
			aStream
				nextPutAll: ', ';
				nextPutAll: language ].
	aStream nextPut: $)
]

{ #category : 'initialization' }
TextEncodingCandidate >> setEncodings: aCollection confidence: aNumber language: aStringOrNil [

	encodings := aCollection.
	confidence := aNumber.
	language := aStringOrNil
]
