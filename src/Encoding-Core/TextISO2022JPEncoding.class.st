"
I am ISO-2022-JP, the Japanese of old mails. All my bytes are below 128. Sequences that begin with the escape character change what the next bytes mean: ASCII, the Roman set of JIS, the katakana, or pairs of bytes.

```smalltalk
(TextEncoding named: 'iso-2022-jp') encode: '日' ""#[ 27 36 66 70 124 27 40 66 ]""
```

A text that I write ends in ASCII. So the bytes of a part of a text are not always a part of the bytes of the whole text.
"
Class {
	#name : 'TextISO2022JPEncoding',
	#superclass : 'TextDoubleByteEncoding',
	#category : 'Encoding-Core-Encodings',
	#package : 'Encoding-Core',
	#tag : 'Encodings'
}

{ #category : 'private' }
TextISO2022JPEncoding class >> encodingNames [

	^ #( 'ISO-2022-JP' )
]

{ #category : 'testing' }
TextISO2022JPEncoding >> isASCIICompatible [

	^ false
]

{ #category : 'tables' }
TextISO2022JPEncoding >> leadBytes [
	"No byte is always a lead byte: it depends on the escape sequence before."

	^ #(  )
]

{ #category : 'tables' }
TextISO2022JPEncoding >> makeSingles [
	"The two shift characters, SO and SI, are wrong."

	^ super makeSingles
		  at: 16r0E + 1 put: -1;
		  at: 16r0F + 1 put: -1;
		  yourself
]

{ #category : 'private' }
TextISO2022JPEncoding >> newReader [

	^ TextISO2022JPReader singles: self singles pairs: self pairs
]

{ #category : 'private' }
TextISO2022JPEncoding >> newWriter [

	^ TextISO2022JPWriter pages: self pages
]

{ #category : 'tables' }
TextISO2022JPEncoding >> pairsDo: aBlock [

	self indexNamed: 'jis0208' do: [ :pointer :codePoint |
			| row |
			row := pointer // 94.
			row < 94 ifTrue: [ aBlock value: row + 16r21 value: pointer \\ 94 + 16r21 value: codePoint ] ]
]

{ #category : 'tables' }
TextISO2022JPEncoding >> writableDo: aBlock [
	"A katakana of half width is written as one of full width."

	| numbers |
	numbers := Dictionary new.
	super writableDo: [ :codePoint :number |
			numbers at: codePoint ifAbsentPut: [ number ].
			aBlock value: codePoint value: number ].
	aBlock value: 16r2212 value: (numbers at: 16rFF0D).
	(TextEncodingData indexNamed: 'iso-2022-jp-katakana') withIndexDo: [ :codePoint :position |
		aBlock value: 16rFF60 + position value: (numbers at: codePoint) ]
]
