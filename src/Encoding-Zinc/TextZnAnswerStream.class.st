"
I am the text of an answer, while the server sends it. TextZnClientEncoding>>#read:do: gives me to its block:

```smalltalk
| client |
client := ZnClient new.
(TextZnClientEncoding on: client) read: [ client get: 'http://www.example.com/' ] do: [ :text |
	text linesDo: [ :line | Transcript show: line; cr ] ]
```

I answer a character as soon as its last byte is there. I hold one block of bytes, whatever the size of the answer, so a slow reader makes the server wait.

#encoding, #label and #reason say how I read. A byte order mark is known only with the first bytes, so I wait for these when I am asked.

After my end, the client can use the connection again. When I am closed before it, I close the connection, because the rest of the answer is still on it.
"
Class {
	#name : 'TextZnAnswerStream',
	#superclass : 'TextDecodingStream',
	#instVars : [
		'owner',
		'choice',
		'body'
	],
	#category : 'Encoding-Zinc-Client',
	#package : 'Encoding-Zinc',
	#tag : 'Client'
}

{ #category : 'accessing' }
TextZnAnswerStream >> choice [
	"The first bytes can have a byte order mark, so I wait for them."

	self atEnd.
	^ choice
]

{ #category : 'open/close' }
TextZnAnswerStream >> close [

	isDrained := true.
	buffer := ''.
	position := 0.
	owner finish: self
]

{ #category : 'testing' }
TextZnAnswerStream >> closed [

	^ isDrained and: [ position >= buffer size ]
]

{ #category : 'accessing' }
TextZnAnswerStream >> encoding [

	^ self choice encoding
]

{ #category : 'private' }
TextZnAnswerStream >> fillBuffer [
	"Take the bytes that are there until they give a character."

	[ position >= buffer size and: [ isDrained not ] ] whileTrue: [
			| bytes |
			bytes := self nextBytes.
			isDrained := bytes isEmpty.
			isDrained ifTrue: [ owner finish: self ].
			position := 0.
			buffer := ''.
			buffer := isDrained
				          ifTrue: [ decoder finish ]
				          ifFalse: [ decoder decode: bytes ].
			choice noteMarkOf: decoder.
			choice isUnknown ifTrue: [
					buffer := ''.
					(TextUnknownEncoding label: choice label) signal ] ]
]

{ #category : 'accessing' }
TextZnAnswerStream >> label [

	^ choice label
]

{ #category : 'private' }
TextZnAnswerStream >> nextBytes [
	"Answer an empty array at the end. A compressed answer has no body of mine: Zinc reads it."

	^ body ifNil: [ stream next: 4096 ] ifNotNil: [ body nextAvailable: self class blockSize ]
]

{ #category : 'accessing' }
TextZnAnswerStream >> reason [

	^ self choice reason
]

{ #category : 'initialization' }
TextZnAnswerStream >> setBody: aTextZnBodyOrNil choice: aTextZnChoice owner: aTextZnClientEncoding [

	body := aTextZnBodyOrNil.
	choice := aTextZnChoice.
	owner := aTextZnClientEncoding
]
