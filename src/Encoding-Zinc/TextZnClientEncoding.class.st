"
I make one ZnClient read and write text by the Encoding Standard, as a browser does. All other clients of the image stay as they are, and TextZnEncoder does not need to be enabled.

```smalltalk
| client |
client := ZnClient new.
TextZnClientEncoding on: client.
client get: 'http://www.example.com/'.
client entity encoding.
client entity reason
```

An answer whose header says ISO-8859-1 is then read as windows-1252, so the byte 80 hex is a euro sign. For another client of Zinc, it is the control character U+0080.

## Which encoding

- A byte order mark wins, unless I was told #skipByteOrderMark or #keepByteOrderMark.
- Then #encoding: or #readEncoding:, when the program chose one.
- Then the label in the header Content-Type.
- An answer that is a text and has no label is in UTF-8. An unknown label is an error, TextUnknownEncoding. #defaultEncoding: gives the encoding for both.

I never guess, and I do not look into a page. An answer whose type is not a text stays bytes, unless the program chose an encoding.

## Reading

Wrong bytes give U+FFFD. After #beStrict, they are an error: see TextZnAnswer. #keepBytes keeps the bytes beside the text. #read:do: reads an answer of any size while it arrives.

## Writing

A string that is the content of a request is written in the encoding of #encoding: or #writeEncoding:, and in UTF-8 otherwise. The fields of a form that Zinc writes, as with #formAt:put:, stay in UTF-8. #write:type:during: sends a text of any size.

I use the options of the client that are there for this: `reader`, `contentReader` and `contentWriter`. A client has one of me, and is for one process at a time, as every ZnClient.
"
Class {
	#name : 'TextZnClientEncoding',
	#superclass : 'Object',
	#instVars : [
		'client',
		'readEncoding',
		'writeEncoding',
		'defaultEncoding',
		'isStrict',
		'isForHTML',
		'keepsBytes',
		'byteOrderMark',
		'openStream',
		'openResponse',
		'openBody',
		'isReading',
		'isStreaming'
	],
	#category : 'Encoding-Zinc-Client',
	#package : 'Encoding-Zinc',
	#tag : 'Client'
}

