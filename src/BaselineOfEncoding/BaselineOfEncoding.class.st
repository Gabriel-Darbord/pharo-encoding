"
I load the packages of this project. None of them needs another project.

- `Core`: the encodings, the decoder and the encoder, the streams, and the search for the encoding of a page. It adds no method to a class of Pharo;
- `CodePages`: Core, and the encodings of old files that the Encoding Standard leaves out, such as the code pages of DOS. No page gets one of them;
- `Zinc`: Core, and the encodings as encoders of Zinc. Loading it changes nothing for Zinc until TextZnEncoder is told to;
- `Inspector`: Core, and the pages of the inspector;
- `Detection`: Core, and the guess of the encoding of a text, with its tables. With CodePages, it also guesses those encodings;
- `DetectionInspector`: Detection, and its page of the inspector;
- `Generator`: CodePages, and the scripts that write the tables of Core and of CodePages from the files in `data`;
- `DetectionGenerator`: Detection, CodePages, and what makes the tables of the guess from texts of Wikipedia;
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
				package: 'Encoding-CodePages' with: [
						spec
							requires: #( 'Encoding-Core' );
							postLoadDoIt: #resetCodePages ];
				package: 'Encoding-Zinc' with: [ spec requires: #( 'Encoding-Core' ) ];
				package: 'Encoding-Inspector' with: [ spec requires: #( 'Encoding-Core' ) ];
				package: 'Encoding-Detection' with: [
					spec
						requires: #( 'Encoding-Core' );
						postLoadDoIt: #resetDetection ];
				package: 'Encoding-Detection-Inspector' with: [ spec requires: #( 'Encoding-Detection' ) ];
				package: 'Encoding-Generator' with: [ spec requires: #( 'Encoding-CodePages' ) ];
				package: 'Encoding-Detection-Generator' with: [ spec requires: #( 'Encoding-Detection' 'Encoding-CodePages' ) ];
				package: 'Encoding-Tests'
				with: [ spec requires: #( 'Encoding-Zinc' 'Encoding-Inspector' 'Encoding-Generator' 'Encoding-Detection-Tests' ) ];
				package: 'Encoding-Detection-Tests'
				with: [ spec requires: #( 'Encoding-CodePages' 'Encoding-Detection-Inspector' 'Encoding-Detection-Generator' ) ].
			spec
				group: 'Core' with: #( 'Encoding-Core' );
				group: 'CodePages' with: #( 'Encoding-CodePages' );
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
BaselineOfEncoding >> resetCodePages [
	"An image that has used an older version keeps the encodings and the tables made from it. The guess has to learn that the code pages are here. Metacello sends this after it loads the package Encoding-CodePages."

	self class environment at: #TextCodePage ifPresent: [ :encodingClass | encodingClass reset ].
	self resetDetection
]

{ #category : 'actions' }
BaselineOfEncoding >> resetDetection [
	"An image that has guessed keeps the unpacked tables of before. Metacello sends this after it loads the package Encoding-Detection."

	self class environment at: #TextDetectionModels ifPresent: [ :modelsClass | modelsClass reset ]
]

{ #category : 'actions' }
BaselineOfEncoding >> resetEncodings [
	"An image that has used an older version keeps the encodings and the tables made from it. Metacello sends this after it loads the package Encoding-Core."

	self class environment at: #TextEncoding ifPresent: [ :encodingClass | encodingClass reset ]
]
