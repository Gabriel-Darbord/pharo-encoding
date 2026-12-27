"
I read a file of `data/node`: byte sequences, and what the TextDecoder of Node answers for them. The script `scripts/node-sequences.mjs` writes the files, and says how they are made.

I compare Node with an encoding of this project. This answers the sequences where the two differ:

```smalltalk
(TextNodeSequences for: (TextEncoding named: 'euc-kr')) differences
```

For some encodings, Node does not follow the standard. Then #secondFor: answers the same sequences as a second implementation reads them.
"
Class {
	#name : 'TextNodeSequences',
	#superclass : 'Object',
	#instVars : [
		'encoding',
		'columns'
	],
	#category : 'Encoding-Tests-Support',
	#package : 'Encoding-Tests',
	#tag : 'Support'
}

{ #category : 'instance creation' }
TextNodeSequences class >> fileNamed: aName [

	^ TextEncodingFiles directory / 'data' / 'node' / aName
]

{ #category : 'instance creation' }
TextNodeSequences class >> for: aTextEncoding [
	"Answer all the sequences, with what Node answers."

	^ self for: aTextEncoding file: aTextEncoding name asLowercase , '.gz'
]

{ #category : 'instance creation' }
TextNodeSequences class >> for: aTextEncoding file: aName [

	^ self new
		  setEncoding: aTextEncoding file: (self fileNamed: aName);
		  yourself
]

{ #category : 'instance creation' }
TextNodeSequences class >> secondFor: aTextEncoding [
	"Answer the sequences where a second implementation, written from the standard, differs from Node, with what the second one answers. Answer nil when it differs nowhere."

	^ (self fileNamed: aTextEncoding name asLowercase , '.second.gz') exists ifTrue: [
		  self for: aTextEncoding file: aTextEncoding name asLowercase , '.second.gz' ]
]

{ #category : 'enumerating' }
TextNodeSequences >> choose: anInteger with: aRandom [
	"Answer so many sequences of two bytes or more, each with its text and whether it is refused."

	| chosen index |
	chosen := ((1 to: self size) asArray shuffledBy: aRandom) first: anInteger.
	chosen := chosen asSet.
	index := 0.
	^ Array streamContents: [ :out |
			  self do: [ :sequence :text :isRefused |
					  index := index + 1.
					  (chosen includes: index) ifTrue: [
							  out nextPut: {
									  sequence.
									  text.
									  isRefused } ] ] ]
]

{ #category : 'comparing' }
TextNodeSequences >> differences [
	"Answer the sequences that this project does not read as Node does."

	| lenient strict |
	lenient := encoding newDecoder
		           skipByteOrderMark;
		           yourself.
	strict := encoding newDecoder
		          skipByteOrderMark;
		          beStrict;
		          yourself.
	^ Array streamContents: [ :out |
			  self do: [ :sequence :text :isRefused |
					  | isWrong |
					  isWrong := [
						             strict decodeAll: sequence.
						             false ]
						             on: TextMalformedBytes
						             do: [ true ].
					  ((lenient decodeAll: sequence) = text and: [ isWrong = isRefused ]) ifFalse: [ out nextPut: sequence ] ] ]
]

{ #category : 'enumerating' }
TextNodeSequences >> do: aBlock [
	"Evaluate aBlock with each sequence, the text that Node reads, and whether Node refuses the sequence when it is strict."

	| others high middle low |
	others := (columns at: 3) readStream.
	high := (columns at: 5) readStream.
	middle := (columns at: 6) readStream.
	low := (columns at: 7) readStream.
	1 to: self size do: [ :index |
			| sequence mark text |
			sequence := (ByteArray with: ((columns at: 2) at: index)) , (others next: ((columns at: 1) at: index) - 1).
			mark := (columns at: 4) at: index.
			text := String new: (mark bitAnd: 127).
			1 to: text size do: [ :position |
			text at: position put: (((high next bitShift: 8) + middle next bitShift: 8) + low next) asCharacter ].
			aBlock value: sequence value: text value: mark >= 128 ]
]

{ #category : 'accessing' }
TextNodeSequences >> sequences [

	^ Array streamContents: [ :out | self do: [ :sequence :text :isRefused | out nextPut: sequence ] ]
]

{ #category : 'initialization' }
TextNodeSequences >> setEncoding: aTextEncoding file: aFileReference [

	| content position |
	encoding := aTextEncoding.
	content := TextEncodingFiles unzip: aFileReference.
	position := 1.
	columns := (1 to: 7) collect: [ :each |
			           | size |
			           size := content unsignedLongAt: position bigEndian: true.
			           position := position + 4 + size.
			           content copyFrom: position - size to: position - 1 ]
]

{ #category : 'accessing' }
TextNodeSequences >> size [

	^ columns first size
]
