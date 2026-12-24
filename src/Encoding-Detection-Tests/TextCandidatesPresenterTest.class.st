Class {
	#name : 'TextCandidatesPresenterTest',
	#superclass : 'TestCase',
	#category : 'Encoding-Detection-Tests',
	#package : 'Encoding-Detection-Tests'
}

{ #category : 'tests' }
TextCandidatesPresenterTest >> testCandidates [

	| presenter |
	presenter := TextCandidatesPresenter on: ((TextEncoding named: 'windows-1252') encode: 'Le garçon a mangé une pêche.').
	self assert: presenter candidateTable items first encoding name equals: 'windows-1252'.
	self assert: presenter textPane text equals: 'Le garçon a mangé une pêche.'.
	self assert: (presenter summaryLabel label includesSubstring: 'Several')
]

{ #category : 'tests' }
TextCandidatesPresenterTest >> testLongTextIsCut [

	| presenter size |
	size := TextCandidatesPresenter shownSize.
	presenter := TextCandidatesPresenter on: ('é' repeat: size) utf8Encoded.
	self assert: presenter textPane text size equals: size // 2
]

{ #category : 'tests' }
TextCandidatesPresenterTest >> testNoCandidate [

	| presenter |
	presenter := TextCandidatesPresenter on: #[ 0 0 0 72 0 0 0 105 ].
	self assert: (presenter summaryLabel label includesSubstring: 'UTF-32BE').
	self assertEmpty: presenter candidateTable items.
	self assertEmpty: presenter textPane text
]

{ #category : 'tests' }
TextCandidatesPresenterTest >> testPageOfTheInspector [

	| pragma |
	pragma := ByteArray >> #inspectionEncodings: pragmaAt: #inspectorPresentationOrder:title:.
	self assert: pragma arguments last equals: 'Encodings'.
	self assert: (#[ 200 224 ] inspectionEncodings: SpPresenterBuilder new) class equals: TextCandidatesPresenter
]

{ #category : 'tests' }
TextCandidatesPresenterTest >> testSelectAnotherCandidate [

	| presenter second |
	presenter := TextCandidatesPresenter on: #[ 200 224 ].
	second := presenter candidateTable items second.
	presenter candidateTable selectIndex: 2.
	self assert: presenter textPane text equals: (second encoding decode: #[ 200 224 ])
]
