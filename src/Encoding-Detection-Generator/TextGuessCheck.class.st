"
I ask a TextEncodingGuesser for the encoding of each file of a directory, and write the answers for `scripts/compare-detectors.py`, which compares them with those of other detectors. The directory has folders named `<encoding>-<language>`.

```smalltalk
(TextGuessCheck on: 'test-data' asFileReference) writeTo: 'pharo.tsv' asFileReference
```

Each line has the path of a file, the name of the encoding, and the confidence. The name is empty when the guess has no encoding.

#every: asks for a part of the files, which is enough to see that nothing broke:

```smalltalk
(TextGuessCheck on: 'test-data' asFileReference) every: 10; writeTo: 'sample.tsv' asFileReference
```
"
Class {
	#name : 'TextGuessCheck',
	#superclass : 'Object',
	#instVars : [
		'directory',
		'step'
	],
	#category : 'Encoding-Detection-Generator-Measures',
	#package : 'Encoding-Detection-Generator',
	#tag : 'Measures'
}

{ #category : 'instance creation' }
TextGuessCheck class >> on: aDirectory [

	^ self new
		  directory: aDirectory;
		  yourself
]

{ #category : 'initialization' }
TextGuessCheck >> directory: aFileReference [

	directory := aFileReference
]

{ #category : 'initialization' }
TextGuessCheck >> every: aNumber [
	"Ask for one file of so many."

	step := aNumber
]

{ #category : 'accessing' }
TextGuessCheck >> files [
	"Answer the files of the folders that are named after an encoding, in the order of their paths."

	| folders files |
	folders := directory directories select: [ :each | (each basename includes: $-) and: [ (each basename beginsWith: '.') not ] ].
	files := folders flatCollect: [ :each | each allFiles ].
	files := (files collect: [ :each | self pathOf: each ]) sorted.
	^ (1 to: files size by: step) collect: [ :index | files at: index ]
]

{ #category : 'initialization' }
TextGuessCheck >> initialize [

	super initialize.
	step := 1
]

{ #category : 'private' }
TextGuessCheck >> pathOf: aFile [

	^ '/' join: (aFile path relativeToPath: directory path) segments
]

{ #category : 'writing' }
TextGuessCheck >> writeAnswerFor: aPath on: aStream [

	| guess |
	guess := TextEncodingGuesser new guessFile: (directory resolveString: aPath).
	aStream
		nextPutAll: aPath;
		tab.
	guess encoding ifNotNil: [ :encoding | aStream nextPutAll: encoding name ].
	aStream tab.
	guess confidence printOn: aStream showingDecimalPlaces: 4.
	aStream lf
]

{ #category : 'writing' }
TextGuessCheck >> writeTo: aFileReference [

	aFileReference ensureDelete.
	aFileReference writeStreamDo: [ :stream | self files do: [ :each | self writeAnswerFor: each on: stream ] ]
]
