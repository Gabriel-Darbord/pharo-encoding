"
ZnClient reads pages in old encodings from a server that I run on this machine, and sends texts in them.
"
Class {
	#name : 'TextZnClientTest',
	#superclass : 'TestCase',
	#instVars : [
		'mode',
		'server',
		'pages'
	],
	#category : 'Encoding-Tests-Tests',
	#package : 'Encoding-Tests',
	#tag : 'Tests'
}

{ #category : 'private' }
TextZnClientTest >> answer: aRequest [
	"Answer the page in the encoding that the path names, or the bytes that the client posts."

	| label entity |
	aRequest method = #POST ifTrue: [ ^ ZnResponse ok: (ZnEntity bytes: aRequest entity bytes) ].
	label := aRequest uri firstPathSegment.
	entity := ZnEntity bytes: ((TextEncoding named: label) encode: (self page: label)).
	entity contentType: 'text/html;charset=' , label.
	^ ZnResponse ok: entity
]

{ #category : 'private' }
TextZnClientTest >> clientFor: aLabel do: aBlock [

	| client |
	client := ZnClient new
		          url: server localUrl;
		          addPathSegment: aLabel;
		          yourself.
	^ [ aBlock value: client ] ensure: [ client close ]
]

{ #category : 'private' }
TextZnClientTest >> get: aLabel [

	^ self clientFor: aLabel do: [ :client | client get ]
]

{ #category : 'private' }
TextZnClientTest >> page: aLabel [
	"Answer a page of more than one buffer of Zinc."

	^ String streamContents: [ :out | 5000 timesRepeat: [ out nextPutAll: (pages at: aLabel) ] ]
]

{ #category : 'running' }
TextZnClientTest >> setUp [

	super setUp.
	mode := TextZnEncoder mode.
	TextZnEncoder disable.
	pages := {
		         ('shift_jis' -> '<p>日本語のページ、ソ表ｱ</p>').
		         ('euc-kr' -> '<p>한국어 페이지 똠방각하</p>').
		         ('big5' -> '<p>中文網頁，許功蓋</p>').
		         ('gbk' -> '<p>简体中文网页，€镕</p>') } asDictionary.
	server := self startServer
]

{ #category : 'running' }
TextZnClientTest >> startServer [
	"The server listens on this machine only, and reads bytes, not text. Another program can have the port, so look for a free one."

	10 timesRepeat: [
			| candidate |
			candidate := ZnServer on: 50000 + 10000 atRandom.
			candidate
				bindingAddress: NetNameResolver loopBackAddress;
				reader: [ :stream | ZnRequest readBinaryFrom: stream ];
				delegate: (ZnValueDelegate with: [ :request | self answer: request ]);
				start.
			candidate isRunning ifTrue: [ ^ candidate ].
			candidate stop ].
	self error: 'There is no free port'
]

{ #category : 'running' }
TextZnClientTest >> tearDown [

	server ifNotNil: [ :each | each stop ].
	TextZnEncoder mode: mode.
	super tearDown
]

{ #category : 'tests' }
TextZnClientTest >> testPages [

	TextZnEncoder enable.
	pages keysDo: [ :label | self assert: (self get: label) equals: (self page: label) ]
]

{ #category : 'tests' }
TextZnClientTest >> testPagesWithoutTheSwitch [
	"This is what Zinc does alone: it takes UTF-8, and finds bytes that are not."

	pages keysDo: [ :label | self should: [ self get: label ] raise: ZnInvalidUTF8 ]
]

{ #category : 'tests' }
TextZnClientTest >> testPost [
	"The client writes the text in the encoding that the type names, and announces the right number of bytes."

	TextZnEncoder enable.
	(pages keys copyWith: 'iso-2022-jp') do: [ :label |
			| text bytes |
			text := self page: (pages at: label ifPresent: [ label ] ifAbsent: [ 'shift_jis' ]).
			label = 'iso-2022-jp' ifTrue: [ text := text copyReplaceAll: 'ｱ' with: 'ア' ].
			bytes := self clientFor: label do: [ :client |
					         client
						         entity: (ZnStringEntity new
								          contentType: (ZnMimeType textPlain
										           charSet: label;
										           yourself);
								          string: text;
								          yourself);
						         post ].
			self assert: ((TextEncoding named: label) decodeStrictly: bytes) equals: text ]
]
