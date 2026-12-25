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
	"Answer the cost of the characters above 127. Answer nil when too many bytes are wrong, which is more than one for 200 characters, or when there is no such character. The last character of the bytes may be cut."

	| text counts sum |
	text := encoding newDecoder decode: aByteArray.
	counts := Bag new.
	text do: [ :each | each asInteger > 127 ifTrue: [ counts add: each asInteger ] ].
	(counts isEmpty or: [ (counts occurrencesOf: 16rFFFD) * 200 > counts size ]) ifTrue: [ ^ nil ].
	sum := self costOfOddPlacesIn: text.
	counts doWithOccurrences: [ :codePoint :count |
		sum := (characterCosts costOf: codePoint) * (TextBytePairs weightOf: count) + sum ].
	^ sum
]

{ #category : 'private' }
TextCharacterReading >> costOfOddPlacesIn: aString [
	"A character between two of ASCII is alone. The places count with the characters beside them, as the pairs of a TextByteReading do: in a long English text in macintosh, the few curly quotes come beside all letters, and are kana in Shift_JIS."

	| odd before previous sum |
	odd := Bag new.
	before := previous := 32.
	aString do: [ :each |
			| codePoint |
			codePoint := each asInteger.
			(self isLetter: previous beside: codePoint) ifTrue: [
					odd add: {
							previous.
							codePoint } ].
			(previous > 127 and: [ codePoint < 128 and: [ before < 128 ] ]) ifTrue: [
					odd add: {
							before.
							previous.
							codePoint } ].
			before := previous.
			previous := codePoint ].
	sum := 0.
	odd doWithOccurrences: [ :place :count | sum := (TextBytePairs weightOf: count) + sum ].
	^ sum * self class costOfOddPlace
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
