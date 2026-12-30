"
I count the pairs of neighbour bytes of a text. A pair is upper when one of its bytes is above 127, else plain: all encodings read a plain pair as the same two characters.

A pair that comes again and again tells less each time, as in a line of a table. So the weight of a pair is its count up to 8, and grows with the logarithm of the count from there.

The same byte above 127 many times in a row makes one pair: a stretched letter or a long line tells no more than a short one.

A byte above 127 can also stand alone between spaces or ends of lines, once or as a row. It is then mostly a sign: the one before each line of a list, or the side of a table. All its places count as one, because the next line of the list tells nothing new. #rowsDo: answers the byte of each long row that stands so. Letters do not make such rows, and signs do.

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
		'rows',
		'before'
	],
	#category : 'Encoding-Detection-Models',
	#package : 'Encoding-Detection',
	#tag : 'Models'
}

{ #category : 'accessing' }
TextBytePairs class >> sizeOfRow [
	"Answer how many times a byte stands in a long row at least. A shorter one can be a stretched letter."

	^ 4
]

{ #category : 'computing' }
TextBytePairs class >> weightOf: count [

	^ count <= 8
		  ifTrue: [ count ]
		  ifFalse: [ ((count / 8 log: 2) * 4) rounded + 8 ]
]

{ #category : 'adding' }
TextBytePairs >> addAll: aByteArray [
	"The first byte makes a pair with the last byte of the array before. The same byte above 127 again and again is one pair: a stretched letter or a line tells no more when it is longer."

	| first |
	plainWeights := upperWeights := nil.
	first := last.
	aByteArray do: [ :second |
			(first = second and: [ second > 127 ])
				ifTrue: [
						run := run + 1.
						run = 2 ifTrue: [ self addPair: first with: second ] ]
				ifFalse: [
						(second <= 32 and: [ first > 127 and: [ before <= 32 ] ])
							ifTrue: [ self endApart: first with: second ]
							ifFalse: [ self addPair: first with: second ].
						run := 1.
						before := first ].
			first := second ].
	last := first
]

{ #category : 'private' }
TextBytePairs >> addPair: first with: second [

	| index count |
	index := first * 256 + second + 1.
	count := counts at: index.
	count = 0 ifTrue: [
			((first bitOr: second) > 127
				 ifTrue: [ upper ]
				 ifFalse: [ plain ]) add: index ].
	counts at: index put: count + 1
]

{ #category : 'private' }
TextBytePairs >> endApart: first with: second [
	"The byte first stands between spaces or ends of lines, alone or as a row. It then makes the same pairs only once: a sign before each line of a list, or the side of a table, tells no more each time."

	self isInRow ifTrue: [ rows add: first ].
	self forgetRepeated: before with: first.
	run > 1 ifTrue: [ self forgetRepeated: first with: first ].
	self addPair: first with: second.
	self forgetRepeated: first with: second
]

{ #category : 'private' }
TextBytePairs >> forgetRepeated: first with: second [
	"Take back the pair that was just added, unless it is the only one."

	| index count |
	index := first * 256 + second + 1.
	count := counts at: index.
	count > 1 ifTrue: [ counts at: index put: count - 1 ]
]

{ #category : 'testing' }
TextBytePairs >> hasWord [
	"Answer whether two different bytes above 127 follow each other somewhere, as they do in each word of an alphabet that is not the Latin one."

	^ upper anySatisfy: [ :index | index - 1 // 256 > 127 and: [ index - 1 \\ 256 > 127 and: [ index - 1 // 256 ~= (index - 1 \\ 256) ] ] ]
]

{ #category : 'initialization' }
TextBytePairs >> initialize [

	super initialize.
	counts := Array new: 65536 withAll: 0.
	plain := OrderedCollection new.
	upper := OrderedCollection new.
	run := 1.
	rows := Bag new.
	before := 32.
	last := 32
]

{ #category : 'testing' }
TextBytePairs >> isInRow [
	"Answer whether the last byte ends a long row that began after a space."

	^ before <= 32 and: [ run >= self class sizeOfRow ]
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
TextBytePairs >> rowsDo: aBlock [
	"Evaluate aBlock with each byte above 127 that stands in long rows between spaces or ends of lines, and with the weight of these rows. The text can end with such a row."

	| all |
	all := rows.
	self isInRow ifTrue: [
			all := rows copy.
			all add: last ].
	all doWithOccurrences: [ :byte :count | aBlock value: byte value: (self class weightOf: count) ]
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
