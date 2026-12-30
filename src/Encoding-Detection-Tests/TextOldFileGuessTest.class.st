"
I test the guess of the encodings of the package Encoding-CodePages. The sentences are pangrams and everyday sentences, and are not part of the texts that the tables were made from.
"
Class {
	#name : 'TextOldFileGuessTest',
	#superclass : 'TestCase',
	#category : 'Encoding-Detection-Tests',
	#package : 'Encoding-Detection-Tests'
}

{ #category : 'asserting' }
TextOldFileGuessTest >> assert: aString in: aName language: aLanguage [
	"The guess must read the same text. Its encoding can be another one that reads it too."

	| guess encoding bytes |
	encoding := TextCodePage named: aName.
	bytes := encoding encode: aString.
	guess := TextEncodingGuesser guess: bytes.
	self assert: aName -> (guess encoding decode: bytes) equals: aName -> aString.
	self assert: (guess best encodings includes: encoding).
	self assert: aName -> guess language equals: aName -> aLanguage
]

{ #category : 'asserting' }
TextOldFileGuessTest >> assertFrame: aString in: aTextEncoding [

	| bytes |
	bytes := aTextEncoding encode: aString.
	self assert: aTextEncoding name -> (TextEncodingGuesser new decode: bytes) equals: aTextEncoding name -> aString
]

{ #category : 'running' }
TextOldFileGuessTest >> menuOf: lines frame: characters [
	"Answer a box with a title. The characters are the corner, the line and the corner of the top, the side, the two ends of the line below the title, and the two corners of the bottom."

	| line |
	line := [ :left :right |
	        (String with: (characters at: left)) , (String new: 20 withAll: characters second)
	        , (String with: (characters at: right)) ].
	^ String streamContents: [ :stream |
			  stream
				  nextPutAll: (line value: 1 value: 3);
				  crlf.
			  lines withIndexDo: [ :each :index |
					  stream
						  nextPut: characters fourth;
						  space;
						  nextPutAll: (each padRightTo: 19);
						  nextPut: characters fourth;
						  crlf.
					  index = 1 ifTrue: [
							  stream
								  nextPutAll: (line value: 5 value: 6);
								  crlf ] ].
			  stream nextPutAll: (line value: 7 value: 8) ]
]

{ #category : 'private' }
TextOldFileGuessTest >> tableOf: words [
	"Answer a table with two columns, as programs of DOS drew them."

	| cells |
	cells := words collect: [ :each | each padRightTo: 9 ].
	^ String streamContents: [ :stream |
			  stream
				  nextPutAll: '╔══════════╦══════════╗';
				  crlf.
			  cells pairsDo: [ :left :right |
					  stream
						  nextPutAll: '║ ';
						  nextPutAll: left;
						  nextPutAll: '║ ';
						  nextPutAll: right;
						  nextPutAll: '║';
						  crlf ].
			  stream nextPutAll: '╚══════════╩══════════╝' ]
]

{ #category : 'tests' }
TextOldFileGuessTest >> testArabicForms [
	"The code page 864 has the forms of the letters. The guess knows the letters."

	| codePage text bytes |
	codePage := TextCodePage named: 'cp864'.
	text := 'ﺄﻫﻟﺎ ﻭﺱﻫﻟﺎ ﺏﻛﻣ ﻑﻳ ﻫﺫﻫ ﺎﻟﻣﺩﻳﻧﺓ'.
	bytes := codePage encode: text.
	self assert: (TextEncodingGuesser new decode: bytes) equals: text.
	self assert: (TextEncodingGuesser guess: bytes) language equals: 'ar'
]

{ #category : 'tests' }
TextOldFileGuessTest >> testCapitalsAreNoFrame [
	"The bytes of these words are characters of frames in the code pages of DOS."

	{
		('windows-1251' -> 'ПРИВЕТ, КАК ТВОИ ДЕЛА? МЫ ДАВНО НЕ ВИДЕЛИСЬ').
		('windows-1252' -> 'LE GARÇON A MANGÉ UNE PÊCHE PRÈS DE LA FORÊT') } do: [ :each |
		self assertFrame: each value in: (TextEncoding named: each key) ]
]

{ #category : 'tests' }
TextOldFileGuessTest >> testCodePageAsALimit [

	| guesser bytes |
	guesser := TextEncodingGuesser new
		           encodings: #( 'cp850' 'windows-1252' );
		           yourself.
	bytes := (TextCodePage named: 'cp850') encode: 'déjà vu'.
	self assert: (guesser guess: bytes) encoding equals: (TextCodePage named: 'cp850').
	self assert: (guesser decode: bytes) equals: 'déjà vu'
]

{ #category : 'tests' }
TextOldFileGuessTest >> testFrames [

	self assertFrame: (self tableOf: #( 'Nom' 'Prix' 'Pâté' '12 F' )) in: (TextCodePage named: 'cp850').
	self assertFrame: (self tableOf: #( 'Name' 'Größe' 'Müller' '12' )) in: (TextCodePage named: 'cp437').
	self assertFrame: (self tableOf: #( 'Name' 'Price' 'Bread' '12' )) in: (TextCodePage named: 'cp437').
	self assertFrame: (self tableOf: #( 'Imię' 'Wiek' 'Łukasz' '12' )) in: (TextCodePage named: 'cp852').
	self assertFrame: (self tableOf: #( 'Имя' 'Цена' 'Хлеб' '12 р' )) in: (TextEncoding named: 'ibm866')
]

{ #category : 'tests' }
TextOldFileGuessTest >> testLanguagesOfCodePages [
	"These languages have an encoding of one byte only among the code pages."

	self assertCollection: TextEncodingGuesser languages includesAll: #( 'ba' 'kk' 'ky' 'mn' 'tg' 'tt' )
]

{ #category : 'tests' }
TextOldFileGuessTest >> testLetterOfAForm [

	self assert: (TextByteReading letterOf: 16rFE80) equals: 16r621.
	self assert: (TextByteReading letterOf: 16rFE91) equals: 16r628.
	self assert: (TextByteReading letterOf: 16rFEDF) equals: 16r644.
	self assert: (TextByteReading letterOf: 16rFEF4) equals: 16r64A.
	self assert: (TextByteReading letterOf: 16rFEFB) equals: 16r644.
	self assert: (TextByteReading letterOf: 16r628) equals: 16r628.
	self assert: (TextByteReading isJoiningForm: 16rFE91).
	self deny: (TextByteReading isJoiningForm: 16rFE8F)
]

{ #category : 'tests' }
TextOldFileGuessTest >> testLettersOfTheStandardAreStillFound [
	"The code pages must not take a text from windows-1252, macintosh or windows-1250."

	{
		('windows-1252' -> 'Le café est fermé. Zoë a payé 12 £.').
		('windows-1252' -> 'Der Schlüssel liegt in der Küche').
		('macintosh' -> 'Der Schlüssel liegt in der großen Küche').
		('windows-1250' -> 'Dziś będzie ładna pogoda').
		('windows-1251' -> 'Сегодня хорошая погода') } do: [ :each |
			| encoding bytes guess |
			encoding := TextEncoding named: each key.
			bytes := encoding encode: each value.
			guess := TextEncodingGuesser guess: bytes.
			self assert: each key -> (guess encoding decode: bytes) equals: each.
			self assert: (guess best encodings includes: encoding) ]
]

{ #category : 'tests' }
TextOldFileGuessTest >> testLinesFromLeftToRight [
	"A file of DOS in Hebrew can have the letters of each line in the order of the screen."

	| codePage bytes guess |
	codePage := TextCodePage named: 'cp862'.
	bytes := codePage encode: 'דג סקרן שט בים מאוכזב ולפתע מצא חברה.' reversed.
	guess := TextEncodingGuesser guess: bytes.
	self assert: guess encoding equals: codePage.
	self assert: guess language equals: 'he'
]

{ #category : 'tests' }
TextOldFileGuessTest >> testListingOfDirectories [
	"The command TREE of DOS draws the directories."

	| english french |
	english := String crlf join: #( 'C:.' '├───DOS' '├───GAMES' '│   ├───DOOM' '│   └───QUAKE' '└───WINDOWS' '    └───SYSTEM' ).
	french := String crlf join: #( 'C:.' '├───Téléchargements' '│   ├───Été' '│   └───Lettres reçues' '└───Modèles' ).
	#( 'cp437' 'cp850' ) do: [ :name |
			self assertFrame: english in: (TextCodePage named: name).
			self assertFrame: french in: (TextCodePage named: name) ]
]

{ #category : 'tests' }
TextOldFileGuessTest >> testMenus [
	"Each side of the frame stands between spaces, as the Russian or Thai word of one letter that has the same byte."

	| lines help |
	lines := #( 'MAIN MENU' '1. Open a file' '2. Print' '3. Settings' '4. Quit' ).
	help := 'Press a key. The disk must be in the drive before the program starts.'.
	#( '╔═╗║╠╣╚╝' '┌─┐│├┤└┘' ) do: [ :characters |
			| menu |
			menu := self menuOf: lines frame: characters.
			#( 'cp437' 'cp850' ) do: [ :name |
					self assertFrame: menu in: (TextCodePage named: name).
					self
						assertFrame: (String crlf join: {
									 menu.
									 help })
						in: (TextCodePage named: name) ] ]
]

{ #category : 'tests' }
TextOldFileGuessTest >> testPagesOfDOS [

	#( #( 'Le garçon a mangé une pêche près de la forêt.' 'cp850' 'fr' )
	   #( 'Le garçon a mangé une pêche près de la forêt.' 'cp437' 'fr' )
	   #( 'Le garçon a mangé une pêche près de la forêt.' 'cp863' 'fr' )
	   #( 'Die Mädchen hörten schöne Lieder über große Städte.' 'cp850' 'de' )
	   #( 'Mañana los niños comerán una piña en el jardín.' 'cp850' 'es' )
	   #( 'Não há informações sobre a situação da região.' 'cp860' 'pt' )
	   #( 'Þetta er mjög góður dagur, sagði hún við mig.' 'cp861' 'is' )
	   #( 'Příliš žluťoučký kůň úpěl ďábelské ódy.' 'cp852' 'cs' ) #( 'Zażółć gęślą jaźń, a potem idź na spacer do lasu.'
	      'cp852' 'pl' ) #( 'Įlinkdama fechtuotojo špaga sublykčiojusi pragręžė apvalų arbūzą.'
	      'cp775' 'lt' ) #( 'Pijamalı hasta yağız şoföre çabucak güvendi.' 'cp857' 'tr' )
	   #( 'Η γρήγορη αλεπού πηδάει πάνω από το σκυλί.' 'cp737' 'el' ) #( 'Η γρήγορη αλεπού πηδάει πάνω από το σκυλί.'
	      'cp869' 'el' ) #( 'Съешь же ещё этих мягких французских булок.' 'cp855' 'ru' )
	   #( 'Љубазни фењерџија чађавог лица хоће да ми покаже штос.' 'cp855' 'sr' )
	   #( 'דג סקרן שט בים מאוכזב ולפתע מצא חברה.' 'cp862' 'he' ) ) do: [ :each |
		self assert: each first in: each second language: each third ]
]

{ #category : 'tests' }
TextOldFileGuessTest >> testPagesOfOtherCyrillic [

	#( #( 'Жебракують філософи при ґанку церкви в Гадячі, ще й шатро їхнє п''яне знаємо.'
	      'cp1125' 'uk' ) #( 'Барлық адамдар тумысынан азат және қадір-қасиеті тең.'
	      'kz1048' 'kk' ) #( 'Барлық адамдар тумысынан азат және қадір-қасиеті тең.'
	      'ptcp154' 'kk' ) #( 'Барлык кешеләр дә ирекле һәм үз абруйлары тигез булып туалар.'
	      'ptcp154' 'tt' ) #( 'Ҳамаи одамон озод ва аз лиҳози шаъну ҳуқуқ баробар ба дунё меоянд.'
	      'koi8-t' 'tg' ) ) do: [ :each | self assert: each first in: each second language: each third ]
]

{ #category : 'tests' }
TextOldFileGuessTest >> testTablesWithTwoKindsOfLines [

	self
		assertFrame: (String crlf join:
				 #( '╔═══════╤════════╗' '║ Name  │ Town   ║' '╟───────┼────────╢' '║ Smith │ London ║' '║ Jones │ Leeds  ║'
				    '║ Brown │ York   ║' '║ Green │ Dover  ║' '╚═══════╧════════╝' ))
		in: (TextCodePage named: 'cp437')
]

{ #category : 'tests' }
TextOldFileGuessTest >> testTieOfCodePages [
	"cp850 and cp437 have the same bytes for these letters, so the guess names both."

	| best |
	best := (TextEncodingGuesser guess: ((TextCodePage named: 'cp850') encode: 'Die Mädchen hörten schöne Lieder.')) best.
	self assert: best isTie.
	self assert: best encoding equals: (TextCodePage named: 'cp850').
	self assertCollection: best encodings includesAll: { (TextCodePage named: 'cp437') }
]

{ #category : 'tests' }
TextOldFileGuessTest >> testTitleInAFrame [

	self
		assertFrame: (String crlf join:
				 #( '╔══ Files ══════════╗' '║ Letters           ║' '║ Games             ║' '║ Music             ║' '╚═══════════════════╝' ))
		in: (TextCodePage named: 'cp850')
]

{ #category : 'tests' }
TextOldFileGuessTest >> testUnderlinedTitles [

	{
		($─ -> 'Der Schlüssel liegt in der Küche').
		($═ -> 'Le garçon a mangé une pêche') } do: [ :each |
			self
				assertFrame: (String crlf join: {
							 'README'.
							 (String new: 6 withAll: each key).
							 each value })
				in: (TextCodePage named: 'cp850') ]
]
