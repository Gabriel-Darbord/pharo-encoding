"
I guess in which encoding a text is written when nothing in it names one, as in an old text file. The answer is a TextEncodingGuess, with a list of candidates.

```smalltalk
| guess |
guess := TextEncodingGuesser guess: ((TextEncoding named: 'windows-1251') encode: 'Мы давно не виделись, как твои дела?').
guess encoding name. ""'windows-1251'""
guess language. ""'ru'""
guess confidence > 0.9. ""true""
```

First TextCertainCases looks for what the form of the bytes proves, such as UTF-8. Then a TextEncodingRanking compares how usual the text of each encoding is.

A guess can be wrong, and more often so for a short text. Say what you know about the text, and the answer is better:

```smalltalk
| guesser |
guesser := TextEncodingGuesser new
	           encodings: #( 'windows-1250' 'iso-8859-2' );
	           languages: #( 'pl' );
	           yourself.
(guesser guess: #[ 191 243 179 119 ]) encoding name. ""'windows-1250'""
```

I can read the text at once: #decode: for bytes, #contentsOfFile: for a file, and #file:readStreamDo: for a file of any size. They signal TextEncodingNotGuessed when there is no encoding to read with, or when the confidence of the best one is below #minimumConfidence. So a doubtful guess does not give a wrong text in silence. #guess: always answers its candidates.

I also guess the code pages of DOS and the other encodings of old files when the package Encoding-CodePages is loaded. No web page has these, so give #encodings: when the bytes come from the web.

Nothing in this project guesses unless it is told to. When a page or a file may say its encoding, ask TextEncodingSniffer first: I do not read such words.
"
Class {
	#name : 'TextEncodingGuesser',
	#superclass : 'Object',
	#instVars : [
		'encodings',
		'languages',
		'minimumConfidence'
	],
	#category : 'Encoding-Detection-Guessing',
	#package : 'Encoding-Detection',
	#tag : 'Guessing'
}

{ #category : 'accessing' }
TextEncodingGuesser class >> codePages [
	"Answer the encodings of the package Encoding-CodePages, or none when it is not loaded. I do not need that package."

	^ self environment at: #TextCodePage ifPresent: [ :codePageClass | codePageClass all ] ifAbsent: [ #(  ) ]
]

{ #category : 'accessing' }
TextEncodingGuesser class >> encodingNamed: aLabel [
	"Answer the encoding of the standard that has the label, or else the code page that has it. Signal TextUnknownEncoding when there is none."

	^ TextEncoding named: aLabel ifAbsent: [
			  self environment
				  at: #TextCodePage
				  ifPresent: [ :codePageClass | codePageClass named: aLabel ]
				  ifAbsent: [ TextEncoding named: aLabel ] ]
]

{ #category : 'accessing' }
TextEncodingGuesser class >> encodings [
	"Answer the encodings that a guess can name: those of the standard, but for two that are not for texts, and the code pages when they are loaded."

	^ (TextEncoding all reject: [ :each | #( 'replacement' 'x-user-defined' ) includes: each name ]) , self codePages
]

{ #category : 'guessing' }
TextEncodingGuesser class >> guess: aByteArray [
	"Answer a guess among all encodings and languages."

	^ self new guess: aByteArray
]

{ #category : 'accessing' }
TextEncodingGuesser class >> languages [
	"Answer the codes of the languages that the guesser knows."

	^ TextDetectionModels current languages
]

{ #category : 'reading' }
TextEncodingGuesser >> contentsOfFile: aFileReference [
	"Answer the text of a file in the encoding that is the most likely. Signal a TextEncodingNotGuessed when there is none, or when it is not sure enough."

	^ self file: aFileReference readStreamDo: [ :stream | stream upToEnd ]
]

{ #category : 'reading' }
TextEncodingGuesser >> decode: aByteArray [
	"Answer the text of the bytes in the encoding that is the most likely. Signal a TextEncodingNotGuessed when there is none, or when it is not sure enough."

	^ (self encodingOf: (self guess: aByteArray)) decode: aByteArray
]

{ #category : 'private' }
TextEncodingGuesser >> encodingOf: aGuess [

	(aGuess encoding isNotNil and: [ aGuess confidence >= minimumConfidence ]) ifTrue: [ ^ aGuess encoding ].
	^ TextEncodingNotGuessed new
		  guess: aGuess;
		  signal
]

{ #category : 'initialization' }
TextEncodingGuesser >> encodings: labels [
	"Answer only one of these encodings, by their names or labels. Without them, all encodings are possible."

	encodings := labels collect: [ :each | self class encodingNamed: each ]
]

{ #category : 'reading' }
TextEncodingGuesser >> file: aFileReference readStreamDo: aBlock [
	"Evaluate aBlock with a stream of the characters of a file, in the encoding that is the most likely, and close the file. Signal a TextEncodingNotGuessed when there is none, or when it is not sure enough."

	| encoding |
	encoding := self encodingOf: (self guessFile: aFileReference).
	^ aFileReference binaryReadStreamDo: [ :bytes | aBlock value: (encoding readStreamOn: bytes) ]
]

{ #category : 'guessing' }
TextEncodingGuesser >> guess: aByteArray [
	"Answer a TextEncodingGuess."

	^ self guessStream: aByteArray readStream
]

{ #category : 'guessing' }
TextEncodingGuesser >> guessFile: aFileReference [

	^ aFileReference binaryReadStreamDo: [ :stream | self guessStream: stream ]
]

{ #category : 'private' }
TextEncodingGuesser >> guessSample: aTextGuessSample [

	^ (TextCertainCases on: aTextGuessSample encodings: encodings) guess ifNil: [
		  (TextEncodingRanking bytes: aTextGuessSample bytes encodings: encodings languages: languages) guess ]
]

{ #category : 'guessing' }
TextEncodingGuesser >> guessStream: aBinaryStream [
	"Read a block, and more of them while the answer is not certain. The stream stays where I stopped."

	| sample guess |
	sample := TextGuessSample on: aBinaryStream.
	(sample isPlain and: [ sample isWhole not ]) ifTrue: [ sample readMore ].
	[
		guess := self guessSample: sample.
		(self isCertain: guess) or: [ sample isWhole or: [ sample isFull ] ] ] whileFalse: [ sample readMore ].
	^ guess
		  takeSizeFrom: sample;
		  yourself
]

{ #category : 'initialization' }
TextEncodingGuesser >> initialize [

	super initialize.
	minimumConfidence := 0.5
]

{ #category : 'private' }
TextEncodingGuesser >> isCertain: aGuess [
	"A tie is not certain: more bytes may tell its encodings apart."

	aGuess isText ifFalse: [ ^ true ].
	^ aGuess otherEncodingName isNotNil or: [ aGuess confidence > 0.999 and: [ aGuess best isTie not ] ]
]

{ #category : 'initialization' }
TextEncodingGuesser >> languages: codes [
	"Suppose that the text is in one of these languages, by their codes in ISO 639-1. TextEncodingGuesser class>>#languages answers those that I know."

	codes do: [ :each |
		(self class languages includes: each) ifFalse: [ self error: ('There is no table for the language {1}' format: { each }) ] ].
	languages := codes
]

{ #category : 'accessing' }
TextEncodingGuesser >> minimumConfidence [
	"Answer the confidence that a guess must have before I read a text with it."

	^ minimumConfidence
]

{ #category : 'initialization' }
TextEncodingGuesser >> minimumConfidence: aNumber [
	"Read a text only when the confidence of the guess is at least this number, from 0 to 1. With 0, read it with the best candidate, however doubtful it is."

	minimumConfidence := aNumber
]
