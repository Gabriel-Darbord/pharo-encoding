"
I am a way to know which encoding of one byte a text has. My subclasses are the designs that were compared before Encoding-Detection was built: see TextDesignComparison, and `docs/detection-tables.md` in the repository.

All of them say what a pair of bytes costs, for an encoding and a language. The answer is the encoding and the language where the pairs of a text cost least. A design learns from the texts of a language with #learn:from:in:, which makes what a program would have to keep in `tables`.
"
Class {
	#name : 'TextDetectionDesign',
	#superclass : 'Object',
	#instVars : [
		'tables'
	],
	#category : 'Encoding-Detection-Generator-Designs',
	#package : 'Encoding-Detection-Generator',
	#tag : 'Designs'
}

{ #category : 'initialization' }
TextDetectionDesign >> initialize [

	super initialize.
	tables := OrderedCollection new
]

{ #category : 'learning' }
TextDetectionDesign >> learn: aLanguage from: texts in: encodings [
	"Answer an array for each encoding, with the costs of all pairs of bytes."

	self subclassResponsibility
]

{ #category : 'accessing' }
TextDetectionDesign >> missingCost [
	"Answer the cost of a byte that stands for no character."

	^ 80
]

{ #category : 'accessing' }
TextDetectionDesign >> packedSize [
	"Answer the size of all tables, each compressed."

	^ tables sum: [ :each |
			  (ByteArray streamContents: [ :stream |
					   (ZLibWriteStream on: stream)
						   nextPutAll: each;
						   close ]) size ]
]

{ #category : 'learning' }
TextDetectionDesign >> pairCostsFrom: aBlock [
	"Evaluate aBlock with the two bytes of each pair."

	| result |
	result := Array new: 65536.
	0 to: 255 do: [ :first |
	0 to: 255 do: [ :second | result at: first * 256 + second + 1 put: (aBlock value: first value: second) ] ].
	^ result
]
