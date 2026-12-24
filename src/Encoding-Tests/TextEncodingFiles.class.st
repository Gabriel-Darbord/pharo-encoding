"
I find the files that the repository keeps for the tests, in its directories `data` and `docs`:

```smalltalk
TextEncodingFiles directory / 'data' / 'node'
```

I look in the repositories that this package was loaded from, on disk or by Iceberg. When the files are elsewhere, say where the root of the repository is:

```smalltalk
TextEncodingFiles directory: 'some/path' asFileReference
```

I signal an error when I find nothing: a test without its files must not pass.
"
Class {
	#name : 'TextEncodingFiles',
	#superclass : 'Object',
	#classInstVars : [
		'directory'
	],
	#category : 'Encoding-Tests-Support',
	#package : 'Encoding-Tests',
	#tag : 'Support'
}

{ #category : 'accessing' }
TextEncodingFiles class >> directory [
	"Answer the root of the repository."

	^ directory ifNil: [ directory := self findDirectory ]
]

{ #category : 'accessing' }
TextEncodingFiles class >> directory: aFileReference [

	directory := aFileReference
]

{ #category : 'private' }
TextEncodingFiles class >> findDirectory [

	self sourceDirectories do: [ :each |
			{
				each.
				each parent } do: [ :root | (root / 'data' / 'whatwg' / 'indexes.json') exists ifTrue: [ ^ root ] ] ].
	^ self error:
		  'No repository of this package has the directory data/whatwg. Give its root to TextEncodingFiles class>>directory:.'
]

{ #category : 'private' }
TextEncodingFiles class >> sourceDirectories [
	"Answer the directories this package may have been loaded from: those of its Monticello repositories, then those of Iceberg."

	| repositories |
	repositories := self package mcWorkingCopy repositoryGroup repositories select: [ :each | each isKindOf: MCDirectoryRepository ].
	^ (repositories collect: [ :each | each directory asFileReference ]) , (IceRepository registry
		   select: [ :each | each location isNotNil and: [ each includesPackageNamed: self package name ] ]
		   thenCollect: [ :each | each location asFileReference ])
]

{ #category : 'accessing' }
TextEncodingFiles class >> unzip: aFileReference [
	"Answer the bytes that a file holds, which gzip compressed."

	^ aFileReference binaryReadStreamDo: [ :in | (GZipReadStream on: in upToEnd) upToEnd asByteArray ]
]
