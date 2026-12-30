"
I write TextDetectionModels as methods of TextDetectionData, in the form that its comment describes.

This makes the tables again from the training texts, and exports nothing:

```smalltalk
| corpus |
corpus := TextTrainingCorpus on: 'training' asFileReference.
corpus download; check: 'data/detection/training.tsv' asFileReference.
(TextDetectionDataGenerator on: (TextDetectionModelsBuilder on: corpus) models) generate
```
"
Class {
	#name : 'TextDetectionDataGenerator',
	#superclass : 'Object',
	#instVars : [
		'models'
	],
	#category : 'Encoding-Detection-Generator-Tables',
	#package : 'Encoding-Detection-Generator',
	#tag : 'Tables'
}

{ #category : 'instance creation' }
TextDetectionDataGenerator class >> on: aTextDetectionModels [

	^ self new
		  models: aTextDetectionModels;
		  yourself
]

{ #category : 'private' }
TextDetectionDataGenerator >> bytesOfLanguageModel: aModel [

	^ ByteArray streamContents: [ :stream |
			  stream nextPut: aModel characters size.
			  aModel characters do: [ :each | self writeCodePoint: each on: stream ].
			  stream nextPutAll: aModel costs ]
]

{ #category : 'private' }
TextDetectionDataGenerator >> bytesOfRarities [

	^ ByteArray streamContents: [ :stream |
			  models rarities keys sorted do: [ :each |
					  self writeCodePoint: each on: stream.
					  stream nextPut: (models rarities at: each) ] ]
]

{ #category : 'private' }
TextDetectionDataGenerator >> compile: selector comment: comment value: aLiteral [
	"Compile a method of TextDetectionData that answers a literal."

	TextDetectionData class
		compile: (String streamContents: [ :stream |
					 stream
						 nextPutAll: selector;
						 cr;
						 tab;
						 nextPut: $";
						 nextPutAll: comment;
						 nextPut: $";
						 cr;
						 cr;
						 tab;
						 nextPutAll: '^ ';
						 store: aLiteral ])
		classified: 'data'
]

{ #category : 'private' }
TextDetectionDataGenerator >> compress: aByteArray [

	^ ByteArray streamContents: [ :stream |
			  (ZLibWriteStream on: stream)
				  nextPutAll: aByteArray;
				  close ]
]

{ #category : 'private' }
TextDetectionDataGenerator >> encodingsByLanguage: aBlock [
	"Answer an array for each language whose names are not empty: its code, then the names that aBlock answers for all its names."

	^ (models languageModels
		   collect: [ :each | { each language } , (aBlock value: (models encodingsByLanguage at: each language)) ]
		   thenSelect: [ :each | each size > 1 ]) asArray
]

{ #category : 'generating' }
TextDetectionDataGenerator >> generate [
	"Write the methods, and remove the ones of languages that have no table now. The names of a language are first those of the standard, then the code pages, where IBM866 can come again."

	| tables codePages firstPage |
	tables := self tables.
	self removeTablesExcept: tables keys.
	codePages := TextEncodingGuesser codePages collect: [ :each | each name ].
	firstPage := [ :names | names findFirst: [ :name | codePages includes: name ] ].
	self
		compile: #encodingsByLanguage
		comment: 'An array for each language: its code, then the encodings of one byte of the standard that can write it.'
		value: (self encodingsByLanguage: [ :names |
					 (firstPage value: names) = 0
						 ifTrue: [ names ]
						 ifFalse: [ names first: (firstPage value: names) - 1 ] ]).
	self
		compile: #codePagesByLanguage
		comment: 'An array for each language: its code, then the code pages that can write it.'
		value: (self encodingsByLanguage: [ :names |
					 (firstPage value: names) = 0
						 ifTrue: [ #(  ) ]
						 ifFalse: [ names allButFirst: (firstPage value: names) - 1 ] ]).
	tables keysAndValuesDo: [ :name :bytes |
			self
				compile: (TextDetectionData selectorOfTableNamed: name)
				comment: ('The table {1}, packed.' format: { name })
				value: (ZnBase64Encoder new
						 breakLines;
						 encode: (self compress: bytes)) withInternalLineEndings ].
	TextDetectionModels reset
]

{ #category : 'initialization' }
TextDetectionDataGenerator >> models: aTextDetectionModels [

	models := aTextDetectionModels
]

{ #category : 'accessing' }
TextDetectionDataGenerator >> packedSize [
	"Answer the size of all tables when they are compressed."

	^ self tables values sum: [ :each | (self compress: each) size ]
]

{ #category : 'private' }
TextDetectionDataGenerator >> removeTablesExcept: names [

	| selectors |
	selectors := names collect: [ :each | TextDetectionData selectorOfTableNamed: each ].
	(TextDetectionData class selectorsInProtocol: 'data') do: [ :each |
		((each beginsWith: #packed) and: [ (selectors includes: each) not ]) ifTrue: [ TextDetectionData class removeSelector: each ] ]
]

{ #category : 'accessing' }
TextDetectionDataGenerator >> tables [
	"Answer the bytes of each table by its name."

	| tables |
	tables := OrderedDictionary new.
	models languageModels do: [ :each | tables at: each language put: (self bytesOfLanguageModel: each) ].
	tables at: 'rarities' put: self bytesOfRarities.
	models characterCosts do: [ :each | tables at: 'costs-' , each language put: each costs ].
	^ tables
]

{ #category : 'private' }
TextDetectionDataGenerator >> writeCodePoint: codePoint on: aStream [

	aStream
		nextPut: codePoint // 256;
		nextPut: codePoint \\ 256
]
