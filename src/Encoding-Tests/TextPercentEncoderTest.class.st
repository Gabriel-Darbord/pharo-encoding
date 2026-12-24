"
I test the writing of text for the parts of a URL.
"
Class {
	#name : 'TextPercentEncoderTest',
	#superclass : 'TestCase',
	#category : 'Encoding-Tests-Tests',
	#package : 'Encoding-Tests',
	#tag : 'Tests'
}

{ #category : 'tests' }
TextPercentEncoderTest >> testASCII [

	| ascii |
	ascii := (0 to: 127) collect: [ :each | each asCharacter ] as: String.
	self
		assert: (((TextPercentEncoder queryIn: TextEncoding utf8) encode: ascii) allButFirst: 32 * 3)
		equals: '%20!%22%23$%&''()*+,-./0123456789:;%3C=%3E?@ABCDEFGHIJKLMNOPQRSTUVWXYZ[\]^_`abcdefghijklmnopqrstuvwxyz{|}~%7F'.
	self
		assert: (((TextPercentEncoder specialQueryIn: TextEncoding utf8) encode: ascii) allButFirst: 32 * 3)
		equals: '%20!%22%23$%&%27()*+,-./0123456789:;%3C=%3E?@ABCDEFGHIJKLMNOPQRSTUVWXYZ[\]^_`abcdefghijklmnopqrstuvwxyz{|}~%7F'.
	self
		assert: (((TextPercentEncoder formIn: TextEncoding utf8) encode: ascii) allButFirst: 32 * 3)
		equals:
		'+%21%22%23%24%25%26%27%28%29*%2B%2C-.%2F0123456789%3A%3B%3C%3D%3E%3F%40ABCDEFGHIJKLMNOPQRSTUVWXYZ%5B%5C%5D%5E_%60abcdefghijklmnopqrstuvwxyz%7B%7C%7D%7E%7F'
]

{ #category : 'tests' }
TextPercentEncoderTest >> testExamplesOfTheURLStandard [
	"The table of 'percent-encoded bytes' in https://url.spec.whatwg.org, and the example with two encodings."

	self assert: ((TextPercentEncoder queryIn: (TextEncoding named: 'shift_jis')) encode: ' ') equals: '%20'.
	self assert: ((TextPercentEncoder queryIn: (TextEncoding named: 'shift_jis')) encode: '≡') equals: '%81%DF'.
	self assert: ((TextPercentEncoder queryIn: (TextEncoding named: 'shift_jis')) encode: '‽') equals: '%26%238253%3B'.
	self assert: ((TextPercentEncoder queryIn: (TextEncoding named: 'iso-2022-jp')) encode: '¥') equals: '%1B(J\%1B(B'.
	self
		assert: ((TextPercentEncoder formIn: (TextEncoding named: 'shift_jis')) encode: '1+1 ≡ 2 20‽')
		equals: '1%2B1+%81%DF+2+20%26%238253%3B'
]

{ #category : 'tests' }
TextPercentEncoderTest >> testLongText [

	self
		assert: ((TextPercentEncoder formIn: (TextEncoding named: 'gb18030')) encode: (String new: 20000 withAll: $é)) size
		equals: 120000
]

{ #category : 'tests' }
TextPercentEncoderTest >> testReferenceAfterAnEscapeSequence [
	"The set of pairs ends before the reference, and the Roman set does not."

	| encoder |
	encoder := TextPercentEncoder queryIn: (TextEncoding named: 'iso-2022-jp').
	self assert: (encoder encode: '日é') equals: '%1B$BF|%1B(B%26%23233%3B'.
	self assert: (encoder encode: '¥é') equals: '%1B(J\%26%23233%3B%1B(B'
]

{ #category : 'tests' }
TextPercentEncoderTest >> testUTF16IsWrittenAsUTF8 [

	self assert: ((TextPercentEncoder queryIn: (TextEncoding named: 'utf-16')) encode: 'é') equals: '%C3%A9'
]
