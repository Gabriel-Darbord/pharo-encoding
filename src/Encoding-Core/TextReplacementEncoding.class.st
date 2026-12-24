"
I am replacement: the encoding of the labels that browsers refuse for safety, such as 'iso-2022-kr' and 'hz-gb-2312'. I read any text as one U+FFFD, and write nothing.

```smalltalk
(TextEncoding named: 'hz-gb-2312') name. ""'replacement'""
```
"
Class {
	#name : 'TextReplacementEncoding',
	#superclass : 'TextEncoding',
	#category : 'Encoding-Core-Encodings',
	#package : 'Encoding-Core',
	#tag : 'Encodings'
}

{ #category : 'private' }
TextReplacementEncoding class >> encodingNames [

	^ #( 'replacement' )
]

{ #category : 'testing' }
TextReplacementEncoding >> canEncode [

	^ false
]

{ #category : 'testing' }
TextReplacementEncoding >> isASCIICompatible [

	^ false
]

{ #category : 'private' }
TextReplacementEncoding >> newReader [

	^ TextReplacementReader new
]

{ #category : 'private' }
TextReplacementEncoding >> newWriter [

	^ (TextNoEncoder encoding: self) signal
]
