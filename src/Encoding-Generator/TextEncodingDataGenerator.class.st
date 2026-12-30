"
I write the methods of TextEncodingData from the files `encodings.json` and `indexes.json` of the Encoding Standard. The two files are in `data/whatwg`, as they are at the commit that TextEncodingData class>>#sourceCommit names.

```smalltalk
(TextEncodingDataGenerator on: 'data/whatwg' asFileReference) generateFromCommit: '12e5ae955f719d0cbb597547af9e1c68b28db923'
```
"
Class {
	#name : 'TextEncodingDataGenerator',
	#superclass : 'Object',
	#instVars : [
		'directory'
	],
	#category : 'Encoding-Generator',
	#package : 'Encoding-Generator'
}

{ #category : 'instance creation' }
TextEncodingDataGenerator class >> on: aDirectory [
	"Answer a generator that reads the files of the standard in a directory."

	^ self new
		  directory: aDirectory;
		  yourself
]

{ #category : 'generating' }
TextEncodingDataGenerator >> compile: selector comment: comment value: aLiteral [
	"Compile a method of the class of the tables that answers a literal."

	self dataClass class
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

{ #category : 'generating' }
TextEncodingDataGenerator >> dataClass [
	"Answer the class whose methods I write."

	^ TextEncodingData
]

{ #category : 'generating' }
TextEncodingDataGenerator >> directory: aFileReference [

	directory := aFileReference
]

{ #category : 'generating' }
TextEncodingDataGenerator >> encodings [
	"Answer an array for each encoding of the standard: its name, then its labels."

	^ (STONJSON fromString: (directory / 'encodings.json') contents) flatCollect: [ :section |
		  (section at: 'encodings') collect: [ :encoding | { (encoding at: 'name') } , (encoding at: 'labels') ] ]
]

{ #category : 'generating' }
TextEncodingDataGenerator >> generateFromCommit: aString [
	"Write the methods of TextEncodingData. The argument is the commit that the files come from."

	| indexes singleByteNames |
	indexes := self indexes.
	singleByteNames := self singleByteIndexNames.
	self
		compile: #sourceCommit comment: 'The commit of https://github.com/whatwg/encoding that my tables come from.' value: aString;
		compile: #encodings comment: 'An array for each encoding: its name, then its labels.' value: self encodings asArray;
		compile: #singleByteIndexNames
		comment: 'The names of the indexes in #packedSingleByte, which have 128 pointers each.'
		value: singleByteNames;
		compile: #packedSingleByte
		comment: 'The indexes that #singleByteIndexNames names, one after the other.'
		value: (self pack: (singleByteNames flatCollect: [ :each | indexes at: each ]));
		compile: #gb18030Ranges
		comment: 'The index gb18030 ranges: pairs of a pointer and the code point where a range begins.'
		value: ((indexes at: 'gb18030-ranges') collect: [ :each | each asArray ] as: Array).
	indexes keysAndValuesDo: [ :name :codePoints |
			(name = 'gb18030-ranges' or: [ singleByteNames includes: name ]) ifFalse: [
					self
						compile: (TextEncodingData selectorOfIndexNamed: name)
						comment: ('The index {1}, packed.' format: { name })
						value: (self pack: codePoints) ] ]
]

{ #category : 'generating' }
TextEncodingDataGenerator >> indexes [
	"Answer the indexes of the standard by name: for each, an array of code points where nil says that a pointer has none. The ranges of gb18030 are pairs of a pointer and a code point."

	^ STONJSON fromString: (directory / 'indexes.json') contents
]

{ #category : 'generating' }
TextEncodingDataGenerator >> pack: codePoints [
	"Answer a string that TextEncodingData class>>#unpack: reads. The three planes compress better than the code points one after the other."

	| planes compressed |
	planes := ByteArray streamContents: [ :stream |
		          #( -16 -8 0 ) do: [ :shift |
			          codePoints do: [ :each | stream nextPut: (((each ifNil: [ 0 ]) bitShift: shift) bitAnd: 255) ] ] ].
	compressed := ByteArray streamContents: [ :stream |
			              (ZLibWriteStream on: stream)
				              nextPutAll: planes;
				              close ].
	^ (ZnBase64Encoder new
		   breakLines;
		   encode: compressed) withInternalLineEndings
]

{ #category : 'generating' }
TextEncodingDataGenerator >> singleByteIndexNames [
	"The indexes with one pointer for each byte from 16r80 on."

	^ (self indexes associations select: [ :each | each value size = 128 ] thenCollect: [ :each | each key ]) sorted asArray
]
