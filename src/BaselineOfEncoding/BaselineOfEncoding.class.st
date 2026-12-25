"
I load the packages of this project. None of them needs another project.

- `Core`: the encodings, the decoder and the encoder, the streams, and the search for the encoding of a page. It adds no method to a class of Pharo;
- `Zinc`: Core, and the encodings as encoders of Zinc. Loading it changes nothing for Zinc until TextZnEncoder is told to;
- `Inspector`: Core, and the pages of the inspector;
- `Detection`: Core, and the guess of the encoding of a text, with its tables;
- `DetectionInspector`: Detection, and its page of the inspector;
- `Generator`: Core, and the script that writes its tables from the files of the Encoding Standard;
- `DetectionGenerator`: Detection, and what makes its tables from texts of Wikipedia;
- `Tests`: all of it, and the tests;
- `default`: Core, Zinc and Inspector.

```smalltalk
Metacello new
	baseline: 'Encoding';
	repository: 'github://Gabriel-Darbord/pharo-encoding:main/src';
	load: #( 'default' 'DetectionInspector' )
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
				package: 'Encoding-Detection' with: [
						spec
							requires: #( 'Encoding-Core' );
							postLoadDoIt: #resetDetection ];
				package: 'Encoding-Detection-Inspector' with: [ spec requires: #( 'Encoding-Detection' ) ];
				package: 'Encoding-Generator' with: [ spec requires: #( 'Encoding-Core' ) ];
				package: 'Encoding-Detection-Generator' with: [ spec requires: #( 'Encoding-Detection' ) ];
				package: 'Encoding-Tests'
				with: [ spec requires: #( 'Encoding-Zinc' 'Encoding-Inspector' 'Encoding-Generator' 'Encoding-Detection-Tests' ) ];
				package: 'Encoding-Detection-Tests'
				with: [ spec requires: #( 'Encoding-Detection-Inspector' 'Encoding-Detection-Generator' ) ].
			spec
				group: 'Core' with: #( 'Encoding-Core' );
				group: 'Zinc' with: #( 'Encoding-Zinc' );
				group: 'Inspector' with: #( 'Encoding-Inspector' );
				group: 'Detection' with: #( 'Encoding-Detection' );
				group: 'DetectionInspector' with: #( 'Encoding-Detection-Inspector' );
				group: 'Generator' with: #( 'Encoding-Generator' );
				group: 'DetectionGenerator' with: #( 'Encoding-Detection-Generator' );
				group: 'Tests' with: #( 'Encoding-Tests' );
				group: 'default' with: #( 'Core' 'Zinc' 'Inspector' ) ]
]

{ #category : 'actions' }
BaselineOfEncoding >> resetDetection [
	"An image that has guessed keeps the unpacked tables of the older version. Metacello sends this after it loads the package Encoding-Detection."

	self class environment at: #TextDetectionModels ifPresent: [ :modelsClass | modelsClass reset ]
]

{ #category : 'actions' }
BaselineOfEncoding >> resetEncodings [
	"An image that has used an older version keeps the encodings and the tables made from it. Metacello sends this after it loads the package Encoding-Core."

	self class environment at: #TextEncoding ifPresent: [ :encodingClass | encodingClass reset ]
]
