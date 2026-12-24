Extension { #name : 'TextEncoding' }

{ #category : '*Encoding-Zinc' }
TextEncoding >> asZnCharacterEncoder [
	"Answer an encoder of Zinc for me. Files and the streams of Zinc send this to what they get as an encoding."

	^ TextZnEncoder on: self
]
