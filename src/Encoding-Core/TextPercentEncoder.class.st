"
I write text for a URL: the bytes of an encoding, with %XX for those that have a meaning in a URL or are not ASCII. This is the 'percent-encode after encoding' of the URL Standard (https://url.spec.whatwg.org).

```smalltalk
(TextPercentEncoder queryIn: (TextEncoding named: 'shift_jis')) encode: 'q=日本'. ""'q=%93%FA%96{'""
(TextPercentEncoder formIn: (TextEncoding named: 'shift_jis')) encode: '日本 é' ""'%93%FA%96%7B+%26%23233%3B'""
```

For a character that the encoding does not have, I write its numeric reference, as browsers do: the é above. A server cannot tell it from the same reference written by a person.

I am made for one part of a URL:

- #queryIn: for the query of a URL;
- #specialQueryIn: for the query of an http, https, ws, wss, ftp or file URL, where a quote ' is also written %27;
- #formIn: for one name or one value of a form, where a space is a plus.
"
Class {
	#name : 'TextPercentEncoder',
	#superclass : 'Object',
	#instVars : [
		'encoding',
		'keptBytes',
		'isSpacePlus'
	],
	#category : 'Encoding-Core-Writing',
	#package : 'Encoding-Core',
	#tag : 'Writing'
}

{ #category : 'instance creation' }
TextPercentEncoder class >> formIn: aTextEncoding [

	^ self new
		  setEncoding: aTextEncoding outputEncoding
		  keptBytes:
			  ($0 asInteger to: $9 asInteger) , ($A asInteger to: $Z asInteger) , ($a asInteger to: $z asInteger) , '*-._' asByteArray;
		  beSpacePlus;
		  yourself
]

{ #category : 'instance creation' }
TextPercentEncoder class >> queryIn: aTextEncoding [

	^ self new
		  setEncoding: aTextEncoding outputEncoding keptBytes: ((33 to: 126) copyWithoutAll: '"#<>' asByteArray);
		  yourself
]

{ #category : 'instance creation' }
TextPercentEncoder class >> specialQueryIn: aTextEncoding [

	^ self new
		  setEncoding: aTextEncoding outputEncoding keptBytes: ((33 to: 126) copyWithoutAll: '"#<>''' asByteArray);
		  yourself
]

{ #category : 'initialization' }
TextPercentEncoder >> beSpacePlus [

	isSpacePlus := true
]

{ #category : 'encoding' }
TextPercentEncoder >> encode: aString [
	"Answer the text as ASCII characters for a URL."

	| writer |
	writer := encoding newWriter.
	writer input: aString.
	^ String streamContents: [ :out |
			  [ writer isDone ] whileFalse: [
					  writer run.
					  writer unencodable ifNotNil: [ writer prepareReference ].
					  self write: writer takeBytes on: out.
					  writer unencodable ifNotNil: [ :codePoint |
							  out
								  nextPutAll: '%26%23';
								  print: codePoint;
								  nextPutAll: '%3B'.
							  writer skipUnencodable ] ].
			  writer finish.
			  self write: writer takeBytes on: out ]
]

{ #category : 'accessing' }
TextPercentEncoder >> encoding [
	"Answer the encoding that I write: UTF-8 when I was asked for one that the standard does not write."

	^ encoding
]

{ #category : 'initialization' }
TextPercentEncoder >> initialize [

	super initialize.
	isSpacePlus := false
]

{ #category : 'initialization' }
TextPercentEncoder >> setEncoding: aTextEncoding keptBytes: aCollection [

	encoding := aTextEncoding.
	keptBytes := (0 to: 255) collect: [ :byte | aCollection includes: byte ]
]

{ #category : 'private' }
TextPercentEncoder >> write: bytes on: aStream [

	bytes do: [ :byte |
			(keptBytes at: byte + 1)
				ifTrue: [ aStream nextPut: byte asCharacter ]
				ifFalse: [
						(isSpacePlus and: [ byte = 32 ])
							ifTrue: [ aStream nextPut: $+ ]
							ifFalse: [
									aStream
										nextPut: $%;
										nextPutAll: (byte printPaddedWith: $0 to: 2 base: 16) ] ] ]
]
