"
I check that clients with different ideas of the same bytes do not disturb each other. I send many pairs of requests that overlap: see TextZnPair. Four lanes work at the same time, and each has two clients of its own, which use their connections again and again. Some requests are terminated in the middle of an answer.

```smalltalk
| server check |
server := TextLoopbackServer answering: [ :request | check answer: request ].
check := TextZnPairCheck seed: 1 size: 100 server: server.
[ check run ] ensure: [ server stop ].
check failures
```

#failures answers what a client got that it does not get alone. A check that cannot fail says nothing, so #encodingClass: takes a class with a known fault, and there must then be failures.
"
Class {
	#name : 'TextZnPairCheck',
	#superclass : 'Object',
	#instVars : [
		'server',
		'pairs',
		'encodingClass',
		'failures',
		'halves'
	],
	#category : 'Encoding-Tests-Support',
	#package : 'Encoding-Tests',
	#tag : 'Support'
}

{ #category : 'instance creation' }
TextZnPairCheck class >> seed: anInteger size: count server: aServer [

	^ self new
		  setSeed: anInteger size: count server: aServer;
		  yourself
]

{ #category : 'answering' }
TextZnPairCheck >> answer: aRequest [

	| pair |
	pair := pairs at: aRequest uri lastPathSegment asInteger.
	aRequest uri firstPathSegment = 'half' ifTrue: [ ^ self halfOf: pair ].
	pair waitForBoth.
	^ pair answer: (aRequest method = #POST
			   ifTrue: [ aRequest entity bytes ]
			   ifFalse: [ pair bytes ])
]

{ #category : 'running' }
TextZnPairCheck >> cancel: aPair with: aClient [
	"The process waits for the second half of the answer when it is terminated."

	| process |
	process := [
		           [ aClient get: (self urlOf: aPair in: 'half') ]
			           on: Error
			           do: [ :error | failures add: aPair -> error messageText ] ] fork.
	(halves at: aPair number) waitTimeoutMilliseconds: 10000.
	2 milliSeconds wait.
	process terminate
]

{ #category : 'private' }
TextZnPairCheck >> check: aPair got: anObject expected: another [

	anObject = another ifFalse: [
			failures add: aPair -> {
					another.
					anObject } ]
]

{ #category : 'accessing' }
TextZnPairCheck >> encodingClass: aClass [

	encodingClass := aClass
]

{ #category : 'accessing' }
TextZnPairCheck >> failures [

	^ failures
]

{ #category : 'answering' }
TextZnPairCheck >> halfOf: aPair [
	"One block of a client, which ends with the first byte of a character, and later the rest, which nobody reads."

	| block |
	block := ByteArray new: 32768 withAll: 32.
	block at: block size put: aPair bytes first.
	^ TextRawResponse
		  headers: {
				  ('Content-Type: ' , aPair contentType).
				  'Content-Length: 40000' }
		  pieces: {
				  block.
				  [
					  (halves at: aPair number) signal.
					  10 milliSeconds wait.
					  ByteArray new: 40000 - block size ] }
]

{ #category : 'private' }
TextZnPairCheck >> inParallel: someBlocks [
	"An error in a process of mine is a failure of the check."

	| done |
	done := Semaphore new.
	someBlocks do: [ :each |
			[
				each
					on: Error
					do: [ :error | failures add: error class -> error messageText ].
				done signal ] fork ].
	someBlocks do: [ :each | done waitTimeoutMilliseconds: 300000 ]
]

{ #category : 'running' }
TextZnPairCheck >> run [

	self inParallel: ((1 to: 4) collect: [ :lane | [ self runLane: lane ] ])
]

{ #category : 'running' }
TextZnPairCheck >> run: aPair with: aClient [

	| answer |
	answer := [ aClient get: (self urlOf: aPair in: 'pair') ]
		          on: Error
		          do: [ :error | error class ].
	self check: aPair got: answer expected: aPair ordinaryAnswer
]

{ #category : 'running' }
TextZnPairCheck >> run: aPair withBrowser: aClient [

	aClient url: (self urlOf: aPair in: 'pair').
	aPair isPost ifTrue: [ aClient contents: aPair text ].
	self
		check: aPair
		got: {
				(aPair isPost
					 ifTrue: [ aClient post ]
					 ifFalse: [ aClient get ]).
				aClient entity bytes }
		expected: {
				aPair expectedText.
				aPair bytes }
]

{ #category : 'running' }
TextZnPairCheck >> runLane: anInteger [

	| browser ordinary encoding |
	browser := ZnClient new.
	ordinary := ZnClient new.
	encoding := encodingClass on: browser.
	encoding keepBytes.
	[
		anInteger to: pairs size by: 4 do: [ :index |
				| pair |
				pair := pairs at: index.
				encoding writeEncoding: pair label.
				pair isCancelledBefore ifTrue: [ self cancel: pair with: browser ].
				self inParallel: {
						[ self run: pair withBrowser: browser ].
						[ self run: pair with: ordinary ] } ] ] ensure: [
			browser close.
			ordinary close ]
]

{ #category : 'initialization' }
TextZnPairCheck >> setSeed: anInteger size: count server: aServer [

	| random |
	random := Random seed: anInteger.
	server := aServer.
	pairs := (1 to: count) collect: [ :each | TextZnPair number: each random: random ].
	encodingClass := TextZnClientEncoding.
	failures := OrderedCollection new.
	halves := (1 to: count) collect: [ :each | Semaphore new ]
]

{ #category : 'private' }
TextZnPairCheck >> urlOf: aPair in: aSegment [

	^ server localUrl
		  addPathSegment: aSegment;
		  addPathSegment: aPair number printString;
		  yourself
]
