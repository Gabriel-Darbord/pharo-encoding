"
I ask the questions of the tests that the browsers share, the directory `encoding/` of web-platform-tests (https://github.com/web-platform-tests/wpt). The page `docs/testing.md` says which of these tests need a browser and are not here.
"
Class {
	#name : 'TextBrowserTest',
	#superclass : 'TestCase',
	#category : 'Encoding-Tests-Tests',
	#package : 'Encoding-Tests',
	#tag : 'Tests'
}

{ #category : 'asserting' }
TextBrowserTest >> assertAnswers: aName [

	| questions |
	questions := TextBrowserQuestions for: aName.
	self deny: questions isEmpty.
	self assertEmpty: questions failures
]

{ #category : 'accessing' }
TextBrowserTest >> defaultTimeLimit [

	^ 5 minutes
]

{ #category : 'tests' }
TextBrowserTest >> testChineseSimplified [

	self assertAnswers: 'schinese'
]

{ #category : 'tests' }
TextBrowserTest >> testChineseTraditional [

	self assertAnswers: 'tchinese'
]

{ #category : 'tests' }
TextBrowserTest >> testJapanese [

	self assertAnswers: 'japanese'
]

{ #category : 'tests' }
TextBrowserTest >> testKorean [

	self assertAnswers: 'korean'
]

{ #category : 'tests' }
TextBrowserTest >> testLabelsMarksPagesAndStreams [

	self assertAnswers: 'api'
]
