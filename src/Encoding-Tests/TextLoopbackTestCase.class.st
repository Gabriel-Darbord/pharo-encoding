"
I am a test that talks to a server in this image. My subclasses write #answer:, which gives the response to a request.

I leave nothing behind: the server is stopped, its processes have ended, and the switch of TextZnEncoder is as I found it.

When a process of the server fails, SUnit only says that some process of the test did. I say which one, with its error and its stack. I add what helps to find a failure that comes back seldom: the server and its connections, the switch, and the tests that ran before. I do not make such a test pass.
"
Class {
	#name : 'TextLoopbackTestCase',
	#superclass : 'TestCase',
	#instVars : [
		'mode',
		'server'
	],
	#classVars : [
		'LastServer',
		'RecentTests'
	],
	#category : 'Encoding-Tests-Support',
	#package : 'Encoding-Tests',
	#tag : 'Support'
}

{ #category : 'testing' }
TextLoopbackTestCase class >> isAbstract [

	^ self == TextLoopbackTestCase
]

{ #category : 'accessing' }
TextLoopbackTestCase class >> lastServer [
	"Answer the server of the last test. SUnit clears the variables of a test when it is done."

	^ LastServer
]

{ #category : 'accessing' }
TextLoopbackTestCase class >> noteTest: aTestCase [

	self recentTests add: aTestCase printString.
	self recentTests size > 20 ifTrue: [ self recentTests removeFirst ]
]

{ #category : 'accessing' }
TextLoopbackTestCase class >> recentTests [
	"Answer the names of the last tests of all my subclasses, for the report of a failure."

	^ RecentTests ifNil: [ RecentTests := OrderedCollection new ]
]

{ #category : 'private' }
TextLoopbackTestCase >> answer: aRequest [
	"Answer the response of the server."

	^ self subclassResponsibility
]

{ #category : 'asserting' }
TextLoopbackTestCase >> assertNothingIsLeftOf: aServer [

	self deny: aServer isRunning.
	self assertEmpty: aServer liveWorkers.
	self assertEmpty: aServer connections.
	self denyListening: aServer port.
	self deny: TextZnEncoder isEnabled
]

{ #category : 'reporting' }
TextLoopbackTestCase >> backgroundFailures [
	"Answer the exceptions that SUnit found in other processes of this test, by process."

	^ self executionProcessMonitor testBackgroundFailures
]

{ #category : 'asserting' }
TextLoopbackTestCase >> denyListening: aPort [
	"An open port of this machine answers within a millisecond. A closed one is refused, which some systems tell only after seconds."

	| socket |
	socket := Socket newTCP.
	[ self should: [ socket connectTo: NetNameResolver loopBackAddress port: aPort waitForConnectionFor: 0.3 ] raise: NetworkError ]
		ensure: [ socket destroy ]
]

{ #category : 'reporting' }
TextLoopbackTestCase >> describe: anException [
	"Answer the error and the top of its stack."

	^ String streamContents: [ :out |
			  | context |
			  out print: anException.
			  context := anException signalerContext.
			  12 timesRepeat: [
					  context ifNotNil: [
							  out
								  crtab;
								  print: context.
							  context := context sender ] ] ]
]

{ #category : 'running' }
TextLoopbackTestCase >> exceptionOfRun [
	"Run me as a runner of tests does, beside the test that runs now. Answer the exception that ends me, or nil when I pass."

	DefaultExecutionEnvironment new beActiveDuring: [
			[ self runCaseManaged ]
				on: Error , TestFailure
				do: [ :error | ^ error ] ].
	^ nil
]

{ #category : 'running' }
TextLoopbackTestCase >> failBeside: anErrorOrNil [
	"Fail with the errors of the other processes. After the report I end these processes: SUnit would signal a second failure for them, which names no error and hides this one."

	| failures |
	failures := self backgroundFailures.
	[ self fail: (self reportWith: anErrorOrNil) ] ensure: [ failures keysDo: [ :each | each terminate ] ]
]

{ #category : 'reporting' }
TextLoopbackTestCase >> originalOf: anException [
	"SUnit keeps the UnhandledError, which has the error of the program."

	^ (anException isKindOf: UnhandledException)
		  ifTrue: [ anException exception ]
		  ifFalse: [ anException ]
]

{ #category : 'private' }
TextLoopbackTestCase >> performTest [
	"A failure in a process of the server is often the cause of the one in the test. So I report both. When the test is done, I stop the server first, because it can fail while it stops."

	[
		super performTest.
		self stopServer ]
		on: Error , TestFailure
		do: [ :error |
				self backgroundFailures ifEmpty: [ ^ error pass ].
				^ self failBeside: error ].
	self backgroundFailures ifNotEmpty: [ self failBeside: nil ].
	self assertEmpty: server liveWorkers
]

{ #category : 'reporting' }
TextLoopbackTestCase >> reportWith: anErrorOrNil [

	^ String streamContents: [ :out |
			  anErrorOrNil ifNotNil: [
					  out
						  nextPutAll: 'The test: ';
						  nextPutAll: (self describe: anErrorOrNil);
						  cr ].
			  self backgroundFailures keysAndValuesDo: [ :process :failure |
					  out
						  nextPutAll: 'The process "';
						  nextPutAll: process name;
						  nextPutAll: '": ';
						  nextPutAll: (self describe: (self originalOf: failure));
						  cr ].
			  out
				  nextPutAll: 'Server: ';
				  print: server;
				  nextPutAll: ', connections: ';
				  print: server connections;
				  nextPutAll: ', processes: ';
				  print: server liveWorkers;
				  cr;
				  nextPutAll: 'Switch: ';
				  print: TextZnEncoder mode;
				  cr;
				  nextPutAll: 'Tests, the last one at the end: ';
				  nextPutAll: (', ' join: self class recentTests) ]
]

{ #category : 'running' }
TextLoopbackTestCase >> setUp [

	super setUp.
	self class noteTest: self.
	mode := TextZnEncoder mode.
	TextZnEncoder disable.
	server := LastServer := TextLoopbackServer answering: [ :request | self answer: request ]
]

{ #category : 'running' }
TextLoopbackTestCase >> stopServer [

	server ifNotNil: [ :each | each stop ]
]

{ #category : 'running' }
TextLoopbackTestCase >> tearDown [

	TextZnEncoder mode: mode.
	self stopServer.
	super tearDown
]
