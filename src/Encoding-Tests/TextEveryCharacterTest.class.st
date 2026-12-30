"
I write each character of Unicode in each encoding and read it again. The character that comes back must be the same, except for those that the standard changes. The characters that an encoding refuses must be those that it does not read, except for those that the standard reads and does not write.
"
Class {
	#name : 'TextEveryCharacterTest',
	#superclass : 'TestCase',
	#category : 'Encoding-Tests-Tests',
	#package : 'Encoding-Tests',
	#tag : 'Tests'
}

{ #category : 'asserting' }
TextEveryCharacterTest >> assertEveryCharacterIn: anEncoding [
	"Write all the characters in blocks, and read each block again."

	| changes writable |
	changes := self changesIn: anEncoding name.
	writable := (self writableIn: anEncoding)
		            addAll: changes keys;
		            yourself.
	0 to: 16r10FFFF by: 16r1000 do: [ :start |
			| block bytes refused written |
			block := ((start to: start + 16rFFF) reject: [ :each | each between: 16rD800 and: 16rDFFF ]) asArray.
			refused := OrderedCollection new.
			bytes := self write: block in: anEncoding refused: refused.
			self assert: anEncoding -> refused asArray equals: anEncoding -> (block reject: [ :each | writable includes: each ]).
			written := block
				           select: [ :each | writable includes: each ]
				           thenCollect: [ :each | (changes at: each ifAbsent: [ each ]) asCharacter ].
			self assert: ((self decoderFor: anEncoding) decodeAll: bytes) equals: (String withAll: written) ]
]

{ #category : 'private' }
TextEveryCharacterTest >> changesIn: aName [
	"Answer the characters that the standard writes as another one, with the one that is read."

	| changes |
	changes := Dictionary new.
	(#( 'Shift_JIS' 'EUC-JP' 'ISO-2022-JP' ) includes: aName) ifTrue: [ changes at: 16r2212 put: 16rFF0D ].
	(#( 'Shift_JIS' 'EUC-JP' ) includes: aName) ifTrue: [
			changes
				at: 16rA5 put: 16r5C;
				at: 16r203E put: 16r7E ].
	aName = 'ISO-2022-JP' ifTrue: [
			'。「」、・ヲァィゥェォャュョッーアイウエオカキクケコサシスセソタチツテトナニヌネノハヒフヘホマミムメモヤユヨラリルレロワン゛゜' doWithIndex: [ :each :index |
				changes at: 16rFF60 + index put: each asInteger ] ].
	(#( 'GBK' 'gb18030' ) includes: aName) ifTrue: [
			#( 16rE78D 16rFE10 16rE78E 16rFE12 16rE78F 16rFE11 16rE790 16rFE13 16rE791 16rFE14 16rE792 16rFE15 16rE793 16rFE16 16rE794
			   16rFE17 16rE795 16rFE18 16rE796 16rFE19 16rE81E 16r9FB4 16rE826 16r9FB5 16rE82B 16r9FB6 16rE82C 16r9FB7 16rE832 16r9FB8
			   16rE843 16r9FB9 16rE854 16r9FBA 16rE864 16r9FBB ) pairsDo: [ :from :to | changes at: from put: to ] ].
	^ changes
]

{ #category : 'private' }
TextEveryCharacterTest >> decoderFor: anEncoding [

	^ anEncoding newDecoder
		  keepByteOrderMark;
		  beStrict;
		  yourself
]

{ #category : 'accessing' }
TextEveryCharacterTest >> defaultTimeLimit [

	^ 5 minutes
]

{ #category : 'private' }
TextEveryCharacterTest >> sequencesToWriteIn: anEncoding do: aBlock [
	"Big5 has characters of Hong Kong below the lead byte 16rA1, and Shift_JIS has private ones from the lead byte 16rF0 to 16rF9: they are only read."

	| leads |
	anEncoding name = 'ISO-2022-JP' ifTrue: [
			0 to: 127 do: [ :byte |
					aBlock value: (ByteArray with: byte).
					aBlock value: #[ 16r1B 16r28 16r4A ] , (ByteArray with: byte).
					0 to: 127 do: [ :trail | aBlock value: #[ 16r1B 16r24 16r42 ] , (ByteArray with: byte with: trail) ] ].
			^ self ].
	0 to: 255 do: [ :byte | aBlock value: (ByteArray with: byte) ].
	(anEncoding isKindOf: TextSingleByteEncoding) ifTrue: [ ^ self ].
	leads := (16r81 to: 16rFE) reject: [ :lead |
			         (anEncoding name = 'Big5' and: [ lead < 16rA1 ]) or: [
				         anEncoding name = 'Shift_JIS' and: [ (lead between: 16rA0 and: 16rDF) or: [ lead between: 16rF0 and: 16rF9 ] ] ] ].
	leads do: [ :lead |
			0 to: 255 do: [ :trail |
			(trail < 128 and: [ anEncoding name = 'EUC-JP' ]) ifFalse: [ aBlock value: (ByteArray with: lead with: trail) ] ] ]
]

{ #category : 'tests' }
TextEveryCharacterTest >> testCodePages [

	TextCodePage all do: [ :each | self assertEveryCharacterIn: each ]
]

{ #category : 'tests' }
TextEveryCharacterTest >> testDoubleByteEncodings [

	| encodings |
	encodings := TextEncoding all select: [ :each | each isKindOf: TextDoubleByteEncoding ].
	self assert: encodings size equals: 7.
	encodings do: [ :each | self assertEveryCharacterIn: each ]
]

{ #category : 'tests' }
TextEveryCharacterTest >> testSingleByteEncodings [

	TextEncoding all do: [ :each | (each isKindOf: TextSingleByteEncoding) ifTrue: [ self assertEveryCharacterIn: each ] ]
]

{ #category : 'tests' }
TextEveryCharacterTest >> testUTF8 [

	self assertEveryCharacterIn: TextEncoding utf8
]

{ #category : 'private' }
TextEveryCharacterTest >> writableIn: anEncoding [
	"Answer the code points that the sequences to write make. Some sequences are only for reading."

	| decoder result |
	(#( 'UTF-8' 'gb18030' ) includes: anEncoding name) ifTrue: [
			result := (0 to: 16r10FFFF) asSet.
			anEncoding name = 'gb18030' ifTrue: [ result remove: 16rE5E5 ].
			^ result ].
	decoder := self decoderFor: anEncoding.
	result := Set new.
	self sequencesToWriteIn: anEncoding do: [ :bytes |
			[ (decoder decodeAll: bytes) ifNotEmpty: [ :text | result add: text first asInteger ] ]
				on: TextMalformedBytes
				do: [ :error | error return ] ].
	result remove: 16rE5E5 ifAbsent: [ ].
	^ result
]

{ #category : 'private' }
TextEveryCharacterTest >> write: codePoints in: anEncoding refused: refused [
	"Go through the writer itself: more than a million characters are refused in each small encoding, and as many errors would take minutes."

	| writer |
	writer := anEncoding newWriter.
	writer input: (codePoints collect: [ :each | each asCharacter ] as: String).
	^ ByteArray streamContents: [ :out |
			  [ writer isDone ] whileFalse: [
					  writer run.
					  out nextPutAll: writer takeBytes.
					  writer unencodable ifNotNil: [
							  refused add: (codePoints at: writer index).
							  writer skipUnencodable ] ].
			  writer finish.
			  out nextPutAll: writer takeBytes ]
]
