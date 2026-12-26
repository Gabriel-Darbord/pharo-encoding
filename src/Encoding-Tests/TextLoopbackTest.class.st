"
I test the server of the tests, and what a test says when that server fails. I run small tests inside of mine, each of which I expect to fail or to end early.
"
Class {
	#name : 'TextLoopbackTest',
	#superclass : 'TextLoopbackTestCase',
	#category : 'Encoding-Tests-Tests',
	#package : 'Encoding-Tests',
	#tag : 'Tests'
}

{ #category : 'private' }
TextLoopbackTest >> answer: aRequest [
	"More than the buffers of the two sockets hold, so that the server is still writing when a test ends early."

	aRequest uri firstPathSegment = 'slow' ifTrue: [ 100 milliSeconds wait ].
	^ ZnResponse ok: (ZnEntity bytes: (ByteArray new: 5000000 withAll: 65))
]

{ #category : 'asserting' }
TextLoopbackTest >> assert: aText includesAll: someStrings [

	someStrings do: [ :each |
			self assert: (aText includesSubstring: each) description: [
					'No "{1}" in: {2}' format: {
							each.
							aText } ] ]
]

{ #category : 'asserting' }
TextLoopbackTest >> assertNothingIsLeftOf: aServer [

	self deny: aServer isRunning.
	self assertEmpty: aServer liveWorkers.
	self assertEmpty: aServer connections.
	self denyListening: aServer port.
	self deny: TextZnEncoder isEnabled
]

{ #category : 'private' }
TextLoopbackTest >> connectTo: aServer [

	^ SocketStream openConnectionToHost: NetNameResolver loopBackAddress port: aServer port timeout: 5
]

{ #category : 'asserting' }
TextLoopbackTest >> denyListening: aPort [
	"An open port of this machine answers within a millisecond. A closed one is refused, which some systems tell only after seconds."

	| socket |
	socket := Socket newTCP.
	[ self should: [ socket connectTo: NetNameResolver loopBackAddress port: aPort waitForConnectionFor: 0.3 ] raise: NetworkError ]
		ensure: [ socket destroy ]
]

{ #category : 'private' }
TextLoopbackTest >> request: aPath from: aServer do: aBlock [
	"Send a request without a client of Zinc, to end the connection at any point."

	| stream |
	stream := self connectTo: aServer.
	[
		stream
			nextPutAll: (String crlf join: {
							 ('GET /{1} HTTP/1.1' format: { aPath }).
							 'Host: localhost'.
							 ''.
							 '' });
			flush.
		aBlock value: stream ] ensure: [ stream destroy ]
]

{ #category : 'tests' }
TextLoopbackTest >> testABrokenWorkerIsReported [
	"The answer is no response, so the process of the connection fails. The test must fail with this error, also when all that it does itself is right."

	| used result |
	result := (TextLoopbackExample answer: [ :request | #broken ] steps: [ :aServer |
			           used := aServer.
			           self request: 'fast' from: aServer do: [ :stream | 100 milliSeconds wait ] ]) exceptionOfRun.
	self assert: result class equals: TestFailure.
	self assert: result messageText includesAll: #( 'HTTP worker' 'setKeepAliveFor:' 'Switch: nil' 'TextLoopbackExample>>#runSteps' ).
	self assertNothingIsLeftOf: used
]

{ #category : 'tests' }
TextLoopbackTest >> testAClientThatGoesEarly [

	self request: 'slow' from: server do: [ :stream |  ].
	self request: 'fast' from: server do: [ :stream | stream next: 100 ].
	(self connectTo: server)
		nextPutAll: 'GET / HT';
		flush;
		destroy.
	(self connectTo: server) destroy.
	200 milliSeconds wait.
	server waitForWorkers.
	self assertEmpty: server liveWorkers
]

{ #category : 'tests' }
TextLoopbackTest >> testARefusedPortIsAnErrorOfTheTest [
	"No machine has this address, which is for documents only. So the system refuses to listen on it, as it does for a port that is taken."

	| refused |
	refused := TextLoopbackServer new
		           bindingAddress: #[ 203 0 113 1 ];
		           yourself.
	self should: [ refused start ] raise: SocketError.
	self deny: refused isRunning.
	self assertEmpty: self backgroundFailures
]

{ #category : 'tests' }
TextLoopbackTest >> testAnErrorHasTheOneOfTheWorkerBesideIt [

	| result |
	result := (TextLoopbackExample answer: [ :request | #broken ] steps: [ :aServer |
			           ZnClient new
				           timeout: 1;
				           get: aServer localUrl ]) exceptionOfRun.
	self assert: result class equals: TestFailure.
	self assert: result messageText includesAll: #( 'The test: ConnectionTimedOut' 'setKeepAliveFor:' )
]

{ #category : 'tests' }
TextLoopbackTest >> testNothingIsLeft [
	"After a test that passes, one with an error and one that takes too long."

	{
		(nil -> [ :aServer |  ]).
		(ZeroDivide -> [ :aServer | 1 / 0 ]).
		(TestTookTooMuchTime -> [ :aServer | 1 minute wait ]) } do: [ :each |
			| used example result |
			example := TextLoopbackExample answer: [ :request | ZnResponse ok: (ZnEntity text: 'Hello') ] steps: [ :aServer |
					           | client |
					           used := aServer.
					           CurrentExecutionEnvironment value maxTimeForTest: 500 milliSeconds.
					           TextZnEncoder enable.
					           client := ZnClient new.
					           self assert: (client get: aServer localUrl) equals: 'Hello'.
					           each value value: aServer ].
			result := example exceptionOfRun.
			self assert: (result ifNotNil: [ result class ]) equals: each key.
			self assertNothingIsLeftOf: used ]
]

{ #category : 'tests' }
TextLoopbackTest >> testTheServerStopsWhileItAnswers [

	#( 'slow' 'fast' ) do: [ :path |
			self request: path from: server do: [ :stream |
					path = 'fast' ifTrue: [ stream next: 100 ].
					server stop.
					self assertNothingIsLeftOf: server ].
			server start ]
]
