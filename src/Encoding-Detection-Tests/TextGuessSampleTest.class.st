Class {
	#name : 'TextGuessSampleTest',
	#superclass : 'TestCase',
	#category : 'Encoding-Detection-Tests',
	#package : 'Encoding-Detection-Tests'
}

{ #category : 'tests' }
TextGuessSampleTest >> testBlocksOfASCIIAreNotKept [
	"They tell nothing about the encoding, and a file can have much of them."

	| size sample |
	size := TextGuessSample blockSize.
	sample := TextGuessSample on: ((ByteArray new: size * 6 withAll: 97) , #[ 233 ]) readStream.
	sample readMore.
	self assert: sample isWhole.
	self assert: sample hasUpperBytes.
	self assert: sample bytesRead equals: size * 6 + 1.
	self assert: sample bytes size equals: size + 1
]

{ #category : 'tests' }
TextGuessSampleTest >> testControls [
	"A backspace and the bytes of 0 at the end of a text are no sign of data."

	self assert: (TextGuessSample on: #[ 97 8 97 98 ] readStream) countOfControls equals: 0.
	self assert: (TextGuessSample on: #[ 97 7 97 98 0 0 ] readStream) countOfControls equals: 1.
	self assert: (TextGuessSample on: #[ 97 0 97 98 0 0 ] readStream) countOfControls equals: 1
]

{ #category : 'tests' }
TextGuessSampleTest >> testHasControls [
	"UTF-16 can have the bytes that #countOfControls leaves out."

	self assert: (TextGuessSample on: #[ 97 8 97 98 ] readStream) hasControls.
	self assert: (TextGuessSample on: #[ 97 97 98 0 ] readStream) hasControls.
	self assert: (TextGuessSample on: #[ 97 7 98 ] readStream) hasControls.
	self deny: (TextGuessSample on: #[ 97 9 13 10 233 ] readStream) hasControls
]

{ #category : 'tests' }
TextGuessSampleTest >> testPadding [

	self assert: (TextGuessSample on: #[ 97 98 99 ] readStream) countOfPadding equals: 0.
	self assert: (TextGuessSample on: #[ 97 0 98 99 0 0 ] readStream) countOfPadding equals: 2.
	self assert: (TextGuessSample on: #[ 97 0 0 0 ] readStream) countOfPadding equals: 0.
	self assert: (TextGuessSample on: #[  ] readStream) countOfPadding equals: 0
]

{ #category : 'tests' }
TextGuessSampleTest >> testReadMore [

	| size sample |
	size := TextGuessSample blockSize.
	sample := TextGuessSample on: (ByteArray new: size * 2 + 1 withAll: 233) readStream.
	self deny: sample isWhole.
	self assert: sample bytes size equals: size.
	self assert: (sample countOf: 233) equals: size.
	sample readMore.
	self assert: (sample countOf: 233) equals: size * 2.
	sample readMore.
	self assert: sample isWhole.
	self assert: sample bytesRead equals: size * 2 + 1
]

{ #category : 'tests' }
TextGuessSampleTest >> testSmall [

	| sample |
	sample := TextGuessSample on: #[ 97 233 9 0 97 ] readStream.
	self assert: sample isWhole.
	self assert: sample bytes equals: #[ 97 233 9 0 97 ].
	self assert: sample bytesRead equals: 5.
	self assert: (sample countOf: 97) equals: 2.
	self assert: sample countOfControls equals: 1.
	self assert: sample hasUpperBytes.
	self deny: sample isPlain
]
