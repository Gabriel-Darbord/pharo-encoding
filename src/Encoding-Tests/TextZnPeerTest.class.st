"
A client with a TextZnClientEncoding talks to a server that shares no code with Pharo: `scripts/http-peer.mjs`, which runs in Node. It sends exact bytes, cut where I ask, and says which bytes came to it. The right answers are those of a second implementation of the standard, and those of the files in `data/wpt` and `data/node`.

`ENCODING_PEER_PORT` in the environment has the port of this server. Without it, my tests are skipped. The page `docs/testing.md` says how to run them.
"
Class {
	#name : 'TextZnPeerTest',
	#superclass : 'TestCase',
	#instVars : [
		'port',
		'client',
		'encoding',
		'differences',
		'count'
	],
	#category : 'Encoding-Tests-Tests',
	#package : 'Encoding-Tests',
	#tag : 'Tests'
}

{ #category : 'private' }
TextZnPeerTest >> answerTo: aBlock [
	"Answer the text, or nil when the bytes are refused."

	^ aBlock
		  on: TextMalformedBytes
		  do: [ nil ]
]

{ #category : 'asserting' }
TextZnPeerTest >> check: sequences in: aLabel [

	self check: sequences in: aLabel except: #(  )
]

{ #category : 'asserting' }
TextZnPeerTest >> check: sequences in: aLabel except: others [
	"Each sequence comes with its text and whether it is refused."

	sequences reject: [ :each | others includes: each first ] thenDo: [ :each |
			self
				check: each first
				in: aLabel
				text: each second
				refused: each third ]
]

{ #category : 'asserting' }
TextZnPeerTest >> check: bytes in: aLabel text: aString refused: isRefused [
	"Cut the bytes at each place, and send them in the three framings of HTTP. Read them whole and as a stream, with U+FFFD and strictly."

	#( 'length' 'chunked' 'close' ) do: [ :framing |
			0 to: (bytes size - 1 max: 0) do: [ :split |
					self
						checkUrl: (self
								 urlOf: bytes
								 in: aLabel
								 framing: framing
								 split: split)
						text: aString
						refused: isRefused ] ]
]

{ #category : 'asserting' }
TextZnPeerTest >> checkQuestion: bytes in: aLabel flags: flags answer: aStringOrNil [

	(flags includes: 'fatal')
		ifTrue: [ encoding beStrict ]
		ifFalse: [ encoding beLenient ].
	(flags includes: 'ignoreBOM')
		ifTrue: [ encoding keepByteOrderMark ]
		ifFalse: [ encoding skipByteOrderMark ].
	0 to: bytes size - 1 do: [ :split |
			| answer |
			answer := self answerTo: [
					          client get: (self
							           urlOf: bytes
							           in: aLabel
							           framing: 'chunked'
							           split: split) ].
			count := count + 1.
			answer = aStringOrNil ifFalse: [
					differences add: {
							aLabel.
							bytes hex.
							split.
							aStringOrNil.
							answer } ] ]
]

{ #category : 'asserting' }
TextZnPeerTest >> checkUrl: aUrl text: aString refused: isRefused [

	{
		(aString -> [ encoding beLenient ]).
		((isRefused ifFalse: [ aString ]) -> [ encoding beStrict ]) } do: [ :each |
			each value value.
			{
				[ client get: aUrl ].
				[ encoding read: [ client get: aUrl ] do: [ :stream | stream upToEnd ] ] } do: [ :request |
					| answer |
					answer := self answerTo: request.
					count := count + 1.
					answer = each key ifFalse: [
							differences add: aUrl printString -> {
									each key.
									answer } ] ] ]
]

{ #category : 'accessing' }
TextZnPeerTest >> defaultTimeLimit [

	^ 10 minutes
]

{ #category : 'private' }
TextZnPeerTest >> json: aSegment with: associations [
	"Ask with an ordinary client."

	| other |
	other := ZnClient new.
	^ [ STONJSON fromString: (other get: (self url: aSegment with: associations)) ] ensure: [ other close ]
]

{ #category : 'private' }
TextZnPeerTest >> labels [

	^ #( 'shift_jis' 'euc-kr' 'big5' 'gbk' 'iso-2022-jp' )
]

{ #category : 'private' }
TextZnPeerTest >> liveBytes [

	Smalltalk garbageCollect.
	^ Smalltalk vm oldSpace - Smalltalk vm freeOldSpaceSize + Smalltalk vm youngSpaceSize
]

{ #category : 'private' }
TextZnPeerTest >> post: aString times: anInteger in: aLabel asStream: isStream [
	"Answer what the server says of the request."

	| url text answer |
	url := self url: 'receive' with: {
			       ('encoding' -> aLabel).
			       ('text' -> aString).
			       ('times' -> anInteger) }.
	text := String streamContents: [ :out | anInteger timesRepeat: [ out nextPutAll: aString ] ].
	encoding writeEncoding: aLabel.
	client url: url.
	answer := isStream
		          ifTrue: [ encoding write: text readStream type: 'text/plain' during: [ client post ] ]
		          ifFalse: [
				          client contents: text.
				          client post ].
	^ STONJSON fromString: answer
]

{ #category : 'asserting' }
TextZnPeerTest >> readSlowly: anInteger [
	"Read so many MiB in 16 steps, with a pause in each. ahead has how far the server is before the reader, in bytes."

	| line lineSize lines url before ahead growth total |
	line := '日本語のページ、ソ表ｱ and more' , String lf.
	lineSize := ((TextEncoding named: 'shift_jis') encode: line) size.
	lines := anInteger * 1024 * 1024 // lineSize.
	url := self url: 'stream' with: {
			       ('encoding' -> 'shift_jis').
			       ('text' -> line).
			       ('mib' -> anInteger).
			       ('chunk' -> 1001) }.
	before := self liveBytes.
	ahead := OrderedCollection new.
	growth := OrderedCollection new.
	total := 0.
	encoding read: [ client get: url ] do: [ :stream |
			1 to: lines do: [ :index |
					(stream next: line size) = line ifFalse: [ self fail: ('Line {1} is wrong' format: { index }) ].
					total := total + lineSize.
					index \\ (lines // 16) = 0 ifTrue: [
							100 milliSeconds wait.
							ahead add: ((self json: 'progress' with: #(  )) at: 'sent') - total.
							growth add: self liveBytes - before ] ].
			self assert: stream atEnd ].
	self assert: (ahead allButLast max max: 0) < (16 * 1024 * 1024).
	self assert: growth max < (2 * 1024 * 1024).
	Transcript
		show: ('{1} MiB: the server was at most {2} bytes ahead, and the image grew by at most {3} bytes' format: {
						 anInteger.
						 ahead max.
						 growth max });
		cr
]

{ #category : 'running' }
TextZnPeerTest >> setUp [

	super setUp.
	port := OSEnvironment current at: 'ENCODING_PEER_PORT' ifAbsent: [ ^ self skip: 'ENCODING_PEER_PORT names no server' ].
	client := ZnClient new.
	encoding := TextZnClientEncoding on: client.
	differences := OrderedCollection new.
	count := 0
]

{ #category : 'running' }
TextZnPeerTest >> tearDown [

	client ifNotNil: [ :each | each close ].
	super tearDown
]

{ #category : 'tests' }
TextZnPeerTest >> testCutAnswers [

	#( 'length' 'chunked' ) do: [ :framing |
			0 to: 3 do: [ :stop |
					| url |
					url := self url: 'send' with: {
							       ('bytes' -> '93fa967b').
							       ('type' -> 'text/plain;charset=shift_jis').
							       ('framing' -> framing).
							       ('stop' -> stop) }.
					self should: [ client get: url ] raise: ConnectionClosed.
					self should: [ encoding read: [ client get: url ] do: [ :stream | stream upToEnd ] ] raise: ConnectionClosed ] ]
]

{ #category : 'tests' }
TextZnPeerTest >> testFormsOfTheBrowsers [
	"What a browser sends for a text in a form is its bytes, with the numeric reference of a character that the encoding does not have."

	| percent |
	percent := ZnPercentEncoder new
		           characterEncoder: ZnNullEncoder new;
		           decodePlusAsSpace: true;
		           yourself.
	encoding beForHTML.
	#( 'japanese' 'korean' 'tchinese' ) do: [ :name |
			(TextBrowserQuestions for: name) ofKind: 'form' do: [ :label :text :query |
					(self labels includes: (TextEncoding named: label) name asLowercase) ifTrue: [
							| answer |
							encoding writeEncoding: label.
							client
								url: (self url: 'receive' with: #(  ));
								contents: text.
							answer := STONJSON fromString: client post.
							count := count + 1.
							(answer at: 'bytes') = (percent decode: query) asByteArray hex ifFalse: [
									differences add: {
											label.
											text.
											(answer at: 'bytes') } ] ] ] ].
	self assertEmpty: differences.
	self assert: count > 100
]

{ #category : 'tests' }
TextZnPeerTest >> testPost [
	"The bytes are those that the second implementation writes, the header announces them, and a decoder is then where a text starts. The TextDecoder of Node does not know the syllable 똠 of EUC-KR."

	| texts |
	texts := {
		         ('shift_jis' -> '日本語、ソ表ｱ a\\').
		         ('euc-kr' -> '한국어 똠방각하 a').
		         ('big5' -> '中文許功蓋 a').
		         ('gbk' -> '简体中文€镕 a').
		         ('iso-2022-jp' -> 'a日本語') }.
	texts do: [ :each |
			#( 0 1 7000 ) do: [ :times |
					#( false true ) do: [ :isStream |
							| answer head |
							answer := self
								          post: each value
								          times: times
								          in: each key
								          asStream: isStream.
							self assert: (answer at: 'isExpected').
							self assert: (answer at: 'nodeReadsTheSame') equals: (times = 0 or: [ each key ~= 'euc-kr' ]).
							self assert: (answer at: 'isBackAtStart').
							self assert: (answer at: 'framing') equals: (isStream
									 ifTrue: [ 'chunked' ]
									 ifFalse: [ 'length' ]).
							head := answer at: 'head'.
							self assert: (head includesSubstring: 'Content-Type: text/plain;charset=' , each key).
							self assert: (head includesSubstring: 'Content-Length') equals: isStream not ] ] ]
]

{ #category : 'tests' }
TextZnPeerTest >> testQuestionsOfTheBrowsers [
	"The questions for a decoder that have one piece of bytes. A browser puts U+FFFD, or refuses the bytes with the flag `fatal`."

	#( 'api' 'schinese' ) do: [ :name |
			(TextBrowserQuestions for: name) ofKind: 'decoder' do: [ :label :encodingName :flags :calls |
					((self labels includes: encodingName asString asLowercase) and: [
						 calls size = 1 and: [ calls first second not and: [ calls first first size between: 1 and: 24 ] ] ]) ifTrue: [
							self
								checkQuestion: calls first first asByteArray
								in: label
								flags: flags
								answer: calls first third ] ] ].
	self assertEmpty: differences.
	self assert: count > 500
]

{ #category : 'tests' }
TextZnPeerTest >> testSamples [
	"Short texts, with escape sequences, wrong bytes and characters without their end."

	self labels do: [ :label |
			(self json: 'samples' with: { ('encoding' -> label) }) do: [ :sample |
					self
						check: (ByteArray readHexFrom: (sample at: 'bytes'))
						in: label
						text: (sample at: 'text')
						refused: (sample at: 'refused') ] ].
	self assertEmpty: differences.
	self assert: count > 2500
]

{ #category : 'tests' }
TextZnPeerTest >> testSequencesOfNode [
	"Some of the sequences of data/node, chosen by a generator with a seed. Where Node does not follow the standard, the answer is the one of the second implementation."

	| random |
	random := Random seed: 115.
	self labels do: [ :label |
			| named others |
			named := TextEncoding named: label.
			others := #(  ).
			(TextNodeSequences secondFor: named) ifNotNil: [ :second |
					self check: (second choose: 20 with: random) in: label.
					others := second sequences asSet ].
			self check: ((TextNodeSequences for: named) choose: 40 with: random) in: label except: others ].
	self assertEmpty: differences.
	self assert: count > 2000
]

{ #category : 'tests' }
TextZnPeerTest >> testSlowReader [
	"The server is at most a few buffers of the system ahead of the reader, whatever the size of the answer, and the image does not grow."

	#( 32 128 ) do: [ :size | self readSlowly: size ]
]

{ #category : 'tests' }
TextZnPeerTest >> testTheConnectionIsUsedAgain [

	| first second |
	first := self
		         post: 'a'
		         times: 1
		         in: 'shift_jis'
		         asStream: true.
	client get: (self url: 'send' with: {
				 ('bytes' -> '93').
				 ('type' -> 'text/plain;charset=shift_jis').
				 ('framing' -> 'chunked') }).
	second := self
		          post: 'b'
		          times: 1
		          in: 'iso-2022-jp'
		          asStream: false.
	self assert: (second at: 'connection') equals: (first at: 'connection').
	self assert: (second at: 'request') equals: 3
]

{ #category : 'private' }
TextZnPeerTest >> url: aSegment with: associations [

	| url |
	url := ZnUrl new.
	url
		scheme: #http;
		host: '127.0.0.1';
		port: port asInteger;
		addPathSegment: aSegment.
	associations do: [ :each | url queryAt: each key put: each value asString ].
	^ url
]

{ #category : 'private' }
TextZnPeerTest >> urlOf: bytes in: aLabel framing: aString split: anInteger [

	^ self url: 'send' with: {
			  ('bytes' -> bytes hex).
			  ('type' -> ('text/plain;charset=' , aLabel)).
			  ('framing' -> aString).
			  ('split' -> anInteger) }
]
