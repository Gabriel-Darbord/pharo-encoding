"
I am EUC-KR, for Korean, with all the pairs of windows-949.

```smalltalk
(TextEncoding named: 'euc-kr') decode: #[ 199 209 177 219 ]. ""'한글'""
```
"
Class {
	#name : 'TextEUCKREncoding',
	#superclass : 'TextDoubleByteEncoding',
	#category : 'Encoding-Core-Encodings',
	#package : 'Encoding-Core',
	#tag : 'Encodings'
}

{ #category : 'private' }
TextEUCKREncoding class >> encodingNames [

	^ #( 'EUC-KR' )
]

{ #category : 'tables' }
TextEUCKREncoding >> pairsDo: aBlock [

	self
		indexNamed: 'euc-kr'
		do: [ :pointer :codePoint | aBlock value: pointer // 190 + 16r81 value: pointer \\ 190 + 16r41 value: codePoint ]
]
