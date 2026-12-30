"
I write IBM864. It has no percent sign of ASCII, so I look in my table for each character, also for those of ASCII.
"
Class {
	#name : 'TextArabicCodePageWriter',
	#superclass : 'TextTableWriter',
	#category : 'Encoding-CodePages',
	#package : 'Encoding-CodePages'
}

{ #category : 'writing' }
TextArabicCodePageWriter >> writeCharacters [
	"The table says 0 for a character that it does not have, and also for the character 0."

	| codePoint byte |
	[ index <= stop and: [ count < limit ] ] whileTrue: [
			codePoint := (text at: index) asInteger.
			byte := self numberOf: codePoint.
			(byte = 0 and: [ codePoint > 0 ]) ifTrue: [ ^ self unencodable: codePoint ].
			self put: byte.
			index := index + 1 ]
]
