"
I am the error of bytes that must be read as text, when a TextEncodingGuesser finds no encoding for them. They are not text, or their encoding is not one of this project, or the best candidate is not sure enough. My guess says which.

```smalltalk
[ TextEncodingGuesser new decode: #[ 0 0 0 72 0 0 0 105 ] ]
	on: TextEncodingNotGuessed
	do: [ :error | error guess otherEncodingName ]. ""'UTF-32BE'""
```
"
Class {
	#name : 'TextEncodingNotGuessed',
	#superclass : 'TextEncodingError',
	#instVars : [
		'guess'
	],
	#category : 'Encoding-Detection-Guessing',
	#package : 'Encoding-Detection',
	#tag : 'Guessing'
}

{ #category : 'accessing' }
TextEncodingNotGuessed >> guess [
	"Answer the TextEncodingGuess that has no encoding, or not a sure one."

	^ guess
]

{ #category : 'initialization' }
TextEncodingNotGuessed >> guess: aTextEncodingGuess [

	guess := aTextEncodingGuess
]

{ #category : 'accessing' }
TextEncodingNotGuessed >> messageText [

	^ messageText ifNil: [
			  guess isText
				  ifTrue: [ self messageTextOfDoubt ]
				  ifFalse: [ 'The bytes are not text' ] ]
]

{ #category : 'private' }
TextEncodingNotGuessed >> messageTextOfDoubt [

	guess otherEncodingName ifNotNil: [ :name | ^ 'This project does not read the encoding of the bytes: {1}' format: { name } ].
	guess encoding ifNil: [ ^ 'No encoding makes a usual text of the bytes' ].
	^ 'The best guess is {1}, but its confidence is only {2}' format: {
			  guess encoding name.
			  (guess confidence printShowingDecimalPlaces: 2) }
]
