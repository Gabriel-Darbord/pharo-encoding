"
I show bytes beside their characters, in an encoding that the user chooses. Wrong bytes are red. I am the pane ""Text"" of a ByteArray in the inspector:

```smalltalk
#[ 16r41 16r82 16rA0 16r82 ] inspect
```

I start with the encoding that the bytes name (see TextEncodingSniffer), and with UTF-8 when they name none. I show the first bytes only when there are many: see #shownSize in my class.
"
Class {
	#name : 'TextBytesPresenter',
	#superclass : 'SpPresenterWithModel',
	#instVars : [
		'encodingList',
		'segmentTable',
		'summaryLabel',
		'encodingLabel'
	],
	#category : 'Encoding-Inspector',
	#package : 'Encoding-Inspector'
}

{ #category : 'accessing' }
TextBytesPresenter class >> shownSize [
	"Answer how many bytes a presenter shows at most."

	^ 10000
]

{ #category : 'accessing' }
TextBytesPresenter >> bytes [

	^ self model
]

{ #category : 'initialization' }
TextBytesPresenter >> connectPresenters [

	encodingList whenSelectedItemChangedDo: [ :each | each ifNotNil: [ self showIn: each ] ]
]

{ #category : 'layout' }
TextBytesPresenter >> defaultLayout [

	^ SpBoxLayout newTopToBottom
		  spacing: 5;
		  add: (SpBoxLayout newLeftToRight
				   spacing: 5;
				   add: encodingLabel expand: false;
				   add: encodingList;
				   yourself)
		  expand: false;
		  add: segmentTable;
		  add: summaryLabel expand: false;
		  yourself
]

{ #category : 'accessing' }
TextBytesPresenter >> encodingList [

	^ encodingList
]

{ #category : 'initialization' }
TextBytesPresenter >> initializePresenters [

	encodingLabel := self newLabel label: 'Encoding'.
	encodingList := self newDropList
		                items: TextEncoding all;
		                display: [ :each | each name ];
		                yourself.
	segmentTable := self newTable
		                addColumn: ((SpStringTableColumn title: 'Offset' evaluated: [ :each | each offset asString ])
				                 width: 70;
				                 yourself);
		                addColumn: (self markedColumn: 'Bytes' evaluated: [ :each | each bytesText ]);
		                addColumn: (self markedColumn: 'Characters' evaluated: [ :each | each visibleCharacters ]);
		                addColumn: (self markedColumn: 'Code points' evaluated: [ :each | each codePointsText ]);
		                beResizable;
		                yourself.
	summaryLabel := self newLabel
]

{ #category : 'initialization' }
TextBytesPresenter >> markedColumn: aTitle evaluated: aBlock [

	^ (SpStringTableColumn title: aTitle evaluated: aBlock)
		  displayColor: [ :each |
				  each isWrong
					  ifTrue: [ self theme dangerTextColor ]
					  ifFalse: [ self theme textColor ] ];
		  yourself
]

{ #category : 'accessing' }
TextBytesPresenter >> segmentTable [

	^ segmentTable
]

{ #category : 'updating' }
TextBytesPresenter >> showIn: aTextEncoding [
	"Read some bytes more than I show. The last character is then not cut."

	| size segments |
	size := self class shownSize.
	segments := (TextSegment segmentsOf: (self bytes first: (self bytes size min: size + 16)) in: aTextEncoding) select: [ :each |
		            each offset < size ].
	segmentTable items: segments.
	summaryLabel label: (self summaryOf: segments in: aTextEncoding)
]

{ #category : 'accessing' }
TextBytesPresenter >> summaryLabel [

	^ summaryLabel
]

{ #category : 'updating' }
TextBytesPresenter >> summaryOf: segments in: aTextEncoding [
	"Say what the table alone does not show."

	| wrongCount |
	wrongCount := segments count: [ :each | each isWrong ].
	^ String streamContents: [ :out |
			  self bytes size > self class shownSize ifTrue: [
					  out
						  nextPutAll: 'The first ';
						  print: self class shownSize;
						  nextPutAll: ' of ';
						  print: self bytes size;
						  nextPutAll: ' bytes. ' ].
			  wrongCount = 0
				  ifTrue: [ out nextPutAll: 'No wrong bytes.' ]
				  ifFalse: [
						  out nextPutAll: 'Wrong places: '.
						  out print: wrongCount.
						  out nextPutAll: '.' ].
			  (TextEncoding markedIn: self bytes) ifNotNil: [ :marked |
					  marked == aTextEncoding ifFalse: [
							  out
								  nextPutAll: ' The byte order mark wins: this is ';
								  nextPutAll: marked name;
								  nextPutAll: '.' ] ] ]
]

{ #category : 'updating' }
TextBytesPresenter >> updatePresenter [

	self bytes ifNil: [ ^ self ].
	encodingList selectItem: ((TextEncodingSniffer bytes: self bytes) encoding ifNil: [ TextEncoding utf8 ])
]
