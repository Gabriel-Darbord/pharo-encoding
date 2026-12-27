"
I am a test that TextLoopbackTest makes and runs: its steps and the answer of its server are blocks. I am not in a suite, because I have no test method of my own name.
"
Class {
	#name : 'TextLoopbackExample',
	#superclass : 'TextLoopbackTestCase',
	#instVars : [
		'steps',
		'answer'
	],
	#category : 'Encoding-Tests-Support',
	#package : 'Encoding-Tests',
	#tag : 'Support'
}

{ #category : 'instance creation' }
TextLoopbackExample class >> answer: anotherBlock steps: aBlock [
	"The first block gives the response to a request. The second one is the test, and gets the server."

	^ (self selector: #runSteps) setAnswer: anotherBlock steps: aBlock
]

{ #category : 'instance creation' }
TextLoopbackExample class >> endings [
	"Answer an example for each way to end, after the class of the exception that it ends with. All of them enable the switch, and use the server."

	^ {
		  (nil -> [ ]).
		  (ZeroDivide -> [ 1 / 0 ]).
		  (TestTookTooMuchTime -> [ 1 minute wait ]) } collect: [ :each |
			  each key -> (self answer: [ :request | ZnResponse ok: (ZnEntity text: 'Hello') ] steps: [ :aServer |
					   CurrentExecutionEnvironment value maxTimeForTest: 200 milliSeconds.
					   TextZnEncoder enable.
					   ZnClient new get: aServer localUrl.
					   each value value ]) ]
]

{ #category : 'private' }
TextLoopbackExample >> answer: aRequest [

	^ answer value: aRequest
]

{ #category : 'running' }
TextLoopbackExample >> runSteps [

	steps value: server
]

{ #category : 'initialization' }
TextLoopbackExample >> setAnswer: aBlock steps: anotherBlock [

	answer := aBlock.
	steps := anotherBlock
]
