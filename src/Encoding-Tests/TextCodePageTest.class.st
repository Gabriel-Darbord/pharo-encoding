"
I test the encodings that the Encoding Standard leaves out. They must read and write as the codecs of Python, by `data/codepages/encodings.json`, and no page may get one of them.
"
Class {
	#name : 'TextCodePageTest',
	#superclass : 'TestCase',
	#category : 'Encoding-Tests-Tests',
	#package : 'Encoding-Tests',
	#tag : 'Tests'
}

{ #category : 'private' }
TextCodePageTest >> generator [

	^ TextCodePageDataGenerator on: TextEncodingFiles directory / 'data' / 'codepages'
]

{ #category : 'private' }
TextCodePageTest >> labels [

	^ TextCodePage all flatCollect: [ :each | each labels ]
]

{ #category : 'tests' }
TextCodePageTest >> testDataIsThatOfPython [
	"The tables of the package are those of the file. Two versions of Pharo can pack the same table in two ways, so the test compares what is in it, where 0 stands for no character."

	| generator |
	generator := self generator.
	self assert: TextCodePageData pythonVersion equals: generator pythonVersion.
	self assert: TextCodePageData encodings equals: generator encodings.
	self
		assert: (TextEncodingData unpack: TextCodePageData packedIndexes) asArray
		equals: (generator indexes collect: [ :codePoint | codePoint ifNil: [ 0 ] ] as: Array)
]

{ #category : 'tests' }
TextCodePageTest >> testEveryByteIsReadAsInPython [

	self generator entries do: [ :entry |
			| encoding |
			encoding := TextCodePage named: (entry at: 'name').
			(entry at: 'codePoints') withIndexDo: [ :codePoint :position |
					| bytes |
					bytes := ByteArray with: position - 1.
					self
						assert: encoding -> bytes -> (encoding decode: bytes)
						equals: encoding -> bytes -> (codePoint ifNil: [ 16rFFFD ]) asCharacter asString.
					codePoint
						ifNil: [ self should: [ encoding decodeStrictly: bytes ] raise: TextMalformedBytes ]
						ifNotNil: [ self assert: encoding -> (encoding encode: codePoint asCharacter asString) equals: encoding -> bytes ] ] ]
]

{ #category : 'tests' }
TextCodePageTest >> testEveryLabelNamesItsEncoding [

	TextCodePage all do: [ :encoding |
			encoding labels , { encoding name } do: [ :label |
					self assert: (TextCodePage named: label) identicalTo: encoding.
					self assert: (TextCodePage named: ' ' , label asUppercase) identicalTo: encoding ] ].
	self assert: TextCodePage all size equals: 19.
	self assert: self labels asSet size equals: self labels size
]

{ #category : 'tests' }
TextCodePageTest >> testLongTextOfTheArabicCodePage [
	"The percent sign of ASCII is not in the encoding, also when it stands in a long text of ASCII."

	| encoding text |
	encoding := TextCodePage named: 'cp864'.
	text := String new: 1000 withAll: $a.
	self assert: (encoding encode: text) equals: text asByteArray.
	self assert: (encoding decode: text asByteArray , #[ 37 0 ]) equals: text , 16r66A asCharacter asString , Character null asString.
	self
		should: [ encoding encode: text , '%' ]
		raise: TextUnencodableCharacter
		withExceptionDo: [ :error | self assert: error codePoint equals: 37 ].
	self assert: (encoding encodeForHTML: text , '%') equals: (text , '&#37;') asByteArray
]

{ #category : 'tests' }
TextCodePageTest >> testNoByteOrderMark [

	| encoding |
	encoding := TextCodePage named: 'cp850'.
	self assert: (encoding decode: #[ 16rEF 16rBB 16rBF 65 ]) equals: '´╗┐A'.
	self assert: (encoding decode: #[ 16rFF 16rFE 65 ]) equals: (String with: 160 asCharacter) , '■A'.
	self
		assert: (encoding newDecoder
				 followByteOrderMark;
				 decodeAll: #[ 16rEF 16rBB 16rBF 65 ])
		equals: 'A'
]

{ #category : 'tests' }
TextCodePageTest >> testNoPageGetsACodePage [
	"The labels are unknown to the standard, so also to all that looks for the encoding of a page."

	self assert: TextEncoding all size equals: 40.
	self labels do: [ :label |
			self assert: label -> (TextEncoding named: label ifAbsent: [ nil ]) equals: label -> nil.
			{
				(TextEncodingSniffer bytes: #[ 130 ] contentType: 'text/html; charset="' , label , '"').
				(TextEncodingSniffer bytes: ('<meta charset="' , label , '">') asByteArray).
				(TextEncodingSniffer bytes: ('<?xml version="1.0" encoding="' , label , '"?>') asByteArray) } do: [ :sniffer |
				self assert: label -> sniffer encoding equals: label -> nil ] ]
]

{ #category : 'tests' }
TextCodePageTest >> testStreams [

	| encoding bytes text |
	encoding := TextCodePage named: 'cp850'.
	text := 'Où est le garçon ? ─ Là-bas.'.
	bytes := ByteArray streamContents: [ :stream |
			         (encoding writeStreamOn: stream)
				         nextPutAll: text;
				         close ].
	self assert: bytes equals: (encoding encode: text).
	self assert: (encoding readStreamOn: bytes readStream) upToEnd equals: text
]

{ #category : 'tests' }
TextCodePageTest >> testUnknownLabel [
	"The code page 866 is in the standard, and it is not here a second time."

	#( 'cp866' 'windows-1252' 'cp1' '' ) do: [ :label |
			self should: [ TextCodePage named: label ] raise: TextUnknownEncoding withExceptionDo: [ :error |
					self assert: error label equals: label.
					self assert: (error messageText includesSubstring: 'TextCodePage') ] ]
]
