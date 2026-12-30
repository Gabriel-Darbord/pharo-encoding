"
I am one way to read bytes: an encoding of one byte, and a language. I say what the bytes of a text cost when they are read so. The unit is a quarter of a bit: a pair of bytes that is twice as rare costs 4 more. The reading that costs least is the most probable one.

The cost of a character has three parts:

- its class after the class of the character before, from the TextLanguageModel of the language;
- for a character that is not usual in the language, how rare it is in all languages, and 10 more; for a byte that stands for no character, 80 more;
- for a capital, what comes before it: `eÉ` is rare, `É` after a space is not.

Some signs, such as the one of copyright, are rare in the texts that the tables come from, and usual in files. TextByteReading class>>#signsOfFiles names them. They do not count as very rare where they belong: `© 2003`. Beside a letter they do: `Stra§e` is the word `Straße` in another encoding. TextByteReading class>>#signsAfterLetters, #signsBeforeLetters and #signsBeforeCapitals name the signs that can stand there.

The code pages of DOS have characters that draw lines. Programs made frames, tables and listings of directories of them. Such a character has arms to its left and to its right. Two neighbours whose arms meet cost little, as in `╔════╗`, and so does a frame beside a space. A corner whose line is cut costs more. So letters of another encoding do not look like a frame by chance.

A row of the same character that stands alone is a line of a frame, or a row of signs such as `····`. It costs little then. A letter does not stand so, and costs much: `ÄÄÄÄ`.

In a language with another alphabet, such as Russian, each word has letters above 127. A text where no two of them follow each other is not in such a language, so it costs more. Else the sign `·` before each line of a list is the Russian word `и` in the code page 855.

Arabic in the code page 864 has a character for each form of a letter. I count them as the letter, and a form that joins the next letter costs more at the end of a word. Files of DOS in Hebrew and Arabic can have their lines from left to right, as the screen showed them. #backwards answers a reading for these.

English has rules of its own, because its words are in ASCII and its tables come from an encyclopedia:

- a sign beside a letter costs nothing more, as in `ACME© 1999` or `3£each`;
- a curly quote is as usual as a straight one;
- a letter that ISO-8859-1 does not have is not usual. The encyclopedia has names with `č`, and files have more often `è`.

```smalltalk
TextDetectionModels current readings size > 100. ""true""
```
"
Class {
	#name : 'TextByteReading',
	#superclass : 'Object',
	#instVars : [
		'encoding',
		'language',
		'size',
		'costs',
		'classes',
		'surcharges',
		'kinds',
		'costsAfterLetter',
		'costsBeforeLetter',
		'costsBeforeCapital',
		'links',
		'isBackwards',
		'leftArms',
		'rightArms',
		'rowCosts',
		'hasOtherAlphabet'
	],
	#category : 'Encoding-Detection-Models',
	#package : 'Encoding-Detection',
	#tag : 'Models'
}

