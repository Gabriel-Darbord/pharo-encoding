"
I am the text of a request. A client with a TextZnClientEncoding makes me from the string that a program gives it:

```smalltalk
| client |
client := ZnClient new.
(TextZnClientEncoding on: client) encoding: 'shift_jis'.
client url: 'http://www.example.com/'; contents: '日本'; post
```

I encode the text once, before the client connects. So a character that the encoding does not have is an error before the first byte is sent, and Content-Length is the number of bytes that follow. A text in ISO-2022-JP ends in ASCII.

The type that I send names the encoding. A program can also give a type that names one, with #contentType:, and I then write in this one.
"
Class {
	#name : 'TextZnText',
	#superclass : 'TextZnEntity',
	#instVars : [
		'owner',
		'text',
		'bytes',
		'encoding'
	],
	#category : 'Encoding-Zinc-Client',
	#package : 'Encoding-Zinc',
	#tag : 'Client'
}

{ #category : 'instance creation' }
TextZnText class >> text: aString encoding: aTextEncoding owner: aTextZnClientEncoding [

	^ self new
		  setText: aString encoding: aTextEncoding owner: aTextZnClientEncoding;
		  yourself
]

{ #category : 'accessing' }
TextZnText >> bytes [

	^ bytes ifNil: [ bytes := owner encode: text in: encoding ]
]

{ #category : 'accessing' }
TextZnText >> contentLength [

	^ self bytes size
]

{ #category : 'accessing' }
TextZnText >> contentType: anObject [
	"The type names my encoding. When it names another one, this one becomes mine. The standard writes no UTF-16, so I am then in UTF-8."

	| type label |
	type := anObject asZnMimeType copy.
	label := (TextEncodingSniffer parametersOf: type printString) at: 'charset' ifAbsent: [ nil ].
	label ifNotNil: [
			| named |
			named := TextEncoding named: label.
			named outputEncoding == encoding ifFalse: [
					encoding := named outputEncoding.
					bytes := nil ].
			named == encoding ifFalse: [ label := nil ] ].
	type charSet: (label ifNil: [ encoding name asLowercase ]).
	contentType := type
]

{ #category : 'accessing' }
TextZnText >> contents [

	^ text
]

{ #category : 'accessing' }
TextZnText >> encoding [

	^ encoding
]

{ #category : 'initialization' }
TextZnText >> setText: aString encoding: aTextEncoding owner: aTextZnClientEncoding [

	text := aString.
	encoding := aTextEncoding.
	owner := aTextZnClientEncoding.
	self contentType: 'text/plain'
]

{ #category : 'writing' }
TextZnText >> writeOn: aStream [

	[ self put: self bytes on: aStream ] ifCurtailed: [ owner abandonConnection ]
]
