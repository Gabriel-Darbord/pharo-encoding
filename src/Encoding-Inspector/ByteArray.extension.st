Extension { #name : 'ByteArray' }

{ #category : '*Encoding-Inspector' }
ByteArray >> inspectionText: aBuilder [
	"Show the bytes beside their characters."

	<inspectorPresentationOrder: 31 title: 'Text'>
	^ aBuilder instantiate: TextBytesPresenter on: self
]
