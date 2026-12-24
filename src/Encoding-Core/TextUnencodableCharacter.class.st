"
I say that an encoding cannot write a character. My position is the index of the character in the text, from its start.

```smalltalk
[ (TextEncoding named: 'Shift_JIS') encode: 'né' ]
	on: TextUnencodableCharacter
	do: [ :error | error position -> error codePoint ] ""2 -> 233""
```

A handler can resume me with a string to write in place of the character. #resume leaves the character out.

```smalltalk
[ (TextEncoding named: 'Shift_JIS') encode: 'né' ] on: TextUnencodableCharacter do: [ :error | error resume: '?' ] ""#[ 110 63 ]""
```

For some characters, my code point is U+FFFD and not the one in the text. The standard asks for it for the control characters that ISO-2022-JP uses for itself. A surrogate, which is not a character, is U+FFFD in every encoding.
"
Class {
	#name : 'TextUnencodableCharacter',
	#superclass : 'TextEncodingError',
	#instVars : [
		'codePoint',
		'position'
	],
	#category : 'Encoding-Core-Errors',
	#package : 'Encoding-Core',
	#tag : 'Errors'
}

{ #category : 'instance creation' }
TextUnencodableCharacter class >> encoding: aTextEncoding position: anInteger codePoint: anotherInteger [

	^ (self encoding: aTextEncoding)
		  setPosition: anInteger codePoint: anotherInteger;
		  yourself
]

{ #category : 'accessing' }
TextUnencodableCharacter >> codePoint [

	^ codePoint
]

{ #category : 'private - testing' }
TextUnencodableCharacter >> isResumable [

	^ true
]

{ #category : 'accessing' }
TextUnencodableCharacter >> messageText [

	^ messageText ifNil: [
			  String streamContents: [ :out |
					  out
						  nextPutAll: encoding name;
						  nextPutAll: ' has no character U+';
						  nextPutAll: (codePoint printPaddedWith: $0 to: 4 base: 16);
						  nextPutAll: ' (index ';
						  print: position;
						  nextPutAll: ' of the text)' ] ]
]

{ #category : 'accessing' }
TextUnencodableCharacter >> position [
	"Answer the index of the character in the text. It is 0 for a character of the string that a handler gave to #resume:."

	^ position
]

{ #category : 'initialization' }
TextUnencodableCharacter >> setPosition: anInteger codePoint: anotherInteger [

	position := anInteger.
	codePoint := anotherInteger
]
