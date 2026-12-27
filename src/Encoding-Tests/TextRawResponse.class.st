"
I am an answer of a TextLoopbackServer that is written as it is, right or wrong. Each piece goes to the client alone, so that a test can cut a character, a chunk or a header anywhere.

```smalltalk
TextRawResponse pieces: { 'HTTP/1.1 200 OK' , String crlf , 'Content-Length: 3' , String crlf , String crlf. #[ 65 ]. #[ 66 67 ] }
```

After #setConnectionClose, the server closes the connection behind the last piece.
"
Class {
	#name : 'TextRawResponse',
	#superclass : 'ZnResponse',
	#instVars : [
		'pieces',
		'pause'
	],
	#category : 'Encoding-Tests-Support',
	#package : 'Encoding-Tests',
	#tag : 'Support'
}

{ #category : 'instance creation' }
TextRawResponse class >> headers: someStrings chunks: aCollection [

	| chunks |
	chunks := aCollection collect: [ :each |
		          (each size printStringHex , String crlf) asByteArray , each asByteArray , String crlf asByteArray ].
	^ self headers: someStrings , #( 'Transfer-Encoding: chunked' ) pieces: (chunks copyWith: '0' , String crlf , String crlf)
]

{ #category : 'instance creation' }
TextRawResponse class >> headers: someStrings pieces: aCollection [
	"The status is 200."

	^ self pieces: { (String crlf join: #( 'HTTP/1.1 200 OK' ) , someStrings , #( '' '' )) } , aCollection
]

{ #category : 'instance creation' }
TextRawResponse class >> pieces: aCollection [

	^ self new
		  setPieces: aCollection;
		  yourself
]

{ #category : 'initialization' }
TextRawResponse >> initialize [

	super initialize.
	pause := true
]

{ #category : 'initialization' }
TextRawResponse >> setPieces: aCollection [

	pieces := aCollection
]

{ #category : 'initialization' }
TextRawResponse >> withoutPause [
	"Send the pieces as fast as the client takes them. The system can then put several of them together."

	pause := false
]

{ #category : 'writing' }
TextRawResponse >> writeOn: aStream [
	"A piece can be a block, which waits for something and answers the bytes."

	pieces
		do: [ :each |
				aStream
					nextPutAll: each value asByteArray;
					flush ]
		separatedBy: [ pause ifTrue: [ 1 milliSecond wait ] ]
]
