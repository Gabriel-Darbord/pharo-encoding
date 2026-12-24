"
I say that the Encoding Standard has no encoding with a label.

```smalltalk
[ TextEncoding named: 'utf-7' ] on: TextUnknownEncoding do: [ :error | error label ]. ""'utf-7'""
```
"
Class {
	#name : 'TextUnknownEncoding',
	#superclass : 'TextEncodingError',
	#instVars : [
		'label'
	],
	#category : 'Encoding-Core-Errors',
	#package : 'Encoding-Core',
	#tag : 'Errors'
}

{ #category : 'instance creation' }
TextUnknownEncoding class >> label: aString [

	^ self new
		  label: aString;
		  yourself
]

{ #category : 'accessing' }
TextUnknownEncoding >> label [

	^ label
]

{ #category : 'accessing' }
TextUnknownEncoding >> label: aString [

	label := aString
]

{ #category : 'accessing' }
TextUnknownEncoding >> messageText [

	^ messageText ifNil: [ 'The Encoding Standard has no encoding with the label ' , label printString ]
]
