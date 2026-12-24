"
I test TextGuessCheck. With files to check, I also write the answers for them, so that `scripts/compare-detectors.py` can compare them with those of other detectors. Three variables of the environment say what to do:

- `ENCODING_CHECK_FILES`: the directory with the files. Without it, that test is skipped;
- `ENCODING_CHECK_ANSWERS`: the file to write;
- `ENCODING_CHECK_STEP`: take one file of so many. Without it, take them all.
"
Class {
	#name : 'TextGuessCheckTest',
	#superclass : 'TestCase',
	#category : 'Encoding-Detection-Tests',
	#package : 'Encoding-Detection-Tests'
}

{ #category : 'support' }
TextGuessCheckTest >> environmentAt: aString ifAbsent: aBlock [

	^ OSEnvironment current at: aString ifAbsent: aBlock
]

{ #category : 'tests' }
TextGuessCheckTest >> testAnswersForTheComparison [

	| directory check answers |
	directory := self environmentAt: 'ENCODING_CHECK_FILES' ifAbsent: [ ^ self skip: 'ENCODING_CHECK_FILES names no directory' ].
	answers := (self environmentAt: 'ENCODING_CHECK_ANSWERS' ifAbsent: [ 'pharo.tsv' ]) asFileReference.
	check := TextGuessCheck on: directory asFileReference.
	check every: (self environmentAt: 'ENCODING_CHECK_STEP' ifAbsent: [ '1' ]) asInteger.
	self timeLimit: 15 minutes.
	check writeTo: answers.
	self assert: answers contents lines size equals: check files size
]

{ #category : 'tests' }
TextGuessCheckTest >> testWriteTo [

	| directory answers |
	directory := FileSystem memory root / 'files'.
	self write: 'Zażółć gęślą jaźń' in: 'windows-1250' to: directory / 'windows-1250-pl' / 'a.txt'.
	self write: 'Zażółć gęślą jaźń' in: 'utf-8' to: directory / 'utf-8-pl' / 'more' / 'b.txt'.
	directory / 'README.md' writeStreamDo: [ :stream | stream nextPutAll: 'Not in a folder with the name of an encoding' ].
	answers := directory / 'answers.tsv'.
	(TextGuessCheck on: directory) writeTo: answers.
	self
		assertCollection: (answers contents lines collect: [ :each | (Character tab split: each) allButLast asArray ])
		hasSameElements: #( #( 'utf-8-pl/more/b.txt' 'UTF-8' ) #( 'windows-1250-pl/a.txt' 'windows-1250' ) ).
	(TextGuessCheck on: directory)
		every: 2;
		writeTo: answers.
	self assert: answers contents lines size equals: 1
]

{ #category : 'support' }
TextGuessCheckTest >> write: aString in: aLabel to: aFileReference [

	aFileReference parent ensureCreateDirectory.
	aFileReference binaryWriteStreamDo: [ :stream | stream nextPutAll: ((TextEncoding named: aLabel) encode: aString) ]
]
