"
I count nothing. I know the letters of each language, and a few rules: a letter of another language, a sign inside a word, and a capital after a small letter are all strange. My table for a language is the list of its letters.
"
Class {
	#name : 'TextRuleDesign',
	#superclass : 'TextDetectionDesign',
	#category : 'Encoding-Detection-Generator-Designs',
	#package : 'Encoding-Detection-Generator',
	#tag : 'Designs'
}

{ #category : 'learning' }
TextRuleDesign >> learn: aLanguage from: texts in: encodings [

	| letters |
	letters := (TextLanguageModelBuilder language: aLanguage texts: texts) usualCharacters select: [ :each |
		           TextLanguageModel isInWord: each ].
	tables add: (ByteArray streamContents: [ :stream |
				 letters do: [ :each |
						 stream
							 nextPut: each // 256;
							 nextPut: each \\ 256 ] ]).
	^ encodings collect: [ :each | self pairCostsOf: each letters: letters asSet ]
]

{ #category : 'learning' }
TextRuleDesign >> pairCostsOf: anEncoding letters: letters [

	| codePoints inWord |
	codePoints := (0 to: 127) , anEncoding index.
	inWord := codePoints collect: [ :each | TextLanguageModel isInWord: each ].
	^ self pairCostsFrom: [ :first :second |
			  | codePoint previous cost |
			  codePoint := codePoints at: second + 1.
			  previous := codePoints at: first + 1.
			  cost := TextLanguageModel caseCostOf: codePoint after: previous.
			  (second > 127 and: [ codePoint < 160 ])
				  ifTrue: [ self missingCost ]
				  ifFalse: [
						  (inWord at: second + 1)
							  ifTrue: [
									  (codePoint < 128 or: [ letters includes: (Character value: codePoint) asLowercase asInteger ]) ifFalse: [
										  cost := cost + 40 ].
									  ((inWord at: first + 1) and: [ codePoint < 768 ~= (previous < 768) ]) ifTrue: [ cost := cost + 40 ] ]
							  ifFalse: [
									  codePoint > 127 ifTrue: [
											  cost := cost + ((inWord at: first + 1)
												           ifTrue: [ 30 ]
												           ifFalse: [ 10 ]) ] ].
						  cost ] ]
]

{ #category : 'printing' }
TextRuleDesign >> printOn: aStream [

	aStream nextPutAll: 'rules on letters and case'
]
