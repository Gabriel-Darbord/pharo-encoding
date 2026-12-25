"
I write a text of today as a program with an old encoding would have written it. The text of today has characters that the old encodings do not have, and old files have others in their place:

- Romanian has s and t with a comma below. All but ISO-8859-16 have them with a cedilla;
- Vietnamese has letters with two marks. In windows-1258 the second mark is a character of its own, after the letter;
- Persian has its own ye. windows-1256 has the one of Arabic;
- quotation marks and dashes become those of ASCII.

```smalltalk
(TextLegacyForm for: (TextEncoding named: 'iso-8859-2')) encode: 'Ținut'. ""#[222 105 110 117 116]""
```

A character that has no other form is left out.
"
Class {
	#name : 'TextLegacyForm',
	#superclass : 'Object',
	#instVars : [
		'encoding',
		'bytes'
	],
	#classInstVars : [
		'forms'
	],
	#category : 'Encoding-Detection-Generator-Tables',
	#package : 'Encoding-Detection-Generator',
	#tag : 'Tables'
}

{ #category : 'instance creation' }
TextLegacyForm class >> for: aTextEncoding [

	^ self new
		  encoding: aTextEncoding;
		  yourself
]

{ #category : 'accessing' }
TextLegacyForm class >> formFor: codePoint [
	"Answer the string to write in place of a character, or nil."

	^ self forms at: codePoint ifAbsent: [ nil ]
]

{ #category : 'private' }
TextLegacyForm class >> forms [

	^ forms ifNil: [ forms := self makeForms ]
]

{ #category : 'private' }
TextLegacyForm class >> makeForms [

	| result |
	result := Dictionary new.
	self vietnameseLetters keysAndValuesDo: [ :base :letters |
			letters withIndexDo: [ :letter :index |
					result
						at: letter asInteger
						put: base asString , (Character value: (#( 16r300 16r309 16r303 16r301 16r323 ) at: index)) asString.
					result
						at: letter asUppercase asInteger
						put: base asUppercase asString , (Character value: (#( 16r300 16r309 16r303 16r301 16r323 ) at: index)) asString ] ].
	#( 16r219 16r15F 16r218 16r15E 16r21B 16r163 16r21A 16r162 16r6CC 16r64A 16r6A9 16r643 ) pairsDo: [ :new :old |
		result at: new put: (Character value: old) asString ].
	#( 16r2018 '''' 16r2019 '''' 16r201A '''' 16r201C '"' 16r201D '"' 16r201E '"' 16rAB '"' 16rBB '"' 16r2010 '-' 16r2011 '-' 16r2013
	   '-' 16r2014 '-' 16r2212 '-' 16r2026 '...' 16rA0 ' ' 16r202F ' ' 16r2009 ' ' ) pairsDo: [ :new :old | result at: new put: old ].
	^ result
]

{ #category : 'private' }
TextLegacyForm class >> vietnameseLetters [
	"Answer for each vowel its forms with the five tones: grave, hook, tilde, acute and dot below."

	^ {
		  ($a -> 'àảãáạ').
		  ($ă -> 'ằẳẵắặ').
		  ($â -> 'ầẩẫấậ').
		  ($e -> 'èẻẽéẹ').
		  ($ê -> 'ềểễếệ').
		  ($i -> 'ìỉĩíị').
		  ($o -> 'òỏõóọ').
		  ($ô -> 'ồổỗốộ').
		  ($ơ -> 'ờởỡớợ').
		  ($u -> 'ùủũúụ').
		  ($ư -> 'ừửữứự').
		  ($y -> 'ỳỷỹýỵ') } asDictionary
]

{ #category : 'testing' }
TextLegacyForm >> covers: aString [
	"Answer whether a text of this kind can be in my encoding. At most one letter in 200 has no place in it, even in another form. A script that is not Latin can miss one in 25: its text has no other encoding of one byte that is better, as for Persian in ISO-8859-6 and for old Greek letters."

	| letters missing upper |
	letters := missing := upper := 0.
	aString do: [ :each |
			each isLetter ifTrue: [
					letters := letters + 1.
					each asInteger > 127 ifTrue: [ upper := upper + 1 ].
					(self hasPlaceFor: each) ifFalse: [ missing := missing + 1 ] ] ].
	^ missing * (upper * 2 > letters
		   ifTrue: [ 25 ]
		   ifFalse: [ 200 ]) <= letters
]

{ #category : 'writing' }
TextLegacyForm >> encode: aString [
	"Answer the bytes of the text in my encoding, which has one byte for a character."

	^ ByteArray streamContents: [ :stream | aString do: [ :each | self writeCodePoint: each asInteger on: stream ] ]
]

{ #category : 'accessing' }
TextLegacyForm >> encoding: aTextEncoding [
	"Keep the byte of each character. A Unicode encoding has them all, and an encoding of several bytes is asked for each one."

	encoding := aTextEncoding.
	bytes := Dictionary new.
	aTextEncoding isSingleByte ifFalse: [ ^ self ].
	0 to: 127 do: [ :each | bytes at: each put: each ].
	aTextEncoding index withIndexDo: [ :codePoint :index |
		codePoint > 0 ifTrue: [ bytes at: codePoint ifAbsentPut: [ index + 127 ] ] ]
]

{ #category : 'testing' }
TextLegacyForm >> hasPlaceFor: aCharacter [

	(bytes includesKey: aCharacter asInteger) ifTrue: [ ^ true ].
	^ (self class formFor: aCharacter asInteger)
		  ifNil: [ false ]
		  ifNotNil: [ :form | form allSatisfy: [ :part | bytes includesKey: part asInteger ] ]
]

{ #category : 'writing' }
TextLegacyForm >> rewrite: aString [
	"Answer the text with only the characters of my encoding."

	^ encoding decode: (self encode: aString)
]

{ #category : 'private' }
TextLegacyForm >> writeCodePoint: codePoint on: aStream [

	bytes
		at: codePoint
		ifPresent: [ :byte | aStream nextPut: byte ]
		ifAbsent: [
		(self class formFor: codePoint) ifNotNil: [ :form | form do: [ :each | self writeCodePoint: each asInteger on: aStream ] ] ]
]
