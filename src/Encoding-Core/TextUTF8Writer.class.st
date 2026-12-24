"
I write UTF-8. I have every character. A surrogate, which is not a character, becomes U+FFFD.
"
Class {
	#name : 'TextUTF8Writer',
	#superclass : 'TextWriter',
	#category : 'Encoding-Core-Writing',
	#package : 'Encoding-Core',
	#tag : 'Writing'
}

{ #category : 'writing' }
TextUTF8Writer >> writeCharacters [

	| codePoint |
	[ index <= stop and: [ count < limit ] ] whileTrue: [
			codePoint := (text at: index) asInteger.
			codePoint < 128
				ifTrue: [ self put: codePoint ]
				ifFalse: [
						(codePoint between: 16rD800 and: 16rDFFF) ifTrue: [ codePoint := 16rFFFD ].
						self writeSequence: codePoint ].
			index := index + 1 ]
]

{ #category : 'writing' }
TextUTF8Writer >> writeSequence: aCodePoint [

	aCodePoint < 16r800
		ifTrue: [ self put: 16rC0 + (aCodePoint bitShift: -6) ]
		ifFalse: [
				aCodePoint < 16r10000
					ifTrue: [ self put: 16rE0 + (aCodePoint bitShift: -12) ]
					ifFalse: [
							self
								put: 16rF0 + (aCodePoint bitShift: -18);
								put: 16r80 + ((aCodePoint bitShift: -12) bitAnd: 63) ].
				self put: 16r80 + ((aCodePoint bitShift: -6) bitAnd: 63) ].
	self put: 16r80 + (aCodePoint bitAnd: 63)
]
