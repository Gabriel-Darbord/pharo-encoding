"
I load the packages of this project. None of them needs another project.

- `Core`: the encodings, the decoder and the encoder, the streams, and the search for the encoding of a page. It adds no method to a class of Pharo;
- `Zinc`: Core, and the encodings as encoders of Zinc. Loading it changes nothing for Zinc until TextZnEncoder is told to;
- `Inspector`: Core, and the pages of the inspector;
- `Generator`: Core, and the script that writes its tables from the files of the Encoding Standard;
- `Tests`: all of it, and the tests;
- `default`: Core, Zinc and Inspector.

```smalltalk
Metacello new
	baseline: 'Encoding';
	repository: 'github://Gabriel-Darbord/pharo-encoding:main/src';
	load
```
"
Class {
	#name : 'BaselineOfEncoding',
	#superclass : 'BaselineOf',
	#category : 'BaselineOfEncoding',
	#package : 'BaselineOfEncoding'
}

{ #category : 'baselines' }
BaselineOfEncoding >> baseline: spec [

	<baseline>
	spec for: #common do: [
			spec
				package: 'Encoding-Core' with: [ spec postLoadDoIt: #resetEncodings ];
				package: 'Encoding-Zinc' with: [ spec requires: #( 'Encoding-Core' ) ];
				package: 'Encoding-Inspector' with: [ spec requires: #( 'Encoding-Core' ) ];
				package: 'Encoding-Generator' with: [ spec requires: #( 'Encoding-Core' ) ];
				package: 'Encoding-Tests' with: [ spec requires: #( 'Encoding-Zinc' 'Encoding-Inspector' 'Encoding-Generator' ) ].
			spec
				group: 'Core' with: #( 'Encoding-Core' );
				group: 'Zinc' with: #( 'Encoding-Zinc' );
				group: 'Inspector' with: #( 'Encoding-Inspector' );
				group: 'Generator' with: #( 'Encoding-Generator' );
				group: 'Tests' with: #( 'Encoding-Tests' );
				group: 'default' with: #( 'Core' 'Zinc' 'Inspector' ) ]
]

{ #category : 'actions' }
BaselineOfEncoding >> resetEncodings [
	"An image that has used an older version keeps the encodings and the tables made from it. Metacello sends this after it loads the package Encoding-Core."

	self class environment at: #TextEncoding ifPresent: [ :encodingClass | encodingClass reset ]
]
