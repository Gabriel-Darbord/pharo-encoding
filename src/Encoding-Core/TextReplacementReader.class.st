"
I read the encoding replacement: the first byte is wrong, and I leave the others out.
"
Class {
	#name : 'TextReplacementReader',
	#superclass : 'TextReader',
	#instVars : [
		'isDone'
	],
	#category : 'Encoding-Core-Reading',
	#package : 'Encoding-Core',
	#tag : 'Reading'
}

{ #category : 'initialization' }
TextReplacementReader >> initialize [

	super initialize.
	isDone := false
]

{ #category : 'reading' }
TextReplacementReader >> readCharacters [

	index > stop ifTrue: [ ^ self ].
	isDone ifTrue: [
			index := stop + 1.
			^ self ].
	isDone := true.
	self wrong: 1
]
