"
I am the superclass of the errors of this project, so that a program can handle them all at once:

```smalltalk
[ (TextEncoding named: 'euc-jp') encode: 'é😀' ]
	on: TextEncodingError
	do: [ :error | error class ]. ""TextUnencodableCharacter""
```
"
Class {
	#name : 'TextEncodingError',
	#superclass : 'Error',
	#instVars : [
		'encoding'
	],
	#category : 'Encoding-Core-Errors',
	#package : 'Encoding-Core',
	#tag : 'Errors'
}

{ #category : 'instance creation' }
TextEncodingError class >> encoding: aTextEncoding [

	^ self new
		  encoding: aTextEncoding;
		  yourself
]

{ #category : 'accessing' }
TextEncodingError >> encoding [

	^ encoding
]

{ #category : 'accessing' }
TextEncodingError >> encoding: aTextEncoding [

	encoding := aTextEncoding
]

{ #category : 'accessing' }
TextEncodingError >> messageText [

	^ messageText ifNil: [ self description ]
]