{ #category : 'private' }
TextByteReading class >> armsOf: codePoint among: listsOfCharacters [
	"Answer 0 for a character that is not of a frame, 2 or 3 when its line goes on at this side, as a single or a double one, 4 for an area, and 1 when nothing goes on."

	| character |
	(self isOfFrame: codePoint) ifFalse: [ ^ 0 ].
	codePoint >= 16r2580 ifTrue: [ ^ 4 ].
	character := Character value: codePoint.
	^ (listsOfCharacters findFirst: [ :each | each includes: character ]) + 1
]

{ #category : 'accessing' }
TextByteReading class >> costInFrame [
	"Answer what a character of a frame costs beside another one that it fits. A word of capitals can be such characters in another encoding, so this is not much less than what a pair of letters costs."

	^ 28
]

{ #category : 'accessing' }
TextByteReading class >> costInLine [
	"Answer what a character of a frame costs after one whose line it goes on with, as in `╔═`."

	^ 8
]

{ #category : 'accessing' }
TextByteReading class >> costOfCutLine [
	"Answer what it costs more when a corner has nothing at its right, where its line should go on."

	^ 48
]

{ #category : 'accessing' }
TextByteReading class >> costOfLetterAfterDigit [
	"Answer what a small letter that is not in ASCII costs more just after a digit. A sign stands there more often: `3£`, `20°`."

	^ 16
]

{ #category : 'accessing' }
TextByteReading class >> costOfLetterInRow [
	"Answer what a letter costs more when a long row of it stands alone between spaces."

	^ 100
]

{ #category : 'accessing' }
TextByteReading class >> costOfSignOfFiles [
	"Answer how rare a sign of #signsOfFiles is at most, when it stands where it belongs."

	^ 16
]

{ #category : 'accessing' }
TextByteReading class >> costOfTextWithoutWord [
	"Answer what a text costs more in a language with another alphabet, when none of its words has two letters of it. There is hardly such a text."

	^ 100
]

{ #category : 'accessing' }
TextByteReading class >> costOfWrongForm [
	"Answer what it costs more when a form of Arabic that joins the next letter has none."

	^ 24
]

{ #category : 'accessing' }
TextByteReading class >> dashes [
	"Answer the dashes among #signsOfFiles. They stand between two words with a space or without one."

	^ #( 16r2013 16r2014 )
]

{ #category : 'instance creation' }
TextByteReading class >> encoding: aTextEncoding model: aLanguageModel rarities: aDictionary [
	"aDictionary has the cost of each character among those that are not usual in their language."

	^ self new
		  setEncoding: aTextEncoding model: aLanguageModel rarities: aDictionary;
		  yourself
]

{ #category : 'testing' }
TextByteReading class >> isAtStart: codePoint [
	"Answer whether a frame, a line or an area can begin with the character, after a space."

	^ (#( 1 4 ) includes: (self leftArmOf: codePoint)) or: [ self isOfLine: codePoint ]
]

{ #category : 'testing' }
TextByteReading class >> isInRows: codePoint [
	"Answer whether people put many of this character in a row: a sign, a line or an area, but no corner of a frame."

	codePoint < 160 ifTrue: [ ^ false ].
	(TextLanguageModel isInWord: codePoint) ifTrue: [ ^ false ].
	^ (self isOfFrame: codePoint) not or: [ codePoint >= 16r2580 or: [ self isOfLine: codePoint ] ]
]

{ #category : 'testing' }
TextByteReading class >> isJoiningForm: codePoint [
	"Answer whether the character is a form of Arabic that joins the next letter: the third or the fourth form of its letter."

	^ (codePoint between: 16rFE80 and: 16rFEF4) and: [ (self letterOf: codePoint - 2) = (self letterOf: codePoint) ]
]

{ #category : 'testing' }
TextByteReading class >> isOfFrame: codePoint [
	"Answer whether the character draws lines or fills areas. Programs of DOS made frames, tables and pictures of them."

	^ codePoint between: 16r2500 and: 16r25A0
]

{ #category : 'testing' }
TextByteReading class >> isOfLine: codePoint [
	"Answer whether the character draws only one straight line: ─ │ ═ ║."

	^ #( 16r2500 16r2502 16r2550 16r2551 ) includes: codePoint
]

{ #category : 'testing' }
TextByteReading class >> isSignOfFiles: codePoint [

	^ (self signsOfFiles includes: codePoint) or: [ self isOfFrame: codePoint ]
]

{ #category : 'accessing' }
TextByteReading class >> leftArmOf: codePoint [
	"Answer how the line of a character goes on at its left. See #armsOf:among:."

	^ self armsOf: codePoint among: #( '─┐┘┤┬┴┼╖╜╢╥╨╫' '═╗╝╣╦╩╬╕╛╡╤╧╪' )
]

{ #category : 'accessing' }
TextByteReading class >> letterOf: codePoint [
	"Answer the letter of a form of Arabic, or the same code point for all other characters. The code page 864 has the forms, and the tables count the letters. Unicode has the forms of each letter one after another, from U+FE80. The last ones are of lam with alef, which count as lam."

	| form |
	codePoint = 16rFE7D ifTrue: [ ^ 16r651 ].
	(codePoint between: 16rFE80 and: 16rFEFC) ifFalse: [ ^ codePoint ].
	form := 16rFE80.
	(16r621 to: 16r63A) , (16r641 to: 16r64A)
		with: #( 1 2 2 2 2 4 2 4 2 4 4 4 4 4 2 2 2 2 4 4 4 4 4 4 4 4 4 4 4 4 4 4 4 2 2 4 )
		do: [ :letter :count |
				form := form + count.
				codePoint < form ifTrue: [ ^ letter ] ].
	^ 16r644
]

{ #category : 'accessing' }
TextByteReading class >> plainForms [
	"Answer the straight quote of ASCII for each curly one."

	^ {
		  (16r2018 -> 16r27).
		  (16r2019 -> 16r27).
		  (16r201C -> 16r22).
		  (16r201D -> 16r22) } asDictionary
]

{ #category : 'accessing' }
TextByteReading class >> rightArmOf: codePoint [
	"Answer how the line of a character goes on at its right. See #armsOf:among:."

	^ self armsOf: codePoint among: #( '─┌└├┬┴┼╓╙╟╥╨╫' '═╔╚╠╦╩╬╒╘╞╤╧╪' )
]

{ #category : 'accessing' }
TextByteReading class >> signsAfterLetters [
	"Answer those of #signsOfFiles that can follow a letter with no space between: ® ° ’ ” … ™."

	^ #( 16rAE 16rB0 16r2019 16r201D 16r2026 16r2122 )
]

{ #category : 'accessing' }
TextByteReading class >> signsBeforeCapitals [
	"Answer those of #signsOfFiles that a capital can follow with no space between: also ©, as in ©Example."

	^ self signsBeforeLetters , #( 16rA9 )
]

{ #category : 'accessing' }
TextByteReading class >> signsBeforeLetters [
	"Answer those of #signsOfFiles, and the lines, that a letter can follow with no space between: ° µ ‘ ’ “ … ─ ═. A listing of directories has a name just after a line."

	^ #( 16rB0 16rB5 16r2018 16r2019 16r201C 16r2026 16r2500 16r2550 )
]

{ #category : 'accessing' }
TextByteReading class >> signsOfFiles [
	"Answer the code points of the signs that programs, letters and lists have. The last two are the sides of a table. The tables of costs come from an encyclopedia, which seldom has a copyright sign or a price. The list is an opinion, not a count."

	^ #( 16rA3 16rA7 16rA9 16rAE 16rB0 16rB1 16rB5 16rB7 16rBD 16rD7 16r2013 16r2014 16r2018 16r2019 16r201C 16r201D 16r2022 16r2026
	     16r20AC 16r2122 16r2502 16r2551 )
]

{ #category : 'accessing' }
TextByteReading >> backwards [
	"Answer a reading of the same encoding for a file that has its lines from left to right, as the screen of DOS showed them. The letters of Arabic and Hebrew then come in the opposite order."

	^ self copy beBackwards
]

{ #category : 'initialization' }
TextByteReading >> beBackwards [

	isBackwards := true
]

{ #category : 'private' }
TextByteReading >> classOf: codePoint in: aLanguageModel [
	"Answer the class of a character. The tables of English come from an encyclopedia, and files differ from it in two ways. They have curly quotes where it has straight ones, so a curly quote is as usual as a straight one. And they seldom have names from all countries, so a letter that is not in ISO-8859-1 is not usual."

	self isOfPlainWords ifFalse: [ ^ aLanguageModel classOf: codePoint ].
	^ (self isFarLetter: codePoint)
		  ifTrue: [ size - 2 ]
		  ifFalse: [ aLanguageModel classOf: (self class plainForms at: codePoint ifAbsent: [ codePoint ]) ]
]

{ #category : 'computing' }
TextByteReading >> costOf: aTextBytePairs [
	"Answer the cost of the pairs that have a byte above 127."

	| sum |
	sum := self costOfRowsIn: aTextBytePairs.
	(hasOtherAlphabet and: [ aTextBytePairs hasWord not ]) ifTrue: [ sum := sum + self class costOfTextWithoutWord ].
	aTextBytePairs upperDo: [ :first :second :weight | sum := (self costOfPair: first and: second) * weight + sum ].
	^ sum
]

{ #category : 'computing' }
TextByteReading >> costOf: second after: first [

	^ (costs at: (classes at: first + 1) * size + (classes at: second + 1) + 1) + (surcharges at: second + 1)
	  + (self letterCostOf: second after: first) + (self placeCostOf: first before: second) + (self formCostOf: first before: second)
]

{ #category : 'computing' }
TextByteReading >> costOfPair: first and: second [
	"A frame stands as it is also when the letters are in the opposite order."

	| cost |
	cost := self frameCostOf: second after: first.
	cost > 0 ifTrue: [ ^ cost ].
	^ isBackwards
		  ifTrue: [ self costOf: first after: second ]
		  ifFalse: [ self costOf: second after: first ]
]

{ #category : 'private' }
TextByteReading >> costOfRowsIn: aTextBytePairs [
	"Nobody writes a long row of one letter between two spaces. It is a line in another encoding."

	| sum |
	sum := 0.
	aTextBytePairs rowsDo: [ :byte :weight |
		(kinds at: byte + 1) = 0 ifFalse: [ sum := self class costOfLetterInRow * weight + sum ] ].
	^ sum
]

{ #category : 'private' }
TextByteReading >> costsOf: codePoints discounts: discounts allowed: signs [
	"Answer for each byte what is added when the character stands on this side of a letter. A line does stand beside a word in a narrow table, but less often than with a space between."

	^ codePoints with: discounts collect: [ :codePoint :discount |
			  ((signs includes: codePoint) or: [ self isOfPlainWords and: [ (self class isOfFrame: codePoint) not ] ])
				  ifTrue: [ 0 ]
				  ifFalse: [
						  (self class isOfLine: codePoint)
							  ifTrue: [ discount // 2 ]
							  ifFalse: [ discount ] ] ]
]

{ #category : 'private' }
TextByteReading >> discountOf: codePoint class: aClass rarities: aDictionary [
	"Answer how much less a sign of files, or a character that a frame, a line or an area begins with, costs than the tables say."

	aClass < (size - 2) ifTrue: [ ^ 0 ].
	((self class signsOfFiles includes: codePoint) or: [ self class isAtStart: codePoint ]) ifFalse: [ ^ 0 ].
	^ (aDictionary at: codePoint ifAbsent: [ 60 ]) - self class costOfSignOfFiles max: 0
]

{ #category : 'accessing' }
TextByteReading >> encoding [

	^ encoding
]

{ #category : 'private' }
TextByteReading >> formCostOf: first before: second [
	"Answer what it costs more when a space or a sign comes after a character that joins the next one."

	^ (kinds at: second + 1) = 0
		  ifTrue: [ links at: first + 1 ]
		  ifFalse: [ 0 ]
]

{ #category : 'private' }
TextByteReading >> frameCostOf: second after: first [
	"Answer what a character of a row or of a frame costs after another one that it fits, or 0. A line must go on: `╔═` fits, and `╚╣` does not. An area fits an end."

	| right left |
	first = second ifTrue: [ ^ rowCosts at: second + 1 ].
	right := rightArms at: first + 1.
	right = 0 ifTrue: [ ^ 0 ].
	left := leftArms at: second + 1.
	(right between: 2 and: 3) ifTrue: [
			^ right = left
				  ifTrue: [ self class costInLine ]
				  ifFalse: [ 0 ] ].
	^ (left = 1 or: [ left = 4 ])
		  ifTrue: [ self class costInFrame ]
		  ifFalse: [ 0 ]
]

{ #category : 'testing' }
TextByteReading >> hasFrameIn: first and: second [
	"Answer whether one of the two bytes is a character of a frame."

	^ (rightArms at: first + 1) + (rightArms at: second + 1) > 0
]

{ #category : 'initialization' }
TextByteReading >> initialize [

	super initialize.
	isBackwards := false
]

{ #category : 'private' }
TextByteReading >> is: codePoint inPlaceAfter: previousKind [
	"Answer whether a sign can follow a character of this kind. A dash can stand between two words without a space, and a line of a table beside a word."

	previousKind = 0 ifTrue: [ ^ true ].
	^ (self class signsAfterLetters includes: codePoint) or: [
		  (self class dashes includes: codePoint) or: [ self class isOfLine: codePoint ] ]
]

{ #category : 'private' }
TextByteReading >> is: codePoint inPlaceBefore: nextKind [
	"Answer whether a character of this kind can follow a sign."

	(nextKind = 0 or: [ (self class dashes includes: codePoint) or: [ self class isOfLine: codePoint ] ]) ifTrue: [ ^ true ].
	^ (nextKind = 3
		   ifTrue: [ self class signsBeforeCapitals ]
		   ifFalse: [ self class signsBeforeLetters ]) includes: codePoint
]

{ #category : 'testing' }
TextByteReading >> isFarLetter: codePoint [
	"Answer whether the character is a letter that ISO-8859-1 does not have."

	^ codePoint > 255 and: [ TextLanguageModel isInWord: codePoint ]
]

{ #category : 'testing' }
TextByteReading >> isOfPlainWords [
	"Answer whether the words of the language are in ASCII. Then a sign beside a letter is mostly what it seems, and no letter of another encoding: `ACME© 1999`, `3£each`, `one word—and another`."

	^ language = 'en'
]

{ #category : 'private' }
TextByteReading >> kindOf: codePoint [
	"Answer 3 for a capital, 2 for a small letter, 1 for another part of a word, and 0 for the rest."

	| character |
	character := Character value: codePoint.
	character isUppercase ifTrue: [ ^ 3 ].
	character isLowercase ifTrue: [ ^ 2 ].
	^ (TextLanguageModel isInWord: codePoint)
		  ifTrue: [ 1 ]
		  ifFalse: [ 0 ]
]

{ #category : 'accessing' }
TextByteReading >> language [

	^ language
]

{ #category : 'private' }
TextByteReading >> letterCostOf: second after: first [
	"A capital is rare inside a word and just after a digit, but not in a word of capitals. So `3£each` is not `3Łeach`, nor `3úeach`."

	| kind isAfterDigit |
	kind := kinds at: second + 1.
	kind < 2 ifTrue: [ ^ 0 ].
	isAfterDigit := first between: 16r30 and: 16r39.
	kind = 2 ifTrue: [
			^ (isAfterDigit and: [ second > 127 ])
				  ifTrue: [ self class costOfLetterAfterDigit ]
				  ifFalse: [ 0 ] ].
	^ (isAfterDigit or: [ (kinds at: first + 1) between: 1 and: 2 ])
		  ifTrue: [ 32 ]
		  ifFalse: [ 8 ]
]

{ #category : 'private' }
TextByteReading >> linkOf: codePoint [
	"Answer what it costs when the character does not join the next one: something for a corner of a frame and for a form of Arabic that joins, and 0 for the rest."

	(self class isJoiningForm: codePoint) ifTrue: [ ^ self class costOfWrongForm ].
	^ ((self class isOfLine: codePoint) not and: [ (self class rightArmOf: codePoint) between: 2 and: 3 ])
		  ifTrue: [ self class costOfCutLine ]
		  ifFalse: [ 0 ]
]

{ #category : 'private' }
TextByteReading >> placeCostOf: first before: second [
	"A sign of files that stands where it does not belong, beside a letter, is as rare as the tables say. It is mostly a letter of another encoding."

	| cost kind |
	cost := (kinds at: first + 1) > 0
		        ifTrue: [ costsAfterLetter at: second + 1 ]
		        ifFalse: [ 0 ].
	kind := kinds at: second + 1.
	kind = 0 ifTrue: [ ^ cost ].
	^ cost + ((kind = 3
		    ifTrue: [ costsBeforeCapital ]
		    ifFalse: [ costsBeforeLetter ]) at: first + 1)
]

{ #category : 'printing' }
TextByteReading >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		nextPutAll: encoding name;
		space;
		nextPutAll: language;
		nextPut: $)
]

{ #category : 'private' }
TextByteReading >> rowCostOf: codePoint [
	"Answer what a character costs after the same one, or 0 when it does not come in rows."

	(self class isInRows: codePoint) ifFalse: [ ^ 0 ].
	^ (self class isOfLine: codePoint)
		  ifTrue: [ self class costInLine ]
		  ifFalse: [ self class costInFrame ]
]

{ #category : 'initialization' }
TextByteReading >> setEncoding: aTextEncoding model: aLanguageModel rarities: aDictionary [
	"The index has 0 for a byte without a character. Take it for a control character, which is as wrong in a text."

	| codePoints discounts |
	encoding := aTextEncoding.
	language := aLanguageModel language.
	hasOtherAlphabet := aLanguageModel hasOtherAlphabet.
	size := aLanguageModel size.
	costs := aLanguageModel costs.
	codePoints := (0 to: 127) , (aTextEncoding index collect: [ :each | each max: 128 ]).
	self setPlacesOf: codePoints.
	codePoints := codePoints collect: [ :each | self class letterOf: each ].
	classes := codePoints collect: [ :each | self classOf: each in: aLanguageModel ] as: ByteArray.
	kinds := codePoints collect: [ :each | self kindOf: each ] as: ByteArray.
	discounts := (1 to: 256) collect: [ :index |
		             self discountOf: (codePoints at: index) class: (classes at: index) rarities: aDictionary ].
	surcharges := (1 to: 256)
		              collect: [ :index |
		              (self surchargeOf: (codePoints at: index) class: (classes at: index) rarities: aDictionary)
		              - (discounts at: index) ]
		              as: ByteArray.
	costsAfterLetter := self costsOf: codePoints discounts: discounts allowed: self class signsAfterLetters.
	costsBeforeLetter := self costsOf: codePoints discounts: discounts allowed: self class signsBeforeLetters.
	costsBeforeCapital := self costsOf: codePoints discounts: discounts allowed: self class signsBeforeCapitals
]

{ #category : 'initialization' }
TextByteReading >> setPlacesOf: codePoints [
	"Keep for each byte what its character fits."

	leftArms := codePoints collect: [ :each | self class leftArmOf: each ] as: ByteArray.
	rightArms := codePoints collect: [ :each | self class rightArmOf: each ] as: ByteArray.
	links := codePoints collect: [ :each | self linkOf: each ] as: ByteArray.
	rowCosts := codePoints collect: [ :each | self rowCostOf: each ] as: ByteArray
]

{ #category : 'computing' }
TextByteReading >> signsIn: aTextBytePairs [
	"Answer the bytes that are signs of files here, and that stand where such a sign belongs. When one in eight or more is in a wrong place, the byte is a letter of another encoding."

	| signs all wrong count |
	signs := Dictionary new.
	encoding index withIndexDo: [ :codePoint :index |
		(self class isSignOfFiles: codePoint) ifTrue: [ signs at: index + 127 put: codePoint ] ].
	all := Bag new.
	wrong := Bag new.
	count := [ :byte :weight :isInPlace |
		         all add: byte withOccurrences: weight.
		         isInPlace ifFalse: [ wrong add: byte withOccurrences: weight ] ].
	aTextBytePairs upperDo: [ :first :second :weight |
			signs
				at: first
				ifPresent: [ :sign | count value: first value: weight value: (self is: sign inPlaceBefore: (kinds at: second + 1)) ].
			signs
				at: second
				ifPresent: [ :sign | count value: second value: weight value: (self is: sign inPlaceAfter: (kinds at: first + 1)) ] ].
	^ signs keys select: [ :byte | (all includes: byte) and: [ (wrong occurrencesOf: byte) * 8 < (all occurrencesOf: byte) ] ]
]

{ #category : 'private' }
TextByteReading >> surchargeOf: codePoint class: aClass rarities: aDictionary [
	"Answer what a character costs above the cost of its class. The last two classes are for the characters that the language seldom has."

	| cost |
	codePoint < 128 ifTrue: [ ^ 0 ].
	codePoint < 160 ifTrue: [ ^ 80 ].
	aClass < (size - 2) ifTrue: [ ^ 0 ].
	cost := 10 + (aDictionary at: codePoint ifAbsent: [ 60 ]).
	^ (self isOfPlainWords and: [ self isFarLetter: codePoint ])
		  ifTrue: [ cost + 16 ]
		  ifFalse: [ cost ]
]
