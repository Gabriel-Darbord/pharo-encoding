"
I read UTF-8. Bytes are wrong from the start of a character to the first byte that cannot be a part of it. That byte is read again.
"
Class {
	#name : 'TextUTF8Reader',
	#superclass : 'TextReader',
	#category : 'Encoding-Core-Reading',
	#package : 'Encoding-Core',
	#tag : 'Reading'
}

{ #category : 'reading' }
TextUTF8Reader >> readCharacters [

	| byte |
	[ index <= stop and: [ count < limit ] ] whileTrue: [
			byte := bytes at: index.
			byte < 128
				ifTrue: [
						count := count + 1.
						output wordAt: count put: byte.
						index := index + 1 ]
				ifFalse: [ (self readSequence: byte) ifFalse: [ ^ self ] ] ]
]

{ #category : 'reading' }
TextUTF8Reader >> readSequence: lead [
	"The second byte has a smaller range after some lead bytes: UTF-8 forbids the forms that are longer than needed, the surrogates, and what is above U+10FFFF."

	lead < 16rC2 ifTrue: [ ^ self wrong: 1 ].
	lead < 16rE0 ifTrue: [
			^ self
				  readSequence: (lead bitAnd: 31)
				  size: 2
				  from: 16r80
				  to: 16rBF ].
	lead < 16rF0 ifTrue: [
			^ self
				  readSequence: (lead bitAnd: 15)
				  size: 3
				  from: (lead = 16rE0
						   ifTrue: [ 16rA0 ]
						   ifFalse: [ 16r80 ])
				  to: (lead = 16rED
						   ifTrue: [ 16r9F ]
						   ifFalse: [ 16rBF ]) ].
	lead > 16rF4 ifTrue: [ ^ self wrong: 1 ].
	^ self
		  readSequence: (lead bitAnd: 7)
		  size: 4
		  from: (lead = 16rF0
				   ifTrue: [ 16r90 ]
				   ifFalse: [ 16r80 ])
		  to: (lead = 16rF4
				   ifTrue: [ 16r8F ]
				   ifFalse: [ 16rBF ])
]

{ #category : 'reading' }
TextUTF8Reader >> readSequence: leadBits size: size from: lowest to: highest [

	| codePoint lower upper |
	codePoint := leadBits.
	lower := lowest.
	upper := highest.
	1 to: size - 1 do: [ :offset |
			| byte |
			index + offset > stop ifTrue: [ ^ self cutAfter: offset ].
			byte := bytes at: index + offset.
			(byte < lower or: [ byte > upper ]) ifTrue: [ ^ self wrong: offset ].
			codePoint := (codePoint bitShift: 6) + (byte bitAnd: 63).
			lower := 16r80.
			upper := 16rBF ].
	^ self put: codePoint skip: size
]
