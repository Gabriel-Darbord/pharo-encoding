"
I read a file of `data/wpt`: the questions that the tests of the browsers ask, and the answers they accept. The script `scripts/browser-tests.mjs` writes the files, and says how they are made.

I ask this project the same questions. This answers the questions with another answer, each after the test file it comes from:

```smalltalk
(TextBrowserQuestions for: 'korean') failures
```
"
Class {
	#name : 'TextBrowserQuestions',
	#superclass : 'Object',
	#instVars : [
		'lines'
	],
	#category : 'Encoding-Tests-Support',
	#package : 'Encoding-Tests',
	#tag : 'Support'
}

{ #category : 'accessing' }
TextBrowserQuestions class >> directory [

	^ TextEncodingFiles directory / 'data' / 'wpt'
]

{ #category : 'instance creation' }
TextBrowserQuestions class >> for: aName [

	^ self new
		  setFile: self directory / (aName , '.gz');
		  yourself
]

{ #category : 'private' }
TextBrowserQuestions >> checks [

	^ Dictionary new
		  at: 'same' put: [ :path :label :otherPath :otherLabel | (TextEncoding named: label) == (TextEncoding named: otherLabel) ];
		  at: 'decoder' put: [ :label :name :flags :calls |
				  self
					  isDecoder: (self textFrom: label)
					  named: name
					  flags: flags
					  calls: calls ];
		  at: 'encode' put: [ :text :bytes | (TextEncoding utf8 encode: (self textFrom: text)) = bytes asByteArray ];
		  at: 'page' put: [ :type :default :bytes :name :text |
				  self
					  isPage: bytes asByteArray
					  type: type
					  default: default
					  named: name
					  text: text ];
		  at: 'href'
		  put: [ :name :texts :queries |
			  (self queries: texts with: (TextPercentEncoder specialQueryIn: (TextEncoding named: name))) = queries ];
		  at: 'form'
		  put: [ :label :text :query |
			  (self queries: { text } with: (TextPercentEncoder formIn: (TextEncoding named: label))) = { query } ];
		  yourself
]

{ #category : 'comparing' }
TextBrowserQuestions >> failures [
	"Answer the questions that this project does not answer as a browser does, each after the path of its test file."

	| checks file |
	checks := self checks.
	file := nil.
	^ Array streamContents: [ :out |
			  lines do: [ :line |
					  line first = 'file'
						  ifTrue: [ file := line second ]
						  ifFalse: [ ((checks at: line first) valueWithArguments: line allButFirst) ifFalse: [ out nextPut: file -> line ] ] ] ]
]

{ #category : 'private' }
TextBrowserQuestions >> isDecoder: aLabel named: aName flags: flags calls: calls [
	"The TextDecoder of a browser refuses the label `replacement`. The standard asks for this in JavaScript only."

	| encoding decoder |
	encoding := TextEncoding named: aLabel ifAbsent: [ nil ].
	aName ifNil: [ ^ encoding isNil or: [ encoding name = 'replacement' ] ].
	(encoding isNotNil and: [ encoding name = aName ]) ifFalse: [ ^ false ].
	decoder := self newDecoderIn: encoding flags: flags.
	^ calls allSatisfy: [ :call | (self textOfCall: call in: decoder) = call third ]
]

{ #category : 'testing' }
TextBrowserQuestions >> isEmpty [

	^ lines isEmpty
]

{ #category : 'private' }
TextBrowserQuestions >> isPage: bytes type: aContentType default: aLabel named: aName text: aString [

	| encoding |
	encoding := (TextEncodingSniffer bytes: bytes contentType: aContentType) encoding ifNil: [ TextEncoding named: aLabel ].
	^ encoding name = aName and: [ (encoding decode: bytes) = aString ]
]

{ #category : 'private' }
TextBrowserQuestions >> newDecoderIn: aTextEncoding flags: flags [

	| decoder |
	decoder := aTextEncoding newDecoder.
	(flags includes: 'ignoreBOM')
		ifTrue: [ decoder keepByteOrderMark ]
		ifFalse: [ decoder skipByteOrderMark ].
	(flags includes: 'fatal') ifTrue: [ decoder beStrict ].
	^ decoder
]

{ #category : 'enumerating' }
TextBrowserQuestions >> ofKind: aString do: aBlock [
	"Evaluate aBlock with the parts of each question of this kind. #checks has the names of the parts."

	lines select: [ :each | each first = aString ] thenDo: [ :each | aBlock valueWithArguments: each allButFirst ]
]

{ #category : 'private' }
TextBrowserQuestions >> queries: texts with: aTextPercentEncoder [

	^ texts collect: [ :each | aTextPercentEncoder encode: (self textFrom: each) ]
]

{ #category : 'initialization' }
TextBrowserQuestions >> setFile: aFileReference [

	lines := (TextEncodingFiles unzip: aFileReference) utf8Decoded lines collect: [ :each | STONJSON fromString: each ]
]

{ #category : 'private' }
TextBrowserQuestions >> textFrom: aStringOrCodePoints [
	"A text with a half of a surrogate pair is an array of code points."

	^ aStringOrCodePoints isString
		  ifTrue: [ aStringOrCodePoints ]
		  ifFalse: [ aStringOrCodePoints collect: [ :each | each asCharacter ] as: String ]
]

{ #category : 'private' }
TextBrowserQuestions >> textOfCall: aCall in: aTextDecoder [
	"Answer nil when the bytes are refused."

	^ [ aTextDecoder decode: aCall first asByteArray isLast: aCall second not ]
		  on: TextMalformedBytes
		  do: [ nil ]
]
