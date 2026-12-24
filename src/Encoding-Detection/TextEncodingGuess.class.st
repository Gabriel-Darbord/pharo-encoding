"
I am the answer of a TextEncodingGuesser: the candidates, the most likely first.

```smalltalk
| guess |
guess := TextEncodingGuesser guess: #[ 147 250 150 123 140 234 130 197 130 183 ].
guess encoding name. ""'Shift_JIS'""
guess best language. ""'ja'""
```

I have no candidate when the bytes are not text, or when they are text in an encoding that this project does not have. #isText tells the two apart. #otherEncodingName names the encoding when it is known, as for UTF-32:

```smalltalk
| guess |
guess := TextEncodingGuesser guess: #[ 0 0 0 72 0 0 0 105 ].
guess encoding. ""nil""
guess isText. ""true""
guess otherEncodingName. ""'UTF-32BE'""
```
"
Class {
	#name : 'TextEncodingGuess',
	#superclass : 'Object',
	#instVars : [
		'candidates',
		'isText',
		'otherEncodingName',
		'bytesRead',
		'isWhole',
		'otherConfidence'
	],
	#category : 'Encoding-Detection-Guessing',
	#package : 'Encoding-Detection',
	#tag : 'Guessing'
}

{ #category : 'instance creation' }
TextEncodingGuess class >> candidates: aCollection [

	^ self new
		  candidates: aCollection;
		  yourself
]

{ #category : 'instance creation' }
TextEncodingGuess class >> candidates: aCollection otherConfidence: aNumber [
	"The number says how likely it is that the text is in another encoding."

	^ self new
		  candidates: aCollection;
		  otherConfidence: aNumber;
		  yourself
]

{ #category : 'instance creation' }
TextEncodingGuess class >> encoding: aTextEncoding confidence: aNumber [

	^ self candidates: { (TextEncodingCandidate encodings: { aTextEncoding } confidence: aNumber language: nil) }
]

{ #category : 'instance creation' }
TextEncodingGuess class >> notText [

	^ self new
		  beNotText;
		  yourself
]

{ #category : 'instance creation' }
TextEncodingGuess class >> otherEncodingNamed: aStringOrNil [
	"Answer a guess for text in an encoding that the standard does not have, or does not read."

	^ self new
		  otherEncodingName: aStringOrNil;
		  yourself
]

{ #category : 'initialization' }
TextEncodingGuess >> beNotText [

	isText := false
]

{ #category : 'accessing' }
TextEncodingGuess >> best [
	"Answer the most likely candidate. Answer nil when there is none, or when it is more likely that the text is in none of the encodings of this project."

	^ (candidates isEmpty or: [ candidates first confidence < otherConfidence ])
		  ifTrue: [ nil ]
		  ifFalse: [ candidates first ]
]

{ #category : 'accessing' }
TextEncodingGuess >> bytesRead [
	"Answer how many bytes were read to find the answer."

	^ bytesRead
]

{ #category : 'accessing' }
TextEncodingGuess >> candidates [
	"Answer the ways to read the bytes, the most likely first. Two candidates never read the same text."

	^ candidates
]

{ #category : 'initialization' }
TextEncodingGuess >> candidates: aCollection [

	candidates := aCollection
]

{ #category : 'accessing' }
TextEncodingGuess >> confidence [
	"Answer the confidence of the best candidate, or 0 when there is none."

	^ self best ifNil: [ 0 ] ifNotNil: [ :candidate | candidate confidence ]
]

{ #category : 'accessing' }
TextEncodingGuess >> encoding [
	"Answer the most likely encoding, or nil when there is none."

	^ self best ifNotNil: [ :candidate | candidate encoding ]
]

{ #category : 'initialization' }
TextEncodingGuess >> initialize [

	super initialize.
	candidates := #(  ).
	otherConfidence := 0.
	isText := true.
	isWhole := true.
	bytesRead := 0
]

{ #category : 'testing' }
TextEncodingGuess >> isText [
	"Answer false when the bytes are data of another kind, such as a picture."

	^ isText
]

{ #category : 'testing' }
TextEncodingGuess >> isWhole [
	"Answer whether all the bytes were read. When not, the answer was certain before the end."

	^ isWhole
]

{ #category : 'accessing' }
TextEncodingGuess >> language [
	"Answer the language of the best candidate, or nil when it is not known."

	^ self best ifNotNil: [ :candidate | candidate language ]
]

{ #category : 'accessing' }
TextEncodingGuess >> otherConfidence [
	"Answer a number between 0 and 1: how likely it is that the text is in none of the encodings of this project."

	^ otherConfidence
]

{ #category : 'initialization' }
TextEncodingGuess >> otherConfidence: aNumber [

	otherConfidence := aNumber
]

{ #category : 'accessing' }
TextEncodingGuess >> otherEncodingName [
	"Answer the name of the encoding when it is known and this project does not have it, and nil otherwise."

	^ otherEncodingName
]

{ #category : 'initialization' }
TextEncodingGuess >> otherEncodingName: aStringOrNil [

	otherEncodingName := aStringOrNil
]

{ #category : 'printing' }
TextEncodingGuess >> printOn: aStream [

	super printOn: aStream.
	aStream nextPut: $(.
	self best ifNil: [
			aStream nextPutAll: (isText
					 ifTrue: [ otherEncodingName ifNil: [ 'unknown encoding' ] ]
					 ifFalse: [ 'not text' ]).
			candidates ifNotEmpty: [ aStream nextPutAll: ', or ' ] ].
	candidates do: [ :each | each printOn: aStream ] separatedBy: [ aStream space ].
	aStream nextPut: $)
]

{ #category : 'initialization' }
TextEncodingGuess >> takeSizeFrom: aSample [

	bytesRead := aSample bytesRead.
	isWhole := aSample isWhole
]
