"
A client with a TextZnClientEncoding reads and writes text by the standard, beside clients that do as Zinc does. The server gives the response that a test sets, and keeps the requests that it gets.
"
Class {
	#name : 'TextZnClientEncodingTest',
	#superclass : 'TextLoopbackTestCase',
	#instVars : [
		'response',
		'requests',
		'client',
		'encoding'
	],
	#category : 'Encoding-Tests-Tests',
	#package : 'Encoding-Tests',
	#tag : 'Tests'
}

{ #category : 'private' }
TextZnClientEncodingTest >> answer: aRequest [
	"A redirect is needed for one test only."

	requests add: aRequest.
	aRequest uri firstPathSegment = 'old' ifTrue: [ ^ ZnResponse redirect: 'new' ].
	^ response value
]

{ #category : 'private' }
TextZnClientEncodingTest >> answer: bytes type: aContentType [

	response := [ ZnResponse ok: ((ZnEntity bytes: bytes) contentType: aContentType) ]
]

{ #category : 'asserting' }
TextZnClientEncodingTest >> assertEncoding: aName label: aLabel reason: aSymbol [

	| choice |
	choice := client entity choice.
	self
		assert: {
				(choice encoding ifNotNil: [ :each | each name ]).
				choice label.
				choice reason }
		equals: {
				aName.
				aLabel.
				aSymbol }
]

{ #category : 'asserting' }
TextZnClientEncodingTest >> assertSameConnection [
	"The client asks again, and the server does not see a new connection."

	| before |
	before := client connection.
	self assert: (self get: #[ 164 164 ] type: 'text/plain;charset=euc-jp') equals: 'い'.
	self assert: client connection identicalTo: before
]

{ #category : 'asserting' }
TextZnClientEncodingTest >> assertSent: bytes type: aContentType [

	| request |
	request := requests last.
	self
		assert: {
				request entity bytes.
				(request headers at: 'Content-Type') }
		equals: {
				bytes.
				aContentType }
]

{ #category : 'private' }
TextZnClientEncodingTest >> get [

	^ client get: server localUrl
]

{ #category : 'private' }
TextZnClientEncodingTest >> get: bytes type: aContentType [

	self answer: bytes type: aContentType.
	^ self get
]

{ #category : 'private' }
TextZnClientEncodingTest >> getHeaders: someStrings pieces: aCollection [

	response := [ TextRawResponse headers: someStrings pieces: aCollection ].
	^ self get
]

{ #category : 'private' }
TextZnClientEncodingTest >> getWithAnotherClient [

	| other |
	other := ZnClient new.
	^ [ other get: server localUrl ] ensure: [ other close ]
]

{ #category : 'private' }
TextZnClientEncodingTest >> post [

	self answer: 'done' asByteArray type: 'text/plain'.
	client url: server localUrl.
	^ client post
]

{ #category : 'private' }
TextZnClientEncodingTest >> rawResponse: aCode headers: someStrings content: aString [
	"All of it goes to the client at once."

	^ TextRawResponse pieces: { (String crlf join: { ('HTTP/1.1 {1} Test' format: { aCode }) } , someStrings , {
				   ('Content-Length: {1}' format: { aString size }).
				   ''.
				   aString }) }
]

{ #category : 'running' }
TextZnClientEncodingTest >> setUp [

	super setUp.
	requests := OrderedCollection new.
	client := ZnClient new.
	encoding := TextZnClientEncoding on: client
]

{ #category : 'running' }
TextZnClientEncodingTest >> tearDown [

	client close.
	super tearDown
]

{ #category : 'tests' }
TextZnClientEncodingTest >> testAnswersThatAreCut [
	"Zinc alone fills the rest of a chunk with zeros."

	{
		(#( 'Content-Length: 5' ) -> 'abc').
		(#( 'Transfer-Encoding: chunked' ) -> ('A' , String crlf , 'abc')).
		(#( 'Transfer-Encoding: chunked' ) -> ('3' , String crlf , 'abc')).
		(#( 'Transfer-Encoding: chunked' ) -> ('3' , String crlf , 'abc' , String crlf , '1')).
		(#( 'Transfer-Encoding: chunked' ) -> ('3' , String crlf , 'abc' , String crlf , '0' , String crlf)) } do: [ :each |
			response := [
				            (TextRawResponse headers: (each key copyWith: 'Content-Type: text/plain') pieces: { each value })
					            setConnectionClose;
					            yourself ].
			self should: [ self get ] raise: ConnectionClosed.
			self deny: client isConnected.
			self should: [ encoding read: [ self get ] do: [ :stream | stream upToEnd ] ] raise: ConnectionClosed.
			self deny: client isConnected ]
]

{ #category : 'tests' }
TextZnClientEncodingTest >> testByteOrderMark [
	"The mark wins over the label, a choice of the program and an unknown label."

	| bytes |
	bytes := #[ 16rFF 16rFE 16rAC 16r20 ].
	self assert: (self get: bytes type: 'text/plain;charset=iso-8859-1') equals: '€'.
	self assertEncoding: 'UTF-16LE' label: 'iso-8859-1' reason: #byteOrderMark.
	self assert: (self get: bytes type: 'text/plain;charset=nonsense') equals: '€'.
	self assertEncoding: 'UTF-16LE' label: 'nonsense' reason: #byteOrderMark.
	encoding encoding: 'windows-1252'.
	self assert: (self get: bytes type: 'text/plain') equals: '€'.
	self assertEncoding: 'UTF-16LE' label: nil reason: #byteOrderMark.
	self assert: (self get: #[ 16rEF 16rBB 16rBF 65 ] type: 'text/plain') equals: 'A'.
	self assertEncoding: 'UTF-8' label: nil reason: #byteOrderMark
]

{ #category : 'tests' }
TextZnClientEncodingTest >> testByteOrderMarkWithoutMeaning [

	| bytes |
	bytes := #[ 16rEF 16rBB 16rBF 65 ].
	encoding skipByteOrderMark.
	self assert: (self get: bytes type: 'text/plain;charset=utf-8') equals: 'A'.
	self assertEncoding: 'UTF-8' label: 'utf-8' reason: #contentType.
	self assert: (self get: bytes type: 'text/plain;charset=windows-1252') equals: 'ï»¿A'.
	encoding keepByteOrderMark.
	self assert: (self get: bytes type: 'text/plain;charset=utf-8') equals: (String with: 16rFEFF asCharacter with: $A)
]

{ #category : 'tests' }
TextZnClientEncodingTest >> testBytesStayBytes [

	self assert: (self get: #[ 16r89 80 ] type: 'image/png') equals: #[ 16r89 80 ].
	self assertEncoding: nil label: nil reason: #binary.
	self assert: (self get: #[ 16r89 80 ] type: 'application/octet-stream;charset=binary') equals: #[ 16r89 80 ].
	self assertEncoding: nil label: 'binary' reason: #binary
]

{ #category : 'tests' }
TextZnClientEncodingTest >> testCancel [
	"A process that waits for the rest of an answer is terminated. Nothing of this answer may come into the next one."

	{
		[ self get ].
		[ encoding read: [ self get ] do: [ :stream | stream upToEnd ] ] } do: [ :request |
			| isWaiting process |
			isWaiting := Semaphore new.
			response := [
				            TextRawResponse headers: #( 'Content-Type: text/plain;charset=shift_jis'
					               'Content-Length: 4' ) pieces: {
						            #[ 147 250 150 ].
						            [
							            isWaiting signal.
							            100 milliSeconds wait.
							            #[ 123 ] ] } ].
			process := request fork.
			isWaiting waitTimeoutMilliseconds: 5000.
			20 milliSeconds wait.
			process terminate.
			self deny: client isConnected.
			self assert: (self get: #[ 150 123 ] type: 'text/plain;charset=shift_jis') equals: '本' ]
]

{ #category : 'tests' }
TextZnClientEncodingTest >> testChosenEncoding [

	encoding encoding: 'gbk'.
	self assert: (self get: #[ 16r80 ] type: 'text/plain;charset=shift_jis') equals: '€'.
	self assertEncoding: 'GBK' label: 'shift_jis' reason: #chosen.
	self assert: (self get: #[ 16r80 ] type: 'application/octet-stream') equals: '€'.
	self assertEncoding: 'GBK' label: nil reason: #chosen.
	encoding encoding: nil.
	self assert: (self get: #[ 16r80 ] type: 'text/plain;charset=windows-1252') equals: '€'.
	self assertEncoding: 'windows-1252' label: 'windows-1252' reason: #contentType
]

{ #category : 'tests' }
TextZnClientEncodingTest >> testChunksInsideOfCharacters [

	| bytes |
	bytes := (TextEncoding named: 'iso-2022-jp') encode: '日本 a'.
	response := [
		            TextRawResponse
			            headers: #( 'Content-Type: text/plain;charset=iso-2022-jp' )
			            chunks: (bytes collect: [ :each | ByteArray with: each ] as: Array) ].
	self assert: self get equals: '日本 a'.
	self assert: (encoding read: [ self get ] do: [ :stream | stream upToEnd ]) equals: '日本 a'.
	self assertSameConnection
]

{ #category : 'tests' }
TextZnClientEncodingTest >> testCodePageIsAnUnknownLabel [
	"The code pages of DOS are not in the standard, so a server cannot name them. The program can still choose one."

	self should: [ self get: #[ 16r82 ] type: 'text/plain;charset=cp850' ] raise: TextUnknownEncoding.
	self assertEncoding: nil label: 'cp850' reason: #unknownLabel.
	self should: [ encoding defaultEncoding: 'cp850' ] raise: TextUnknownEncoding.
	encoding defaultEncoding: (TextCodePage named: 'cp850').
	self assert: (self get: #[ 16r82 ] type: 'text/plain;charset=cp850') equals: 'é'
]

{ #category : 'tests' }
TextZnClientEncodingTest >> testCompressedAnswers [

	| text bytes |
	text := String streamContents: [ :out | 5000 timesRepeat: [ out nextPutAll: '日本語のページ' ] ].
	bytes := ByteArray streamContents: [ :out |
			         | zip |
			         zip := GZipWriteStream on: out.
			         zip
				         nextPutAll: ((TextEncoding named: 'shift_jis') encode: text);
				         finish ].
	{
		[
			TextRawResponse
				headers: {
						'Content-Type: text/plain;charset=shift_jis'.
						'Content-Encoding: gzip'.
						('Content-Length: ' , bytes size printString) }
				pieces: { bytes } ].
		[
			TextRawResponse headers: #( 'Content-Type: text/plain;charset=shift_jis' 'Content-Encoding: gzip' ) chunks: {
					(bytes first: 100).
					(bytes allButFirst: 100) } ] } do: [ :each |
			response := each.
			self assert: self get equals: text.
			self assert: (encoding read: [ self get ] do: [ :stream | stream upToEnd ]) equals: text.
			self get.
			self assertSameConnection ]
]

{ #category : 'tests' }
TextZnClientEncodingTest >> testDownload [
	"A file gets the bytes as the server sent them, whatever their type."

	| file |
	file := FileSystem memory / 'file'.
	#( 'image/png' 'text/plain;charset=shift_jis' 'text/plain;charset=nonsense' ) do: [ :type |
			{
				[
					TextRawResponse
						headers: {
								('Content-Type: ' , type).
								'Content-Length: 4' }
						pieces: {
								#[ 147 250 ].
								#[ 150 123 ] } ].
				[
					TextRawResponse headers: { ('Content-Type: ' , type) } chunks: {
							#[ 147 ].
							#[ 250 150 123 ] } ] } do: [ :each |
					file ensureDelete.
					response := each.
					client url: server localUrl.
					self assert: (client downloadTo: file).
					self assert: file binaryReadStream upToEnd equals: #[ 147 250 150 123 ].
					client streaming: false.
					self assertSameConnection ] ]
]

{ #category : 'tests' }
TextZnClientEncodingTest >> testDownloadCompressed [
	"The file has the bytes without the compression, as with an ordinary client."

	| file bytes |
	file := FileSystem memory / 'file'.
	bytes := ByteArray streamContents: [ :out |
			         (GZipWriteStream on: out)
				         nextPutAll: #[ 147 250 150 123 ];
				         finish ].
	response := [
	            TextRawResponse headers: #( 'Content-Type: text/plain;charset=shift_jis' 'Content-Encoding: gzip' ) chunks: { bytes } ].
	client url: server localUrl.
	self assert: (client downloadTo: file).
	self assert: file binaryReadStream upToEnd equals: #[ 147 250 150 123 ].
	client streaming: false.
	self assert: self get equals: '日本'
]

{ #category : 'tests' }
TextZnClientEncodingTest >> testDownloadThatIsCut [

	response := [
		            (TextRawResponse headers: #( 'Content-Type: image/png' 'Content-Length: 5' ) pieces: { 'abc' })
			            setConnectionClose;
			            yourself ].
	client url: server localUrl.
	self should: [ client downloadTo: FileSystem memory / 'file' ] raise: ConnectionClosed.
	self deny: client isConnected
]

{ #category : 'tests' }
TextZnClientEncodingTest >> testEmptyAnswers [

	self assert: (self get: #[  ] type: 'text/plain;charset=shift_jis') equals: ''.
	self assertEncoding: 'Shift_JIS' label: 'shift_jis' reason: #contentType.
	response := [ TextRawResponse headers: #( 'Content-Type: text/plain;charset=gbk' ) chunks: #(  ) ].
	self assert: self get equals: ''.
	response := [ ZnResponse noContent ].
	self assert: self get equals: nil.
	self assertSameConnection
]

{ #category : 'tests' }
TextZnClientEncodingTest >> testHead [

	| before |
	self answer: #[ 65 66 ] type: 'text/plain'.
	self get.
	before := client connection.
	self assert: (client head: server localUrl) equals: nil.
	self assert: (encoding read: [ client head: server localUrl ] do: [ :stream | stream upToEnd ]) equals: ''.
	self assertSameConnection.
	self assert: client connection identicalTo: before
]

{ #category : 'tests' }
TextZnClientEncodingTest >> testKeepBytes [

	encoding keepBytes.
	self assert: (self get: #[ 147 250 255 ] type: 'text/plain;charset=shift_jis') equals: '日�'.
	self assert: client entity bytes equals: #[ 147 250 255 ]
]

{ #category : 'tests' }
TextZnClientEncodingTest >> testLabels [
	"An alias, another case, quotes, and spaces around the name."

	#( 'x-sjis' 'SHIFT-JIS' '"ms932"' '" sjis "' ) do: [ :label |
			self assert: (self get: #[ 147 250 ] type: 'text/plain; charset=' , label) equals: '日'.
			self assertEncoding: 'Shift_JIS' label: (label copyWithout: $") reason: #contentType ]
]

{ #category : 'tests' }
TextZnClientEncodingTest >> testLimitsOfZinc [
	"A server can neither send a line without end between the chunks, nor headers without end after them."

	| headers |
	headers := #( 'Transfer-Encoding: chunked' 'Content-Type: text/plain' ).
	self should: [ self getHeaders: headers pieces: { (String new: 40000 withAll: $0) } ] raise: ZnLineTooLong.
	self deny: client isConnected.
	self
		should: [
				self
					getHeaders: headers
					pieces: { (String crlf join: #( '0' ) , ((1 to: 300) collect: [ :each | 'X-{1}: a' format: { each } ]) , #( '' '' )) } ]
		raise: ZnTooManyDictionaryEntries.
	self deny: client isConnected
]

{ #category : 'tests' }
TextZnClientEncodingTest >> testLog [
	"Zinc prints the entities in its log."

	| events subscriber |
	events := OrderedCollection new.
	subscriber := ZnLogEvent announcer when: ZnLogEvent do: [ :event | events add: event printString ] for: self.
	[
		client
			logLevel: 3;
			contents: 'a'.
		self post ] ensure: [ ZnLogEvent announcer unsubscribe: self ].
	self denyEmpty: events
]

{ #category : 'tests' }
TextZnClientEncodingTest >> testNoLabel [

	self assert: (self get: #[ 16rC3 16rA9 ] type: 'text/plain') equals: 'é'.
	self assertEncoding: 'UTF-8' label: nil reason: #default.
	encoding defaultEncoding: 'windows-1252'.
	self assert: (self get: #[ 16rC3 16rA9 ] type: 'text/plain') equals: 'Ã©'.
	self assertEncoding: 'windows-1252' label: nil reason: #default
]

{ #category : 'tests' }
TextZnClientEncodingTest >> testNoType [

	self assert: (self getHeaders: #( 'Content-Length: 2' ) pieces: { #[ 16rC3 16rA9 ] }) equals: 'é'.
	self assertEncoding: 'UTF-8' label: nil reason: #default
]

{ #category : 'tests' }
TextZnClientEncodingTest >> testReadARedirectThatIsNotFollowed [

	client followRedirects: false.
	response := [ self rawResponse: 302 headers: #( 'Location: /new' 'Content-Type: text/plain' ) content: 'It is over there' ].
	self assert: (encoding read: [ self get ] do: [ :stream | stream upToEnd ]) equals: 'It is over there'.
	self assertSameConnection
]

{ #category : 'tests' }
TextZnClientEncodingTest >> testReadAfterRedirect [
	"The answer that names the other address can have a content too. It must not stay on the connection, or the client sends the next request twice."

	| before |
	self get: #[ 65 ] type: 'text/plain'.
	before := client connection.
	requests := OrderedCollection new.
	response := [
		            requests size = 1
			            ifTrue: [
			            self rawResponse: 307 headers: #( 'Location: /new' 'Content-Type: text/html' ) content: 'It is over there' ]
			            ifFalse: [ ZnResponse ok: (ZnEntity text: 'done') ] ].
	client contents: 'text'.
	self
		assert: (encoding
				 read: [
						 client
							 url: server localUrl;
							 post ]
				 do: [ :stream | stream upToEnd ])
		equals: 'done'.
	self assert: (requests collect: [ :each | each uri printString ]) asArray equals: #( '/' '/new' ).
	self assertSameConnection.
	self assert: client connection identicalTo: before
]

{ #category : 'tests' }
TextZnClientEncodingTest >> testReadNoContent [
	"The header has no length, and nothing comes."

	response := [ TextRawResponse pieces: { ('HTTP/1.1 204 No Content' , String crlf , String crlf) } ].
	self assert: (encoding read: [ self get ] do: [ :stream | stream upToEnd ]) equals: ''.
	self assertSameConnection
]

{ #category : 'tests' }
TextZnClientEncodingTest >> testReadOnlyTheStart [
	"The rest of the answer is still on its way, so the next request needs another connection."

	| old |
	self answer: (ByteArray new: 200000 withAll: 65) type: 'text/plain'.
	self
		assert: (encoding read: [ self get ] do: [ :stream |
					 old := stream.
					 stream next: 3 ])
		equals: 'AAA'.
	self deny: client isConnected.
	self assert: (self get: #[ 66 ] type: 'text/plain') equals: 'B'.
	old close.
	self assert: client isConnected.
	self deny: client streaming
]

{ #category : 'tests' }
TextZnClientEncodingTest >> testReadSaysWhichEncoding [

	self answer: #[ 16rFF 16rFE 16rAC 16r20 ] type: 'text/plain;charset=iso-8859-1'.
	encoding read: [ self get ] do: [ :stream |
			self assert: stream reason equals: #byteOrderMark.
			self assert: stream encoding name equals: 'UTF-16LE'.
			self assert: stream label equals: 'iso-8859-1'.
			self assert: stream upToEnd equals: '€' ].
	self answer: #[ 65 ] type: 'text/plain;charset=nonsense'.
	self should: [ encoding read: [ self get ] do: [ :stream | stream upToEnd ] ] raise: TextUnknownEncoding.
	self assert: client entity label equals: 'nonsense'.
	self answer: #[ 65 200 ] type: 'image/png'.
	self assert: (encoding read: [ self get ] do: [ :stream | stream next: 10 ]) equals: #[ 65 200 ]
]

{ #category : 'tests' }
TextZnClientEncodingTest >> testReadStrictly [
	"The program can say what stands for the wrong bytes, and read on."

	encoding beStrict.
	self answer: #[ 65 255 66 ] type: 'text/plain;charset=shift_jis'.
	self should: [ encoding read: [ self get ] do: [ :stream | stream upToEnd ] ] raise: TextMalformedBytes.
	self
		assert: (encoding read: [ self get ] do: [ :stream |
					 [ stream upToEnd ]
						 on: TextMalformedBytes
						 do: [ :error | error resume: $? ] ])
		equals: 'A?B'
]

{ #category : 'tests' }
TextZnClientEncodingTest >> testReadThatFailsBeforeItsBlock [
	"The client signals before anybody has read the content. A content that looks like an answer must not become the one of the next request, and any other content must not make the client send the next request twice."

	{
		([
			 client
				 enforceHttpSuccess: true;
				 enforceAcceptContentType: false ] -> ZnHttpUnsuccessful).
		([
			 client
				 enforceHttpSuccess: false;
				 enforceAcceptContentType: true;
				 accept: 'application/json' ] -> ZnUnexpectedContentType) } do: [ :each |
			#( 'nothing' 'HTTP/1.1 200 OK
Content-Type: application/json
Content-Length: 3

OLD' ) do: [ :content |
					each key value.
					response := [
					            self
						            rawResponse: 404
						            headers: #( 'Content-Type: text/plain' )
						            content: (content copyReplaceAll: String lf with: String crlf) ].
					self should: [ encoding read: [ self get ] do: [ :stream | self fail ] ] raise: each value.
					requests := OrderedCollection new.
					response := [ ZnResponse ok: (ZnEntity json: '1') ].
					client url: server localUrl.
					self assert: client post equals: '1'.
					self assert: requests size equals: 1 ] ]
]

{ #category : 'tests' }
TextZnClientEncodingTest >> testReadWhileItArrives [
	"The server waits until the client has the first character."

	| hasRead |
	hasRead := Semaphore new.
	response := [
		            TextRawResponse headers: #( 'Content-Type: text/plain;charset=shift_jis'
			               'Content-Length: 4' ) pieces: {
				            #[ 147 250 150 ].
				            [
					            hasRead waitTimeoutMilliseconds: 5000.
					            #[ 123 ] ] } ].
	self
		assert: (encoding read: [ self get ] do: [ :stream |
					 | first |
					 self assert: stream reason equals: #contentType.
					 first := stream next.
					 hasRead signal.
					 first asString , stream upToEnd ])
		equals: '日本'.
	self assertEncoding: 'Shift_JIS' label: 'shift_jis' reason: #contentType.
	self assertSameConnection
]

{ #category : 'tests' }
TextZnClientEncodingTest >> testReadWithOneShot [
	"Such a client closes the connection after the headers, so Zinc refuses it as a stream. Nothing may be sent before."

	client beOneShot.
	self
		should: [ encoding read: [ self post ] do: [ :stream | stream upToEnd ] ]
		raise: Error
		whoseDescriptionIncludes: 'isOneShot'
		description: 'It cannot stream'.
	self assertEmpty: requests.
	self assert: self post equals: 'done'
]

{ #category : 'tests' }
TextZnClientEncodingTest >> testRedirect [

	self answer: #[ 16r80 ] type: 'text/plain;charset=iso-8859-1'.
	self assert: (client get: server localUrl / 'old') equals: '€'.
	self assert: (encoding read: [ client get: server localUrl / 'old' ] do: [ :stream | stream upToEnd ]) equals: '€'
]

{ #category : 'tests' }
TextZnClientEncodingTest >> testSpeedMeasure [
	"The code behind the page on speed must keep working. It signals an error when a way loses a character."

	| results |
	results := TextZnClientSpeed new
		           size: 100000;
		           runs: 1;
		           run.
	self assert: (results collect: [ :each | each key ]) equals: #( #adapter #whole #stream )
]

{ #category : 'tests' }
TextZnClientEncodingTest >> testTimeout [
	"The server stops in the middle of a character."

	response := [
		            TextRawResponse headers: #( 'Content-Type: text/plain;charset=shift_jis'
			               'Content-Length: 4' ) pieces: {
				            #[ 147 250 150 ].
				            [
					            1500 milliSeconds wait.
					            #[ 123 ] ] } ].
	client timeout: 1.
	self should: [ self get ] raise: ConnectionTimedOut.
	self deny: client isConnected.
	self assert: (self get: #[ 150 123 ] type: 'text/plain;charset=shift_jis') equals: '本'
]

{ #category : 'tests' }
TextZnClientEncodingTest >> testTooLarge [

	client maximumEntitySize: 10.
	self should: [ self get: (ByteArray new: 11 withAll: 65) type: 'text/plain' ] raise: ZnEntityTooLarge.
	self deny: client isConnected.
	self assert: (self get: (ByteArray new: 10 withAll: 65) type: 'text/plain') equals: 'AAAAAAAAAA'
]

{ #category : 'tests' }
TextZnClientEncodingTest >> testTrailers [

	response := [
		            TextRawResponse
			            headers: #( 'Content-Type: text/plain' 'Transfer-Encoding: chunked' )
			            pieces: { (String crlf join: #( '3;name=value' 'abc' '0' 'X-Sum: 7' '' '' )) } ].
	self assert: self get equals: 'abc'.
	self assert: (client response headers at: 'X-Sum') equals: '7'.
	self assertSameConnection
]

{ #category : 'tests' }
TextZnClientEncodingTest >> testTwoClientsReadTheSameBytes [
	"The byte 80 hex is a euro sign for a browser, and a control character for Zinc."

	self assert: (self get: #[ 16r80 ] type: 'text/plain;charset=ISO-8859-1') equals: '€'.
	self assertEncoding: 'windows-1252' label: 'ISO-8859-1' reason: #contentType.
	self assert: self getWithAnotherClient equals: 16r80 asCharacter asString.
	self deny: TextZnEncoder isEnabled
]

{ #category : 'tests' }
TextZnClientEncodingTest >> testUnknownLabel [

	self should: [ self get: #[ 16r80 ] type: 'text/plain;charset=nonsense' ] raise: TextUnknownEncoding.
	self assertEncoding: nil label: 'nonsense' reason: #unknownLabel.
	self assert: client entity bytes equals: #[ 16r80 ].
	self should: [ client contents ] raise: TextUnknownEncoding.
	self assertSameConnection.
	encoding defaultEncoding: 'windows-1252'.
	self assert: (self get: #[ 16r80 ] type: 'text/plain;charset=nonsense') equals: '€'.
	self assertEncoding: 'windows-1252' label: 'nonsense' reason: #default
]

{ #category : 'tests' }
TextZnClientEncodingTest >> testUntilTheServerCloses [

	response := [
		            (TextRawResponse headers: #( 'Content-Type: text/plain;charset=euc-kr' 'Connection: close' ) pieces: {
					             #[ 199 ].
					             #[ 209 177 219 ] })
			            setConnectionClose;
			            yourself ].
	self assert: self get equals: '한글'.
	self assert: (encoding read: [ self get ] do: [ :stream | stream upToEnd ]) equals: '한글'.
	self deny: client isConnected
]

{ #category : 'tests' }
TextZnClientEncodingTest >> testWrite [

	encoding encoding: 'sjis'.
	client contents: '日本'.
	self assert: self post equals: 'done'.
	self assertSent: #[ 147 250 150 123 ] type: 'text/plain;charset=shift_jis'.
	self assert: requests last headers contentLength equals: 4.
	encoding encoding: nil.
	client contents: 'é'.
	self post.
	self assertSent: #[ 16rC3 16rA9 ] type: 'text/plain;charset=utf-8'
]

{ #category : 'tests' }
TextZnClientEncodingTest >> testWriteACharacterThatIsNotThere [
	"The error comes before the request."

	encoding encoding: 'iso-8859-2'.
	self
		should: [
				client contents: '日'.
				self post ]
		raise: TextUnencodableCharacter.
	self assertEmpty: requests.
	encoding beForHTML.
	client contents: '日'.
	self post.
	self assertSent: '&#26085;' asByteArray type: 'text/plain;charset=iso-8859-2'
]

{ #category : 'tests' }
TextZnClientEncodingTest >> testWriteAForm [
	"Zinc writes the fields of its own forms in UTF-8, so a program encodes them. The server of Zinc refuses such a form, so nothing is sent here."

	encoding writeEncoding: 'shift_jis'.
	client
		contents: 'name=' , ((TextPercentEncoder formIn: encoding outputEncoding) encode: '日本 語');
		contentType: 'application/x-www-form-urlencoded'.
	self assert: client request entity bytes asString equals: 'name=%93%FA%96%7B+%8C%EA'.
	self assert: client request entity contentType printString equals: 'application/x-www-form-urlencoded;charset=shift_jis'
]

{ #category : 'tests' }
TextZnClientEncodingTest >> testWriteAnAnswer [
	"The bytes of a stream are there once, and those of a text only when they were kept. The error says which case it is."

	self get: #[ 65 66 ] type: 'text/plain'.
	self
		should: [ client entity writeOn: (WriteStream on: ByteArray new) ]
		raise: Error
		whoseDescriptionIncludes: 'keepBytes'
		description: 'The bytes were not kept'.
	encoding read: [ self get ] do: [ :stream |
			stream next.
			self
				should: [ client entity writeOn: (WriteStream on: ByteArray new) ]
				raise: Error
				whoseDescriptionIncludes: 'as a stream'
				description: 'The first byte would be missing' ].
	encoding keepBytes.
	self get.
	self assert: (ByteArray streamContents: [ :out | client entity writeOn: out ]) equals: #[ 65 66 ]
]

{ #category : 'tests' }
TextZnClientEncodingTest >> testWriteBytes [

	client contents: #[ 1 128 ].
	self post.
	self assertSent: #[ 1 128 ] type: 'application/octet-stream'
]

{ #category : 'tests' }
TextZnClientEncodingTest >> testWriteEndsTheTextOnce [

	| bytes |
	bytes := #[ 27 36 66 70 124 75 92 27 40 66 ].
	encoding writeEncoding: 'iso-2022-jp'.
	client contents: '日本'.
	self post.
	self assertSent: bytes type: 'text/plain;charset=iso-2022-jp'.
	encoding write: '日本' readStream type: 'text/plain' during: [ self post ].
	self assertSent: bytes type: 'text/plain;charset=iso-2022-jp'
]

{ #category : 'tests' }
TextZnClientEncodingTest >> testWriteInTheEncodingOfTheType [

	client
		contents: '€';
		contentType: 'text/csv; charset="ISO-8859-1"'.
	self post.
	self assertSent: #[ 16r80 ] type: 'text/csv;charset=ISO-8859-1'.
	client
		contents: '€';
		contentType: 'text/csv;charset=utf-16'.
	self post.
	self assertSent: #[ 16rE2 16r82 16rAC ] type: 'text/csv;charset=utf-8'.
	self
		should: [
				client
					contents: 'a';
					contentType: 'text/csv;charset=nonsense' ]
		raise: TextUnknownEncoding
]

{ #category : 'tests' }
TextZnClientEncodingTest >> testWriteStream [
	"The request after it is an ordinary one again."

	| text |
	text := String streamContents: [ :out | 20000 timesRepeat: [ out nextPutAll: '한글 ' ] ].
	encoding encoding: 'euc-kr'.
	self assert: (encoding write: text readStream type: 'text/csv' during: [ self post ]) equals: 'done'.
	self assertSent: ((TextEncoding named: 'euc-kr') encode: text) type: 'text/csv;charset=euc-kr'.
	self assert: (requests last headers at: 'Transfer-Encoding') equals: 'chunked'.
	self get.
	self deny: (requests last headers includesKey: 'Transfer-Encoding').
	encoding write: '' readStream type: 'application/x-lines' during: [ self post ].
	self assert: requests last entity equals: nil.
	client contents: '한'.
	self post.
	self assertSent: #[ 199 209 ] type: 'text/plain;charset=euc-kr'.
	self assert: requests last headers contentLength equals: 2
]

{ #category : 'tests' }
TextZnClientEncodingTest >> testWriteStreamOnce [
	"The server sends the client to another address, with the same content. The stream has no text left then."

	response := [
		            (ZnResponse redirect: 'new')
			            statusLine: (ZnStatusLine code: 307);
			            yourself ].
	self
		should: [
				encoding write: 'text' readStream type: 'text/plain' during: [
						client
							url: server localUrl;
							post ] ]
		raise: Error
		whoseDescriptionIncludes: 'sent already'
		description: 'The text went to the second address'.
	self assert: requests size equals: 1
]

{ #category : 'tests' }
TextZnClientEncodingTest >> testWriteStreamThatFails [
	"The server must not take the first half for the whole text."

	| text |
	text := String streamContents: [ :out |
			        20000 timesRepeat: [ out nextPut: $a ].
			        out nextPutAll: 'éb' ].
	encoding encoding: 'iso-8859-5'.
	self should: [ encoding write: text readStream type: 'text/plain' during: [ self post ] ] raise: TextUnencodableCharacter.
	self deny: client isConnected.
	self assertEmpty: requests.
	self assert: self post equals: 'done'
]

{ #category : 'tests' }
TextZnClientEncodingTest >> testWriteStreamThatFailsAtOnce [
	"The headers are not sent yet. The program must have the error of the text, and not one of the connection."

	encoding encoding: 'iso-8859-5'.
	self should: [ encoding write: 'é' readStream type: 'text/plain' during: [ self post ] ] raise: TextUnencodableCharacter.
	client close.
	self assertEmpty: requests.
	self assert: self post equals: 'done'
]

{ #category : 'tests' }
TextZnClientEncodingTest >> testWriteStreamThenGet [
	"These redirects turn the request into a GET without content. The header must not announce chunks then, because the server would wait for them."

	client timeout: 2.
	#( 301 302 303 ) do: [ :code |
			requests := OrderedCollection new.
			response := [
				            requests size = 1
					            ifTrue: [
							            (ZnResponse redirect: 'new')
								            statusLine: (ZnStatusLine code: code);
								            yourself ]
					            ifFalse: [ ZnResponse ok: (ZnEntity text: 'done') ] ].
			self
				assert: (encoding write: 'text' readStream type: 'text/plain' during: [
							 client
								 url: server localUrl;
								 post ])
				equals: 'done'.
			self assert: (requests collect: [ :each | each method ]) asArray equals: #( #POST #GET ).
			self assert: requests first entity bytes equals: 'text' asByteArray.
			self deny: (requests last headers includesKey: 'Transfer-Encoding').
			self deny: (requests last headers includesKey: 'Content-Type') ]
]

{ #category : 'tests' }
TextZnClientEncodingTest >> testWrongBytes [

	self assert: (self get: #[ 65 147 ] type: 'text/plain;charset=shift_jis') equals: 'A�'.
	self assert: client entity bytes equals: nil.
	encoding
		beStrict;
		keepBytes.
	self
		should: [ self get: #[ 65 147 ] type: 'text/plain;charset=shift_jis' ]
		raise: TextMalformedBytes
		withExceptionDo: [ :error | self assert: error offset -> error bytes equals: 1 -> #[ 147 ] ].
	self assertEncoding: 'Shift_JIS' label: 'shift_jis' reason: #contentType.
	self assert: client entity bytes equals: #[ 65 147 ].
	self should: [ client contents ] raise: TextMalformedBytes.
	self assert: requests size equals: 2.
	self assertSameConnection
]

{ #category : 'tests' }
TextZnClientEncodingTest >> testWrongChunks [

	{
		('zz' , String crlf , 'abc').
		(String crlf , 'abc').
		('3' , String crlf , 'abcd' , String crlf) } do: [ :each |
			self
				should: [ self getHeaders: #( 'Content-Type: text/plain' 'Transfer-Encoding: chunked' ) pieces: { each } ]
				raise: ZnParseError.
			self deny: client isConnected ]
]
