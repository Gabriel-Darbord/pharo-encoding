"
I am Big5, the traditional Chinese of Taiwan and Hong Kong. I read the characters of Hong Kong (HKSCS) and do not write them. Four of my pairs make two characters.

```smalltalk
(TextEncoding named: 'big5') decode: #[ 164 164 164 229 ]. ""'中文'""
```
"
Class {
	#name : 'TextBig5Encoding',
	#superclass : 'TextDoubleByteEncoding',
	#category : 'Encoding-Core-Encodings',
	#package : 'Encoding-Core',
	#tag : 'Encodings'
}

{ #category : 'private' }
TextBig5Encoding class >> encodingNames [

	^ #( 'Big5' )
]

{ #category : 'tables' }
TextBig5Encoding >> lastPairsDo: aBlock [

	| last |
	last := Dictionary new.
	self pairsDo: [ :lead :trail :codePoint |
		(#( 16r2550 16r255E 16r2561 16r256A 16r5341 16r5345 ) includes: codePoint) ifTrue: [ last at: codePoint put: lead -> trail ] ].
	last keysAndValuesDo: [ :codePoint :pair | aBlock value: pair key value: pair value value: codePoint ]
]

{ #category : 'private' }
TextBig5Encoding >> newReader [

	^ TextBig5Reader singles: self singles pairs: self pairs
]

{ #category : 'tables' }
TextBig5Encoding >> pairsDo: aBlock [

	self indexNamed: 'big5' do: [ :pointer :codePoint |
			| column |
			column := pointer \\ 157.
			aBlock
				value: pointer // 157 + 16r81
				value: column + (column < 16r3F
						 ifTrue: [ 16r40 ]
						 ifFalse: [ 16r62 ])
				value: codePoint ]
]

{ #category : 'tables' }
TextBig5Encoding >> writablePairsDo: aBlock [
	"The leads below 16rA1 are characters of Hong Kong, which the standard only reads. Six characters are written with their last pair, and so they come first here."

	self lastPairsDo: aBlock.
	self pairsDo: [ :lead :trail :codePoint | lead >= 16rA1 ifTrue: [ aBlock value: lead value: trail value: codePoint ] ]
]
