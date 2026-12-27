"
I have a fault that TextZnPairCheck must find: I do not tell the encoder that the text ends. A text in ISO-2022-JP then lacks the three bytes that go back to ASCII.
"
Class {
	#name : 'TextZnUnfinishedEncoder',
	#superclass : 'TextZnClientEncoding',
	#category : 'Encoding-Tests-Support',
	#package : 'Encoding-Tests',
	#tag : 'Support'
}

{ #category : 'writing' }
TextZnUnfinishedEncoder >> encode: aString in: aTextEncoding [

	^ (self newEncoderFor: aTextEncoding) encode: aString
]
