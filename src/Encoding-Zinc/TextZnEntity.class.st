"
I am the content of a request or of an answer of a client that has a TextZnClientEncoding. My subclasses are TextZnAnswer, TextZnText and TextZnStreamedText.

I answer the messages that Zinc sends to a ZnEntity, but I do not inherit from it. Zinc asks each subclass of ZnEntity which types it reads, for every client and server of the image. So a new subclass there would take part in what the others do.
"
Class {
	#name : 'TextZnEntity',
	#superclass : 'Object',
	#instVars : [
		'contentType',
		'contentLength',
		'owner'
	],
	#category : 'Encoding-Zinc-Client',
	#package : 'Encoding-Zinc',
	#tag : 'Client'
}

{ #category : 'open/close' }
TextZnEntity >> close [
	"Zinc sends this when it replaces me. I hold nothing open."

	
]

{ #category : 'accessing' }
TextZnEntity >> contentLength [
	"Answer how many bytes I have, or nil when nobody knows yet."

	^ contentLength
]

{ #category : 'accessing' }
TextZnEntity >> contentType [

	^ contentType
]

{ #category : 'accessing' }
TextZnEntity >> contentType: anObject [

	contentType := anObject asZnMimeType
]

{ #category : 'accessing' }
TextZnEntity >> contents [

	^ self subclassResponsibility
]

{ #category : 'testing' }
TextZnEntity >> isEmpty [

	^ self contentLength = 0
]

{ #category : 'printing' }
TextZnEntity >> printContentTypeAndLengthOn: aStream [
	"The logs of Zinc send this too."

	aStream
		print: self contentType;
		space;
		print: self contentLength;
		nextPut: $B
]

{ #category : 'printing' }
TextZnEntity >> printOn: aStream [

	super printOn: aStream.
	aStream nextPut: $(.
	self printContentTypeAndLengthOn: aStream.
	aStream nextPut: $)
]

{ #category : 'writing' }
TextZnEntity >> put: aByteArray on: aStream [
	"Nothing must not be written: in a request that is sent in chunks, a chunk of no byte is the end."

	aByteArray ifNotEmpty: [ aStream nextPutAll: aByteArray ]
]

{ #category : 'writing' }
TextZnEntity >> writeOn: aStream [

	self subclassResponsibility
]
