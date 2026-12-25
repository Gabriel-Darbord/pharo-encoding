"
I am the text that the tables of Encoding-Detection are made from: articles of Wikipedia in many languages, as they were on 1 November 2023.

They come from the dataset `wikimedia/wikipedia` of Hugging Face, under the licences CC BY-SA 3.0 and GFDL. I ask its server for rows, take the start of each long article, and keep one file for each language in my directory. The articles are not in the repository.

```smalltalk
(TextTrainingCorpus on: 'training' asFileReference) download
```

I ask for the same rows each time. The file `data/detection/training.tsv` of the repository has the size and the SHA-256 of each file, so #check says whether two machines have the same text.

I cut the articles in three parts that share none: `#training` for the tables, `#design` to compare designs, and `#calibration` for the confidence.
"
Class {
	#name : 'TextTrainingCorpus',
	#superclass : 'Object',
	#instVars : [
		'directory'
	],
	#category : 'Encoding-Detection-Generator-Tables',
	#package : 'Encoding-Detection-Generator',
	#tag : 'Tables'
}

{ #category : 'accessing' }
TextTrainingCorpus class >> languages [
	"Answer the languages, by their code in ISO 639-1. Those from Arabic to Vietnamese have an encoding of one byte."

	^ #( 'ar' 'be' 'bg' 'br' 'ca' 'cs' 'cy' 'da' 'de' 'el' 'en' 'eo' 'es' 'et' 'fa' 'fi' 'fr' 'ga' 'gd' 'he' 'hr' 'hu' 'id' 'is' 'it'
	     'lt' 'lv' 'mk' 'ms' 'mt' 'nl' 'no' 'pl' 'pt' 'ro' 'ru' 'sk' 'sl' 'sq' 'sr' 'sv' 'th' 'tr' 'uk' 'vi' 'ja' 'ko' 'zh' )
]

{ #category : 'instance creation' }
TextTrainingCorpus class >> on: aDirectory [

	^ self new
		  directory: aDirectory;
		  yourself
]

{ #category : 'accessing' }
TextTrainingCorpus class >> separator [
	"Answer the character between two articles in a file. No article has it."

	^ Character newPage
]

{ #category : 'checking' }
TextTrainingCorpus >> check: aFileReference [
	"Signal an error when a file is not the one that the tables were made from."

	| expected |
	expected := aFileReference contents lines.
	self fingerprints lines with: expected do: [ :line :expectedLine |
			line = expectedLine ifFalse: [
					self error: ('Another training text than {1}: {2}' format: {
								 expectedLine.
								 line }) ] ]
]

{ #category : 'accessing' }
TextTrainingCorpus >> directory: aFileReference [

	directory := aFileReference
]

{ #category : 'downloading' }
TextTrainingCorpus >> download [
	"Fetch the languages that I do not have yet."

	directory ensureCreateDirectory.
	self class languages do: [ :each | (self fileOf: each) exists ifFalse: [ self download: each ] ]
]

{ #category : 'downloading' }
TextTrainingCorpus >> download: aLanguage [
	"The rows are in the order of the age of the articles. The steps of the golden ratio spread the requests over all of them, however many there are."

	| texts size request total |
	texts := OrderedCollection new.
	size := request := 0.
	total := (self rowsOf: aLanguage from: 0 size: 1) at: 'num_rows_total'.
	[ size < (self sizeOf: aLanguage) and: [ request < 150 ] ] whileTrue: [
			| offset |
			request := request + 1.
			offset := request * 6180339887 \\ 10000000000 * (total - 100) // 10000000000.
			((self rowsOf: aLanguage from: offset size: 100) at: 'rows') do: [ :each |
					| text |
					text := (each at: 'row') at: 'text'.
					text size >= 400 ifTrue: [
							text := text first: (text size min: 2000).
							size := size + text size.
							texts add: (text copyReplaceAll: self class separator asString with: ' ') ] ] ].
	(self fileOf: aLanguage) binaryWriteStreamDo: [ :stream |
		stream nextPutAll: (self class separator asString join: texts) utf8Encoded ]
]

{ #category : 'accessing' }
TextTrainingCorpus >> encodingsOf: aLanguage [
	"Answer the encodings of one byte that have the letters of a language. Leave windows-1258 to Vietnamese: programs wrote the other languages in windows-1252, which has the same bytes for most letters."

	| text |
	text := ' ' join: (self textsIn: aLanguage for: #calibration).
	^ TextLanguageModelBuilder singleByteEncodings select: [ :each |
		  (each name ~= 'windows-1258' or: [ aLanguage = 'vi' ]) and: [ (TextLegacyForm for: each) covers: text ] ]
]

{ #category : 'accessing' }
TextTrainingCorpus >> fileOf: aLanguage [

	^ directory / (aLanguage , '.txt')
]

{ #category : 'checking' }
TextTrainingCorpus >> fingerprints [
	"Answer a line for each file: the language, the number of bytes, and the SHA-256 of the bytes."

	^ String streamContents: [ :stream |
			  self class languages do: [ :each |
					  | bytes |
					  bytes := (self fileOf: each) binaryReadStreamDo: [ :file | file upToEnd ].
					  stream
						  nextPutAll: each;
						  tab;
						  print: bytes size;
						  tab;
						  nextPutAll: (SHA256 hashMessage: bytes) hex;
						  lf ] ]
]

{ #category : 'downloading' }
TextTrainingCorpus >> rowsOf: aLanguage from: offset size: count [
	"Answer what the server says. It refuses many requests in a short time: wait, then ask again."

	| url |
	url := 'https://datasets-server.huggingface.co/rows?dataset=wikimedia%2Fwikipedia&config=20231101.{1}&split=train&offset={2}&length={3}'
		       format: {
				       aLanguage.
				       offset.
				       count }.
	1 to: 10 do: [ :attempt |
			| answer |
			answer := ZnClient new
				          timeout: 60;
				          enforceHttpSuccess: true;
				          ifFail: [ nil ];
				          get: url.
			answer ifNotNil: [ ^ STONJSON fromString: answer ].
			(Delay forSeconds: 10 * attempt) wait ].
	^ self error: 'No answer from ' , url
]

{ #category : 'accessing' }
TextTrainingCorpus >> singleByteLanguages [
	"Answer the languages that an encoding of one byte has."

	^ self class languages copyWithoutAll: #( 'ja' 'ko' 'zh' )
]

{ #category : 'accessing' }
TextTrainingCorpus >> sizeOf: aLanguage [
	"Answer how many characters to keep. Chinese, Japanese and Korean have thousands of characters to count."

	^ (#( 'ja' 'ko' 'zh' ) includes: aLanguage)
		  ifTrue: [ 6000000 ]
		  ifFalse: [ 1500000 ]
]

{ #category : 'accessing' }
TextTrainingCorpus >> textsIn: aLanguage [
	"Answer the articles of a language."

	^ (self fileOf: aLanguage) contents splitOn: self class separator
]

{ #category : 'accessing' }
TextTrainingCorpus >> textsIn: aLanguage for: aPart [
	"Answer the articles of a part: #training has eight of ten, #design and #calibration one each."

	| texts |
	texts := self textsIn: aLanguage.
	^ (1 to: texts size)
		  select: [ :index | (#( #design #calibration ) at: index \\ 10 + 1 ifAbsent: [ #training ]) = aPart ]
		  thenCollect: [ :index | texts at: index ]
]
