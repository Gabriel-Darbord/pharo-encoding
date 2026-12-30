"
I write a text of today as a program with an old encoding would have written it. The text of today has characters that the old encodings do not have, and old files have others in their place:

- Romanian has s and t with a comma below. All but ISO-8859-16 have them with a cedilla;
- Vietnamese has letters with two marks. In windows-1258 the second mark is a character of its own, after the letter;
- Persian has its own ye. windows-1256 has the one of Arabic;
- Arabic has a code page of DOS, IBM864, with the forms of the letters and not the letters. I take a letter as written there when the page has one of its forms;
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

{ #category : 'private' }
TextLegacyForm class >> arabicForms [
	"Answer for each letter of Arabic the first form of it that the code page 864 has. The guess takes all forms of a letter for the same one. The forms of lam with alef stand for two letters, so they are left out. The page does not have alef with a hamza below."

	| result |
	result := Dictionary new.
	(TextEncodingGuesser encodingNamed: 'IBM864') index do: [ :form |
			| letter |
			letter := TextByteReading letterOf: form.
			(letter = form or: [ form > 16rFEF4 ]) ifFalse: [ result at: letter ifAbsentPut: [ (Character value: form) asString ] ] ].
	result at: 16r625 put: (result at: 16r627).
	^ result
]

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
	result := self arabicForms.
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
	"A form can have a form of its own: the ye of Persian becomes the one of Arabic, and this one its form in the code page 864."

	(bytes includesKey: aCharacter asInteger) ifTrue: [ ^ true ].
	^ (self class formFor: aCharacter asInteger)
		  ifNil: [ false ]
		  ifNotNil: [ :form | form allSatisfy: [ :part | self hasPlaceFor: part ] ]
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
