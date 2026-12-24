"
I test the search for the encoding of some bytes. #testPagesOfHTML5Lib runs the pages of the html5lib-tests project, which `data/html5lib` keeps.
"
Class {
	#name : 'TextEncodingSnifferTest',
	#superclass : 'TestCase',
	#category : 'Encoding-Tests-Tests',
	#package : 'Encoding-Tests',
	#tag : 'Tests'
}

{ #category : 'private' }
TextEncodingSnifferTest >> assert: aString finds: aName [

	self
		assert: aString
		type: nil
		finds: aName
		from: (aName ifNotNil: [ #meta ])
]

{ #category : 'private' }
TextEncodingSnifferTest >> assert: aStringOrBytes type: aType finds: aName from: anOrigin [

	| sniffer |
	sniffer := TextEncodingSniffer bytes: aStringOrBytes asByteArray contentType: aType.
	self
		assert: aStringOrBytes asString -> (sniffer encoding ifNotNil: [ :each | each name ])
		equals: aStringOrBytes asString -> aName.
	self assert: sniffer origin equals: anOrigin
]

{ #category : 'private' }
TextEncodingSnifferTest >> pagesIn: aFileName [
	"Answer the bytes of each page, with the name of its encoding."

	| bytes marker ending |
	bytes := TextEncodingFiles directory / 'data' / 'html5lib' / aFileName binaryReadStreamDo: [ :in | in upToEnd ].
	marker := '#data' asByteArray copyWith: 10.
	ending := #[ 10 ] , '#encoding' asByteArray copyWith: 10.
	^ Array streamContents: [ :out |
			  | start |
			  start := 1.
			  [ (start := bytes indexOfSubCollection: marker startingAt: start) > 0 ] whileTrue: [
					  | end |
					  start := start + marker size.
					  end := bytes indexOfSubCollection: ending startingAt: start - 1.
					  out nextPut:
						  (bytes copyFrom: start to: end - 1) -> ((bytes copyFrom: end + ending size to: bytes size) copyUpTo: 10) asString ] ]
]

{ #category : 'tests' }
TextEncodingSnifferTest >> testByteOrderMarkIsFirst [

	self
		assert: #[ 16rEF 16rBB 16rBF 65 ]
		type: 'text/html;charset=big5'
		finds: 'UTF-8'
		from: #byteOrderMark.
	self
		assert: #[ 16rFF 16rFE ]
		type: nil
		finds: 'UTF-16LE'
		from: #byteOrderMark.
	self
		assert: #[ 16rFE 16rFF 0 ]
		type: 'text/plain'
		finds: 'UTF-16BE'
		from: #byteOrderMark
]

{ #category : 'tests' }
TextEncodingSnifferTest >> testContentType [

	{
		('text/html;charset=gbk' -> 'GBK').
		('text/html ; CHARSET = gbk' -> nil).
		('text/html; Charset=GB2312 ; x=y' -> 'GBK').
		('text/html;x="a;charset=big5";charset=gbk' -> 'GBK').
		('text/html;charset=gbk;charset=big5' -> 'GBK').
		('text/html;charset="g\bk"' -> 'GBK').
		('text/html;charset="gbk' -> 'GBK').
		('text/html;charset=;charset=gbk' -> 'GBK').
		('text/html;charset;charset=gbk' -> 'GBK').
		('text/html;charset=''gbk''' -> nil).
		('text/html' -> nil).
		('charset=gbk' -> nil).
		('text/;charset=gbk' -> nil).
		('' -> nil) } do: [ :each |
		self assert: each key -> ((TextEncodingSniffer encodingInContentType: each key) ifNotNil: [ :found | found name ]) equals: each ]
]

{ #category : 'tests' }
TextEncodingSnifferTest >> testEncodingsThatAPageCannotName [
	"The page is readable as ASCII, so it is not in UTF-16."

	self assert: '<meta charset=utf-16>' finds: 'UTF-8'.
	self assert: '<meta charset=utf-16be>' finds: 'UTF-8'.
	self assert: '<meta charset=x-user-defined>' finds: 'windows-1252'.
	self assert: '<meta charset=iso-2022-kr>' finds: 'replacement'
]

{ #category : 'tests' }
TextEncodingSnifferTest >> testHeaderIsBeforeThePage [

	self
		assert: '<meta charset=euc-kr>'
		type: 'text/html; charset="Big5"'
		finds: 'Big5'
		from: #contentType.
	self
		assert: '<meta charset=euc-kr>'
		type: 'text/html; charset=unknown'
		finds: 'EUC-KR'
		from: #meta.
	self
		assert: '<meta charset=euc-kr>'
		type: 'text/plain'
		finds: nil
		from: nil
]

{ #category : 'tests' }
TextEncodingSnifferTest >> testMeta [

	self assert: '<META	CharSet = "Shift_JIS" >' finds: 'Shift_JIS'.
	self assert: '<!doctype html><!-- <meta charset=big5> --><title>a</title><meta/charset=gbk>' finds: 'GBK'.
	self assert: '<!--><meta charset=gbk>-->' finds: 'GBK'.
	self assert: '<a title="<meta charset=big5>"><meta charset=gbk>' finds: 'GBK'.
	self assert: '<meta charset=unknown><meta charset=gbk>' finds: 'GBK'.
	self assert: '<meta charset=gbk charset=big5>' finds: 'GBK'.
	self assert: '<metacharset=gbk>' finds: nil.
	self assert: '<meta charset=gbk' finds: nil
]

{ #category : 'tests' }
TextEncodingSnifferTest >> testMetaWithContent [

	self assert: '<meta http-equiv=Content-Type content="text/html; charset=gbk">' finds: 'GBK'.
	self assert: '<meta content="text/html; charset=gbk" http-equiv=Content-Type>' finds: 'GBK'.
	self assert: '<meta content="text/html; charset=gbk">' finds: nil.
	self assert: '<meta http-equiv=refresh content="text/html; charset=gbk">' finds: nil.
	self assert: '<meta http-equiv=content-type content="charset charset = ''gbk''">' finds: 'GBK'.
	self assert: '<meta http-equiv=content-type content="charset=''gbk">' finds: nil.
	self assert: '<meta http-equiv=content-type content="charset=gbk" charset=unknown>' finds: nil.
	self assert: '<meta http-equiv=content-type charset=big5 content="charset=gbk">' finds: 'Big5'
]

{ #category : 'tests' }
TextEncodingSnifferTest >> testOnlyTheFirst1024Bytes [

	self assert: (String new: 1024 - 18 withAll: $ ) , '<meta charset=gbk>' finds: 'GBK'.
	self assert: (String new: 1025 - 18 withAll: $ ) , '<meta charset=gbk>' finds: nil
]

{ #category : 'tests' }
TextEncodingSnifferTest >> testPagesOfHTML5Lib [
	"The files name windows-1252 for a page that says nothing. They are about the search itself, not about where it stops: one page has its element after more than 1024 bytes."

	| pages |
	pages := #( 'tests1.dat' 'tests2.dat' 'test-yahoo-jp.dat' ) flatCollect: [ :each | self pagesIn: each ].
	self assert: pages size equals: 82.
	pages do: [ :page |
			| encoding |
			encoding := (TextEncoding markedIn: page key) ifNil: [ (TextHTMLPrescan on: page key) encodingInMarkup ].
			encoding ifNil: [ encoding :=  TextEncoding named: 'windows-1252' ].
			self assert: page key asString -> encoding equals: page key asString -> (TextEncoding named: page value) ]
]

{ #category : 'tests' }
TextEncodingSnifferTest >> testXMLDeclaration [

	{
		('<?xml version="1.0" encoding="euc-jp"?>' -> 'EUC-JP').
		('<?xml encoding = ''euc-jp''>' -> 'EUC-JP').
		('<?xml encoding="utf-16"?>' -> 'UTF-8').
		('<?xml encoding="euc-jp ?>' -> nil).
		('<?xml encoding=" euc-jp"?>' -> nil).
		('<?xml encoding=euc-jp?>' -> nil).
		('<?xml version="1.0"?>encoding="euc-jp"' -> nil).
		(' <?xml encoding="euc-jp"?>' -> nil).
		('<?xml encoding="euc-jp"' -> nil) } do: [ :each |
			self
				assert: each key
				type: nil
				finds: each value
				from: (each value ifNotNil: [ #xmlDeclaration ]) ].
	self assert: '<?xml encoding="euc-jp"?><meta charset=gbk>' finds: 'GBK'.
	self assert: #[ 16r3C 0 16r3F 0 16r78 0 ] finds: 'UTF-16LE'.
	self assert: #[ 0 16r3C 0 16r3F 0 16r78 ] finds: 'UTF-16BE'
]
