"
I am UTF-8, as the web reads it. Each longest start of a character that is cut or wrong gives one U+FFFD, and the forms that UTF-8 forbids, such as a zero in two bytes, are wrong.

```smalltalk
((TextEncoding named: 'utf-8') decode: #[ 240 159 146 65 ]) asArray collect: [ :each | each asInteger ]. ""#(65533 65)""
```
"
Class {
	#name : 'TextUTF8Encoding',
	#superclass : 'TextEncoding',
	#category : 'Encoding-Core-Encodings',
	#package : 'Encoding-Core',
	#tag : 'Encodings'
}

{ #category : 'private' }
TextUTF8Encoding class >> encodingNames [

	^ #( 'UTF-8' )
]

{ #category : 'private' }
TextUTF8Encoding >> byteOrderMark [

	^ #[ 16rEF 16rBB 16rBF ]
]

{ #category : 'private' }
TextUTF8Encoding >> newReader [

	^ TextUTF8Reader new
]

{ #category : 'private' }
TextUTF8Encoding >> newWriter [

	^ TextUTF8Writer new
]
