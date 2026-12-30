"
I count the pairs of neighbour bytes of a text. A pair is upper when one of its bytes is above 127, else plain: all encodings read a plain pair as the same two characters.

A pair that comes again and again tells less each time, as in a line of a table. So the weight of a pair is its count up to 8, and grows with the logarithm of the count from there.

```smalltalk
| pairs |
pairs := TextBytePairs new.
pairs addAll: #[ 97 233 97 233 ].
Array streamContents: [ :stream | pairs upperDo: [ :first :second :weight | stream nextPut: { first. second. weight } ] ]. ""#(#(97 233 2) #(233 97 1))""
```

A text begins after a space, so the pairs above have the plain pair of a space and `a` too.
"
Class {
	#name : 'TextBytePairs',
	#superclass : 'Object',
	#instVars : [
		'counts',
		'plain',
		'upper',
		'last',
		'plainWeights',
		'upperWeights',
		'run',
		'runs'
	],
	#category : 'Encoding-Detection-Models',
	#package : 'Encoding-Detection',
	#tag : 'Models'
}

{ #category : 'computing' }
TextBytePairs class >> weightOf: count [

	^ count <= 8
		  ifTrue: [ count ]
		  ifFalse: [ ((count / 8 log: 2) * 4) rounded + 8 ]
]

{ #category : 'adding' }
TextBytePairs >> addAll: aByteArray [
	"The first byte makes a pair with the last byte of the array before."

	| first |
	plainWeights := upperWeights := nil.
	first := last.
	aByteArray do: [ :second |
			| index count |
			index := first * 256 + second + 1.
			count := counts at: index.
			count = 0 ifTrue: [
					((first bitOr: second) > 127
						 ifTrue: [ upper ]
						 ifFalse: [ plain ]) add: index ].
			counts at: index put: count + 1.
			(first = second and: [ second > 127 ])
				ifTrue: [
						run := run + 1.
						run > 1 ifTrue: [ runs at: second put: (runs at: second ifAbsent: [ 0 ]) + 1 ] ]
				ifFalse: [ run := 0 ].
			first := second ].
	last := first
]

{ #category : 'initialization' }
TextBytePairs >> initialize [

	super initialize.
	counts := Array new: 65536 withAll: 0.
	plain := OrderedCollection new.
	upper := OrderedCollection new.
	run := 0.
	runs := Dictionary new.
	last := 32
]

{ #category : 'private' }
TextBytePairs >> pairs: indexes weights: weights do: aBlock [

	indexes with: weights do: [ :index :weight | aBlock value: index - 1 // 256 value: index - 1 \\ 256 value: weight ]
]

{ #category : 'enumerating' }
TextBytePairs >> plainDo: aBlock [
	"Evaluate aBlock with the first byte, the second byte and the weight of each pair of ASCII."

	self pairs: plain weights: (plainWeights ifNil: [ plainWeights := self weightsOf: plain ]) do: aBlock
]

{ #category : 'enumerating' }
TextBytePairs >> runsDo: aBlock [
	"Evaluate aBlock with each byte above 127 that comes three times or more in a row, and with the weight of that."

	runs keysAndValuesDo: [ :byte :count | aBlock value: byte value: (self class weightOf: count) ]
]

{ #category : 'accessing' }
TextBytePairs >> upperBytes [
	"Answer the bytes above 127 that come as the second one of a pair, each once."

	^ (upper collect: [ :index | index - 1 \\ 256 ] as: Set) select: [ :each | each > 127 ]
]

{ #category : 'enumerating' }
TextBytePairs >> upperDo: aBlock [
	"Evaluate aBlock with the first byte, the second byte and the weight of each other pair."

	self pairs: upper weights: (upperWeights ifNil: [ upperWeights := self weightsOf: upper ]) do: aBlock
]

{ #category : 'accessing' }
TextBytePairs >> upperWeight [
	"Answer the sum of the weights of the pairs that have a byte above 127."

	| sum |
	sum := 0.
	self upperDo: [ :first :second :weight | sum := sum + weight ].
	^ sum
]

{ #category : 'private' }
TextBytePairs >> weightsOf: indexes [
	"A text is read in hundreds of ways, so the weights are kept."

	^ indexes collect: [ :index | self class weightOf: (counts at: index) ] as: Array
]
