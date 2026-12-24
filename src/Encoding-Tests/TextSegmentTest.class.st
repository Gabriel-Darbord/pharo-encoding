"
I test the segments and the pane that shows them in the inspector.
"
Class {
	#name : 'TextSegmentTest',
	#superclass : 'TestCase',
	#category : 'Encoding-Tests-Tests',
	#package : 'Encoding-Tests',
	#tag : 'Tests'
}

{ #category : 'tests' }
TextSegmentTest >> assert: aByteArray in: aLabel gives: aCollection [
	"The collection has the text of the bytes and of the code points for each segment, and a third element for wrong ones."

	self
		assert: ((TextSegment segmentsOf: aByteArray in: (TextEncoding named: aLabel)) collect: [ :each |
					 each isWrong
						 ifTrue: [
								 {
									 each bytesText.
									 each codePointsText.
									 #wrong } ]
						 ifFalse: [
								 {
									 each bytesText.
									 each codePointsText } ] ])
		equals: aCollection
]

{ #category : 'tests' }
TextSegmentTest >> testByteOrderMark [

	self assert: #[ 16rFE 16rFF 0 65 ] in: 'gbk' gives: #( #( 'FE FF' '' ) #( '00 41' 'U+0041' ) )
]

{ #category : 'tests' }
TextSegmentTest >> testCharacters [

	self assert: #[  ] in: 'utf-8' gives: #(  ).
	self assert: #[ 65 16rE3 16r81 16r82 ] in: 'utf-8' gives: #( #( '41' 'U+0041' ) #( 'E3 81 82' 'U+3042' ) ).
	self assert: #[ 16r88 16r62 ] in: 'big5' gives: #( #( '88 62' 'U+00CA U+0304' ) )
]

{ #category : 'tests' }
TextSegmentTest >> testEscapeSequences [

	self
		assert: #[ 16r1B 16r24 16r42 16r24 16r22 16r1B 16r28 16r42 ]
		in: 'iso-2022-jp'
		gives: #( #( '1B 24 42 24 22' 'U+3042' ) #( '1B 28 42' '' ) )
]

{ #category : 'tests' }
TextSegmentTest >> testPane [

	| presenter |
	presenter := TextBytesPresenter on: #[ 16r82 16rA0 16r82 ].
	self assert: presenter encodingList selectedItem equals: TextEncoding utf8.
	self assert: presenter summaryLabel label equals: 'Wrong places: 3.'.
	presenter encodingList selectItem: (TextEncoding named: 'shift_jis').
	self assert: (presenter segmentTable items collect: [ :each | each offset ] as: Array) equals: #( 0 2 ).
	self assert: presenter summaryLabel label equals: 'Wrong places: 1.'
]

{ #category : 'tests' }
TextSegmentTest >> testPaneShowsTheStartOfManyBytes [
	"The last pair that it shows is not cut."

	| size bytes presenter |
	size := TextBytesPresenter shownSize.
	bytes := ByteArray new: size * 2 withAll: 65.
	bytes
		at: size put: 16r82;
		at: size + 1 put: 16rA0.
	presenter := TextBytesPresenter on: bytes.
	presenter encodingList selectItem: (TextEncoding named: 'shift_jis').
	self assert: presenter segmentTable items last bytes equals: #[ 16r82 16rA0 ].
	self
		assert: presenter summaryLabel label
		equals: ('The first <1p> of <2p> bytes. No wrong bytes.' expandMacrosWith: size with: size * 2)
]

{ #category : 'tests' }
TextSegmentTest >> testPaneWithByteOrderMark [

	| presenter |
	presenter := TextBytesPresenter on: #[ 16rFF 16rFE 65 0 ].
	self assert: presenter encodingList selectedItem equals: (TextEncoding named: 'utf-16le').
	self assert: presenter summaryLabel label equals: 'No wrong bytes.'.
	presenter encodingList selectItem: (TextEncoding named: 'gbk').
	self assert: presenter summaryLabel label equals: 'No wrong bytes. The byte order mark wins: this is UTF-16LE.'
]

{ #category : 'tests' }
TextSegmentTest >> testSegmentsHaveAllBytesAndCharacters [

	| random |
	random := Random seed: 66.
	TextEncoding all do: [ :encoding |
			50 timesRepeat: [
					| bytes segments |
					bytes := (1 to: 20) collect: [ :each | (random nextInteger: 256) - 1 ] as: ByteArray.
					segments := TextSegment segmentsOf: bytes in: encoding.
					self assert: (segments flatCollect: [ :each | each bytes ] as: ByteArray) equals: bytes.
					self assert: (segments flatCollect: [ :each | each characters ] as: String) equals: (encoding decode: bytes) ] ]
]

{ #category : 'tests' }
TextSegmentTest >> testWrongBytes [

	self
		assert: #[ 16r82 65 16rFD 16r82 ]
		in: 'shift_jis'
		gives: #( #( '82' 'U+FFFD' #wrong ) #( '41' 'U+0041' ) #( 'FD' 'U+FFFD' #wrong ) #( '82' 'U+FFFD' #wrong ) )
]
