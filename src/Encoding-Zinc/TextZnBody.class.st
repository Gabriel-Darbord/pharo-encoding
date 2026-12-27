"
I am the bytes of one answer, on the connection of a ZnClient that has read the headers. They say where I end: after Content-Length bytes, after the last chunk, or when the server closes the connection.

I differ from the streams of Zinc in this:

- when the connection ends before the bytes do, I signal ConnectionClosed. ZnChunkedReadStream fills the rest of the chunk with zeros and says nothing;
- #nextAvailable: answers the bytes that are there, and waits only when there is none. So a program reads what a slow server has sent;
- I hold no chunk, so the size of a chunk does not matter.

I leave the connection open after my last byte. #isReusable answers whether the next answer can come on it.
"
Class {
	#name : 'TextZnBody',
	#superclass : 'Stream',
	#instVars : [
		'connection',
		'isChunked',
		'isUntilClose',
		'isEnded',
		'inChunk',
		'left',
		'totalSize',
		'trailers',
		'maximumLineLength'
	],
	#category : 'Encoding-Zinc-Client',
	#package : 'Encoding-Zinc',
	#tag : 'Client'
}

{ #category : 'instance creation' }
TextZnBody class >> on: aBinaryStream headers: aZnHeaders [

	^ self basicNew
		  setConnection: aBinaryStream headers: aZnHeaders;
		  yourself
]

{ #category : 'testing' }
TextZnBody >> atEnd [
	"Answer whether no byte is left. Wait for the server when only it can tell."

	(isEnded or: [ left > 0 and: [ isUntilClose not ] ]) ifTrue: [ ^ isEnded ].
	isUntilClose ifTrue: [ ^ isEnded := self waitForByte not ].
	isChunked ifFalse: [ ^ isEnded := true ].
	self openChunk.
	^ isEnded
]

{ #category : 'reading' }
TextZnBody >> drain [
	"Go to the end, so that the connection is ready for the next answer."

	| buffer |
	buffer := ByteArray new: 32768.
	[ self atEnd ] whileFalse: [ self readInto: buffer startingAt: 1 count: buffer size ]
]

{ #category : 'testing' }
TextZnBody >> isBinary [

	^ true
]

{ #category : 'testing' }
TextZnBody >> isReusable [
	"Answer whether the next answer can come on the same connection: I was read to the end, and the end is not that the server closed it."

	^ isUntilClose not and: [ isEnded or: [ isChunked not and: [ left = 0 ] ] ]
]

{ #category : 'private' }
TextZnBody >> limit: aSymbol ifAbsent: aBlock [
	"The limits of Zinc are options from Pharo 15 on. Before, each has a place of its own, which aBlock asks."

	^ [ ZnCurrentOptions at: aSymbol ]
		  on: KeyNotFound
		  do: [ aBlock value ]
]

{ #category : 'private' }
TextZnBody >> maximumLineLength [
	"I read a line for each chunk, so I ask once."

	^ maximumLineLength ifNil: [ maximumLineLength := self limit: #maximumLineLength ifAbsent: [ ZnConstants maximumLineLength ] ]
]

{ #category : 'accessing' }
TextZnBody >> next [

	| byte |
	self atEnd ifTrue: [ ^ nil ].
	self waitForByte ifFalse: [ self signalCut ].
	byte := connection next.
	self noteRead: 1.
	^ byte
]

{ #category : 'accessing' }
TextZnBody >> next: anInteger [
	"Answer that many bytes, or fewer at the end."

	^ self next: anInteger into: (ByteArray new: anInteger) startingAt: 1
]

{ #category : 'reading' }
TextZnBody >> next: anInteger into: aByteArray startingAt: start [
	"Answer aByteArray, or a shorter copy when fewer bytes were left."

	| size |
	size := self readInto: aByteArray startingAt: start count: anInteger.
	^ size = anInteger
		  ifTrue: [ aByteArray ]
		  ifFalse: [ aByteArray copyFrom: 1 to: start + size - 1 ]
]

{ #category : 'reading' }
TextZnBody >> nextAvailable: anInteger [
	"Answer the bytes that are there, at least one and at most anInteger. Wait when there is none. Answer an empty array at the end."

	| bytes |
	self atEnd ifTrue: [ ^ #[  ] ].
	self waitForByte ifFalse: [ self signalCut ].
	bytes := self takeAvailable: (anInteger min: left).
	self noteRead: bytes size.
	^ bytes
]

{ #category : 'private' }
TextZnBody >> nextLine [
	"Answer the line of the connection up to its CR and LF."

	^ String streamContents: [ :out |
			  | character |
			  [
				  self waitForByte ifFalse: [ self signalCut ].
				  (character := connection next asCharacter) = Character lf ] whileFalse: [
					  out position < self maximumLineLength ifFalse: [ ZnLineTooLong signal ].
					  character = Character cr ifFalse: [ out nextPut: character ] ] ]
]

{ #category : 'private' }
TextZnBody >> noteRead: anInteger [

	left := left - anInteger.
	totalSize := totalSize + anInteger
]

{ #category : 'private' }
TextZnBody >> openChunk [
	"Go to the first byte of the next chunk, or to the end of my bytes."

	inChunk ifTrue: [ self nextLine ifNotEmpty: [ ZnParseError signal: 'Illegal end of an HTTP chunk' ] ].
	inChunk := true.
	left := self sizeIn: self nextLine.
	left > 0 ifTrue: [ ^ self ].
	self readTrailers.
	isEnded := true
]

{ #category : 'accessing' }
TextZnBody >> position [
	"The stream that uncompresses an answer asks for this."

	^ totalSize
]

{ #category : 'reading' }
TextZnBody >> readInto: aByteArray startingAt: start count: anInteger [
	"Wait until all these bytes are there, or the end. Answer how many there were."

	| done |
	done := 0.
	[ done < anInteger and: [ self atEnd not ] ] whileTrue: [
			| wanted size |
			wanted := anInteger - done min: left.
			size := isUntilClose
				        ifTrue: [ self takeAvailable: wanted into: aByteArray startingAt: start + done ]
				        ifFalse: [ connection readInto: aByteArray startingAt: start + done count: wanted ].
			self noteRead: size.
			done := done + size.
			(size < wanted and: [ isUntilClose not ]) ifTrue: [ self signalCut ] ].
	^ done
]

{ #category : 'private' }
TextZnBody >> readTrailers [
	"A server can send more headers after the last chunk. Zinc takes as many as in the head of the answer."

	| lines line limit |
	lines := OrderedCollection new.
	limit := self limit: #maximumNumberOfDictionaryEntries ifAbsent: [ ZnMaximumNumberOfDictionaryEntries value ].
	[ (line := self nextLine) isEmpty ] whileFalse: [
			(limit isNil or: [ lines size < limit ]) ifFalse: [ (ZnTooManyDictionaryEntries limit: limit) signal ].
			lines add: line ].
	lines ifNotEmpty: [ trailers := ZnHeaders readFrom: (String crlf join: lines , #( '' '' )) readStream ]
]

{ #category : 'initialization' }
TextZnBody >> setConnection: aStream headers: aZnHeaders [

	| transferEncoding |
	connection := aStream.
	transferEncoding := aZnHeaders singleAt: 'Transfer-Encoding' ifAbsent: [ '' ].
	isChunked := transferEncoding asLowercase beginsWith: 'chunked'.
	isUntilClose := isChunked not and: [ aZnHeaders hasContentLength not ].
	isEnded := inChunk := false.
	totalSize := 0.
	left := isUntilClose
		        ifTrue: [ SmallInteger maxVal ]
		        ifFalse: [
				        isChunked
					        ifTrue: [ 0 ]
					        ifFalse: [ aZnHeaders contentLength ] ]
]

{ #category : 'private' }
TextZnBody >> signalCut [

	ConnectionClosed signal: ('The connection closed in the answer, after {1} bytes of its content' format: { totalSize })
]

{ #category : 'private' }
TextZnBody >> sizeIn: aString [
	"A chunk starts with a line that has its size, and sometimes an extension after a semicolon."

	| digits |
	digits := (aString copyUpTo: $;) trimBoth asUppercase.
	(digits isNotEmpty and: [ digits allSatisfy: [ :each | '0123456789ABCDEF' includes: each ] ]) ifFalse: [
		ZnParseError signal: 'Illegal HTTP chunk size' ].
	^ Integer readFrom: digits base: 16
]

{ #category : 'private' }
TextZnBody >> takeAvailable: anInteger [
	"The streams of Zodiac cannot answer all that is there at once. Pharo has them for https, and some versions for http too."

	(connection isKindOf: SocketStream) ifTrue: [ ^ connection nextAvailable: anInteger ].
	^ ByteArray streamContents: [ :out |
			  [
				  out nextPut: connection next.
				  out position < anInteger and: [ connection isDataAvailable ] ] whileTrue ]
]

{ #category : 'private' }
TextZnBody >> takeAvailable: anInteger into: aByteArray startingAt: start [
	"Answer how many bytes there were. When the server closes the connection, #readInto:startingAt:count: of Zodiac signals it and does not say how many bytes came before. So I ask only for those that are there."

	| bytes |
	bytes := self takeAvailable: anInteger.
	aByteArray
		replaceFrom: start
		to: start + bytes size - 1
		with: bytes
		startingAt: 1.
	^ bytes size
]

{ #category : 'accessing' }
TextZnBody >> totalSize [

	^ totalSize
]

{ #category : 'accessing' }
TextZnBody >> trailers [
	"Answer the headers that came after the last chunk, or nil."

	^ trailers
]

{ #category : 'private' }
TextZnBody >> waitForByte [
	"Answer whether the connection has another byte, which stays there."

	^ [ connection peek isNotNil ]
		  on: ConnectionClosed
		  do: [ false ]
]
