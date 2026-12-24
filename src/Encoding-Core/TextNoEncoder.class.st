"
I say that the standard only reads an encoding, and does not write it. This is so for UTF-16BE, UTF-16LE and replacement. Browsers write UTF-8 in their place, and #outputEncoding answers that:

```smalltalk
(TextEncoding named: 'utf-16') outputEncoding encode: 'é' ""#[ 195 169 ]""
```
"
Class {
	#name : 'TextNoEncoder',
	#superclass : 'TextEncodingError',
	#category : 'Encoding-Core-Errors',
	#package : 'Encoding-Core',
	#tag : 'Errors'
}

{ #category : 'accessing' }
TextNoEncoder >> messageText [

	^ messageText ifNil: [
		  'The Encoding Standard only reads {1}; send #outputEncoding for the encoding to write' format: { encoding name } ]
]
