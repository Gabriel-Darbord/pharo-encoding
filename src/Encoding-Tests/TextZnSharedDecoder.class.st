"
I have a fault that TextZnPairCheck must find: all my instances use the same decoder for an encoding. The first byte of a character that one answer left there comes into the text of another.
"
Class {
	#name : 'TextZnSharedDecoder',
	#superclass : 'TextZnClientEncoding',
	#classInstVars : [
		'decoders'
	],
	#category : 'Encoding-Tests-Support',
	#package : 'Encoding-Tests',
	#tag : 'Support'
}

{ #category : 'accessing' }
TextZnSharedDecoder class >> decoderFor: aTextEncoding ifAbsentPut: aBlock [

	^ (decoders ifNil: [ decoders := IdentityDictionary new ]) at: aTextEncoding ifAbsentPut: aBlock
]

{ #category : 'class initialization' }
TextZnSharedDecoder class >> reset [

	decoders := nil
]

{ #category : 'private' }
TextZnSharedDecoder >> newDecoderFor: aTextEncoding [

	^ self class decoderFor: aTextEncoding ifAbsentPut: [ super newDecoderFor: aTextEncoding ]
]
