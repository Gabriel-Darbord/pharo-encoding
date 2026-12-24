"
I am UTF-16BE or UTF-16LE. The label 'utf-16' names UTF-16LE. The standard reads me and does not write me. A byte order mark wins over the label, as in the second example.

```smalltalk
(TextEncoding named: 'utf-16') decode: #[ 65 0 172 32 ]. ""'A€'""
(TextEncoding named: 'utf-16') decode: #[ 254 255 0 65 ]. ""'A'""
```
"
Class {
	#name : 'TextUTF16Encoding',
	#superclass : 'TextEncoding',
	#category : 'Encoding-Core-Encodings',
	#package : 'Encoding-Core',
	#tag : 'Encodings'
}

{ #category : 'private' }
TextUTF16Encoding class >> encodingNames [

	^ #( 'UTF-16BE' 'UTF-16LE' )
]

{ #category : 'private' }
TextUTF16Encoding >> byteOrderMark [

	^ self isBigEndian
		  ifTrue: [ #[ 16rFE 16rFF ] ]
		  ifFalse: [ #[ 16rFF 16rFE ] ]
]

{ #category : 'testing' }
TextUTF16Encoding >> canEncode [

	^ false
]

{ #category : 'accessing' }
TextUTF16Encoding >> encodingWhenNamedInText [

	^ TextEncoding utf8
]

{ #category : 'testing' }
TextUTF16Encoding >> isASCIICompatible [

	^ false
]

{ #category : 'testing' }
TextUTF16Encoding >> isBigEndian [

	^ name = 'UTF-16BE'
]

{ #category : 'private' }
TextUTF16Encoding >> newReader [

	^ TextUTF16Reader bigEndian: self isBigEndian
]

{ #category : 'private' }
TextUTF16Encoding >> newWriter [

	^ (TextNoEncoder encoding: self) signal
]
