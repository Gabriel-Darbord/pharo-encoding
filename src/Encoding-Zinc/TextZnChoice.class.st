"
I say which encoding read one answer, and why. TextZnClientEncoding makes one of me for each answer.

`label` is the name in the header Content-Type as the server wrote it, also when another encoding won. It is nil when there is none.

`reason` is one of these:

- #byteOrderMark: the first bytes of the answer;
- #contentType: the label in the header;
- #chosen: the program gave the encoding;
- #default: the header has no label, or one that the standard does not have;
- #unknownLabel: the label is not in the standard, and the program gave no default. There is no encoding then;
- #binary: the type of the answer is not a text. There is no encoding either.
"
Class {
	#name : 'TextZnChoice',
	#superclass : 'Object',
	#instVars : [
		'encoding',
		'label',
		'reason'
	],
	#category : 'Encoding-Zinc-Client',
	#package : 'Encoding-Zinc',
	#tag : 'Client'
}

{ #category : 'instance creation' }
TextZnChoice class >> encoding: aTextEncodingOrNil label: aStringOrNil reason: aSymbol [

	^ self new
		  setEncoding: aTextEncodingOrNil label: aStringOrNil reason: aSymbol;
		  yourself
]

{ #category : 'accessing' }
TextZnChoice >> encoding [

	^ encoding
]

{ #category : 'testing' }
TextZnChoice >> isUnknown [
	"Answer whether the header names an encoding that the standard does not have, and nothing else says what to do."

	^ reason == #unknownLabel
]

{ #category : 'accessing' }
TextZnChoice >> label [

	^ label
]

{ #category : 'accessing' }
TextZnChoice >> noteMarkOf: aTextDecoder [
	"The decoder has seen the first bytes. A byte order mark wins over what I said before."

	aTextDecoder markedEncoding ifNotNil: [ :marked |
			encoding := marked.
			reason := #byteOrderMark ]
]

{ #category : 'printing' }
TextZnChoice >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		print: encoding;
		space;
		print: label;
		space;
		print: reason;
		nextPut: $)
]

{ #category : 'accessing' }
TextZnChoice >> reason [

	^ reason
]

{ #category : 'initialization' }
TextZnChoice >> setEncoding: aTextEncodingOrNil label: aStringOrNil reason: aSymbol [

	encoding := aTextEncodingOrNil.
	label := aStringOrNil.
	reason := aSymbol
]
