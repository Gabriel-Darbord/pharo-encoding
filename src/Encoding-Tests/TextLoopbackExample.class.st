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

{ #category : 'private' }
TextLoopbackExample >> answer: aRequest [

	^ answer value: aRequest
]

{ #category : 'running' }
TextLoopbackExample >> exceptionOfRun [
	"Run me as a runner of tests does, beside the test that runs now. Answer the exception that ends me, or nil when I pass."

	DefaultExecutionEnvironment new beActiveDuring: [
			[ self runCaseManaged ]
				on: Error , TestFailure
				do: [ :error | ^ error ] ].
	^ nil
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
