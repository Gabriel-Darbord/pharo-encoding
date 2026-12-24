"
I am gb18030 and GBK, for simplified Chinese. gb18030 has every character of Unicode: those that have no pair are four bytes, found through the table `ranges`.

GBK reads the same bytes as gb18030, but writes no sequence of four bytes, and writes the euro sign as one byte:

```smalltalk
(TextEncoding named: 'gbk') encode: '€'. ""#[ 128 ]""
(TextEncoding named: 'gb18030') encode: '€'. ""#[ 162 227 ]""
(TextEncoding named: 'gb18030') encode: 'é😀' ""#[ 168 166 148 57 252 54 ]""
```
"
Class {
	#name : 'TextGB18030Encoding',
	#superclass : 'TextDoubleByteEncoding',
	#category : 'Encoding-Core-Encodings',
	#package : 'Encoding-Core',
	#tag : 'Encodings'
}

{ #category : 'private' }
TextGB18030Encoding class >> encodingNames [

	^ #( 'GBK' 'gb18030' )
]

{ #category : 'four bytes' }
TextGB18030Encoding >> codePointOfPointer: aPointer [
	"Answer the code point of the sequence of four bytes with this pointer, or 0 when it has none."

	| range |
	aPointer = 7457 ifTrue: [ ^ 16rE7C7 ].
	(aPointer > 1237575 or: [ aPointer > 39419 and: [ aPointer < 189000 ] ]) ifTrue: [ ^ 0 ].
	range := self rangeAt: 1 of: aPointer.
	^ aPointer - range first + range last
]

{ #category : 'testing' }
TextGB18030Encoding >> isGBK [

	^ name = 'GBK'
]

{ #category : 'tables' }
TextGB18030Encoding >> makeSingles [

	^ super makeSingles
		  at: 16r80 + 1 put: 16r20AC;
		  yourself
]

{ #category : 'private' }
TextGB18030Encoding >> newReader [

	^ (TextGB18030Reader singles: self singles pairs: self pairs)
		  encoding: self;
		  yourself
]

{ #category : 'private' }
TextGB18030Encoding >> newWriter [

	self isGBK ifTrue: [ ^ super newWriter ].
	^ (TextGB18030Writer pages: self pages)
		  encoding: self;
		  yourself
]

{ #category : 'tables' }
TextGB18030Encoding >> oldPrivateCharacters [
	"The private characters that older versions of GB18030 had for pairs that now read as real characters, and those pairs. The standard still writes them."

	^ #( #( 16rE78D 16rA6D9 ) #( 16rE78E 16rA6DA ) #( 16rE78F 16rA6DB ) #( 16rE790 16rA6DC ) #( 16rE791 16rA6DD )
	     #( 16rE792 16rA6DE ) #( 16rE793 16rA6DF ) #( 16rE794 16rA6EC ) #( 16rE795 16rA6ED ) #( 16rE796 16rA6F3 )
	     #( 16rE81E 16rFE59 ) #( 16rE826 16rFE61 ) #( 16rE82B 16rFE66 ) #( 16rE82C 16rFE67 ) #( 16rE832 16rFE6D )
	     #( 16rE843 16rFE7E ) #( 16rE854 16rFE90 ) #( 16rE864 16rFEA0 ) )
]

{ #category : 'tables' }
TextGB18030Encoding >> pairsDo: aBlock [

	self indexNamed: 'gb18030' do: [ :pointer :codePoint |
			| column |
			column := pointer \\ 190.
			aBlock
				value: pointer // 190 + 16r81
				value: column + (column < 16r3F
						 ifTrue: [ 16r40 ]
						 ifFalse: [ 16r41 ])
				value: codePoint ]
]

{ #category : 'four bytes' }
TextGB18030Encoding >> pointerOfCodePoint: aCodePoint [
	"Answer the pointer of a character that has no pair."

	| range |
	aCodePoint = 16rE7C7 ifTrue: [ ^ 7457 ].
	range := self rangeAt: 2 of: aCodePoint.
	^ aCodePoint - range last + range first
]

{ #category : 'four bytes' }
TextGB18030Encoding >> rangeAt: side of: aNumber [
	"Answer the last range that starts at aNumber or before. A range is a pointer and its code point, and the next ones follow both. Side 1 is the pointers, and side 2 the code points."

	| ranges low high |
	ranges := TextEncodingData gb18030Ranges.
	low := 1.
	high := ranges size.
	[ low < high ] whileTrue: [
			| middle |
			middle := low + high + 1 // 2.
			((ranges at: middle) at: side) <= aNumber
				ifTrue: [ low := middle ]
				ifFalse: [ high := middle - 1 ] ].
	^ ranges at: low
]

{ #category : 'tables' }
TextGB18030Encoding >> writableDo: aBlock [
	"U+E5E5 is read and not written: its pair was a second ideographic space."

	self isGBK ifTrue: [ aBlock value: 16r20AC value: 16r80 ].
	self oldPrivateCharacters do: [ :each | aBlock value: each first value: each last ].
	super writableDo: [ :codePoint :number | codePoint = 16rE5E5 ifFalse: [ aBlock value: codePoint value: number ] ]
]
