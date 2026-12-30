"
I am IBM864, the Arabic code page of DOS. My byte 25 is the Arabic percent sign, U+066A, where all other encodings of one byte have the one of ASCII.

I have the letters in the forms that they take in a word, and not the plain letters. Compatibility normalization gives the plain ones:

```smalltalk
((TextCodePage named: 'cp864') decode: #[ 37 ]) first codePoint printStringHex. ""'66A'""
((TextCodePage named: 'cp864') decode: #[ 211 ]) first codePoint printStringHex. ""'FEB3'""
```
"
Class {
	#name : 'TextArabicCodePage',
	#superclass : 'TextCodePage',
	#category : 'Encoding-CodePages',
	#package : 'Encoding-CodePages'
}

{ #category : 'private' }
TextArabicCodePage class >> encodingNames [

	^ #( 'IBM864' )
]

{ #category : 'testing' }
TextArabicCodePage >> isASCIICompatible [
	"The percent sign is another one."

	^ false
]

{ #category : 'tables' }
TextArabicCodePage >> makeSingles [

	^ super makeSingles
		  at: $% asInteger + 1 put: 16r66A;
		  yourself
]

{ #category : 'private' }
TextArabicCodePage >> newWriter [

	^ TextArabicCodePageWriter pages: self pages
]

{ #category : 'tables' }
TextArabicCodePage >> writableDo: aBlock [
	"The table for writing also has the bytes below 128. TextArabicCodePageWriter writes no byte without it."

	self singles withIndexDo: [ :codePoint :position | codePoint > 0 ifTrue: [ aBlock value: codePoint value: position - 1 ] ]
]
