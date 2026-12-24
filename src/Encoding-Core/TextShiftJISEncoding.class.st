"
I am Shift_JIS, for Japanese, with the additions of windows-31J. A katakana of half width is one byte.

```smalltalk
(TextEncoding named: 'shift_jis') decode: #[ 147 250 150 123 182 197 ]. ""'日本ｶﾅ'""
```
"
Class {
	#name : 'TextShiftJISEncoding',
	#superclass : 'TextDoubleByteEncoding',
	#category : 'Encoding-Core-Encodings',
	#package : 'Encoding-Core',
	#tag : 'Encodings'
}

{ #category : 'private' }
TextShiftJISEncoding class >> encodingNames [

	^ #( 'Shift_JIS' )
]

{ #category : 'tables' }
TextShiftJISEncoding >> leadBytes [

	^ (16r81 to: 16r9F) , (16rE0 to: 16rFC)
]

{ #category : 'tables' }
TextShiftJISEncoding >> makeSingles [

	| result |
	result := super makeSingles.
	result at: 16r80 + 1 put: 16r80.
	16rA1 to: 16rDF do: [ :byte | result at: byte + 1 put: 16rFF61 - 16rA1 + byte ].
	^ result
]

{ #category : 'tables' }
TextShiftJISEncoding >> pairsDo: aBlock [
	"The pointers from 8836 to 10715 are the characters that a user defines. They are only read."

	self indexNamed: 'jis0208' do: [ :pointer :codePoint | self pointer: pointer codePoint: codePoint do: aBlock ].
	8836 to: 10715 do: [ :pointer | self pointer: pointer codePoint: 16rE000 - 8836 + pointer do: aBlock ]
]

{ #category : 'tables' }
TextShiftJISEncoding >> pointer: pointer codePoint: codePoint do: aBlock [

	| row column |
	row := pointer // 188.
	column := pointer \\ 188.
	aBlock
		value: row + (row < 16r1F
				 ifTrue: [ 16r81 ]
				 ifFalse: [ 16rC1 ])
		value: column + (column < 16r3F
				 ifTrue: [ 16r40 ]
				 ifFalse: [ 16r41 ])
		value: codePoint
]

{ #category : 'tables' }
TextShiftJISEncoding >> writableDo: aBlock [

	aBlock
		value: 16r80 value: 16r80;
		value: 16rA5 value: 16r5C;
		value: 16r203E value: 16r7E.
	16rFF61 to: 16rFF9F do: [ :codePoint | aBlock value: codePoint value: codePoint - 16rFF61 + 16rA1 ].
	super writableDo: [ :codePoint :number |
			aBlock value: codePoint value: number.
			codePoint = 16rFF0D ifTrue: [ aBlock value: 16r2212 value: number ] ]
]

{ #category : 'tables' }
TextShiftJISEncoding >> writablePairsDo: aBlock [
	"The pointers from 8272 to 8835 are second copies."

	self
		indexNamed: 'jis0208'
		do: [ :pointer :codePoint |
		(pointer between: 8272 and: 8835) ifFalse: [ self pointer: pointer codePoint: codePoint do: aBlock ] ]
]
