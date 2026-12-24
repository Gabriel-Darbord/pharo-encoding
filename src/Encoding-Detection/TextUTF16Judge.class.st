"
I say whether bytes without a byte order mark can be text in UTF-16, read with one order of the two bytes.

In a text, nearly all the units are characters that a text has: letters of one script, usual signs, or characters of Chinese, Japanese and Korean. The two orders can both seem right, because the letters of ASCII become Chinese characters when their bytes are exchanged. Then the first bytes tell: a text has few of them, and many second bytes.

Text in another encoding can also seem right, because two letters of ASCII make a Chinese character. So #isUsualText asks the tables of Chinese, Japanese and Korean whether the characters are usual ones.

```smalltalk
(TextUTF16Judge bestFor: #[ 0 72 0 101 0 108 0 108 0 111 ]) encoding name. ""'UTF-16BE'""
(TextUTF16Judge bestFor: #[ 1 2 3 4 5 6 7 8 ]). ""nil""
```
"
Class {
	#name : 'TextUTF16Judge',
	#superclass : 'Object',
	#instVars : [
		'bytes',
		'isBigEndian',
		'share',
		'highByteCount',
		'smallScriptShare'
	],
	#category : 'Encoding-Detection-Forms',
	#package : 'Encoding-Detection',
	#tag : 'Forms'
}

{ #category : 'instance creation' }
TextUTF16Judge class >> bestFor: aByteArray [
	"Answer the judge of the order that makes a text, or nil when none does."

	^ (self bothFor: aByteArray) detect: [ :each | each isPlausible ] ifNone: [ nil ]
]

{ #category : 'instance creation' }
TextUTF16Judge class >> bothFor: aByteArray [
	"Answer the judges of both orders. The one with fewer first bytes comes first."

	^ (#( false true ) collect: [ :each |
			   self new
				   setBytes: aByteArray isBigEndian: each;
				   yourself ]) sorted: [ :a :b | a highByteCount <= b highByteCount ]
]

{ #category : 'accessing' }
TextUTF16Judge >> costOfWideCharacters [
	"Answer what a character from 16r2000 costs on average in Chinese, Japanese or Korean, in the language where it costs least. In a real text this is about 40. When two letters of another encoding make each character, it is above 60. Fewer than four characters say nothing."

	| units |
	units := ((1 to: (bytes size min: 2048) // 2) collect: [ :index | self unitAt: index ]) select: [ :each | each >= 16r2000 ].
	units size < 4 ifTrue: [ ^ TextCharacterCosts costOfOthers ].
	^ (TextDetectionModels current characterCosts collect: [ :each | units sum: [ :unit | each costOf: unit ] ]) min / units size
]

{ #category : 'private' }
TextUTF16Judge >> countUnits [
	"Some thousands of units are enough. A letter counts when the letter before it, wherever it is, comes from a near block."

	| size good small highBytes block |
	size := (bytes size min: 16384) // 2.
	good := small := 0.
	highBytes := Set new.
	block := nil.
	1 to: size do: [ :index |
			| unit |
			unit := self unitAt: index.
			highBytes add: unit // 256.
			unit < 16r2000 ifTrue: [ small := small + 1 ].
			((self isCommon: unit) or: [ self isPairAt: index of: size ])
				ifTrue: [ good := good + 1 ]
				ifFalse: [
						(self isLetter: unit) ifTrue: [
								(block isNil or: [ (block - (unit // 256)) abs <= 1 ]) ifTrue: [ good := good + 1 ].
								block := unit // 256 ] ] ].
	highByteCount := highBytes size.
	share := good / (size max: 1).
	smallScriptShare := small / (size max: 1)
]

{ #category : 'accessing' }
TextUTF16Judge >> encoding [

	^ TextEncoding named: (isBigEndian
			   ifTrue: [ 'utf-16be' ]
			   ifFalse: [ 'utf-16le' ])
]

{ #category : 'accessing' }
TextUTF16Judge >> highByteCount [
	"Answer how many different first bytes the units have."

	^ highByteCount
]

{ #category : 'testing' }
TextUTF16Judge >> isCommon: unit [
	"Answer whether a text in any script can have the character: ASCII, Latin, the usual signs, and the characters of Chinese, Japanese and Korean, which have too many blocks for the rule on letters."

	unit < 32 ifTrue: [ ^ #( 9 10 12 13 ) includes: unit ].
	^ (unit between: 32 and: 126) or: [
			  (unit between: 160 and: 591) or: [
					  (unit between: 16r2000 and: 16r27BF) or: [
							  (unit between: 16r3000 and: 16r33FF) or: [
									  (unit between: 16r4E00 and: 16r9FFF) or: [
											  (unit between: 16rAC00 and: 16rD7A3) or: [
												  (unit between: 16rF900 and: 16rFAFF) or: [ (unit between: 16rFE30 and: 16rFFEF) or: [ unit = 16rFEFF ] ] ] ] ] ] ] ]
]

{ #category : 'testing' }
TextUTF16Judge >> isLetter: unit [
	"Answer whether the unit is in the blocks of the small scripts: from IPA to Georgian, and those up to Greek Extended."

	^ unit between: 592 and: 16r1FFF
]

{ #category : 'testing' }
TextUTF16Judge >> isPairAt: index of: size [
	"Answer whether the unit is a half of a surrogate pair."

	| unit |
	unit := self unitAt: index.
	(unit between: 16rD800 and: 16rDBFF) ifTrue: [ ^ index = size or: [ (self unitAt: index + 1) between: 16rDC00 and: 16rDFFF ] ].
	^ (unit between: 16rDC00 and: 16rDFFF) and: [ index > 1 and: [ (self unitAt: index - 1) between: 16rD800 and: 16rDBFF ] ]
]

{ #category : 'testing' }
TextUTF16Judge >> isPlausible [

	^ share >= 0.95
]

{ #category : 'testing' }
TextUTF16Judge >> isUsualText [
	"Answer whether the characters are usual ones. Bytes in another encoding can be plausible too, because two letters of ASCII make a Chinese character. But it is mostly a rare one. When most characters are below 16r2000, every second byte is a control character, and no text in another encoding looks so."

	^ smallScriptShare > 0.5 or: [ self costOfWideCharacters < 54 ]
]

{ #category : 'initialization' }
TextUTF16Judge >> setBytes: aByteArray isBigEndian: aBoolean [

	bytes := aByteArray.
	isBigEndian := aBoolean.
	self countUnits
]

{ #category : 'accessing' }
TextUTF16Judge >> share [
	"Answer the share of the units that a text can have."

	^ share
]

{ #category : 'private' }
TextUTF16Judge >> unitAt: index [

	| first second |
	first := bytes at: index * 2 - 1.
	second := bytes at: index * 2.
	^ isBigEndian
		  ifTrue: [ first * 256 + second ]
		  ifFalse: [ second * 256 + first ]
]
