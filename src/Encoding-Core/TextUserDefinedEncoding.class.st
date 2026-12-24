"
I am x-user-defined. My upper 128 bytes are the private characters from U+F780 to U+F7FF. Web pages used me to get bytes as text.

```smalltalk
((TextEncoding named: 'x-user-defined') decode: #[ 255 ]) first codePoint printStringHex. ""'F7FF'""
```
"
Class {
	#name : 'TextUserDefinedEncoding',
	#superclass : 'TextSingleByteEncoding',
	#category : 'Encoding-Core-Encodings',
	#package : 'Encoding-Core',
	#tag : 'Encodings'
}

{ #category : 'private' }
TextUserDefinedEncoding class >> encodingNames [

	^ #( 'x-user-defined' )
]

{ #category : 'tables' }
TextUserDefinedEncoding >> index [

	^ 16rF780 to: 16rF7FF
]
