"
I am two requests for the same bytes at the same time: one of a client with a TextZnClientEncoding, and one of an ordinary client. A TextZnPairCheck makes me from a random generator with a seed, so I am the same in each run.

The server answers only when both requests are there. It then sends each answer in two parts, cut at `cut`, which is often inside a character.

#expectedText and #ordinaryAnswer are what each client answers when it is alone.
"
Class {
	#name : 'TextZnPair',
	#superclass : 'Object',
	#instVars : [
		'number',
		'label',
		'bytes',
		'text',
		'cut',
		'isPost',
		'isCancelledBefore',
		'arrived',
		'meeting'
	],
	#category : 'Encoding-Tests-Support',
	#package : 'Encoding-Tests',
	#tag : 'Support'
}

{ #category : 'accessing' }
TextZnPair class >> characters [
	"For each label, characters that its encoding has. Zinc knows the first one, and takes UTF-8 for the others."

	^ {
		  ('iso-8859-1' -> 'aB€Šéÿ”').
		  ('shift_jis' -> 'aB日本ソ表ｱ').
		  ('euc-kr' -> 'aB한글똠방').
		  ('big5' -> 'aB中許功蓋').
		  ('gbk' -> 'aB简体€镕').
		  ('iso-2022-jp' -> 'aB日本ソ表') }
]

{ #category : 'instance creation' }
TextZnPair class >> number: anInteger random: aRandom [

	^ self new
		  setNumber: anInteger random: aRandom;
		  yourself
]

{ #category : 'answering' }
TextZnPair >> answer: aByteArray [
	"Answer the response for one of my clients, in two parts."

	^ TextRawResponse
		  headers: {
				  ('Content-Type: ' , self contentType).
				  ('Content-Length: ' , aByteArray size printString) }
		  pieces: {
				  (aByteArray first: (cut min: aByteArray size)).
				  (aByteArray allButFirst: (cut min: aByteArray size)) }
]

{ #category : 'accessing' }
TextZnPair >> bytes [

	^ bytes
]

{ #category : 'accessing' }
TextZnPair >> contentType [

	^ 'text/plain;charset=' , label
]

{ #category : 'accessing' }
TextZnPair >> encoding [

	^ TextEncoding named: label
]

{ #category : 'accessing' }
TextZnPair >> expectedText [

	^ self encoding decode: bytes
]

{ #category : 'testing' }
TextZnPair >> isCancelledBefore [
	"Answer whether the first client starts a request before me that is terminated in the middle of the answer."

	^ isCancelledBefore
]

{ #category : 'testing' }
TextZnPair >> isPost [
	"Answer whether the first client also sends the text, and gets its own bytes back."

	^ isPost
]

{ #category : 'accessing' }
TextZnPair >> label [

	^ label
]

{ #category : 'accessing' }
TextZnPair >> number [

	^ number
]

{ #category : 'accessing' }
TextZnPair >> ordinaryAnswer [
	"Answer the text that Zinc makes, or the class of its error."

	^ [ (ZnEntity readFrom: bytes readStream usingType: self contentType asZnMimeType andLength: bytes size) contents ]
		  on: Error
		  do: [ :error | error class ]
]

{ #category : 'printing' }
TextZnPair >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		print: number;
		space;
		nextPutAll: label;
		space;
		print: bytes;
		nextPutAll: ' cut at ';
		print: cut;
		nextPut: $)
]

{ #category : 'initialization' }
TextZnPair >> setNumber: anInteger random: aRandom [
	"A text that is only read is sometimes cut in its last character."

	| choice |
	number := anInteger.
	arrived := 0.
	meeting := Semaphore new.
	choice := self class characters atRandom: aRandom.
	label := choice key.
	text := String
		        new: (12 atRandom: aRandom)
		        streamContents: [ :out | (12 atRandom: aRandom) timesRepeat: [ out nextPut: (choice value atRandom: aRandom) ] ].
	isPost := (3 atRandom: aRandom) = 1.
	isCancelledBefore := (4 atRandom: aRandom) = 1.
	bytes := self encoding encode: text.
	(isPost not and: [ bytes size > 1 and: [ (3 atRandom: aRandom) = 1 ] ]) ifTrue: [ bytes := bytes allButLast ].
	cut := bytes size atRandom: aRandom
]

{ #category : 'accessing' }
TextZnPair >> text [

	^ text
]

{ #category : 'answering' }
TextZnPair >> waitForBoth [
	"Two requests of this pair are now in the server. A client can ask a third time: Zinc sends a request again when the first answer on a used connection was an error."

	arrived := arrived + 1.
	arrived = 2 ifTrue: [ meeting signal ].
	arrived = 1 ifTrue: [ meeting waitTimeoutMilliseconds: 10000 ]
]
