"
I read the content of one answer to its end, for a TextZnClientEncoding, and make the TextZnAnswer from it.

I decode each block when it comes, and drop its bytes, unless I was told to keep them. So the bytes and the text of a large answer are not in memory at the same time.

An error of the decoder does not stop me: I read the rest without decoding it, and the answer signals the error later. The comment of TextZnAnswer says why.
"
Class {
	#name : 'TextZnAnswerReader',
	#superclass : 'Object',
	#instVars : [
		'choice',
		'decoder',
		'blocks',
		'texts',
		'size',
		'error'
	],
	#category : 'Encoding-Zinc-Client',
	#package : 'Encoding-Zinc',
	#tag : 'Client'
}

{ #category : 'instance creation' }
TextZnAnswerReader class >> choice: aTextZnChoice decoder: aTextDecoderOrNil keepsBytes: aBoolean [

	^ self new
		  setChoice: aTextZnChoice decoder: aTextDecoderOrNil keepsBytes: aBoolean;
		  yourself
]

{ #category : 'accessing' }
TextZnAnswerReader >> answerOfType: aMimeType [

	choice isUnknown ifTrue: [ error := TextUnknownEncoding label: choice label ].
	^ TextZnAnswer new
		  setType: aMimeType choice: choice;
		  setText: ((error isNil and: [ decoder isNotNil ]) ifTrue: [ decoder join: texts ])
		  bytes: (blocks ifNotNil: [ ByteArray new: size streamContents: [ :out | blocks do: [ :each | out nextPutAll: each ] ] ])
		  error: error
		  size: size;
		  yourself
]

{ #category : 'private' }
TextZnAnswerReader >> checkSize [
	"The client has options for these two. I ask them as Zinc does."

	size > (ZnCurrentOptions at: #maximumEntitySize) ifTrue: [ ZnEntityTooLarge signal ].
	ZnUtils signalProgress: size total: nil
]

{ #category : 'private' }
TextZnAnswerReader >> decode: aByteArray [
	"The empty array is the end of the text."

	[
		texts add: (aByteArray isEmpty
				 ifTrue: [ decoder finish ]
				 ifFalse: [ decoder decode: aByteArray ]).
		choice noteMarkOf: decoder ]
		on: TextMalformedBytes
		do: [ :malformed |
				choice noteMarkOf: decoder.
				error := TextMalformedBytes encoding: malformed encoding offset: malformed offset bytes: malformed bytes.
				decoder := nil ]
]

{ #category : 'reading' }
TextZnAnswerReader >> readFrom: aBinaryStream [

	| block |
	[
		block := aBinaryStream next: 32768.
		size := size + block size.
		self checkSize.
		blocks ifNotNil: [ blocks add: block ].
		decoder ifNotNil: [ self decode: block ].
		block isEmpty ] whileFalse
]

{ #category : 'initialization' }
TextZnAnswerReader >> setChoice: aTextZnChoice decoder: aTextDecoderOrNil keepsBytes: aBoolean [

	choice := aTextZnChoice.
	decoder := aTextDecoderOrNil.
	blocks := (aBoolean or: [ choice encoding isNil ]) ifTrue: [ OrderedCollection new ].
	texts := OrderedCollection new.
	size := 0
]
