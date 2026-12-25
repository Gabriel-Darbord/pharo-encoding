Extension { #name : 'ByteArray' }

{ #category : '*Encoding-Detection-Inspector' }
ByteArray >> inspectionEncodings: aBuilder [
	"Show the text under each encoding that the bytes can be in."

	<inspectorPresentationOrder: 32 title: 'Encodings'>
	^ aBuilder instantiate: TextCandidatesPresenter on: self
]
