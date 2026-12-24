"
I write gb18030: a character without a pair is four bytes, which my encoding answers.
"
Class {
	#name : 'TextGB18030Writer',
	#superclass : 'TextTableWriter',
	#instVars : [
		'encoding'
	],
	#category : 'Encoding-Core-Writing',
	#package : 'Encoding-Core',
	#tag : 'Writing'
}

{ #category : 'accessing' }
TextGB18030Writer >> encoding: aTextEncoding [

	encoding := aTextEncoding
]

{ #category : 'writing' }
TextGB18030Writer >> writeRare: aCodePoint [
	"Four bytes hold the pointer: a byte from 16r81, a digit, a byte from 16r81 and a digit."

	| pointer |
	aCodePoint = 16rE5E5 ifTrue: [ ^ self unencodable: aCodePoint ].
	pointer := encoding pointerOfCodePoint: ((aCodePoint between: 16rD800 and: 16rDFFF)
			            ifTrue: [ 16rFFFD ]
			            ifFalse: [ aCodePoint ]).
	output
		at: count + 1 put: pointer // 12600 + 16r81;
		at: count + 2 put: pointer // 1260 \\ 10 + 16r30;
		at: count + 3 put: pointer // 10 \\ 126 + 16r81;
		at: count + 4 put: pointer \\ 10 + 16r30.
	count := count + 4.
	^ true
]