{ #category : 'instance creation' }
TextZnClientEncoding class >> on: aZnClient [
	"Make this client, and no other, read and write by the standard from now on."

	^ self new
		  setClient: aZnClient;
		  yourself
]

{ #category : 'connection' }
TextZnClientEncoding >> abandon: aStream [
	"Close at once. The stream itself would first wait for the server, for up to 30 seconds. The client opens another connection when it needs one.
	The client can close the stream again. Without #shouldSignal:, a SocketStream then tries again to send what is left, and its error would hide the one of the program."

	aStream socket ifNotNil: [ :socket | socket destroy ].
	aStream shouldSignal: false.
	[ aStream close ]
		on: Error
		do: [ :error | "It wants to send what is left, and cannot." ]
]

{ #category : 'connection' }
TextZnClientEncoding >> abandonConnection [

	client connection ifNotNil: [ :connection | self abandon: connection ]
]

{ #category : 'private' }
TextZnClientEncoding >> asEncoding: aLabelOrEncoding [

	^ (aLabelOrEncoding isNil or: [ aLabelOrEncoding isString not ])
		  ifTrue: [ aLabelOrEncoding ]
		  ifFalse: [ TextEncoding named: aLabelOrEncoding ]
]

{ #category : 'configuring' }
TextZnClientEncoding >> beForHTML [
	"Write a numeric reference, such as &#233;, for a character that the encoding does not have. Without me, it is an error."

	isForHTML := true
]

{ #category : 'configuring' }
TextZnClientEncoding >> beLenient [
	"Put U+FFFD in the place of wrong bytes."

	isStrict := false
]

{ #category : 'configuring' }
TextZnClientEncoding >> beStrict [
	"Wrong bytes are an error, TextMalformedBytes."

	isStrict := true
]

{ #category : 'reading' }
TextZnClientEncoding >> bodyOf: anEntityOrNil [
	"Answer nil for a compressed answer. Without an entity there is no byte to read, whatever the header says: the answer of HEAD is an example. When the length of an entity is not known, Zinc has put the word nil in the header."

	| headers |
	anEntityOrNil ifNil: [ ^ TextZnBody on: client connection headers: (ZnHeaders new contentLength: 0) ].
	headers := openResponse headers.
	(self isCompressed: headers) ifTrue: [ ^ nil ].
	anEntityOrNil contentLength ifNil: [ headers clearContentLength ].
	^ TextZnBody on: client connection headers: headers
]

{ #category : 'choosing' }
TextZnClientEncoding >> choiceFor: aZnHeaders [
	"Answer the encoding that the program or the header names. The first bytes can still change it."

	| label |
	label := (TextEncodingSniffer parametersOf: (aZnHeaders singleAt: 'Content-Type' ifAbsent: [ '' ]))
		         at: 'charset'
		         ifAbsent: [ nil ].
	readEncoding ifNotNil: [ ^ TextZnChoice encoding: readEncoding label: label reason: #chosen ].
	label ifNotNil: [
			(TextEncoding named: label ifAbsent: [ nil ]) ifNotNil: [ :encoding |
				^ TextZnChoice encoding: encoding label: label reason: #contentType ] ].
	(self isBinary: aZnHeaders) ifTrue: [ ^ TextZnChoice encoding: nil label: label reason: #binary ].
	^ self defaultChoiceFor: label
]

{ #category : 'accessing' }
TextZnClientEncoding >> client [

	^ client
]

{ #category : 'reading' }
TextZnClientEncoding >> contentsOf: anEntityOrNil [
	"The client asks me for what it answers to the program."

	(isStreaming or: [ client streaming ]) ifTrue: [ ^ self streamOf: anEntityOrNil ].
	^ anEntityOrNil ifNotNil: [ anEntityOrNil contents ]
]

{ #category : 'choosing' }
TextZnClientEncoding >> decoderForChoice: aTextZnChoice [
	"Answer nil when the answer is not a text. With an unknown label, it can still start with a byte order mark. UTF-8 only stands in until the first bytes are there: see TextZnChoice>>#isUnknown."

	aTextZnChoice encoding ifNotNil: [ :encoding | ^ self newDecoderFor: encoding ].
	^ aTextZnChoice isUnknown ifTrue: [ self newDecoderFor: TextEncoding utf8 ]
]

{ #category : 'choosing' }
TextZnClientEncoding >> defaultChoiceFor: aLabelOrNil [

	^ (aLabelOrNil isNotNil and: [ defaultEncoding isNil ])
		  ifTrue: [ TextZnChoice encoding: nil label: aLabelOrNil reason: #unknownLabel ]
		  ifFalse: [ TextZnChoice encoding: (defaultEncoding ifNil: [ TextEncoding utf8 ]) label: aLabelOrNil reason: #default ]
]

{ #category : 'configuring' }
TextZnClientEncoding >> defaultEncoding: aLabelOrEncoding [
	"Read in this encoding when the header has no label, or one that the standard does not have. Without me, an answer without a label is in UTF-8, and an unknown label is an error."

	defaultEncoding := self asEncoding: aLabelOrEncoding
]

{ #category : 'writing' }
TextZnClientEncoding >> encode: aString in: aTextEncoding [

	^ (self newEncoderFor: aTextEncoding) encodeAll: aString
]

{ #category : 'configuring' }
TextZnClientEncoding >> encoding: aLabelOrEncoding [
	"Read and write in this encoding, whatever the header of an answer says. nil goes back to the header, and to UTF-8 for writing."

	self
		readEncoding: aLabelOrEncoding;
		writeEncoding: aLabelOrEncoding
]

{ #category : 'writing' }
TextZnClientEncoding >> endChunks [
	"The request of the client has no text from a stream any more. Its header must not say so."

	client request headers removeKey: 'Transfer-Encoding' ifAbsent: [ ]
]

{ #category : 'writing' }
TextZnClientEncoding >> entityFor: anObject [
	"The client asks me for the content of a request. What is not a string goes as Zinc sends it."

	^ anObject isString
		  ifTrue: [ TextZnText text: anObject encoding: self outputEncoding owner: self ]
		  ifFalse: [ ZnEntity with: anObject ]
]

{ #category : 'reading' }
TextZnClientEncoding >> finish: aStream [
	"The stream is at its end, or nobody reads it further. It can be the one of an older answer: the connection is then not its own."

	(aStream == openStream and: [ openResponse == client response ]) ifTrue: [ self leaveAnswer ]
]

{ #category : 'configuring' }
TextZnClientEncoding >> followByteOrderMark [
	"A byte order mark at the start of an answer wins over every other choice, and is not in the text. I begin so."

	byteOrderMark := #followByteOrderMark
]

{ #category : 'initialization' }
TextZnClientEncoding >> initialize [

	super initialize.
	isStrict := isForHTML := keepsBytes := isReading := isStreaming := false.
	self followByteOrderMark
]

{ #category : 'choosing' }
TextZnClientEncoding >> isBinary: aZnHeaders [
	"An answer that does not say its type is taken for a text. Zinc takes it for bytes."

	^ (aZnHeaders singleAt: 'Content-Type' ifAbsent: [ '' ]) trimBoth isNotEmpty and: [ aZnHeaders contentType isBinary ]
]

{ #category : 'private' }
TextZnClientEncoding >> isCompressed: aZnHeaders [

	^ (aZnHeaders singleAt: 'Content-Encoding' ifAbsent: [ '' ]) asLowercase = 'gzip'
]

{ #category : 'configuring' }
TextZnClientEncoding >> keepByteOrderMark [
	"A byte order mark is a character of the text."

	byteOrderMark := #keepByteOrderMark
]

{ #category : 'configuring' }
TextZnClientEncoding >> keepBytes [
	"Keep the bytes of an answer beside its text: see TextZnAnswer>>#bytes. An answer that is read as a stream is not kept."

	keepsBytes := true
]

{ #category : 'reading' }
TextZnClientEncoding >> leaveAnswer [
	"Nobody reads the answer further. What is left of it must not come into the next one. When the client signalled an error before it asked for the contents, there is no body yet, and all of the answer is left."

	isReading ifFalse: [ ^ self ].
	isReading := false.
	(openBody isNil or: [ openBody isReusable not or: [ openResponse wantsConnectionClose ] ]) ifTrue: [ self abandonConnection ]
]

{ #category : 'reading' }
TextZnClientEncoding >> leaveContentOf: aResponse on: aStream [
	"The content stays on the connection, for the block that reads it. The client is streaming from here on, so that it does not close the connection."

	aResponse entity: ((aResponse entityReaderOn: aStream)
			 streaming;
			 readEntity).
	openResponse := openBody := openStream := nil.
	isReading := true.
	client streaming: true
]

{ #category : 'reading' }
TextZnClientEncoding >> leavesContentOf: aResponse [
	"The answer that sends the client to another address is not the one that the program reads. Its content must not stay on the connection, where the next request goes."

	^ isStreaming and: [ (aResponse isRedirect and: [ client followRedirects ]) not ]
]

{ #category : 'private' }
TextZnClientEncoding >> newDecoderFor: aTextEncoding [
	"Each answer has a decoder of its own, because a decoder keeps the bytes of a character that is not complete."

	| decoder |
	decoder := aTextEncoding newDecoder.
	decoder perform: byteOrderMark.
	isStrict ifTrue: [ decoder beStrict ].
	^ decoder
]

{ #category : 'private' }
TextZnClientEncoding >> newEncoderFor: aTextEncoding [

	| encoder |
	encoder := aTextEncoding newEncoder.
	isForHTML ifTrue: [ encoder beForHTML ].
	^ encoder
]

{ #category : 'reading' }
TextZnClientEncoding >> openStreamOf: anEntityOrNil [
	"When the answer is compressed, Zinc has read the first bytes already, so I go on with its stream."

	| headers choice source |
	openResponse := client response.
	headers := openResponse headers.
	choice := self choiceFor: headers.
	isReading := true.
	openBody := self bodyOf: anEntityOrNil.
	source := openBody ifNil: [ anEntityOrNil stream ].
	openResponse entity: (TextZnAnswer new
			 setType: headers contentType choice: choice;
			 setSource: source owner: self;
			 yourself).
	openStream := (self decoderForChoice: choice) ifNil: [ source ] ifNotNil: [ :decoder |
			              (TextZnAnswerStream on: source decoder: decoder)
				              setBody: openBody choice: choice owner: self;
				              yourself ]
]

{ #category : 'accessing' }
TextZnClientEncoding >> outputEncoding [
	"Answer the encoding that I write in."

	^ (writeEncoding ifNil: [ TextEncoding utf8 ]) outputEncoding
]

{ #category : 'reading' }
TextZnClientEncoding >> read: aBlock do: aReadBlock [
	"Evaluate aBlock, which sends one request with my client. Give the stream of the answer to aReadBlock, and answer what it answers. The stream is a TextZnAnswerStream, or a TextZnBody when the answer is not a text. When aReadBlock is done before the end of the answer, or an error comes first, the connection is closed.
	The client is not streaming while it sends the request: it would then not ask me to read, and would leave the content of a redirect on the connection. But I ask it for streaming before, because a client with #beOneShot refuses that, and the request must not go then."

	| wasStreaming |
	wasStreaming := client streaming.
	client
		streaming: true;
		streaming: false.
	isStreaming := true.
	^ [
		  aBlock value.
		  aReadBlock value: client contents ] ensure: [
			  isStreaming := false.
			  client streaming: wasStreaming.
			  self leaveAnswer ]
]

{ #category : 'reading' }
TextZnClientEncoding >> readAnswerFrom: aStream [
	"The client sends me this for each answer. When I do not come to the end of it, the connection has the rest, and must not be used again."

	^ [
		  | response |
		  response := ZnResponse new.
		  response readHeaderFrom: aStream.
		  (response isInformational or: [ response isNoContent or: [ response isNotModified ] ]) ifFalse: [
				  (self leavesContentOf: response)
					  ifTrue: [ self leaveContentOf: response on: aStream ]
					  ifFalse: [ self readContentOf: response from: aStream ] ].
		  response ] ifCurtailed: [ self abandon: aStream ]
]

{ #category : 'reading' }
TextZnClientEncoding >> readContentOf: aResponse from: aStream [

	| headers body reader choice |
	headers := aResponse headers.
	choice := self choiceFor: headers.
	reader := TextZnAnswerReader choice: choice decoder: (self decoderForChoice: choice) keepsBytes: keepsBytes.
	body := TextZnBody on: aStream headers: headers.
	reader readFrom: ((self isCompressed: headers)
			 ifTrue: [ GZipReadStream on: body ]
			 ifFalse: [ body ]).
	body drain.
	body trailers ifNotNil: [ :trailers | headers addAll: trailers ].
	aResponse entity: (reader answerOfType: headers contentType)
]

{ #category : 'configuring' }
TextZnClientEncoding >> readEncoding: aLabelOrEncoding [

	readEncoding := self asEncoding: aLabelOrEncoding
]

{ #category : 'initialization' }
TextZnClientEncoding >> setClient: aZnClient [

	client := aZnClient.
	client
		reader: [ :stream | self readAnswerFrom: stream ];
		contentReader: [ :entity | self contentsOf: entity ];
		contentWriter: [ :object | self entityFor: object ]
]

{ #category : 'configuring' }
TextZnClientEncoding >> skipByteOrderMark [
	"Leave the byte order mark of my encoding out of the text. That of another encoding has no meaning."

	byteOrderMark := #skipByteOrderMark
]

{ #category : 'reading' }
TextZnClientEncoding >> streamOf: anEntityOrNil [
	"The client asks again when a program sends it #contents."

	openResponse == client response ifFalse: [ self openStreamOf: anEntityOrNil ].
	^ openStream
]

{ #category : 'writing' }
TextZnClientEncoding >> write: aCharacterStream type: aMimeType during: aBlock [
	"Evaluate aBlock, which sends one request with my client, and answer what it answers. The content of the request is the text of aCharacterStream, which goes to the server while it is read. The connection is a new one, because on a used one the client could have to send the text twice."

	| hook type text |
	hook := client prepareRequestHook.
	type := aMimeType asZnMimeType copy.
	type charSet: self outputEncoding name asLowercase.
	text := TextZnStreamedText on: aCharacterStream type: type owner: self.
	self abandonConnection.
	client
		entity: text;
		prepareRequest: [ :request |
				request entity == text ifTrue: [
							request headers
								clearContentLength;
								at: 'Transfer-Encoding' put: 'chunked' ].
				hook ifNotNil: [ hook value: request ] ].
	^ aBlock ensure: [
			  client
				  prepareRequest: hook;
				  resetEntity.
			  self endChunks ]
]

{ #category : 'reading' }
TextZnClientEncoding >> writeContentOf: aTextZnAnswer from: aSourceStream on: aStream [
	"Write the bytes of an answer that is still on the connection. When somebody has read from it, the start is missing."

	(isReading and: [
		 openResponse == client response and: [ openResponse entity == aTextZnAnswer and: [ aSourceStream position = 0 ] ] ]) ifFalse: [
		self error: 'This answer was read as a stream, so its bytes are not there any more' ].
	[ ZnUtils streamFrom: aSourceStream to: aStream ] ensure: [ self leaveAnswer ]
]

{ #category : 'configuring' }
TextZnClientEncoding >> writeEncoding: aLabelOrEncoding [

	writeEncoding := self asEncoding: aLabelOrEncoding
]
