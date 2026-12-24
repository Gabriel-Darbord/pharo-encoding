"
I am the error of bytes that must be read as text, when a TextEncodingGuesser finds no encoding for them: they are not text, or their encoding is not one of this project. My guess says which.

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
	"Answer the TextEncodingGuess without an encoding."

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
				  ifFalse: [ 'The bytes are not text' ]
				  ifTrue: [
						  guess otherEncodingName
							  ifNil: [ 'No encoding makes a usual text of the bytes' ]
							  ifNotNil: [ :name | 'This project does not read the encoding of the bytes: {1}' format: { name } ] ] ]
]
