"
I am EUC-JP, for Japanese. I read the characters of JIS X 0212, which are three bytes, and do not write them. My table `triples` is their index.

```smalltalk
(TextEncoding named: 'euc-jp') decode: #[ 198 252 203 220 143 176 161 ]. ""'日本丂'""
```
"
Class {
	#name : 'TextEUCJPEncoding',
	#superclass : 'TextDoubleByteEncoding',
	#instVars : [
		'triples'
	],
	#category : 'Encoding-Core-Encodings',
	#package : 'Encoding-Core',
	#tag : 'Encodings'
}

{ #category : 'private' }
TextEUCJPEncoding class >> encodingNames [

	^ #( 'EUC-JP' )
]

{ #category : 'tables' }
TextEUCJPEncoding >> leadBytes [

	^ #( 16r8E 16r8F ) , (16rA1 to: 16rFE)
]

{ #category : 'private' }
TextEUCJPEncoding >> newReader [

	^ (TextEUCJPReader singles: self singles pairs: self pairs)
		  triples: self triples;
		  yourself
]

{ #category : 'tables' }
TextEUCJPEncoding >> pairsDo: aBlock [

	16rA1 to: 16rDF do: [ :trail | aBlock value: 16r8E value: trail value: 16rFF61 - 16rA1 + trail ].
	self indexNamed: 'jis0208' do: [ :pointer :codePoint |
			| row |
			row := pointer // 94.
			row < 94 ifTrue: [ aBlock value: row + 16rA1 value: pointer \\ 94 + 16rA1 value: codePoint ] ]
]

{ #category : 'accessing' }
TextEUCJPEncoding >> releaseTables [

	super releaseTables.
	triples := nil
]

{ #category : 'tables' }
TextEUCJPEncoding >> triples [

	^ triples ifNil: [ triples := TextEncodingData indexNamed: 'jis0212' ]
]

{ #category : 'tables' }
TextEUCJPEncoding >> writableDo: aBlock [

	aBlock
		value: 16rA5 value: 16r5C;
		value: 16r203E value: 16r7E.
	super writableDo: [ :codePoint :number |
			aBlock value: codePoint value: number.
			codePoint = 16rFF0D ifTrue: [ aBlock value: 16r2212 value: number ] ]
]
