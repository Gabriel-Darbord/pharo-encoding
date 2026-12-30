"
I write the methods of TextCodePageData from the files in `data/codepages`, which `scripts/code-pages.py` makes from the codecs of Python.

```smalltalk
(TextCodePageDataGenerator on: 'data/codepages' asFileReference) generate
```
"
Class {
	#name : 'TextCodePageDataGenerator',
	#superclass : 'TextEncodingDataGenerator',
	#category : 'Encoding-Generator',
	#package : 'Encoding-Generator'
}

{ #category : 'generating' }
TextCodePageDataGenerator >> dataClass [

	^ TextCodePageData
]

{ #category : 'generating' }
TextCodePageDataGenerator >> encodings [
	"Answer an array for each encoding of the file: its name, then its labels."

	^ self entries collect: [ :each | { (each at: 'name') } , (each at: 'labels') ]
]

{ #category : 'generating' }
TextCodePageDataGenerator >> entries [

	^ STONJSON fromString: (directory / 'encodings.json') contents
]

{ #category : 'generating' }
TextCodePageDataGenerator >> generate [
	"Write the methods of TextCodePageData."

	self
		compile: #pythonVersion comment: 'The version of Python that my tables come from.' value: self pythonVersion;
		compile: #encodings comment: 'An array for each encoding: its name, then its labels.' value: self encodings asArray;
		compile: #packedIndexes
		comment: 'The 128 upper code points of each encoding, in the order of #encodings.'
		value: (self pack: self indexes)
]

{ #category : 'generating' }
TextCodePageDataGenerator >> indexes [
	"Answer the code points of the bytes from 128 of all the encodings, one after the other. A nil stands for a byte without a character."

	^ self entries flatCollect: [ :each | (each at: 'codePoints') allButFirst: 128 ]
]

{ #category : 'generating' }
TextCodePageDataGenerator >> pythonVersion [

	^ (STONJSON fromString: (directory / 'versions.json') contents) at: 'python'
]
