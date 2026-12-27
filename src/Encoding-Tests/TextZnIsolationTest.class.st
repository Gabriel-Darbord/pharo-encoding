"
Clients that read the same bytes in different ways do it at the same time, and each gets its own answer: see TextZnPairCheck.

`ENCODING_CHECK_ROUNDS` in the environment asks for a long run: so many times ten pairs, and so many orders of the tests of TextZnClientTest. Without it, there are 100 pairs, and the test of the orders is skipped.
"
Class {
	#name : 'TextZnIsolationTest',
	#superclass : 'TextLoopbackTestCase',
	#instVars : [
		'check'
	],
	#category : 'Encoding-Tests-Tests',
	#package : 'Encoding-Tests',
	#tag : 'Tests'
}

{ #category : 'private' }
TextZnIsolationTest >> answer: aRequest [

	^ check answer: aRequest
]

{ #category : 'accessing' }
TextZnIsolationTest >> defaultTimeLimit [

	^ 10 minutes
]

{ #category : 'private' }
TextZnIsolationTest >> failuresOf: aClass size: anInteger [

	check := TextZnPairCheck seed: 115 size: anInteger server: server.
	check
		encodingClass: aClass;
		run.
	^ check failures
]

{ #category : 'private' }
TextZnIsolationTest >> rounds [
	"Answer nil when nobody asked for a long run."

	^ OSEnvironment current at: 'ENCODING_CHECK_ROUNDS' ifPresent: [ :rounds | rounds asInteger ] ifAbsent: [ nil ]
]

{ #category : 'tests' }
TextZnIsolationTest >> testASharedDecoderIsFound [

	[ self denyEmpty: (self failuresOf: TextZnSharedDecoder size: 100) ] ensure: [ TextZnSharedDecoder reset ]
]

{ #category : 'tests' }
TextZnIsolationTest >> testAnOmittedEndIsFound [

	| failures |
	failures := self failuresOf: TextZnUnfinishedEncoder size: 100.
	self denyEmpty: failures.
	failures do: [ :each |
			self assert: each key isPost.
			self assert: each key label equals: 'iso-2022-jp' ]
]

{ #category : 'tests' }
TextZnIsolationTest >> testClientTestsInManyOrders [
	"The tests of TextZnClientTest failed once in CI, and the order was a suspect. Between them come a test that passes, one with an error and one that takes too long."

	| random |
	self rounds ifNil: [ ^ self skip: 'ENCODING_CHECK_ROUNDS asks for no long run' ].
	random := Random seed: 115.
	self rounds timesRepeat: [
			| tests |
			tests := TextLoopbackExample endings
			         , (TextZnClientTest testSelectors asArray sorted collect: [ :each | nil -> (TextZnClientTest selector: each) ]).
			(tests shuffleBy: random) do: [ :each |
					| result |
					result := each value exceptionOfRun.
					self assert: (result ifNotNil: [ result class ]) equals: each key.
					self assertNothingIsLeftOf: self class lastServer ] ]
]

{ #category : 'tests' }
TextZnIsolationTest >> testEachClientHasItsAnswer [

	self assertEmpty: (self failuresOf: TextZnClientEncoding size: (self rounds ifNil: [ 10 ]) * 10).
	self deny: TextZnEncoder isEnabled
]
