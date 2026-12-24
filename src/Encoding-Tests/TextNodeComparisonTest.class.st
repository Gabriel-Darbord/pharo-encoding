"
I read every byte and every pair of bytes in each encoding, and longer sequences where an encoding has some. The result must be the one of the TextDecoder of Node, for the text and for what is refused.

In five encodings, Node does not follow the standard. There, the result must be the one of a second implementation, which was written from the standard. The page `docs/differences.md` says what Node does.
"
Class {
	#name : 'TextNodeComparisonTest',
	#superclass : 'TestCase',
	#category : 'Encoding-Tests-Tests',
	#package : 'Encoding-Tests',
	#tag : 'Tests'
}

{ #category : 'asserting' }
TextNodeComparisonTest >> assertSameAsNode: aName [

	| encoding second |
	encoding := TextEncoding named: aName.
	second := TextNodeSequences secondFor: encoding.
	self assert: (TextNodeSequences for: encoding) differences equals: (second ifNil: [ #(  ) ] ifNotNil: [ second sequences ]).
	second ifNotNil: [ self assertEmpty: second differences ]
]

{ #category : 'accessing' }
TextNodeComparisonTest >> defaultTimeLimit [

	^ 5 minutes
]

{ #category : 'tests' }
TextNodeComparisonTest >> testBig5 [

	self assertSameAsNode: 'big5'
]

{ #category : 'tests' }
TextNodeComparisonTest >> testEUCJP [

	self assertSameAsNode: 'euc-jp'
]

{ #category : 'tests' }
TextNodeComparisonTest >> testEUCKR [

	self assertSameAsNode: 'euc-kr'
]

{ #category : 'tests' }
TextNodeComparisonTest >> testGB18030 [

	self assertSameAsNode: 'gb18030'
]

{ #category : 'tests' }
TextNodeComparisonTest >> testGBK [

	self assertSameAsNode: 'gbk'
]

{ #category : 'tests' }
TextNodeComparisonTest >> testISO2022JP [

	self assertSameAsNode: 'iso-2022-jp'
]

{ #category : 'tests' }
TextNodeComparisonTest >> testShiftJIS [

	self assertSameAsNode: 'shift_jis'
]

{ #category : 'tests' }
TextNodeComparisonTest >> testSingleByteEncodings [

	| encodings |
	encodings := TextEncoding all select: [ :each | each isKindOf: TextSingleByteEncoding ].
	self assert: encodings size equals: 29.
	encodings do: [ :each | self assertSameAsNode: each name ]
]

{ #category : 'tests' }
TextNodeComparisonTest >> testUTF16 [

	self assertSameAsNode: 'utf-16be'.
	self assertSameAsNode: 'utf-16le'
]

{ #category : 'tests' }
TextNodeComparisonTest >> testUTF8 [

	self assertSameAsNode: 'utf-8'
]
