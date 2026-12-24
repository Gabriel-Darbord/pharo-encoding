"
I say that some bytes are wrong in an encoding, and where they are. My offset counts the bytes before them, from the start of the input, a byte order mark included.

```smalltalk
[ (TextEncoding named: 'Shift_JIS') decodeStrictly: #[ 65 130 ] ]
	on: TextMalformedBytes
	do: [ :error | error offset -> error bytes ] ""1 -> #[ 130 ]""
```

A handler can resume me. The reading then goes on after the wrong bytes, with U+FFFD in their place, or with the character that #resume: gets.
"
Class {
	#name : 'TextMalformedBytes',
	#superclass : 'TextEncodingError',
	#instVars : [
		'offset',
		'bytes'
	],
	#category : 'Encoding-Core-Errors',
	#package : 'Encoding-Core',
	#tag : 'Errors'
}

{ #category : 'instance creation' }
TextMalformedBytes class >> encoding: aTextEncoding offset: anInteger bytes: aByteArray [

	^ (self encoding: aTextEncoding)
		  setOffset: anInteger bytes: aByteArray;
		  yourself
]

{ #category : 'accessing' }
TextMalformedBytes >> bytes [
	"Answer the wrong bytes, which one U+FFFD replaces."

	^ bytes
]

{ #category : 'private - testing' }
TextMalformedBytes >> isResumable [

	^ true
]

{ #category : 'accessing' }
TextMalformedBytes >> messageText [

	^ messageText ifNil: [
		  | isOne |
		  isOne := bytes size = 1.
		  String streamContents: [ :out |
				  out
					  nextPutAll: encoding name;
					  nextPutAll: (isOne
							   ifTrue: [ ': the byte ' ]
							   ifFalse: [ ': the bytes ' ]).
				  bytes do: [ :each |
						  out
							  nextPutAll: each storeStringHex;
							  space ].
				  out
					  nextPutAll: 'at offset ';
					  print: offset;
					  nextPutAll: (isOne
							   ifTrue: [ ' is wrong' ]
							   ifFalse: [ ' are wrong' ]) ] ]
]

{ #category : 'accessing' }
TextMalformedBytes >> offset [
	"Answer how many bytes of the input are before the wrong ones."

	^ offset
]

{ #category : 'initialization' }
TextMalformedBytes >> setOffset: anInteger bytes: aByteArray [

	offset := anInteger.
	bytes := aByteArray
]
