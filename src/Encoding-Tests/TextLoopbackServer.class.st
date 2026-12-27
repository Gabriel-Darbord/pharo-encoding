"
I am a server of Zinc for the tests. I listen on this machine only, and I read requests as bytes.

```smalltalk
| server |
server := TextLoopbackServer answering: [ :request | ZnResponse ok: (ZnEntity text: 'Hello') ].
[ ZnClient new get: server localUrl ] ensure: [ server stop ]
```

A server of Zinc opens its port in a process of its own. When the port is taken, the error is in that process: the server is then not running, its message #stop does nothing, and the test only hears at its end that some process failed. So I differ in two ways:

- the system gives me a free port, and I open it in the process that sends #start. An error is there an error of the test;
- #stop comes back when the processes that serve the connections have ended. #liveWorkers answers those that have not.
"
Class {
	#name : 'TextLoopbackServer',
	#superclass : 'ZnManagingMultiThreadedServer',
	#instVars : [
		'workers'
	],
	#category : 'Encoding-Tests-Support',
	#package : 'Encoding-Tests',
	#tag : 'Support'
}

{ #category : 'instance creation' }
TextLoopbackServer class >> answering: aBlock [
	"Answer a server that runs, and that evaluates aBlock with each request to have the response."

	^ self new
		  delegate: (ZnValueDelegate with: aBlock);
		  start;
		  yourself
]

{ #category : 'private' }
TextLoopbackServer >> closeConnections [
	"The super method waits up to 30 seconds for a client that does not close its side. A test has no reason to wait: what the server wrote before is on its way.
	The class of the streams depends on the version of Pharo, and all of them know their socket. It is nil when the stream is closed."

	self lock critical: [
			self connections do: [ :each | each socket ifNotNil: [ :socket | socket destroy ] ].
			self connections removeAll ]
]

{ #category : 'request handling' }
TextLoopbackServer >> executeRequestResponseLoopOn: aStream [
	"I am in the process of one connection."

	self lock critical: [ workers add: Processor activeProcess ].
	super executeRequestResponseLoopOn: aStream
]

{ #category : 'initialization' }
TextLoopbackServer >> initialize [
	"A port of 0 lets the system choose one that is free."

	super initialize.
	workers := OrderedCollection new.
	self
		loggingOff;
		port: 0;
		bindingAddress: NetNameResolver loopBackAddress;
		reader: [ :stream | ZnRequest readBinaryFrom: stream ]
]

{ #category : 'private' }
TextLoopbackServer >> initializeServerSocket [
	"The process that listens finds the port open already."

	serverSocket ifNil: [ super initializeServerSocket ]
]

{ #category : 'accessing' }
TextLoopbackServer >> liveWorkers [
	"Answer the processes that serve a connection. SUnit suspends one that failed, to report it: that one does not count."

	^ self lock critical: [
			  workers := workers reject: [ :each | each isTerminated ].
			  workers reject: [ :each | each isSuspended ] ]
]

{ #category : 'public' }
TextLoopbackServer >> start [
	"Open the port here, so that my caller gets the error when it cannot be opened."

	self initializeServerSocket.
	super start
]

{ #category : 'public' }
TextLoopbackServer >> stop: aBoolean [
	"The super method closes the connections. Their processes then end, at once or after the request that they are at."

	super stop: aBoolean.
	self waitForWorkers
]

{ #category : 'stopping' }
TextLoopbackServer >> waitForWorkers [

	| deadline |
	deadline := DateAndTime now + 5 seconds.
	[ self liveWorkers isEmpty or: [ DateAndTime now > deadline ] ] whileFalse: [ 5 milliSeconds wait ]
]
