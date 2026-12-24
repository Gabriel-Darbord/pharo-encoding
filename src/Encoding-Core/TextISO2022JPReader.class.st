"
I read ISO-2022-JP. My mode says what the next bytes mean: #ascii, #roman, #katakana or #jis0208, where two bytes make a character.

`isEscaped` is true after an escape sequence that no character follows yet. A second sequence is then wrong, although it changes the mode: a page could hide something between the two.
"
Class {
	#name : 'TextISO2022JPReader',
	#superclass : 'TextDoubleByteReader',
	#instVars : [
		'mode',
		'isEscaped'
	],
	#category : 'Encoding-Core-Reading',
	#package : 'Encoding-Core',
	#tag : 'Reading'
}

{ #category : 'initialization' }
TextISO2022JPReader >> initialize [

	super initialize.
	mode := #ascii.
	isEscaped := false
]

{ #category : 'testing' }
TextISO2022JPReader >> isSilentAt: aByte [
	"A second escape sequence in a row is wrong, so it gives a character."

	^ aByte = 16r1B and: [ isEscaped not ]
]

{ #category : 'private' }
TextISO2022JPReader >> modeAfter: second and: third [

	second = 16r24 ifTrue: [
			^ (third = 16r40 or: [ third = 16r42 ])
				  ifTrue: [ #jis0208 ]
				  ifFalse: [ nil ] ].
	third = 16r42 ifTrue: [ ^ #ascii ].
	third = 16r4A ifTrue: [ ^ #roman ].
	third = 16r49 ifTrue: [ ^ #katakana ].
	^ nil
]

{ #category : 'reading' }
TextISO2022JPReader >> readCharacters [

	[ index <= stop and: [ count < limit ] ] whileTrue: [
			| byte |
			byte := bytes at: index.
			(byte = 16r1B
				 ifTrue: [ self readEscape ]
				 ifFalse: [
						 isEscaped := false.
						 mode == #jis0208
							 ifTrue: [ self readPair: byte ]
							 ifFalse: [ self readSingle: byte ] ]) ifFalse: [ ^ self ] ]
]

{ #category : 'reading' }
TextISO2022JPReader >> readEscape [
	"In a wrong sequence, only the escape character is wrong, and the others are read again. A second sequence in a row changes the mode, and is wrong as a whole."

	| second newMode |
	index = stop ifTrue: [ ^ self wrongEscapeOrCutAfter: 1 ].
	second := bytes at: index + 1.
	(second = 16r24 or: [ second = 16r28 ]) ifFalse: [ ^ self wrongEscape ].
	index + 1 = stop ifTrue: [ ^ self wrongEscapeOrCutAfter: 2 ].
	newMode := self modeAfter: second and: (bytes at: index + 2).
	newMode ifNil: [ ^ self wrongEscape ].
	mode := newMode.
	isEscaped ifTrue: [ ^ self wrong: 3 ].
	isEscaped := true.
	index := index + 3.
	^ true
]

{ #category : 'reading' }
TextISO2022JPReader >> readPair: lead [
	"An escape sequence that cuts a pair is read again."

	| trail codePoint |
	(lead between: 16r21 and: 16r7E) ifFalse: [ ^ self wrong: 1 ].
	index = stop ifTrue: [ ^ self cutAfter: 1 ].
	trail := bytes at: index + 1.
	trail = 16r1B ifTrue: [ ^ self wrong: 1 ].
	codePoint := pairs at: (lead bitShift: 8) + trail + 1.
	codePoint = 0 ifTrue: [ ^ self wrong: 2 ].
	^ self put: codePoint skip: 2
]

{ #category : 'reading' }
TextISO2022JPReader >> readSingle: byte [

	| codePoint |
	codePoint := singles at: byte + 1.
	mode == #roman ifTrue: [
			byte = 16r5C ifTrue: [ codePoint := 16rA5 ].
			byte = 16r7E ifTrue: [ codePoint := 16r203E ] ].
	mode == #katakana ifTrue: [
			codePoint := (byte between: 16r21 and: 16r5F)
				             ifTrue: [ 16rFF61 - 16r21 + byte ]
				             ifFalse: [ -1 ] ].
	codePoint < 0 ifTrue: [ ^ self wrong: 1 ].
	^ self put: codePoint skip: 1
]

{ #category : 'private' }
TextISO2022JPReader >> wrongEscape [

	isEscaped := false.
	^ self wrong: 1
]

{ #category : 'private' }
TextISO2022JPReader >> wrongEscapeOrCutAfter: size [

	isLast ifTrue: [ ^ self wrongEscape ].
	^ self cutAfter: size
]
