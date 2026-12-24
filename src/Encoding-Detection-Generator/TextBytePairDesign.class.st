"
I count the pairs of bytes of the texts, once for each encoding and each language. I know nothing of characters. I have one table for each encoding of each language.
"
Class {
	#name : 'TextBytePairDesign',
	#superclass : 'TextDetectionDesign',
	#category : 'Encoding-Detection-Generator-Designs',
	#package : 'Encoding-Detection-Generator',
	#tag : 'Designs'
}

{ #category : 'learning' }
TextBytePairDesign >> countPairsOf: bytes in: counts [

	| previous |
	previous := 32.
	bytes do: [ :each |
			| index |
			index := previous * 256 + each + 1.
			counts at: index put: (counts at: index) + 1.
			previous := each ]
]

{ #category : 'learning' }
TextBytePairDesign >> learn: aLanguage from: texts in: encodings [

	^ encodings collect: [ :each |
			  | form counts costs |
			  form := TextLegacyForm for: each.
			  counts := Array new: 65536 withAll: 0.
			  texts do: [ :text | self countPairsOf: (form encode: text) in: counts ].
			  costs := (TextLanguageModelBuilder language: aLanguage texts: #(  )) costsFrom: counts size: 256.
			  tables add: costs.
			  costs ]
]

{ #category : 'printing' }
TextBytePairDesign >> printOn: aStream [

	aStream nextPutAll: 'pairs of bytes'
]
