"
I show in which encodings some bytes can be, and the text that each of them reads. I am the pane ""Encodings"" of a ByteArray in the inspector:

```smalltalk
((TextEncoding named: 'windows-1251') encode: 'Привет, как дела?') inspect
```

The table has the candidates of a TextEncodingGuess, the most likely first. Select one to see its text. I guess when the pane is opened, and show the start of the text only when it is long: see #shownSize in my class.
"
Class {
	#name : 'TextCandidatesPresenter',
	#superclass : 'SpPresenterWithModel',
	#instVars : [
		'summaryLabel',
		'candidateTable',
		'textPane'
	],
	#category : 'Encoding-Detection-Inspector',
	#package : 'Encoding-Detection-Inspector'
}

{ #category : 'accessing' }
TextCandidatesPresenter class >> shownSize [
	"Answer how many bytes a presenter reads as text at most."

	^ 10000
]

{ #category : 'accessing' }
TextCandidatesPresenter >> bytes [

	^ self model
]

{ #category : 'accessing' }
TextCandidatesPresenter >> candidateTable [

	^ candidateTable
]

{ #category : 'private' }
TextCandidatesPresenter >> confidenceTextOf: aCandidate [

	^ aCandidate confidence printShowingDecimalPlaces: 2
]

{ #category : 'initialization' }
TextCandidatesPresenter >> connectPresenters [

	candidateTable whenSelectionChangedDo: [ :selection |
		textPane text: (selection selectedItem ifNil: [ '' ] ifNotNil: [ :candidate | self textIn: candidate encoding ]) ]
]

{ #category : 'layout' }
TextCandidatesPresenter >> defaultLayout [

	^ SpBoxLayout newTopToBottom
		  spacing: 5;
		  add: summaryLabel expand: false;
		  add: (SpPanedLayout newTopToBottom
				   positionOfSlider: 0.4;
				   add: candidateTable;
				   add: textPane;
				   yourself);
		  yourself
]

{ #category : 'private' }
TextCandidatesPresenter >> encodingNamesOf: aCandidate [

	^ ', ' join: (aCandidate encodings collect: [ :each | each name ])
]

{ #category : 'initialization' }
TextCandidatesPresenter >> initializePresenters [

	summaryLabel := self newLabel.
	candidateTable := self newTable
		                  addColumn: ((SpStringTableColumn title: 'Confidence' evaluated: [ :each | self confidenceTextOf: each ])
				                   width: 80;
				                   yourself);
		                  addColumn: ((SpStringTableColumn title: 'Language' evaluated: [ :each | each language ifNil: [ '' ] ])
				                   width: 80;
				                   yourself);
		                  addColumn:
		                  (SpStringTableColumn title: 'Encodings with this text' evaluated: [ :each | self encodingNamesOf: each ]);
		                  beResizable;
		                  yourself.
	textPane := self newText
		            beNotEditable;
		            yourself
]

{ #category : 'accessing' }
TextCandidatesPresenter >> summaryLabel [

	^ summaryLabel
]

{ #category : 'private' }
TextCandidatesPresenter >> summaryOf: aGuess [

	aGuess isText ifFalse: [ ^ 'This is not text.' ].
	aGuess otherEncodingName ifNotNil: [ :name | ^ 'This is {1}, which this project does not read.' format: { name } ].
	aGuess best ifNil: [ ^ 'No encoding makes a usual text.' ].
	^ aGuess best isTie
		  ifTrue: [ 'Several encodings read the first text. Nothing in the bytes tells them apart.' ]
		  ifFalse: [ 'One encoding reads the first text.' ]
]

{ #category : 'private' }
TextCandidatesPresenter >> textIn: aTextEncoding [
	"A character that is cut at the end is left out."

	^ aTextEncoding newDecoder decode: (self bytes first: (self bytes size min: self class shownSize))
]

{ #category : 'accessing' }
TextCandidatesPresenter >> textPane [

	^ textPane
]

{ #category : 'updating' }
TextCandidatesPresenter >> updatePresenter [

	| guess |
	self bytes ifNil: [ ^ self ].
	guess := TextEncodingGuesser guess: self bytes.
	summaryLabel label: (self summaryOf: guess).
	candidateTable items: guess candidates.
	guess candidates ifNotEmpty: [ candidateTable selectIndex: 1 ]
]
