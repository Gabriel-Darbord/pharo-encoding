"
I am the superclass of the encodings that the standard gives by tables: those of one byte, and those of Chinese, Japanese and Korean.

I keep two tables, made at their first use:

- `singles` is for reading. It has a place for each byte: the code point of the byte, or -1 for a wrong byte, or -2 for a byte that starts a longer sequence.
- `pages` is for writing. It has a page of 256 places for each block of 256 code points: a number of one or two bytes, or 0 for a character that I do not have.
"
Class {
	#name : 'TextTableEncoding',
	#superclass : 'TextEncoding',
	#instVars : [
		'singles',
		'pages'
	],
	#category : 'Encoding-Core-Encodings',
	#package : 'Encoding-Core',
	#tag : 'Encodings'
}

{ #category : 'tables' }
TextTableEncoding >> makePages [
	"The code points above U+2FFFF have no page: no table goes so far. A block of 256 code points without a character shares one page of zeros."

	| result noPage |
	noPage := WordArray new: 256.
	result := Array new: 16r300 withAll: noPage.
	self writableDo: [ :codePoint :number |
			| page column |
			page := result at: (codePoint bitShift: -8) + 1.
			page == noPage ifTrue: [ page := result at: (codePoint bitShift: -8) + 1 put: (WordArray new: 256) ].
			column := (codePoint bitAnd: 255) + 1.
			(page at: column) = 0 ifTrue: [ page at: column put: number ] ].
	^ result
]

{ #category : 'tables' }
TextTableEncoding >> makeSingles [
	"The upper bytes are wrong, except those that a subclass sets."

	^ (0 to: 255) collect: [ :byte |
			  byte < 128
				  ifTrue: [ byte ]
				  ifFalse: [ -1 ] ]
]

{ #category : 'private' }
TextTableEncoding >> newWriter [

	^ TextTableWriter pages: self pages
]

{ #category : 'tables' }
TextTableEncoding >> pages [

	^ pages ifNil: [ pages := self makePages ]
]

{ #category : 'releasing' }
TextTableEncoding >> releaseTables [

	singles := pages := nil
]

{ #category : 'tables' }
TextTableEncoding >> singles [

	^ singles ifNil: [ singles := self makeSingles ]
]

{ #category : 'tables' }
TextTableEncoding >> writableDo: aBlock [
	"Evaluate aBlock with each code point above U+007F that I write, and the number that its bytes make. For a code point that comes twice, the first number is written."

	self subclassResponsibility
]
