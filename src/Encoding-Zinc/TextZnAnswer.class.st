"
I am the content of an answer that a TextZnClientEncoding read. The client has me after the request:

```smalltalk
| client |
client := ZnClient new.
TextZnClientEncoding on: client.
client get: 'http://www.example.com/'.
client entity encoding.
client entity label.
client entity reason
```

#contents, which is also what the client answers, is the text. It is the bytes when the type of the answer is not a text.

When the bytes are wrong for a strict client, or the label is unknown, #contents signals the error, each time. The client itself does not fail while it reads: it would send the request a second time, as it does for each error on a connection that it uses again. So the connection stays good, and #reason and #label can be asked.

#bytes answers what the server sent, without its compression. I keep it when the client was told #keepBytes, and always when there is no text. It is nil otherwise.
"
Class {
	#name : 'TextZnAnswer',
	#superclass : 'TextZnEntity',
	#instVars : [
		'choice',
		'text',
		'bytes',
		'error',
		'source'
	],
	#category : 'Encoding-Zinc-Client',
	#package : 'Encoding-Zinc',
	#tag : 'Client'
}

{ #category : 'accessing' }
TextZnAnswer >> bytes [
	"Answer what the server sent, or nil when I did not keep it."

	^ bytes
]

{ #category : 'accessing' }
TextZnAnswer >> choice [

	^ choice
]

{ #category : 'accessing' }
TextZnAnswer >> contents [
	"Answer the text, or the bytes when I am not a text. Answer nil when the answer was read as a stream. Signal the error of the reading, if there was one."

	error ifNotNil: [ error copy signal ].
	^ text ifNil: [ bytes ]
]

{ #category : 'accessing' }
TextZnAnswer >> encoding [
	"Answer the encoding that read me, or nil when none did."

	^ choice encoding
]

{ #category : 'accessing' }
TextZnAnswer >> label [
	"Answer the name of an encoding that the header has, as the server wrote it, or nil."

	^ choice label
]

{ #category : 'accessing' }
TextZnAnswer >> readingError [
	"Answer the error that #contents signals, or nil."

	^ error
]

{ #category : 'accessing' }
TextZnAnswer >> reason [
	"Answer why I was read in this encoding. The comment of TextZnChoice has the symbols."

	^ choice reason
]

{ #category : 'initialization' }
TextZnAnswer >> setSource: aStream owner: aTextZnClientEncoding [
	"I am an answer that is read as a stream. My bytes are still on the connection."

	source := aStream.
	owner := aTextZnClientEncoding
]

{ #category : 'initialization' }
TextZnAnswer >> setText: aStringOrNil bytes: aByteArrayOrNil error: anErrorOrNil size: anInteger [

	text := aStringOrNil.
	bytes := aByteArrayOrNil.
	error := anErrorOrNil.
	contentLength := anInteger
]

{ #category : 'initialization' }
TextZnAnswer >> setType: aMimeType choice: aTextZnChoice [

	contentType := aMimeType.
	choice := aTextZnChoice
]

{ #category : 'accessing' }
TextZnAnswer >> string [
	"The entities of Zinc that hold text have this name for it."

	^ self contents
]

{ #category : 'writing' }
TextZnAnswer >> writeOn: aStream [
	"Only the bytes can be sent on as they came. The client sends me this when it downloads a file."

	source ifNotNil: [ ^ owner writeContentOf: self from: source on: aStream ].
	bytes ifNil: [ self error: 'I did not keep the bytes of this answer. Send #keepBytes to the TextZnClientEncoding' ].
	self put: bytes on: aStream
]
