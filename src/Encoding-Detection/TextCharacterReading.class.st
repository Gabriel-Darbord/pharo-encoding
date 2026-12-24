"
I am one way to read bytes: an encoding of several bytes, and a language that it is made for. I say what the characters of a text cost when they are read so, in the unit of TextByteReading, so that the two can be compared.

```smalltalk
| readings bytes |
bytes := #[ 147 250 150 123 140 234 ].
readings := TextDetectionModels current characterReadings.
(readings detectMin: [ :each | (each costOf: bytes) ifNil: [ SmallInteger maxVal ] ]) encoding decode: bytes. ""'日本語'""
```
"
Class {
	#name : 'TextCharacterReading',
	#superclass : 'Object',
	#instVars : [
		'encoding',
		'language',
		'characterCosts'
	],
	#category : 'Encoding-Detection-Models',
	#package : 'Encoding-Detection',
	#tag : 'Models'
}

{ #category : 'accessing' }
TextCharacterReading class >> costOfOddPlace [
	"Answer the cost of a character that is alone, or that is beside a letter of ASCII. A text in English or French with one accent looks so when it is read as Japanese."

	^ 32
]

{ #category : 'instance creation' }
TextCharacterReading class >> encoding: aTextEncoding costs: aTextCharacterCosts [

	^ self new
		  setEncoding: aTextEncoding costs: aTextCharacterCosts;
		  yourself
]

{ #category : 'computing' }
TextCharacterReading >> costOf: aByteArray [
	"Answer the cost of the characters above 127. Answer nil when too many bytes are wrong, which is more than one for 200 characters, or when there is no such character. The last character of the bytes may be cut. A character between two of ASCII is alone."

	| counts wrong total sum odd before previous |
	counts := Dictionary new.
	wrong := total := odd := 0.
	before := previous := 32.
	(encoding newDecoder decode: aByteArray) do: [ :each |
			| codePoint |
			codePoint := each asInteger.
			codePoint > 127 ifTrue: [
					total := total + 1.
					codePoint = 16rFFFD ifTrue: [ wrong := wrong + 1 ].
					counts at: codePoint put: (counts at: codePoint ifAbsent: [ 0 ]) + 1 ].
			(self isLetter: previous beside: codePoint) ifTrue: [ odd := odd + 1 ].
			(previous > 127 and: [ codePoint < 128 and: [ before < 128 ] ]) ifTrue: [ odd := odd + 1 ].
			before := previous.
			previous := codePoint ].
	(total = 0 or: [ wrong * 200 > total ]) ifTrue: [ ^ nil ].
	sum := (TextBytePairs weightOf: odd) * self class costOfOddPlace.
	counts keysAndValuesDo: [ :codePoint :count | sum := (characterCosts costOf: codePoint) * (TextBytePairs weightOf: count) + sum ].
	^ sum
]

{ #category : 'accessing' }
TextCharacterReading >> encoding [

	^ encoding
]

{ #category : 'testing' }
TextCharacterReading >> isLetter: first beside: second [
	"Answer whether one is a letter of ASCII and the other one is above ASCII."

	^ first > 127 ~= (second > 127) and: [ (Character value: (first min: second)) isLetter ]
]

{ #category : 'accessing' }
TextCharacterReading >> language [

	^ language
]

{ #category : 'printing' }
TextCharacterReading >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		nextPutAll: encoding name;
		space;
		nextPutAll: language;
		nextPut: $)
]

{ #category : 'initialization' }
TextCharacterReading >> setEncoding: aTextEncoding costs: aTextCharacterCosts [

	encoding := aTextEncoding.
	language := aTextCharacterCosts language.
	characterCosts := aTextCharacterCosts
]
