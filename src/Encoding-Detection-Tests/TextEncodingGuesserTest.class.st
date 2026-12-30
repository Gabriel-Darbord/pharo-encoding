Class {
	#name : 'TextEncodingGuesserTest',
	#superclass : 'TestCase',
	#category : 'Encoding-Detection-Tests',
	#package : 'Encoding-Detection-Tests'
}

{ #category : 'asserting' }
TextEncodingGuesserTest >> assert: aString in: aName language: aLanguage [
	"The guess must read the same text. Its encoding can be another one that reads it too."

	| guess bytes |
	bytes := (TextEncoding named: aName) encode: aString.
	guess := TextEncodingGuesser guess: bytes.
	self assert: aName -> (guess encoding decode: bytes) equals: aName -> aString.
	self assert: (guess best encodings includes: (TextEncoding named: aName)).
	self assert: aName -> guess language equals: aName -> aLanguage
]

{ #category : 'asserting' }
TextEncodingGuesserTest >> assertDecoded: aString in: aName [
	"The guesser must be sure enough to read the text, and read the same one."

	self assert: aName -> (TextEncodingGuesser new decode: ((TextEncoding named: aName) encode: aString)) equals: aName -> aString
]

{ #category : 'tests - rows' }
TextEncodingGuesserTest >> assertRow: aString in: aName [
	"The same text must be read with all encodings, and with those of the standard only."

	| bytes standard |
	self assertDecoded: aString in: aName.
	bytes := (TextEncoding named: aName) encode: aString.
	standard := TextEncodingGuesser new
		            encodings: (TextEncoding all collect: [ :each | each name ]);
		            yourself.
	self assert: aName -> (standard decode: bytes) equals: aName -> aString
]

{ #category : 'private' }
TextEncodingGuesserTest >> longEnglishText [
	"Answer a text whose only characters above ASCII are quotes, dashes and dots. They stand beside many different letters, as in a book."

	| words |
	words := 'the old man went down to river and asked for his boat but nobody there knew where it was yesterday evening when Mary James Anna Peter Tom had left with children quickly after lunch'
		         substrings.
	^ String streamContents: [ :stream |
			  words withIndexDo: [ :first :index |
					  | second third |
					  second := words atWrap: index * 7.
					  third := words atWrap: index * 11.
					  stream nextPutAll:
						  ('“{4} {1} {2},” said {3}. “Isn’t that {2}’s {3}?” The {1}—{2} and {3}—was ‘{1}’; they’ll say “{3}!” {2}… ' format: {
								   first.
								   second.
								   third.
								   first capitalized }) ] ]
]

{ #category : 'tests' }
TextEncodingGuesserTest >> testCandidatesAreRanked [

	| guess confidences |
	guess := TextEncodingGuesser guess: #[ 200 224 ].
	confidences := guess candidates collect: [ :each | each confidence ].
	self assert: confidences size > 1.
	self assert: confidences equals: confidences sorted reversed.
	self assert: confidences sum + guess otherConfidence <= 1.0001
]

{ #category : 'tests' }
TextEncodingGuesserTest >> testDataIsNotText [
	"The bytes start a picture in PNG."

	self
		should: [ TextEncodingGuesser new decode: (ByteArray readHexFrom: '89504E470D0A1A0A0000000D4948445200000001000000010802') ]
		raise: TextEncodingNotGuessed
]

{ #category : 'tests' }
TextEncodingGuesserTest >> testDecode [

	self assert: (TextEncodingGuesser new decode: #[ 147 250 150 123 140 234 130 197 130 183 ]) equals: '日本語です'.
	[
		TextEncodingGuesser new decode: #[ 0 0 0 72 0 0 0 105 ].
		self fail ]
		on: TextEncodingNotGuessed
		do: [ :error |
				self assert: error guess otherEncodingName equals: 'UTF-32BE'.
				self assert: (error messageText includesSubstring: 'UTF-32BE') ]
]

{ #category : 'tests' }
TextEncodingGuesserTest >> testDecodeWithControlCharacter [

	| text |
	text := 'the last record of the file ends with a nul' , (String with: Character null).
	self assert: (TextEncodingGuesser new decode: text asByteArray) equals: text
]

{ #category : 'tests' }
TextEncodingGuesserTest >> testEncodingsAsALimit [

	| bytes guess |
	bytes := (TextEncoding named: 'windows-1251') encode: 'Съешь же ещё этих мягких булок.'.
	guess := (TextEncodingGuesser new
		          encodings: #( 'koi8-r' 'iso-8859-5' );
		          yourself) guess: bytes.
	self assertCollection: #( 'KOI8-R' 'ISO-8859-5' ) includesAll: (guess candidates collect: [ :each | each encoding name ]).
	self assert: guess otherConfidence equals: 0
]

{ #category : 'tests' }
TextEncodingGuesserTest >> testFile [

	| file text |
	text := 'Příliš žluťoučký kůň
			 úpěl ďábelské ódy.' withInternalLineEndings.
	file := FileSystem memory / 'old.txt'.
	file binaryWriteStreamDo: [ :stream | stream nextPutAll: ((TextEncoding named: 'windows-1250') encode: text) ].
	self assert: (TextEncodingGuesser new guessFile: file) encoding name equals: 'windows-1250'.
	self assert: (TextEncodingGuesser new contentsOfFile: file) equals: text.
	self assert: (TextEncodingGuesser new file: file readStreamDo: [ :stream | stream nextLine ]) equals: text lines first
]

{ #category : 'tests' }
TextEncodingGuesserTest >> testForeignTextInAnEnglishPage [
	"A page in any language can have much English around its text. This must not make the encoding unknown."

	| english |
	english := self longEnglishText select: [ :each | each asInteger < 128 ].
	{
		('windows-1254' -> 'Şirketimiz müşterilerine iyi hizmet için çalışıyor.').
		('windows-1252' -> 'Schöne Grüße aus Köln. Wir hören für die nächsten Tage über das Wetter: später größere Schauer.').
		('windows-1252' -> 'Não há informações sobre a situação. As inscrições estão abertas até amanhã.') } do: [ :each |
		self assertDecoded: english , each value in: each key ]
]

{ #category : 'tests' }
TextEncodingGuesserTest >> testGBKAsALimit [
	"GBK and gb18030 read the same text. The answer is the one that was asked for."

	| bytes |
	bytes := (TextEncoding named: 'gbk') encode: '中文网页的编码是一个很常见的问题，我们需要知道文件的编码'.
	#( #( 'gbk' ) #( 'gb2312' ) #( 'gbk' 'windows-1251' ) #( 'gbk' 'windows-1252' ) #( 'gbk' 'big5' ) #( 'gb2312' 'big5' ) ) do: [
			:labels |
			| guess |
			guess := (TextEncodingGuesser new
				          encodings: labels;
				          yourself) guess: bytes.
			self assert: labels -> guess encoding name equals: labels -> 'GBK' ].
	self
		assert: ((TextEncodingGuesser new
				  encodings: #( 'gb18030' 'big5' );
				  yourself) guess: bytes) encoding name
		equals: 'gb18030'
]

{ #category : 'tests' }
TextEncodingGuesserTest >> testLanguagesAsALimit [

	| guess |
	guess := (TextEncodingGuesser new
		          languages: #( 'pl' );
		          yourself) guess: #[ 191 243 179 119 ].
	self assert: guess encoding name equals: 'windows-1250'.
	self assert: guess language equals: 'pl'
]

{ #category : 'tests' }
TextEncodingGuesserTest >> testLargeInputIsNotReadToTheEnd [

	| text bytes guess |
	text := 'Съешь же ещё этих мягких французских булок. '.
	bytes := (TextEncoding named: 'windows-1251') encode:
		         (String streamContents: [ :stream | 30000 timesRepeat: [ stream nextPutAll: text ] ]).
	guess := TextEncodingGuesser guess: bytes.
	self assert: guess encoding name equals: 'windows-1251'.
	self deny: guess isWhole.
	self assert: guess bytesRead < bytes size
]

{ #category : 'tests - rows' }
TextEncodingGuesserTest >> testLeadersOfATableOfContents [

	self
		assertRow:
		(String crlf join: #( 'Sommaire' 'Présentation ·········· 1' 'Résumé ·········· 12' 'Évaluation des élèves ·········· 20' ))
		in: 'windows-1252'.
	self assertRow: (String crlf join: #( 'Inhalt' 'Einführung ·········· 1' 'Schlüsselwörter ·········· 12' )) in: 'windows-1252'.
	self assertRow: (String crlf join: #( 'Spis treści' 'Wstęp ·········· 1' 'Część druga ·········· 12' )) in: 'windows-1250'
]

{ #category : 'tests - rows' }
TextEncodingGuesserTest >> testLeadersWithSpaces [

	self assertRow: (String crlf join: #( 'Inhalt' 'Einführung · · · · · · 1' 'Schlüssel · · · · · · 12' )) in: 'windows-1252'
]

{ #category : 'tests - rows' }
TextEncodingGuesserTest >> testListsWithSigns [
	"A sign before each line stands between spaces, as a word of one letter does. The byte of · is the Russian word и in IBM855."

	| items |
	items := #( 'two bottles of milk' 'a loaf of bread' 'six eggs' 'some butter' 'a bag of flour' 'four apples' ).
	'·•–»§°©' do: [ :sign |
			self
				assertRow:
				(String crlf join: #( 'Shopping list:' ) , (items collect: [ :each | (String with: sign with: Character space) , each ]))
				in: 'windows-1252' ].
	self
		assertRow: (String crlf join: #( 'Zakupy:' '· dwie butelki mleka' '· świeży chleb' '· sześć jajek' '· masło' ))
		in: 'windows-1250'
]

{ #category : 'tests' }
TextEncodingGuesserTest >> testLongEnglishTextWithForeignWords [
	"The tables know č in English from names, and hardly è. In a file, è is the usual one."

	self
		assertDecoded:
		self longEnglishText , 'Hélène and Adèle had a crêpe with “crème brûlée” à la carte. Hélène’s encyclopædia is Cæsar’s.'
		in: 'windows-1252'
]

{ #category : 'tests' }
TextEncodingGuesserTest >> testLongEnglishTextWithSigns [
	"The signs of a long text must not look like an unknown encoding, nor like Japanese."

	| text |
	text := self longEnglishText.
	#( 'windows-1252' 'macintosh' ) do: [ :name |
		#( 500 2000 5000 ) do: [ :size | self assertDecoded: (text first: (size min: text size)) in: name ] ]
]

{ #category : 'tests' }
TextEncodingGuesserTest >> testMinimumConfidence [
	"Two letters alone can be Arabic, Russian or Greek."

	| guesser guess bytes |
	bytes := #[ 202 32 207 ].
	guesser := TextEncodingGuesser new.
	guess := guesser guess: bytes.
	self assert: guess encoding isNotNil.
	self assert: guess confidence < guesser minimumConfidence.
	[
		guesser decode: bytes.
		self fail ]
		on: TextEncodingNotGuessed
		do: [ :error |
				self assert: error guess encoding equals: guess encoding.
				self assert: (error messageText includesSubstring: guess encoding name) ].
	guesser minimumConfidence: 0.
	self assert: (guesser decode: bytes) equals: (guess encoding decode: bytes)
]

{ #category : 'tests' }
TextEncodingGuesserTest >> testMinimumConfidenceOfFile [

	| file |
	file := FileSystem memory / 'old.txt'.
	file binaryWriteStreamDo: [ :stream | stream nextPutAll: #[ 202 32 207 ] ].
	self should: [ TextEncodingGuesser new contentsOfFile: file ] raise: TextEncodingNotGuessed.
	self should: [ TextEncodingGuesser new file: file readStreamDo: [ :stream | stream upToEnd ] ] raise: TextEncodingNotGuessed
]

{ #category : 'tests' }
TextEncodingGuesserTest >> testOneByte [

	#( #( 'Le garçon a mangé une pêche près de la forêt.' 'windows-1252' 'fr' )
	   #( 'Le garçon a mangé une pêche près de la forêt.' 'macintosh' 'fr' )
	   #( 'Die Mädchen hörten schöne Lieder über große Städte.' 'windows-1252' 'de' )
	   #( 'Příliš žluťoučký kůň úpěl ďábelské ódy.' 'windows-1250' 'cs' )
	   #( 'Příliš žluťoučký kůň úpěl ďábelské ódy.' 'iso-8859-2' 'cs' )
	   #( 'Zażółć gęślą jaźń, a potem idź na spacer do lasu.' 'windows-1250' 'pl' )
	   #( 'Съешь же ещё этих мягких французских булок.' 'windows-1251' 'ru' )
	   #( 'Съешь же ещё этих мягких французских булок.' 'koi8-r' 'ru' )
	   #( 'Съешь же ещё этих мягких французских булок.' 'ibm866' 'ru' )
	   #( 'Съешь же ещё этих мягких французских булок.' 'x-mac-cyrillic' 'ru' )
	   #( 'Съешь же ещё этих мягких французских булок.' 'iso-8859-5' 'ru' )
	   #( 'Η γρήγορη αλεπού πηδάει πάνω από το σκυλί.' 'windows-1253' 'el' )
	   #( 'דג סקרן שט בים מאוכזב ולפתע מצא חברה.' 'windows-1255' 'he' )
	   #( 'أهلا وسهلا بكم في هذه المدينة القديمة.' 'windows-1256' 'ar' )
	   #( 'สวัสดีครับ วันนี้อากาศดีมาก' 'windows-874' 'th' ) #( 'Pijamalı hasta yağız şoföre çabucak güvendi.'
	      'windows-1254' 'tr' ) #( 'Įlinkdama fechtuotojo špaga sublykčiojusi pragręžė apvalų arbūzą.'
	      'windows-1257' 'lt' ) ) do: [ :each | self assert: each first in: each second language: each third ]
]

{ #category : 'tests' }
TextEncodingGuesserTest >> testOneCharacterAfterMuchASCII [

	| guess |
	guess := TextEncodingGuesser guess: (ByteArray new: 500000 withAll: 97) , ' café ' utf8Encoded.
	self assert: guess encoding name equals: 'UTF-8'.
	self deny: guess best isTie.
	self assert: guess isWhole
]

{ #category : 'tests - rows' }
TextEncodingGuesserTest >> testRowsOfOneSign [
	"A row of the same sign separates two parts of a text. Its bytes are lines of a frame in the code pages of DOS, or letters of KOI8-R."

	'·°•–—§«±¬¯×…' do: [ :sign |
			| row |
			row := String new: 40 withAll: sign.
			self
				assertRow: (String crlf join: {
							 row.
							 'Les élèves sont arrivés à la fête'.
							 row })
				in: 'windows-1252' ]
]

{ #category : 'tests' }
TextEncodingGuesserTest >> testSeveralBytes [

	#( #( '吾輩は猫である。名前はまだ無い。' 'shift_jis' 'ja' ) #( '吾輩は猫である。名前はまだ無い。' 'euc-jp' 'ja' ) #( '안녕하세요. 오늘은 날씨가 좋습니다.'
	      'euc-kr' 'ko' ) #( '我们今天学习中文，他们说这个城市很大。' 'gbk' 'zh-Hans' ) #( '我們今天學習中文，他們說這個城市很大。' 'big5' 'zh-Hant' ) ) do: [ :each |
		self assert: each first in: each second language: each third ]
]

{ #category : 'tests' }
TextEncodingGuesserTest >> testSignBesideAWordInEnglish [
	"English words are in ASCII, so © beside one is no letter of another encoding."

	#( 'All content on this site ©the authors, 1999-2003. All rights reserved. For more information write to the webmaster.'
	   'Software by ACME© 1999. This program is free software and you can redistribute it under the terms of the license.'
	   'Price list: apples 3£each, pears 4£each' ) do: [ :text | self assertDecoded: text in: 'windows-1252' ]
]

{ #category : 'tests' }
TextEncodingGuesserTest >> testSignInAWordIsALetter [
	"The bytes of these letters are §, ± and © in windows-1252. Such a sign does not stand in a word, so it is no reason to choose windows-1252. The code pages of DOS are left out: the byte of ß in macintosh is ž in IBM852, and one letter does not tell more."

	| guesser |
	guesser := TextEncodingGuesser new
		           encodings: (TextEncoding all collect: [ :each | each name ]);
		           yourself.
	{
		('macintosh' -> 'Die Straße ist gesperrt').
		('macintosh' -> 'keine große Rolle. Beide').
		('iso-8859-2' -> 'w piątek o 12').
		('iso-8859-2' -> 'Petr Šebor').
		('iso-8859-2' -> 'auto ŠKODA bylo nové') } do: [ :each |
		self assert: each key -> (guesser decode: ((TextEncoding named: each key) encode: each value)) equals: each ]
]

{ #category : 'tests - rows' }
TextEncodingGuesserTest >> testSignsBetweenWords [

	self
		assertRow: 'Publié · novembre · Les · gouverneurs · élus · six · des · neuf · départements · Bolivie · ont · publié'
		in: 'windows-1252'.
	self assertRow: 'Accueil · Nouvelles · Photos · Liens · Contact' in: 'windows-1252'.
	self assertRow: 'Главная · Новости · Фото · Ссылки' in: 'windows-1251'.
	self assertRow: 'Αρχική · Νέα · Φωτογραφίες · Επικοινωνία' in: 'windows-1253'
]

{ #category : 'tests' }
TextEncodingGuesserTest >> testSignsOfFiles [
	"One sign is all that some files have beside ASCII. It is not a letter of a far language."

	| program |
	program := '
#include <stdio.h>
int main(void) { printf("hello\n"); return 0; }
'.
	#( 'Copyright © 2003 John Smith. All rights reserved.' '© 1998 Example Corporation' '©Example 2001' 'Price: £5' 'It weighs 5 g ± 1 g at 20 °C.'
	   'He said: “It is not so easy…”' ) do: [ :line |
			{
				line.
				(line , program) } do: [ :text | self assertDecoded: text in: 'windows-1252' ] ]
]

{ #category : 'tests - rows' }
TextEncodingGuesserTest >> testStretchedLetters [
	"Who shouts writes a letter many times. The bytes of such a letter are a line of a frame in the code pages of DOS."

	{
		('windows-1252' -> 'Ooooh ÄÄÄÄÄÄÄHHH!!! Das ist ja schön').
		('windows-1252' -> 'Unter friedlichen Straßßßßße!!! Protesten von Bewohnern').
		('windows-1252' -> 'Das ist ja schööööön, sagte die Frau über den Garten').
		('windows-1252' -> 'Il est arrivééééé hier à la fête').
		('windows-1252' -> 'IL EST ARRIVÉÉÉÉÉ HIER À LA FÊTE').
		('windows-1251' -> 'Урааааа! Сегодня хорошая погода') } do: [ :each | self assertRow: each value in: each key ]
]

{ #category : 'tests' }
TextEncodingGuesserTest >> testTextInNoEncoding [
	"The bytes are Arabic in the code page 720 of DOS, which no class here reads."

	| guess |
	guess := TextEncodingGuesser guess:
		         #[ 154 236 233 159 32 237 171 236 233 159 32 160 232 234 32 229 239 32 236 168 236 32 159 233 234 167 239 235 161 32 159
		            233 231 167 239 234 161 46 32 235 165 235 32 235 227 239 172 32 236 235 159 32 234 235 168 32 171 235 237 159 162
		            32 225 237 239 233 161 46 ].
	self assert: guess isText.
	self assert: guess encoding isNil.
	self assert: guess confidence equals: 0.
	self assert: guess otherConfidence > 0.5
]

{ #category : 'tests' }
TextEncodingGuesserTest >> testTie [

	| guess |
	guess := TextEncodingGuesser guess: ((TextEncoding named: 'windows-1252') encode: 'Le garçon a mangé une pêche.').
	self assert: guess encoding name equals: 'windows-1252'.
	self assert: guess best isTie.
	self assertCollection: guess best encodings includesAll: { (TextEncoding named: 'iso-8859-15') }.
	self deny: (guess best encodings includes: (TextEncoding named: 'macintosh'))
]

{ #category : 'tests' }
TextEncodingGuesserTest >> testUTF16OfJapaneseAmongEncodings [

	| text guesser |
	text := 'お世話になっております。よろしくお願いいたします。'.
	guesser := TextEncodingGuesser new
		           encodings: #( 'utf-16le' 'shift_jis' 'euc-jp' );
		           yourself.
	self
		assert: (guesser decode: (ByteArray streamContents: [ :stream |
						  text do: [ :each |
								  stream
									  nextPut: each asInteger \\ 256;
									  nextPut: each asInteger // 256 ] ]))
		equals: text
]

{ #category : 'tests' }
TextEncodingGuesserTest >> testUnknownLimits [

	self should: [ TextEncodingGuesser new encodings: #( 'nonsense' ) ] raise: TextUnknownEncoding.
	self
		should: [ TextEncodingGuesser new languages: #( 'xx' ) ]
		raise: Error
		whoseDescriptionIncludes: 'xx'
		description: 'The code is not known'
]
