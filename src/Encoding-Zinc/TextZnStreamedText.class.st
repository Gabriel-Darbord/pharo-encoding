"
I am the text of a request that a client writes while it reads it from a stream of characters. TextZnClientEncoding>>#write:type:during: makes me.

My length is not known before the end, so the request is sent in chunks. I hold one block of characters at a time.

I can be sent once only, because the stream does not go back. When a client must send the request again, after a redirect or on a new connection, I signal an error rather than send the rest of the text.
"
Class {
	#name : 'TextZnStreamedText',
	#superclass : 'TextZnEntity',
	#instVars : [
		'source'
	],
	#category : 'Encoding-Zinc-Client',
	#package : 'Encoding-Zinc',
	#tag : 'Client'
}

{ #category : 'instance creation' }
TextZnStreamedText class >> on: aCharacterStream type: aMimeType owner: aTextZnClientEncoding [

	^ self new
		  setSource: aCharacterStream type: aMimeType owner: aTextZnClientEncoding;
		  yourself
]

{ #category : 'open/close' }
TextZnStreamedText >> close [
	"Zinc sends this when it takes me out of the request. After most redirects, the next request is a GET without content."

	owner endChunks
]

{ #category : 'accessing' }
TextZnStreamedText >> contents [
	"The text goes to the server and is not kept."

	^ nil
]

{ #category : 'testing' }
TextZnStreamedText >> isEmpty [
	"I do not know before I am written."

	^ false
]

{ #category : 'initialization' }
TextZnStreamedText >> setSource: aStream type: aMimeType owner: aTextZnClientEncoding [

	source := aStream.
	contentType := aMimeType.
	owner := aTextZnClientEncoding
]

{ #category : 'private' }
TextZnStreamedText >> write: aCharacterStream with: aTextEncoder on: aStream [
	"Send each block when it is ready. The server then has it while my source makes the next one."

	[ aCharacterStream atEnd ] whileFalse: [
			self put: (aTextEncoder encode: (aCharacterStream next: 16384)) on: aStream.
			aStream flush ].
	self put: aTextEncoder finish on: aStream
]

{ #category : 'writing' }
TextZnStreamedText >> writeOn: aStream [
	"The headers of the request can still be in the buffer of the connection, which sends them when the client closes it. So I abandon the connection before an error."

	| text |
	source ifNil: [
			owner abandonConnection.
			self error: 'The text of this request came from a stream, and was sent already' ].
	text := source.
	source := nil.
	[ self write: text with: (owner newEncoderFor: owner outputEncoding) on: aStream ] ifCurtailed: [ owner abandonConnection ]
]
