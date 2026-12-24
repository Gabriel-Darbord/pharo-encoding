"
I test the names, the labels and the tables. The names must be those of `data/whatwg/encodings.json`, and the tables those of `data/whatwg/indexes.json`.
"
Class {
	#name : 'TextEncodingTest',
	#superclass : 'TestCase',
	#category : 'Encoding-Tests-Tests',
	#package : 'Encoding-Tests',
	#tag : 'Tests'
}

{ #category : 'tests' }
TextEncodingTest >> testAnUnknownLabelIsAnError [

	#( 'utf-7' '' 'shift jis' 'windows1252x' 'utf-32' 'shiftjis' ) do: [ :label |
			self
				should: [ TextEncoding named: label ]
				raise: TextUnknownEncoding
				withExceptionDo: [ :error | self assert: error label equals: label ] ].
	self assert: (TextEncoding named: 'utf-7' ifAbsent: [ #none ]) equals: #none
]

{ #category : 'tests' }
TextEncodingTest >> testDataIsThatOfTheStandard [
	"The tables that this package holds are those of the files of the standard."

	| generator indexes |
	generator := TextEncodingDataGenerator on: TextEncodingFiles directory / 'data' / 'whatwg'.
	self assert: TextEncodingData encodings equals: generator encodings.
	indexes := generator indexes.
	self assert: TextEncodingData gb18030Ranges equals: (indexes at: 'gb18030-ranges').
	indexes keysAndValuesDo: [ :name :index |
			name = 'gb18030-ranges' ifFalse: [
				self assert: (TextEncodingData indexNamed: name) asArray equals: (index collect: [ :codePoint | codePoint ifNil: [ 0 ] ]) ] ]
]

{ #category : 'tests' }
TextEncodingTest >> testEveryLabelNamesItsEncoding [

	| labels |
	labels := TextEncoding all flatCollect: [ :encoding |
			          encoding labels do: [ :label |
					          self assert: (TextEncoding named: label) identicalTo: encoding.
					          self assert: (TextEncoding named: label asUppercase) identicalTo: encoding ].
			          self assert: (TextEncoding named: encoding name) identicalTo: encoding.
			          encoding labels ].
	self assert: TextEncoding all size equals: 40.
	self assert: labels asSet size equals: 228
]

{ #category : 'tests' }
TextEncodingTest >> testLabelsAreTrimmedAndLoweredAsASCII [

	self assert: (TextEncoding named: String tab , ' UTF-8' , String crlf , (String with: Character newPage)) name equals: 'UTF-8'.
	{
		(16rA0 asCharacter asString , 'utf-8').
		(16rB asCharacter asString , 'utf-8').
		('' join: {
				 16r212A asCharacter asString.
				 'oi8-r' }).
		((String with: $u with: 0 asCharacter) , 'tf-8') } do: [ :label |
		self should: [ TextEncoding named: label ] raise: TextUnknownEncoding ]
]

{ #category : 'tests' }
TextEncodingTest >> testOutputEncoding [

	| changed |
	changed := TextEncoding all reject: [ :each | each outputEncoding == each ].
	self assertCollection: (changed collect: [ :each | each name ]) hasSameElements: #( 'replacement' 'UTF-16BE' 'UTF-16LE' ).
	changed do: [ :each |
			self assert: each outputEncoding identicalTo: TextEncoding utf8.
			self
				should: [ each encode: 'a' ]
				raise: TextNoEncoder
				withExceptionDo: [ :error | self assert: error encoding identicalTo: each ] ]
]

{ #category : 'tests' }
TextEncodingTest >> testReleaseTables [

	| encoding |
	encoding := TextEncoding named: 'euc-jp'.
	self assert: (encoding decode: #[ 16rC6 16rFC ]) equals: '日'.
	TextEncoding releaseTables.
	self assert: (encoding decode: #[ 16rC6 16rFC ]) equals: '日'.
	self assert: (encoding encode: '日') equals: #[ 16rC6 16rFC ]
]

{ #category : 'tests' }
TextEncodingTest >> testTextAndBytesAreNotMixedUp [

	self
		should: [ TextEncoding utf8 decode: 'abc' ]
		raise: Error
		whoseDescriptionIncludes: 'bytes'
		description: 'Text is not bytes'.
	self
		should: [ TextEncoding utf8 encode: #[ 97 ] ]
		raise: Error
		whoseDescriptionIncludes: 'text'
		description: 'Bytes are not text'
]
