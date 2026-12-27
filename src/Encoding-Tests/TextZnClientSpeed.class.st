"
I measure the ways to read a large answer with one client. The page `docs/performance.md` has my numbers:

```smalltalk
TextZnClientSpeed new run
```

I answer the time in milliseconds and the memory in MiB of each way:

- #adapter: Zinc reads all the bytes into an entity, and a contentReader decodes them. The project does not have this way, so #adapt: makes it here;
- #whole: a TextZnClientEncoding reads the whole text;
- #stream: the same with #read:do:, in pieces.

The answer is a text in Shift_JIS, in chunks of 1,000 bytes. The server is in this image, so its work is in the time too. The memory is the most that the old space of the image held in one of the runs, beside what it held before. I look at it every 20 ms, so I can miss a short peak.
"
Class {
	#name : 'TextZnClientSpeed',
	#superclass : 'Object',
	#instVars : [
		'size',
		'runs',
		'body',
		'server',
		'characterCount'
	],
	#category : 'Encoding-Tests-Support',
	#package : 'Encoding-Tests',
	#tag : 'Support'
}

{ #category : 'private' }
TextZnClientSpeed >> adapt: aZnClient [
	"The adapter: Zinc reads the bytes, and then I decode them."

	aZnClient
		reader: [ :stream | ZnResponse readBinaryFrom: stream ];
		contentReader: [ :entity |
				| label |
				label := (TextEncodingSniffer parametersOf: entity contentType printString) at: 'charset'.
				(TextEncoding named: label) decode: entity bytes ]
]

{ #category : 'initialization' }
TextZnClientSpeed >> initialize [

	super initialize.
	size := 32 * 1024 * 1024.
	runs := 5
]

{ #category : 'measuring' }
TextZnClientSpeed >> measure: aSymbol [
	"Answer the milliseconds and the bytes of one run."

	| client count before most isDone time |
	client := ZnClient new.
	client maximumEntitySize: size * 2.
	3 timesRepeat: [ Smalltalk garbageCollect ].
	before := most := self usedBytes.
	isDone := false.
	[
		[ isDone ] whileFalse: [
				most := most max: self usedBytes.
				20 milliSeconds wait ] ] forkAt: Processor activePriority + 1 named: 'Memory of a measure'.
	time := [ [ count := self read: aSymbol with: client ] timeToRun ] ensure: [
			        isDone := true.
			        client close ].
	count = characterCount ifFalse: [ self error: 'The text is not the one that the server sent' ].
	^ time asMilliSeconds -> (most - before)
]

{ #category : 'private' }
TextZnClientSpeed >> nextBlockOf: aStream [
	"Answer up to 64 chunks."

	^ ByteArray streamContents: [ :out |
			  64 timesRepeat: [
					  (aStream next: 1000) ifNotEmpty: [ :chunk |
							  out
								  nextPutAll: (chunk size printStringHex , String crlf) asByteArray;
								  nextPutAll: chunk;
								  nextPutAll: String crlf asByteArray ] ] ]
]

{ #category : 'private' }
TextZnClientSpeed >> prepareBody [
	"Make the answer before the measure, chunks and all, in blocks that the server sends one by one."

	| line bytes count stream |
	line := '日本語のページ 100,200,300' , String lf.
	bytes := (TextEncoding named: 'shift_jis') encode: line.
	count := size // bytes size + 1.
	characterCount := count * line size.
	stream := (ByteArray streamContents: [ :out | count timesRepeat: [ out nextPutAll: bytes ] ]) readStream.
	body := OrderedCollection new.
	[ stream atEnd ] whileFalse: [ body add: (self nextBlockOf: stream) ].
	body add: '0' , String crlf , String crlf
]

{ #category : 'measuring' }
TextZnClientSpeed >> read: aSymbol with: aZnClient [
	"Answer how many characters the answer has."

	| encoding |
	aSymbol = #adapter ifTrue: [
			self adapt: aZnClient.
			^ (aZnClient get: server localUrl) size ].
	encoding := TextZnClientEncoding on: aZnClient.
	aSymbol = #whole ifTrue: [ ^ (aZnClient get: server localUrl) size ].
	^ encoding read: [ aZnClient get: server localUrl ] do: [ :stream |
			  | count |
			  count := 0.
			  [ stream atEnd ] whileFalse: [ count := count + (stream next: 65536) size ].
			  count ]
]

{ #category : 'private' }
TextZnClientSpeed >> response [

	^ (TextRawResponse headers: #( 'Content-Type: text/plain;charset=shift_jis' 'Transfer-Encoding: chunked' ) pieces: body asArray)
		  withoutPause;
		  yourself
]

{ #category : 'measuring' }
TextZnClientSpeed >> run [
	"Answer for each way the middle of the times, in milliseconds, and the most memory, in MiB."

	self prepareBody.
	server := TextLoopbackServer answering: [ :request | self response ].
	^ [
		  #( #adapter #whole #stream ) collect: [ :way |
				  | results |
				  results := (1 to: runs) collect: [ :each | self measure: way ].
				  way -> {
					  ((results collect: [ :each | each key ]) sorted at: runs + 1 // 2).
					  ((results collect: [ :each | each value ]) max / 1048576.0 printShowingDecimalPlaces: 1) } ] ] ensure: [ server stop ]
]

{ #category : 'configuring' }
TextZnClientSpeed >> runs: anInteger [

	runs := anInteger
]

{ #category : 'configuring' }
TextZnClientSpeed >> size: anInteger [
	"The answer has at least this many bytes."

	size := anInteger
]

{ #category : 'private' }
TextZnClientSpeed >> usedBytes [
	"The place for new objects has a fixed size, whatever a program does. What a program keeps goes to the old space."

	^ Smalltalk vm oldSpace - Smalltalk vm freeOldSpaceSize
]
