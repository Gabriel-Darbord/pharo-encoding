"
I hold the tables of the statistics: how usual the characters are in each language, and which encodings can write it. TextDetectionDataGenerator, of the package Encoding-Detection-Generator, writes my methods from texts of Wikipedia. Do not change them by hand.

#models unpacks the tables. Those of the code pages, and of the languages that only they can write, are there when the package Encoding-CodePages is loaded. TextDetectionModels class>>#current keeps the answer.

```smalltalk
TextDetectionData encodingsByLanguage includes: #( 'ar' 'ISO-8859-6' 'windows-1256' ). ""true""
```

A table is compressed with zlib and written in base64. The table of a language has:

- one byte: the number of its characters that are not ASCII;
- two bytes for each of these: its code point;
- one byte for each pair of classes of characters: its cost, as TextLanguageModel says.

The rarities are three bytes for each character: its code point and its cost. The costs of Chinese, Japanese and Korean are those of TextCharacterCosts.

The tables are numbers counted in texts, and have no part of the texts. The page docs/detection-tables.md of the repository says which texts, their licence, and how to make the tables again.
"
Class {
	#name : 'TextDetectionData',
	#superclass : 'Object',
	#category : 'Encoding-Detection-Models',
	#package : 'Encoding-Detection',
	#tag : 'Models'
}

{ #category : 'accessing' }
TextDetectionData class >> characterLanguages [
	"Answer the languages that have a table of characters without pairs."

	^ #( 'ja' 'ko' 'zh-Hans' 'zh-Hant' )
]

{ #category : 'data' }
TextDetectionData class >> codePagesByLanguage [
	"An array for each language: its code, then the code pages that can write it."

	^ #(#('ar' 'IBM864') #('be' 'IBM855' 'IBM866') #('bg' 'IBM855') #('br' 'IBM437' 'IBM850' 'IBM00858') #('ca' 'IBM437' 'IBM850' 'IBM00858') #('cs' 'IBM852') #('da' 'IBM850' 'IBM00858' 'IBM865') #('de' 'IBM437' 'IBM850' 'IBM00858') #('el' 'IBM737' 'IBM869') #('en' 'IBM437' 'IBM850' 'IBM00858') #('es' 'IBM437' 'IBM850' 'IBM00858') #('et' 'IBM775') #('fa' 'IBM864') #('fi' 'IBM437' 'IBM850' 'IBM00858') #('fr' 'IBM437' 'IBM850' 'IBM00858' 'IBM863') #('ga' 'IBM437' 'IBM850' 'IBM00858') #('gd' 'IBM437' 'IBM850' 'IBM00858') #('he' 'IBM862') #('hr' 'IBM852') #('hu' 'IBM852') #('id' 'IBM437' 'IBM850' 'IBM00858') #('is' 'IBM850' 'IBM00858' 'IBM861') #('it' 'IBM437' 'IBM850' 'IBM00858') #('lt' 'IBM775') #('lv' 'IBM775') #('mk' 'IBM855') #('ms' 'IBM437' 'IBM850' 'IBM00858') #('nl' 'IBM437' 'IBM850' 'IBM00858') #('no' 'IBM850' 'IBM00858' 'IBM865') #('pl' 'IBM852') #('pt' 'IBM850' 'IBM00858' 'IBM860') #('ro' 'IBM852') #('ru' 'IBM855' 'IBM1125') #('sk' 'IBM852') #('sl' 'IBM852') #('sq' 'IBM437' 'IBM850' 'IBM852' 'IBM00858') #('sr' 'IBM855') #('sv' 'IBM437' 'IBM850' 'IBM00858') #('tr' 'IBM857') #('uk' 'IBM855' 'IBM1125' 'IBM866') #('ba' 'PTCP154') #('kk' 'KZ-1048' 'PTCP154') #('ky' 'PTCP154') #('mn' 'PTCP154') #('tg' 'PTCP154' 'KOI8-T') #('tt' 'PTCP154'))
]

{ #category : 'data' }
TextDetectionData class >> encodingsByLanguage [
	"An array for each language: its code, then the encodings of one byte of the standard that can write it."

	^ #(#('ar' 'ISO-8859-6' 'windows-1256') #('be' 'ISO-8859-5' 'KOI8-U' 'windows-1251' 'x-mac-cyrillic') #('bg' 'IBM866' 'ISO-8859-5' 'KOI8-R' 'KOI8-U' 'windows-1251' 'x-mac-cyrillic') #('br' 'ISO-8859-3' 'ISO-8859-14' 'ISO-8859-15' 'macintosh' 'windows-1252' 'windows-1254') #('ca' 'ISO-8859-3' 'ISO-8859-14' 'ISO-8859-15' 'ISO-8859-16' 'macintosh' 'windows-1252' 'windows-1254') #('cs' 'ISO-8859-2' 'windows-1250') #('cy' 'ISO-8859-2' 'ISO-8859-3' 'ISO-8859-4' 'ISO-8859-10' 'ISO-8859-13' 'ISO-8859-14' 'ISO-8859-15' 'ISO-8859-16' 'macintosh' 'windows-1250' 'windows-1252' 'windows-1254' 'windows-1256' 'windows-1257') #('da' 'ISO-8859-4' 'ISO-8859-10' 'ISO-8859-13' 'ISO-8859-14' 'ISO-8859-15' 'macintosh' 'windows-1252' 'windows-1254' 'windows-1257') #('de' 'ISO-8859-2' 'ISO-8859-3' 'ISO-8859-4' 'ISO-8859-10' 'ISO-8859-13' 'ISO-8859-14' 'ISO-8859-15' 'ISO-8859-16' 'macintosh' 'windows-1250' 'windows-1252' 'windows-1254' 'windows-1257') #('el' 'ISO-8859-7' 'windows-1253') #('en' 'IBM866' 'ISO-8859-2' 'ISO-8859-3' 'ISO-8859-4' 'ISO-8859-5' 'ISO-8859-6' 'ISO-8859-7' 'ISO-8859-8' 'ISO-8859-8-I' 'ISO-8859-10' 'ISO-8859-13' 'ISO-8859-14' 'ISO-8859-15' 'ISO-8859-16' 'KOI8-R' 'KOI8-U' 'macintosh' 'windows-874' 'windows-1250' 'windows-1251' 'windows-1252' 'windows-1253' 'windows-1254' 'windows-1255' 'windows-1256' 'windows-1257' 'x-mac-cyrillic') #('eo' 'ISO-8859-3') #('es' 'ISO-8859-2' 'ISO-8859-3' 'ISO-8859-10' 'ISO-8859-14' 'ISO-8859-15' 'ISO-8859-16' 'macintosh' 'windows-1250' 'windows-1252' 'windows-1254') #('et' 'ISO-8859-4' 'ISO-8859-10' 'ISO-8859-13' 'ISO-8859-14' 'ISO-8859-15' 'macintosh' 'windows-1252' 'windows-1254' 'windows-1257') #('fa' 'ISO-8859-6' 'windows-1256') #('fi' 'ISO-8859-2' 'ISO-8859-3' 'ISO-8859-4' 'ISO-8859-10' 'ISO-8859-13' 'ISO-8859-14' 'ISO-8859-15' 'ISO-8859-16' 'macintosh' 'windows-1250' 'windows-1252' 'windows-1254' 'windows-1257') #('fr' 'ISO-8859-3' 'ISO-8859-14' 'ISO-8859-15' 'ISO-8859-16' 'macintosh' 'windows-1252' 'windows-1254' 'windows-1256') #('ga' 'ISO-8859-2' 'ISO-8859-3' 'ISO-8859-10' 'ISO-8859-14' 'ISO-8859-15' 'ISO-8859-16' 'macintosh' 'windows-1250' 'windows-1252' 'windows-1254') #('gd' 'ISO-8859-3' 'ISO-8859-14' 'ISO-8859-15' 'ISO-8859-16' 'macintosh' 'windows-1252' 'windows-1254') #('he' 'ISO-8859-8' 'ISO-8859-8-I' 'windows-1255') #('hr' 'ISO-8859-2' 'ISO-8859-16' 'windows-1250') #('hu' 'ISO-8859-2' 'ISO-8859-16' 'windows-1250') #('id' 'IBM866' 'ISO-8859-2' 'ISO-8859-3' 'ISO-8859-4' 'ISO-8859-5' 'ISO-8859-6' 'ISO-8859-7' 'ISO-8859-8' 'ISO-8859-8-I' 'ISO-8859-10' 'ISO-8859-13' 'ISO-8859-14' 'ISO-8859-15' 'ISO-8859-16' 'KOI8-R' 'KOI8-U' 'macintosh' 'windows-874' 'windows-1250' 'windows-1251' 'windows-1252' 'windows-1253' 'windows-1254' 'windows-1255' 'windows-1256' 'windows-1257' 'x-mac-cyrillic') #('is' 'ISO-8859-10' 'ISO-8859-15' 'windows-1252') #('it' 'ISO-8859-3' 'ISO-8859-14' 'ISO-8859-15' 'ISO-8859-16' 'macintosh' 'windows-1252' 'windows-1254' 'windows-1256') #('lt' 'ISO-8859-4' 'ISO-8859-10' 'ISO-8859-13' 'windows-1257') #('lv' 'ISO-8859-4' 'ISO-8859-10' 'ISO-8859-13' 'windows-1257') #('mk' 'IBM866' 'ISO-8859-5' 'KOI8-R' 'KOI8-U' 'windows-1251' 'x-mac-cyrillic') #('ms' 'IBM866' 'ISO-8859-2' 'ISO-8859-3' 'ISO-8859-4' 'ISO-8859-5' 'ISO-8859-6' 'ISO-8859-7' 'ISO-8859-8' 'ISO-8859-8-I' 'ISO-8859-10' 'ISO-8859-13' 'ISO-8859-14' 'ISO-8859-15' 'ISO-8859-16' 'KOI8-R' 'KOI8-U' 'macintosh' 'windows-874' 'windows-1250' 'windows-1251' 'windows-1252' 'windows-1253' 'windows-1254' 'windows-1255' 'windows-1256' 'windows-1257' 'x-mac-cyrillic') #('mt' 'ISO-8859-3') #('nl' 'IBM866' 'ISO-8859-2' 'ISO-8859-3' 'ISO-8859-4' 'ISO-8859-5' 'ISO-8859-6' 'ISO-8859-7' 'ISO-8859-8' 'ISO-8859-8-I' 'ISO-8859-10' 'ISO-8859-13' 'ISO-8859-14' 'ISO-8859-15' 'ISO-8859-16' 'KOI8-R' 'KOI8-U' 'macintosh' 'windows-874' 'windows-1250' 'windows-1251' 'windows-1252' 'windows-1253' 'windows-1254' 'windows-1255' 'windows-1256' 'windows-1257' 'x-mac-cyrillic') #('no' 'ISO-8859-4' 'ISO-8859-10' 'ISO-8859-13' 'ISO-8859-14' 'ISO-8859-15' 'macintosh' 'windows-1252' 'windows-1254' 'windows-1257') #('pl' 'ISO-8859-2' 'ISO-8859-13' 'ISO-8859-16' 'windows-1250' 'windows-1257') #('pt' 'ISO-8859-14' 'ISO-8859-15' 'macintosh' 'windows-1252' 'windows-1254') #('ro' 'ISO-8859-2' 'ISO-8859-16' 'windows-1250') #('ru' 'IBM866' 'ISO-8859-5' 'KOI8-R' 'KOI8-U' 'windows-1251' 'x-mac-cyrillic') #('sk' 'ISO-8859-2' 'windows-1250') #('sl' 'ISO-8859-2' 'ISO-8859-4' 'ISO-8859-10' 'ISO-8859-13' 'ISO-8859-16' 'windows-1250' 'windows-1257') #('sq' 'ISO-8859-2' 'ISO-8859-3' 'ISO-8859-4' 'ISO-8859-10' 'ISO-8859-14' 'ISO-8859-15' 'ISO-8859-16' 'macintosh' 'windows-1250' 'windows-1252' 'windows-1254' 'windows-1256') #('sr' 'ISO-8859-5' 'windows-1251' 'x-mac-cyrillic') #('sv' 'ISO-8859-4' 'ISO-8859-10' 'ISO-8859-13' 'ISO-8859-14' 'ISO-8859-15' 'macintosh' 'windows-1252' 'windows-1254' 'windows-1257') #('th' 'windows-874') #('tr' 'ISO-8859-3' 'windows-1254') #('uk' 'ISO-8859-5' 'KOI8-U' 'windows-1251' 'x-mac-cyrillic') #('vi' 'windows-1258'))
]

{ #category : 'accessing' }
TextDetectionData class >> languageModelOf: aLanguage [

	| stream characters |
	stream := (self tableNamed: aLanguage) readStream.
	characters := (1 to: stream next) collect: [ :each | stream next * 256 + stream next ].
	^ TextLanguageModel language: aLanguage characters: characters costs: stream upToEnd
]

{ #category : 'accessing' }
TextDetectionData class >> models [
	"Answer new TextDetectionModels. The code pages, and the languages that only they can write, are there when the package Encoding-CodePages is loaded."

	| names |
	names := OrderedDictionary new.
	self encodingsByLanguage do: [ :each | names at: each first put: each allButFirst ].
	TextEncodingGuesser codePages ifNotEmpty: [
		self codePagesByLanguage do: [ :each | names at: each first put: (names at: each first ifAbsent: [ #(  ) ]) , each allButFirst ] ].
	^ TextDetectionModels
		  languageModels: (names keys collect: [ :each | self languageModelOf: each ])
		  encodings: names
		  rarities: self rarities
		  characterCosts:
		  (self characterLanguages collect: [ :each | TextCharacterCosts language: each costs: (self tableNamed: 'costs-' , each) ])
]

{ #category : 'data' }
TextDetectionData class >> packedAr [
	"The table ar, packed."

	^ 'eF6FmclyNDERhH1wdPRBB0WggyLQQYAAAQIECBBEH8S+r0/InUfg5fhS3bPZM/23PfaM7akuZVVl
ZZV/snx7+e3y5+V3yx+XHy2/X7675OU7yy+WHy4/WX61/Gb5xvKH5ddLWb6/tOWny88Xs/xg+fHy
zeVPy/eWXy4/W7611OVry1+Wvvxj+fvyr+Xrb/99+9+Sln8uI37l7T/Lv5evLn9b/mpdLqVUHqXV
qiej5lJrbX3bSvKr9cZ67+xw3lvHU+9DjCkkP/g24hhljJH4Plquo41R6/reWt3GVis/Hb3W3Iee
dz5aDXaMLfDQB1ff0v7C6S8eLky3UPc72BhwAFeij351ZrhkrMWZ7EPKycnp3HT145LxLY4XF79I
GDUcyIToTRyc0YxhHU/GCHrYlLnKftVYhYuu2G632K2Fq90wMBp9WGM0bjgbk8zjOnBNZ/xhse5X
u/gcLi5vn51NwwQAsKtLccVv7MXoXHCyx2ey+dFqvQfizs+rp2kajS54F7iIJpGOPhvLj7hXGtmb
i3v3iO7QjU+B0pX1jNh4zo5bYOp8BFPjrb/8qU0px3hD9Q6E40afEfCYsj4Fk8LqRvJxdR6YycE0
z+PctFfrR0z7CaZYcCYMv3Ick8gqJSZxC5xvGnYvAnVulKAEy3nXFHJQ9XALawXwiJzc7fYeDixr
6am5S6ratPJ7Q73gY9/6yn16M/uvt26JYORKx5WPtPVXjO9vtV0wLUZH91HVHTi+HyrxsAfY2jtD
Vxxm8l88v5gK14pywzQTqU/wXJVS0aWRHJmaR0gUgJOd/Dng8RWgs2BMWC3RH3tKuYSnySa38w5w
v0h+fw3WrY7uUirY4KyNljL3IXuKHQLAUREb7h/mPgYqvvITV0LmxIHTUkRkp7VUU+ThKDK5Gv3F
yXxn9nb8O7v5Zjc7kpIgYdjO+uH44mSqPkU7bscvT2u/P3M3wEx2s72SPG5srbdmB297FyWTUQ1e
FC/MtLpmVj6uu6y6nUHsbUR9XrRi4Cj8BVcnTAiii8mWJ9l/JP8jqvGKQiBQ4Ed4gACu9wQtZ0sF
BD7SNFpfGv3AojdMLSjGseZkscYxSXvu4jikGdzIlA9BOko+vyzSiWl1upInN4Ox4BCNsUPQHcyf
S/xIew8s/cQ8WcRbV56ts0+qfW7bwadhc0dw7kMj8/7+Bh/wpUflWU2AK9KD61QPdGUzkY9w66PB
R4jbU5qO1m1DsmAPn57x/X3MnmoA5OJlfCSUm9FnHED0haycHPGdEME2dJU9QZAET0hKRsNrP/GO
doLuMJvvq/i04Th/fXTTrSErHhP/uId7dPyhvOx4z6LOsGevzg5f23W/JTXmsaUMCLuz4eJrfI5p
3L+sHi7iiTIowqGDVHXmyGZJDMRFiCWEWqP6eMLz1JPtPfaeprb6WAFpvK/IB0RTloIjHnCT9zGP
PU1pgkElkWLAuYjZ1PlbJT9yKqcnHDWNmpyiUMoZCQlkqfKy8rKDivp35h5IRx0Gp/U3s0fVNKQ7
2yElSt7t8bZS7Di5egudjAjWQrPUnYcR4Ieo2CkUKXgIo0xVWer+FhWPbSdGtwao1ogMjst68Q8o
ADViKbUw9iOO0nG2o3q3NtZ+5mlVS4ByrdQmMtbVya9pSq+Gywl7NQncXHpDLretj82cexrwVF2G
o9NkUG9TnlMcIaKSfMRFTCYhGXJDe7dGopupt6+uHcauLxOURVc04jEvUKfkx1dEvyqiytVCmIG0
yov5XrOdH9/wQcsG2SA4o3TnnCOIGXEKrQMnZUZ+Ef9W8LS397Poa5KIsEMsdMYoR5ukq2ClEFMm
UGSrn/byKGCKUXxdT1OqEx0+YACXnJ/tRuBiFeLBcKx5VLoOh58INI062/nx20ZKGW+MwJQWIugM
MSE5VUKjamqmXcneVhoY9LzJ6Nt9sO+DpO+12vvIbbcX7r4qKayhqt3AgKwd1Zwdnz81M6ecZ3ix
xBwyEOfMUQ+acAh85Hsia+rQvFfmZPcE0+0+UBxeuR+QXLOQ4MKKY0FmKVBcE7EknOyaIWovW2vm
rKIgUGMkrRxfEBiodRV+k5Il3r1rJtGR+UZaNU0mKqlTQhkVcn2nTgkU8soXUQjhoZAo/tQyHLal
QKDETRwf4VSp1nOjXVLATVxdVswh65Jjq7H72j0eAi3cS9wZwhmV6QVtdH9utGxWNg21pHi57lWt
jiKIo3jP0QeZNcm6Xb708+Qf1a9hilaiNNgMCD8vQ5pestLJEfaUayP2VC5xIvhzDnlFVH0/vueT
4sfdoLATbIJGSPQKyxRBKgpRwl5ppff2pUAp+pNPFS1C4wrtjk4jF4uStJeJKUZLu0yo50aHylQT
EIEa6gA9Ol8Rs1TBqJKbBCrkNDNL+4wyD3hulHYCTStOmgyjt7OXVGZ2I9RAtuncscYL9U0wT8u0
iaTB1DIK0f6GLVIGaCSf5lzvjw6q8JfZ+qpAaCafQSrJCqMy+GG40KKSpFdTuBQlnGTFM2agatv5
VO97yy+9nCJhKmnYTC/F623e61XCHMa+FKiVrZRDxSHbNVtPtQRzp102KVR1X0rNg4+9+a9n3bQ1
KI/dhUqfeVrCwc/6qfRm3ErC9SCUPIPU9Dnauaejr8ZtNH0m9pn9yc8mPVFV8/c3HXXbq7yVM5PF
X7TyLhfrbaitzxYzu7G2bqcVFcwqjqI1O9hYyszNBi+vcp0JX3YdmsX82hbWL/R9ZAcVRc+n67sN
QVHqlMeF2g8ykmb1lzSdrDNPhcapp5TO6lblvpqp31RLoCo0BekQrVALUtm7p7xFCPhTT7FgV0uj
mhXKigl3JSPZBxgZVPjjvYye2Hzh+COtZk0UPENxqhtDh9lrs6Y96lPUJ6E5fyQQ+Hjrp5iy7WqJ
FAz7gqNsYc8Dd7+GSrv5nVSVs2f6VIC9Sx7NKaRcp93DaL7lUrzu+uY3275wfKsWBY7MI931bvYZ
N94n+91AMb0d5txoKNK8Wqo0CV/fpSfVA4jZzAGOPldRGmeud/mS0bmlmZsa2ZQsl0aLGb5HQk5D
+LmmfXG6P/KZ0TzbiegZg6t8DF36b0P+5cA06NX172eovH8J5552qJ8FLTyVG+sq32KnSUOwhocT
BE/PJ2m9J8V+p3ysTg/yW9WchWMVALTVOU75jU3GFndA08MGRdd7PfV0/bg7PVYzZnux7Jv++HOj
sDQqwrJZQQCvzTcIS3WQPBsf93nhv3u8nhsNGneS9nZ8YWfZKFeN0dR/0m4u7SsNs0/2F0/ffTrp
UEMqit7Eyo/ezmxXG4SlrSQcOkdzIcBdxQhM9Pvsndb3L6iJzCJNS6RamUXC513fM0Ja7TYV+Y5N
jJOEtpunJBNrMGLOhmMfpLUA0Q4lXPZH8bboDUcLLtuDzP+g+oMGKS8xWWZ5akLTP2/Qp/IZbbUb
jQ+d7+1qdPs02/CkXhddr1ZIz5Zob3Nr13dL+qeT/gF1M+r88w1aeNygucd/9rwlxgmGX6TqXMn3
TU8vY1iTiuBfNNog+d26uy2ppv1p2d6vkBgjNRkFtqVe/9WZYxewKf2YlNVIgloJ+57pHhNJai0d
i+70fIH4zrZH20IRA49ttsHb8f1m/Ty7lj7FW+2lyjy5qxxChw8Xw/4Wff9/b1Vfnw=='
]

{ #category : 'data' }
TextDetectionData class >> packedBa [
	"The table ba, packed."

	^ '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'
]

{ #category : 'data' }
TextDetectionData class >> packedBe [
	"The table be, packed."

	^ 'eF6NmbuOND8RxQfhoAMHlrCQkSowkoUcWMKAAQMGzB3ETSSEPBs5CYKQJ+It+JV7Zqe7d3f+9O7O
NzO7U12XU6dO+fumqebH5q9mmp+ZH5rfm++aH5mfm2Z+Yr5t/myG+YX5qfm++Y75tfmb+Zb5jfmj
+YH5lfmD+a35XvTmT7e/m1+av5h++8ftP/FrX/7S7V9f/6r53e2f8Su3f8dv3P7rXMop55JLKiXr
1XmtL1udNXvnvHd+puB9cjw458T7EKdMkZiLpCRjzllmb7PNWqxptZcx+9S3h36P0ed+de+avnd/
3e9PRuOh8hOm19d5vVvqerQ9rjsG8UmctyVE61wIkoOUKa621vrxGuu633HG9ZDn8zWflyB28tk0
fdx4ZgmO3+nNo8+l1MPV9usj23eDtlnu4GbY3PR2JhejF+8IwwvB+GUuYyPvpvLR2pzpGfK60rTV
xhg3idGmLFl99T76qCHL9C5ffDs7uNuS+LDHR2zBIUyIhKg5JHl7DrlFIeRPcvgItCwzh5DLFgl5
uiCTvLk5rD7xgff0tiSWJB6uk7tPR98yKHNLjhLYKd5GikIOk5PgUpqB/Az3BUVJp6KkiDvRgpuN
F1rp4DWHyflI/cmwUOV31s5FHseQEznsjtThVLZ0Q7Bekre0xPQ5KWxq7iXl3ku5m8h8jfwIMV6q
TB3zNoeQPwEmY8im/cFNZP3W2Zj0ysfrmc27v/IM21NlPkMOk2xJyCGZDDTsMsdTly7lONdkiMbs
nx6G6doWJFgRDRnHqDKZ9JJzSFlzeEbgtUcWsCUfc0iLBPUr2hW2hVk8X3ozhc2xKJeqqM2oZkN6
w02YW3aRKkSqDRVFSKokgJ1KVGDv5HDFdn9C+wJs0ObyitD5IDFop7hioUAfgnJI9OUS7IUV8pVt
iiPcJDYEmHY6iZCpxZ4WDEhEBfapHvUSs9qNp6LE2luvo/c6h+/86eTvb310mNZXeju+XelxHeFT
uEV/w81Q+iI8C8HaRfFWCuzlU1weyjPkj0l25TCmQ5W3BOq0g+FA8EMy4VkLIHlVitgvMLjqEcrD
YAY2ySbhJ1mbE/E52oNRlCR7cp1cqe9A+L4ox16GTPVKAbanMJYutqAowJpp7sD+QoI9FGVmW91i
mjSN0s+k1tErQFcTyOsqy05fJ7ZxBTqglyGa1dxrXA2dj0GB79KhnqeuPoAnHIfUVqGE5fS210uf
hrhxD54m/wUexsvUm3GjDIyQxTyi8IbGrdOxo6jRyfV+AJzb8cQ2jJEMdsMmi3F45Je9B8dg0afB
x8/Z8Gk3HPiQDsaX8SDfvX+i3BMyCrRWCrMMI7Ga3cH4Zsn37i4xb5msws+iggVV0wUP/aNubWO+
+uAZ2VAbxj3zUQHP98HFo02/ZQ1K5QFii59UVYXx3uqsSF/C4CHp7CbF8KWLKoNIiCxOx/DBXJ03
p9pNs1JQYfrPKEqqRWVXKyiTnBiBaLzUoEqeQ+SxJKRbabW53GvK8yHQ0G12vrh6ZKRGJCLDxbvu
gstBNWIIWbUAgEginRbIbxbHs+T9nb3REwPC8mHrCjFn10LFJByQZxFJ6ioIy8fPbOOFhyODKg84
QbgP9Lqv8Jyj76vQ7dIB1ULs0ySF/9webBOM7wUPo4JeanCxIIMgpSn6pJfcMZcOYYZXKSQ2q6pi
I3Fbodpwb4dNwDf+IaQ1ZDJ4iHK49nja3hsceCib97VCvM1JW2Qho/QyC3qk9dIrHd/2eiz5vT1t
v3exJZeZh94PWFOm1iZoe4oneNWZsvAadRKMva5j66+Kghq1kSmIDGA2IOwb/a7N0qAo6gI66bAF
m/Y29z6HDYQZtrQpUpi10RXAUxv5oxfYHxiQobI1zPIM8Ug970OmscPGKEXgidAVLifXeoZHkhaG
pKl1qvz0ZQz3cfbuZSoAOwNBhgxSKjQYYtPWEz8zaxZJRszh8MEr9yKDo6ZYkRa0GdY2VAbFCCqo
QvHKC1jVgMtID6/akPkCNrOJSRaysDB3tVOzOGrlTmCQFCoCgzLHW4xtmFfkULOrrsEJ6qHvtFyX
tYQEPFXYqEK7w6Y9erl9XpREL28BmceKACsQMTxRoC4p2GCpguky7J4W3d+H9PaiKJADGF70pcIe
jgl1CT2vDDtCGKjJMncc7qAZPbbPcVjoZSNuk6TbQXU1NHDY+bwSbKMSrTdKXNIBGfbN2HuDGgx8
KFHH4tQZS/8xT8CzNhxhpqoCux4ZJryoMj76jSkdc6Xx0gYNQDaRTR+1UvUDBFzfOmX3TF5VmSFF
K+fmFN7wgqvSOATAApi2DCdpisZy/MhL2LSM4i4kkMVZl6uUaEaGXRK81KnX0b/33eI56j8vCiEG
q5mLFmTjbIiOeViW2o/acZHBmGaX+xmE1tG99jCYrbYKZYe8ggv7ZGAEdFXlVAWDpxyGlznURVUP
NagGMlkdZMFUjtWVWpQWwnIuPSv7ModaVduiDbr50h7Vgzms4Ss2PGWO9ahgeaOa8iFsVkYI1qma
0ZUqBpZCzObGjCvljhV0Ey9TPmBvex2yq1sqhIwYZ0TBEonOhmE4Q0IJcp8IcuThQj1V+UMcwtiN
ErB82Ba0W2IDydO6+ybKLMj3qfcQnOPVoC+yWWapbDGxpQtkkVQrqKsIKlKb0zJ5uG4fq6VyzzRH
ahwPsEAoq+rpQKmXe16vl9pG14qgM2VkcQ5zUhPHWewKCmyVqWlvgPxsl6xtvr7TRxY5ZpPo3UBk
sbTCsIHZnyUV9GnKps78AE3Z/81hnJByRqEWhfM1oMxcGhzmVDeWzFUrZf2FyrBTM/uXIaPZTbU2
MG7VIl/gBB9rATOqak4JX5d9JUWUZCynkvygbahtQHQLCxlrR1Cijkx9fz9EvNumlWBk3a5R6qKC
mvOmsDSQskpRreRcY4ywICFrWFVxkXHC11q6cnxyqibUtJfINuWyLZfzeusvYEOhrOres5rzZSww
mYutrBrb2pzMdb31u5Y54aKMN+H0AdtwVskpCbJQaVZ1oVe5GBh/0pJ0XR7HmbFdakOPhYduUhxd
sBWtm+/2203OBxeXfe+DTWpzjQOQ9jDYLgapUzpc7yyy/V1Xs6QZafsxC3O7DT1m0TMWtVmRXuuE
xaR3dt19J93Oxywmtm6OBvvJIOzKcW88ufk8t3lszyeD2+Eg6GlwPwiauudgcXnJQ/L/x0GQniy1
3aBaxuB+z2Ww3NZxcbyeLl0y2fsx5LPBejaILHxa1APug0H/MOiOBi0iEk3FAlQ5RXMOg9a15tVg
V4PyoYvpjJ6DQV0z9UiOWQvxBdVXetinH+VBlzHd31cWGaPvDjFEjwAO+mgLm+33/+/oqt80vdpT
979q7BOJNYUDVI7godfl8joeuNsNrAGH7vP2fzO91aQ='
]

{ #category : 'data' }
TextDetectionData class >> packedBg [
	"The table bg, packed."

	^ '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
jXXo1kxPw306vPlKdvP5P6N+WYc='
]

{ #category : 'data' }
TextDetectionData class >> packedBr [
	"The table br, packed."

	^ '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'
]

{ #category : 'data' }
TextDetectionData class >> packedCa [
	"The table ca, packed."

	^ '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
jBf+5Ei1/x8AZlvs'
]

{ #category : 'data' }
TextDetectionData class >> packedCostsJa [
	"The table costs-ja, packed."

	^ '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
9wz3v6Dy4Cc='
]

{ #category : 'data' }
TextDetectionData class >> packedCostsKo [
	"The table costs-ko, packed."

	^ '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
pnWpVeaa7fM5UOmgeDWSYRH9/aot5P8DpUse8g=='
]

{ #category : 'data' }
TextDetectionData class >> packedCostsZhHans [
	"The table costs-zh-Hans, packed."

	^ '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
vWdT'
]

{ #category : 'data' }
TextDetectionData class >> packedCostsZhHant [
	"The table costs-zh-Hant, packed."

	^ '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
5yTE/MsW0V8RDXGmkP/fGzsXhfovNSRJ0w=='
]

{ #category : 'data' }
TextDetectionData class >> packedCs [
	"The table cs, packed."

	^ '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'
]

{ #category : 'data' }
TextDetectionData class >> packedCy [
	"The table cy, packed."

	^ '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
1xjNfoq+z53l9l+sBjv/HxukplM='
]

{ #category : 'data' }
TextDetectionData class >> packedDa [
	"The table da, packed."

	^ 'eF59l72uJDUQhTuYwIEDSzjwSkaqoAIHDizkwIGF6lHJyUh5GIQECAIiJERAwFc9Pzt371z67nT3
jPp0uarOOeUtxz/Hr8dv8tXxx/H38d3x7/HL8fPx5/GXfH38flnHD/Lp+OkyLt8e3x8/Sr58kzjK
9VNz4ZIHn5KlaxuiRaTJ2NNs25qctpnNtayNeNl7zuZf1uJuDRvLH+SQkSMPqlmz+zFu593TkkKE
lLVKiSm0OmKOJWsT7UPL9fn1QK59vfadNZXego2WaotN4rBYaxrdEsvTWorYUBtzAr+/YHnUrLEX
Ca2F1FMRwJql5C5Weu+afaXquVmf9nTojB6zXKQK681SS7NMsWpfMjtvqb1ZH2Rv1OCG3dvfRGJV
ErkKqJSjyAyJ761RW5B7+hKvNT1TnNebtWNPTYkrEmvLfYRJnqnobJUit0r43Tth97a3R5hJZg3q
LdTCpW+6S2l7nR5TqnKdcz/V9by33EMbPWinPs0bM2ahtqlaJVCDHcWax+zjrOm9vM2iFfKDO6ot
xRIpSY5Z8tSpA2QnseWlWdz4Zd2RaUdOofdWTClv7JYzkW2W4cjcsw2x1ob1e4FuMVds1KWrJE10
0t9DnqWvumaj5lpt9jmhxnquD4TZsbQUpFDbwm2WxRtyWYuY3btFnsQDO22+QbZYVEMlZqcyNeUJ
47KOKXsOoQiVCpH1HMueqD9GWL7ESMREaSlln9C/1jGqOIdUhQT3cqCTYt/aMkceWmtmoVUab4g1
W8iuHmpNV2TdG2j2RjbT8oraiQjWNLHmbGgs6zRCUqEW6SvhxgNxfwNE49Wltp5gOGTtplWPtG1A
1lLmvD5bvuBedfYVydQVTfoqs25OuY5V+zzZVyAQIddcz9QdO65UvSMKi2Ip7kOSQ0FsxZfAL9Vb
AnA/GuovGDOsxAqDlwedSU1qqWQkbqTh+hTZGML0zzMX5kLW2dmaWyFsQjQzwttKxjKou9P1dC3P
d3yubYN7sa2Cm7SIPyKSbkhd+lrNnAlol5Wtk7iPpnDqM62g0mF8DoYyMkhyKyuTp4n7kBsdLbJn
BvlPAStRaiMlbJzZ7UDRt9PJXK7rnRdcHVgsDqoX0QkrTKdKLEbsvllTBJS99dOuTZ1Pdi3OeHgX
COE2hpk1ZwIlwgIr8rxFFGyJd71hAqTVEpSVbnH/w2hDEfUlpboTI4P3vz+KBaUr/ucH3Km0yRVe
TRX7ia3Z1Qyej/OHGJBxqRDOT5CAoianlc8EDNAnS3sRc9iRKCORGED8Q+BCni4xWDOk5TEm1W1P
OtnbZQq9907mZodYMAQfRQHLzJMaGEb0PEzeDBa7bMwtYnqIil7kPSwUN9vz0V77C8yt3LsxFaQk
rBHbjaoWYmrpmsxzH97lybNriGeFY+Hk5Dl8Wl4thHGyP8AGHK+QHq6wsJKArJILfdcpJpLXWi9x
YhkR5EhTI9YX/EzWCekZUt4rn25SXmERIz10LuQKhFtT7684UhbTcb6MuSsSdhYgrzJ7zIHaBGL2
bax2r3ZzsPpE2MdqUZaK84aNUMI+LZBsXd6mNXHscZYofxkTrTC/FLJUHWgs0EA3wrq2IzHEG/LL
AxJoaJ3BDP3QpwZUxmah5bn72mvk3sfL4hZ2NSU6kn1aLyFjEUZXGmQCOQezvL9EUg5fKeVR3+md
NTZmWStz9QkyOPLVcpe7rMI6xazcPBJGi+40OJIBlj9EmiMZsCCJicxAYpqqr5EPSpTD2H0hzDsS
l9c7sjny8lFM9mC0g2l/XW0+kdD2gRSQ+RkZH0geTuwwfaEdB7s4soIcJ5IN2ocxk6+2ljvyXO0T
Mp/I/bn/96YcVOh/kfIW+VmcF58OuSERkM23p3gfZ003JJx4iWS1F3ZQjXmZHVk9RWNvg34cyYaQ
ITf3C2MAGc7Visf0yVt1+2plXJHiyPUSeavQR8jwFhlOL7jexXnupifj17ekyXe5eALs2D6D4gPU
7rXNfqJ9ISoeAsc9Uf4YJnzvDX3yf4UZrvp8b0TV/gN1m1XS'
]

{ #category : 'data' }
TextDetectionData class >> packedDe [
	"The table de, packed."

	^ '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
HZy0GLL0BJ1TVzRdPeMKv/iOjdf/A7iadTA='
]

{ #category : 'data' }
TextDetectionData class >> packedEl [
	"The table el, packed."

	^ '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'
]

{ #category : 'data' }
TextDetectionData class >> packedEn [
	"The table en, packed."

	^ 'eF59VrGOK8kN1N4J8ARtgIBpgAfwAAYMOmDAoIMOOugfuI/wn/kT/EsGDBgOHBlw5OCKM1qtbGuv
n7Q7Dzs1JIvF4vzR/nD7x+3PH7+7/fv2r9tfb/+8/cd++viT8Q8/3f5maj/f/vLx+49fbn//+JG5
MbHgH6kyC7EzNVUK62ldfGycie/CFT4LlzHafYwcY82Ve87s+Euorj1jr961ybb9OAWY/bxMGi7M
pmL40ejoEq01EXXxnl3W/ASt/Qi8dm6OJubHmEre8Wm5ia113zT6dq17E6GRSoEuZN+8WhfcnI0m
c8SRnZV4jqExRj9he2Su/XXG2Pfk7tpctYECcyCZO7uFpnfjGWeUOeZ+pItfsY9JxiQiruGgVdUb
shRV7b27zBci8zNc7iMoLRv32UaKZ4vdnCWye+xx1YayRjwrO5M8RrOwFkqUUT0b2URpesqoJCtE
R2/G/kwSp+82mke/x4i2UJtSH6IiYVszhsnIq8nzk/xKMbYsAnEQCVRhxAdJ59aMoRCLYrKeHQUc
FxTcVN/mEb236Oibudth2ywO9+24v8sjyUz8b8fFRzEZqM0PV25p6BhFSlM0JRA/UFuFGyPySUk8
alPnho41MCOdLEEkmy1KD5MKMkZx+cJk7hYHIakeSBSNM6LtaDdkgXZHl9lXiWScXR+XoBeSTHJq
ZM3J1Uy4I1pT86mupZJLhaXj9ZiDBIwmxkyQnuE2ooN5NMYEIs2O8Prs1XpRJeQezcFkOtGMpr3x
bhjZzLQZ6VIMjC85Xhc5eShg0UfyXgrGID3z27zueInWX37qbr2p8GECJiFocDqEIG1PDu/Oq54D
AzjHbT10nes+IMQOgVFVaR0qASXo20Yn3GlFcY8OjDPXR5K7JalFizygScV9fZ5S0w1TQN9mnkHG
GW0+4uWWBGvgDTGLSQzNgJdM646SE5pcD/nO+DKi2FyGYHdo7tgQr1NAk90RwzJKk+UlaPg5cA8k
rmkf1QBMasuO0vAQ8OEDtYHfLybjtQET4iLnSRLSNsoBHXjYgQsFNxDNfn/u0KEaoRRBc9EB2coK
X5mYJThnfOr3jFQFXhPQD6jqUGMYAw5NBMEMaECeoXyWFP6sCxLYGP0GkzI8HcMMTaBzKOpW44Y/
Y15fvPzl9H63sgSYtzAi1hXMnTAKXREk2tvK+iYsHEgeHUZitXrKvUiUwc+V0RuYxY3OzMpGUFQd
mKPB6lZmaNDCcK1nnx/8xLzfgRnAoFNLIAyYDqS57GoRIr4rDhaE3GA8Ak4G0sPIEqZbknOtNeVt
bbYF6gBxHKzzUCiGN1YOyF0nLPj15ueRO4SIorAlbGDFiPRVZUatGkzLsd5FWxumKoLmweNGglPD
wiMCfOIzB38D42JQrmjhcjNa6FoX7NKC+fweht1GBUOUO/UFXrBgR68k5f9gVawgyaNWItZ2EekH
ppvI/IKNb6OJ1zLF5qSCoUqaB95NYGVSCxzR6H9BAthx1qa1b1EbdNKn3U8YFsYY9LZzleQdswaL
tYY1CloBMyzhC5b8TZIYU6pRFsGEY5ph/gXr7YKhtjfhYArwLOzeWogZVq8asMs77OUJ2+9gtTLI
tJZFwmWx7GYDJ2V2Z5LjHYw3VlSDLDBlfDqmljmjVE8vmI31Ntod0TDLSFJheLCFSlIfsMzjG9it
/SaMv4FhIwLWALtn+4QxfcJ+I0n6jHY8YO0rGn0DY4NO8D2ThNMePspcCpZ5RltPBT9PK590fK2c
GKsAgfDGgZfEC4ZNvtbbdme98VbL2SGUeieEo+CdYSvkIZeOsR9fUQ73OGqVQcpSY1qLbhrJOQHQ
/4Am+b9FXIf4V9FkFcU='
]

{ #category : 'data' }
TextDetectionData class >> packedEo [
	"The table eo, packed."

	^ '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
7Z7TOrfHDIGtGzsLLmzK8/T/o+f2HP8Ha5MZig=='
]

{ #category : 'data' }
TextDetectionData class >> packedEs [
	"The table es, packed."

	^ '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'
]

{ #category : 'data' }
TextDetectionData class >> packedEt [
	"The table et, packed."

	^ 'eF6tWbuObDsR7ZG2hAMjWboVFFKBHFTgwEK+yAgDBswlIEJ8Az/Ct/AN5HwHMRIEBEQIIgJWeT+7
p885PYh97nT39PReXY9Vq6p8v3/76+1ft//c/h2/evvd2++Xsvx8acvPlh/e/rL88vaHZSw/iN9b
vrn9Pcryk+Wntz/e/vn2tvSlxu++fRO/s/x4+fXbt5df3f7x9pu3r25/W75efrH8aPnt7U+3P799
K4QgIvhhDp4ChVDxIyGWlIoopcg55lpba73V1mu2pzbGqLWPPhp+xuj466ijp+yXUksauZUx8F7J
bbRiH2+9tyQerwaN/UrjvPp4uFrGB1z1HINEZmKCgZFL8IEp5ZRqitRz7iWX/ZbL4xPEkYeLPib1
JSYvGlSoDC8p5FQ5D1WOVeL56bI+4Sr5AlPOTxDwYKBmF0Ygzr4oCRE+zTKS8PXb437TDrG6r+P4
xlJc8qmqT5p8jMKIPoCi1zQ05aih5pTtlosZtdprOF16nW6XdthXfCH4GRTRE/KW7I74CaWkWVWp
V6D03bn6EL/7uAJ5hBSiiKc4nEaK0Vv8iEqBMwVkkUFyhumM312qL/kP1ZmvVcUlIYGVjczfXLXW
pFyQqd2uutpR2/bQDuPygcfqNBWXG3siI3UbgAukQ2pKSIhI2W8sl6dWDj9rufDFwxyUh1IMEbXi
WQrCKNwy/sG+mspG8JNxK93vQrq9ziOVBVwKlsOcmipelQz/zXbcp4FiOr/9wtzTxcv74F/1udVQ
soYEh9XrQJl4KV2RD2WEQHvbPz2NmtVb8I19s7EfhVK6rz5m8oo4sgRwRsFiClKHFuARs6QV4fC3
rwpw5Uk7GBCyAznAaeREQQ9i4KHeck2Qi4SqFu1b3PZ84Dft5VkFl+qL1+g9Stcn0RI490gUtDU1
STDzynRuhr4ffGn15PVVD6BuHJFigiFIrPNcA9xmZCd1ELq3Unu+JvEuXA8mGp4HgXwpjBqmqJ6a
Jw4wKmckCSHluCdwS/Tk23zY43rEF/xLVKBzNYMzqklVGA+LdGNYY9RHae1ZacmzN/sIzUtEfkmc
ecwQeiZcEBfED/qnoq3WK3Wn92ZfO7w+7GuuBY3Z5QwdRBiR4abkgpi/MDiYvee3t0Ov1nJ4tLx2
D57k6nIR6B+Uj9KgwNAD5LdAr/CWbPJ3lFbbQran4gxIg74wKRR+6h/am0L/XAhcUkkNfKnoHdbJ
njWifhGd3fWQFyQO+YVOx4gGhK4B9NxAMGizBJ/SQ5soe2lsz+XKF+ifQkUT9K8J+k+Av6BfI3RJ
5Ju083iqnBYDfRRVqDLyqpm4qKtRoDQyMqqCBmgnyoTe3ft49VJ1Cb0DYeMo3cgLPOQDWQALM0ff
L3K0vdB81fs8zvaGV6hbiLwfgvrA0CGerWmAj/gW3EIt8mO/1OPh3dggaD5sNdEx+5g4WQOK0NDJ
fuoDYqHjI9eCJmR2oTTgLhApM6YOqDKCnRLwZPv6fHqe14f8TrV1uOABZ7KJ2E2RSWyyKtCXkQJD
DB+cu5OT/JDffEMvgsMK0igMxUOPVrQpg5JR5zyUuylqnxNUB7fXuaBPSb1vS6XoyFwkZAp+sEcR
g0LIhMxPgNJ+fOxCc5BhdAsOLZOR7oFp0sc1MBBmfgjRFy64J5lAYd8SCtdnHtDnLqsuZa0Devt8
uHh6gWCSA2rBZB+ikHj44BvPUGuKyMXyIb4seTaXbtOoZkjo0IrGvvVrekzoFy6ovEe/cR2drkJF
GZMB5i0UjJGkd0IP7f2Ztj/lUByUXMQs1EpZMElFxryWMBTkbg2iNauY5/3jExeUqmDuablYh8SF
kQY6lSffYgulrNvBYIdix0iMhyFhxiLOn1nV0HZ7D9RIEf0NeBl4+oDXGu14qHRCqoMzArGxkiy2
u1hAktZwfwFPNjxr9mYaxhHA0GqLued3YZH5645XNzxd8TTPXobJcOu/wTuABAsqb1lfnd4N5LkK
XPHiIx5SYvat/Ry0BKrZA5gQdn93PkFSTn+9l0rZWAJ9woqDzWbFayfei9U2eNoXD/v0al9rh79k
DYosSm5AMQ7TZHOeNvpjYsaQBt2DxQ57gzL+BrFvhlfrtI9etq+jE5326WofJF7TxBMscZZgBNph
CMbX85pfOU1aByNZn8E/TC+fxuNgeNV44div+b1m9VLiW34xgWeMHNCsYOsqFhBkDy82fxNK+ph/
ns9oD/Oa2aexpmf21XraF6ypItwHsFztk/VXj4aILSYQ+AJGko26dq9yw2IoW/zqy/loY1HsBpt9
pPCXBzr5YR+GuSuefBHv4q/xTm3xRavb8WjDc86yO/WFn+dj599n8PqJ51FDR+mvcPKAZ88OW698
Dm+593e84K/kwjhtwYQBcju1foQqcSte+CieqC29kZO1N+wzsM9hHmKc3DDw0JdwmMMvd0vwRTBL
2mmQJBAvrv7GBDz8B74YHuYs58B03jNx/YLw3l+ViYe4AWni6cQr5u+KN4UvmOjT8/yuLQXnOSce
5qCI+TkK8OrEK0ta8V6OH8clXe1zEy/seNBrJOQJHj+6vb1rpwYFhwaaHFKstt3jJCHShucMr7xs
Xx1LxIIbDe+I39VfbB8r3oxbuIsZ/w94uuFZtfnD0/AJOPyBEbESHW70llcgDeyFhudas8Oc9DF/
cbqGUpv2qRlmeCKrfRe81Vk/ZhPeVNDfsS+sb5l9GfJsMzQGXTSkEbERh3u8/rJ9brUP2kfONuu4
4mnFoRCaJPASOtzreJjHaMXDmhCii7ZCYOavOAaAffRRvNU+zsFOdLA7G54TMfuueC8C1s4bHlZV
y4es+Tjwdn99sFHtTozpiR64V/EQ3Hmj+7x9oYcDjyae3OPt/mJioWmff2fgtX/4vshpn5x4ceJR
CXv8+lYec96l593I4nd7j2fbZiyGhyHkwOuv5cPf/r94DhP5iucmnr/HCx+2r0LtsPTiEDrZcQ5D
YrF0YFvBDzg+gcTOKZG4iOPbOZphS8CQY01YR1pPyO1YBRWLAzr7vxXYPzijyeFcx+xLUAbbPwQH
M9Li9cjhsgvFd2fxXv4L0b7ZJw=='
]

{ #category : 'data' }
TextDetectionData class >> packedFa [
	"The table fa, packed."

	^ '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'
]

{ #category : 'data' }
TextDetectionData class >> packedFi [
	"The table fi, packed."

	^ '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
zC15ZSX0X/4FrtQ='
]

{ #category : 'data' }
TextDetectionData class >> packedFr [
	"The table fr, packed."

	^ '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'
]

{ #category : 'data' }
TextDetectionData class >> packedGa [
	"The table ga, packed."

	^ 'eF6NVz2va0sNzZN2MYULS8/FIA2ShVy4cDFCU4zQgIZ/yk8DiQIKGpAoEAXLOzu5yT3n3EfuydfN
XvHHrLXstNs/bn+5/f32r9t/VPRn/dXtT/prbVp/+umYxx9uf779++jHb2//1d/c/nn76+1vx++P
P6oev2MhZq4ildVEuNUQ5qbaPVytqtZmanPuiL3wD7exz8flnY6YI+beU3fsPnvsfLt2x+feyHFd
Xbr6/nibnVZUlmrsNFyERCeJmHm33sOrXBeO8RHddx1k1nnGIX1zN6mDLQSZ6m5jtyrIfO9MYWaG
15ddaOkc5hxA7ybWuIe0JmtsH7P3pq3WlrHXC2zen/umSepGaoXXaGY8tqhI2NYhrhWxa927TaDv
X4CnK4O+yiiGszGLrFuFrcvZZVNHUrJlZ6/HeG3b1YM+JSg8qBlRjzqUYpM3xgW4PAJ1s/gLYpw9
uH9VXkqompG87F69cl/SasEJ+Ro+qrWmnh0bZ9H9/iVz3esuvVhTqj5lD9HKgbqZ8Ymt7ugAeISu
jXGh9xuaF4jGrfHACZMUaUHEpjMQebiiNSYfj3o8zruMPmgOXGPeouCYcf6e5dl2njZVL4hf98dj
2xS01JF9pdBku21QT0zRbNXG7vEW1F7QuqkTGFGsOiGSuvg0UNf6VhDVJblWL6aibrAoj+PBNXaU
CpZH4Z3BBJSrVtEVnR6RbBHNNo2TLeMEjXvXoidbKvKVkO7WqEVvlVuH/iK8gWlaFWzp48m1/XgF
pkIYSBQX4RUztdYJhWtzhcq8Gq6MJOV8xT25ZuSGexCjbneqm8FsHBbUDoU2HKhdV8c3xp3PPhAH
THVcyHt5dYe43G8rbWQtrb33z6R99bxMQiiy2nkgf7Roog2ColtHI1DV2fPex6Nl+5L6XWOEjjPU
xF1PNffWqMKgfKTGaoPc5+rRz5rXu7fQLOgOdFbgL1C6BOqGNYJpKCgl1lLf5xHN/d50MHVn5g06
K5Ge6hpcathA9TimVt3Gq6b3izX5FiszrMAJSjoIfGrXNponi8PgFjDrV5bGN8rjgbyoKbUpBSRz
IRhw+qBE28hD5lpvtcaD5Ce6VNLWBUSjba2nBWuQVrxBMKE+zOb+6nZAGugNtFl3aoLbTj+AoSts
yWitM1dDG/dTbfHQKSmpGg1UuFteXndFwoicg0B41FHnU5kvIr3rWwlKkKIKZTecru6KI4OXQTMo
H66FMl6KfePagaAMH8RNk2u1YjIxZt/OuQY6mK34su5CBbFwLi0haQbBKBzeApmEm6ZEv/X7tfco
4YY00SN4v7orWmAL71M3cwWYszALMVKnRX9o9HmC3g8cUktigD5wby5zI4F5igFEZ/x3T2/pn43g
UfYCrTGM9rHBcNSJRvOZGIZPT9Kduvr8zMsuivJ6rCNTMfet5iNTCWwEOYoDdJn9C3THbgFTWmWD
aJw2K/U8054f4cnH000+ojGzBUMH6M2gjWysMZeiogts4axifBr8NrLPgb/0vrOzkNYzkI4x53dc
e0UXuH4PFK4ZS3E8GmkkpwGsNhL+JVvA1B4hJZT2Ahq7g3K0y4QWJAQNfM01JkmmCo52YdxiasIP
tOV6AU/lwOaG5ecLUz2gRHMIsOma7ti0tlnzmYsNRn4JlNHX5+C1xZlgfIwEQHUSwyOTz4a2A+3f
ods7ujkRpSsoNjW4OVQtRGkxYwEN9kjEF7Hnxrw0xeQFV+eA2DRQjdgYCxvYwBqAAR5zfYonEARo
KAzbzRyKFQZoMADonuhqr+h09sp3JO963GNf6P4RnRurv8cu5yM4DV1hgkmipR1ACxZHUODMvGNf
6JZo/yLzXCuzbswSbgOTu6gvysXjQusdPX+Ezlnf2jgz94XV/oHG4vkBfdWNszk2/xDN9IYmepR9
fgllbKZEc8X5wH59HYxVF78S5uiZuZ3oz1If6/aMDTReZGzY4v+JLkALVuTUErqWaPqGjl9An3VL
op+ZF9gi0CS/hOZ1dQ3ioMwcaCl8j81Ay49jY0qh0Vfs7+rGIKA3dPZcniTfZcmP0e+Zg9xPtOxS
zp5/ROs7enxOtjNzfaLxor2j5Q1dvmPLgoFDU9k53DEu8RMGLoeQWBkVBolfoPaI23IhyN8ZmOYV
Hx74FYHfbg2bJraFiaU2XREzfN1dcXL03r/aNA/+HyS3v8A='
]

{ #category : 'data' }
TextDetectionData class >> packedGd [
	"The table gd, packed."

	^ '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'
]

{ #category : 'data' }
TextDetectionData class >> packedHe [
	"The table he, packed."

	^ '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'
]

{ #category : 'data' }
TextDetectionData class >> packedHr [
	"The table hr, packed."

	^ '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
2zSCUza/csqO839jN/yH'
]

{ #category : 'data' }
TextDetectionData class >> packedHu [
	"The table hu, packed."

	^ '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
dRncGP+bEKeDfTx447P1vyrIDNw='
]

{ #category : 'data' }
TextDetectionData class >> packedId [
	"The table id, packed."

	^ 'eF51Vr2ONEUM3GCDDjowogMjGcmBAwcOHHTQQQd+VJ6BJwIJIRAhEhEB1TO3fD9335x2Z+6uq22X
q9zznX7/+PPxk47HP4/fHr8+fn/8oT88/nr8/fj38bP+qPL4hQYRd2HmwXhmpmD8RSWGpdqIVbmr
su5rzsj+9MpctWPulZ5r1Uqsq9g1E5uV+rU4375W9CmsQxUhFAFbcBCRmEzxTBtYty/Iqvsxi6Op
a9vh3YRDRxSr9bmLV07XC7APYK/rMffI5mLdo/eJEhxPiEqZJTor+E5o4ifnFc2L7BkBiGmzcLPh
WOvkVhoxnXfemS0UOe/EDkHMCsZUUEuXMRsNUTH1DOVdX12zuvfp3jhmC/AaNBGYRs5pFTNGxafV
cUNaNE+hJDRkgCgsxo12lM50HTNOLusszbcoT+yeTiiuo27lkQu3nlKyApCVB4KvmRcJCNU2ncaj
/dibRmd2lIRSwjTDeO+7H3mqv7PT+ZyZhE2ozMspcfOGff3sKmeVzbM682QWXn01n7MvEJcKogit
HOiLl0IbyoWmxkXyvAMGIE9x6WZoogxW8uki5HFquSC1JzS3AT0/qK17IyQSOWmbCnpTpkYgSlem
8wmxIBWItqaDudxtkUOS1vzIxVH9Qv0MSVNAFuOSPmrZV1oX2QQl85AxeNjo1MFyHwQK4ZjD2Knl
03VMUSNaILE85Ru7kxYJo0+gBsaRS/Rropj1EgyhbTN0SfYZEj5SNeQpMCM42+NriZUckllGNxYo
EimS5JGn2r4TA0N7Isjch+R9kZxdxRtc0gxiPooBHehRScAM4+R0NLZf9gTJkKXjs0cPUcjSF8np
0z7it6NkMHxMufe6/XK8KNAukpIOvzhNeD/QWjN4n/f83/sX7lhMm1dAU8cElgYLY3gI/iMJQY1L
8mpZL+NEkT/dIZYtvVwCzilltAPDCDzD+695dFvgEj/3RPfYpK8UeH+UBXgzxmrd/cUtvx6sKJ9g
aqQtLgNwwFsQJ343D/Nxd+9I/637Vl0aZNg3erOhEu3TxCeZFrNhhzOFTv9wx9S5hlLnDnmxoSHI
5VzFGDEgFC6VTZDAl5dVuxQpZ44jKchxFDbBDvfO7Z1gEAVb8rE+vuF9jH/MyjPHHFIuj3eQrAeh
AIVTMOrQDz3zG+MyPD0mvIZt52uIo5UTfDYQxpg+QE3WgInLcb+UjJVa7y8oi4VoMlTrkApxNSIf
swTCXfQRhDi6GLKRfDqqOO1xmdjjY8imZztHnaY5PjZQVNkwmzhGIMRp7yHQGA6ifmSlgXHZrRdm
JtS5+UA+iFLQCOrXQDMD46LBKNQIut++cHjeUcYXE+McdwjxBjFYc6M8iGzjOFrJ74tHFIZyBZ7C
h6BnRNEnhP95lM+vcUHg/oACQLOdxFojpbijvIcgsd5AFpw7Bo4HONo2huUVBdrMfhuFP4eg+aBW
AkpBLQp+UYsCspz2HLrfR0G9w+lABlRDTeFEqCf6MoyuHB9A6LxXDOgWzqI+MCp26wMH+LcgOCvR
RdcbokfKuo+0X5DnxxD9FmTNaB9AwOdwJIbDDtUjx74gG7T1hugHkAdek+BjRDjlIyQOAVzhFwSM
7fdvFwaAMnI7byQ4WXGSwdM4nAXns/fXCXEGxfVi9hzP43lIwEPyLPbLLzikzzvcnv1t+Wca6/8B
i9zE2A=='
]

{ #category : 'data' }
TextDetectionData class >> packedIs [
	"The table is, packed."

	^ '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'
]

{ #category : 'data' }
TextDetectionData class >> packedIt [
	"The table it, packed."

	^ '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'
]

{ #category : 'data' }
TextDetectionData class >> packedKk [
	"The table kk, packed."

	^ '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'
]

{ #category : 'data' }
TextDetectionData class >> packedKy [
	"The table ky, packed."

	^ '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'
]

{ #category : 'data' }
TextDetectionData class >> packedLt [
	"The table lt, packed."

	^ 'eF6VWD+PezsRzUpGcmGQJUZinmShKVy4GIQBIwwYMA9RUbzP8GpKej4LX4CGb0RJjURFwRnfm+Te
JLu/5Wo3m2STc+fPmTMz/tHbD96+ffvL218vf3v7jnz/7btvP37789tX8kNJrrrufuN+7n7rpvuV
+/3l7+6n7tfua9fcz9xwv7v86/LPy7/dT9yf3B/evpbvuV9e/iFfXf7r/nj5j/uF+ybGSImYSSJH
wvPQKMYUs6RctZDy5N6ScJmpt1p7a1pnnX3gxRizz9nbnHPYT9Xgeh914gNz6lC8Ncb6P95QZcKz
Gef6M8vcr7Ee+3y6NNaSmPCbQ4JZUWnGAIu1lTR6pcoz5TnEPpyv36onjDZu7w9RnzWHpiUIsCW0
GXMKpc1kNqdYzc0J4DTbkzX9ZmHfbsMaVUrI6l2JnPBKk6QEv1KaNcOyNmsFMsOVJ9/aKQZ4RupV
S9SSveacSiiDcoWzk6TCpmgGJjia5TF2cLPVu8PD7hdGSokKMhcROwqJe4h4LFpSrxrnit3y/L3Y
maNjjx1pyFxDkuotHyXUGYUjviA6i7IgcFpeosCa+ztq/80gla+aYi8StLBwkIkUU+pABcWQdM5w
thbJhyDdrDS8FcC2vabqtRSfZw0lw91QKjGRFPOxCmsRxM1uXu/O3kJ/Mw9PkCipEVYkjpmbgG0U
Inf7y6P0BH5zI8olq0wZm3Xj4PV4gG8zN99nx++Ew7gLnjVt0W5t9SMJNTEJLEzyinft9AS8a76J
UCkakEdGBGe0ou2TxhhVYChKdjbE9Z6KK3nbtVxXwVo+aARWgrOIH6PcIuhlSgA4Ba3EUgG4InLg
3dUmEPN0A8A1n0oJWltQ8DgHmoUTae8ortkCJEUaz9qQ2fpE47q/KrjDWJoxQzGbYvGojZzBuMwh
og5AEKOQctaE0OHhuSr6ONmr08+cQF+UQUZCKRYe0VNGoan0XhjsyDpbPhVnfSyKm/NwdqjALgkr
I6HMADHNfXKFQCWSrADrusj3CDeu1sHMtmgcqWimWmrKgjqXzMimy7AMX2qxIOd1Xa21Mcb86ELk
ukdC4aN6cIEYUVuZxY1Kry0RFKJaZlN+dra2fk/2sPfdiChHWhJKjDDyEAmUQHCYBYlGOUhSUURQ
HokyVypu3Juj0fSiA+WfgkqSjNhFCD2DQtqHQruogShdQGN9yuxKQz9kNtoHUfHgFzoZJAD++9hj
g6OQdIZJkNKet08/ONufFCZV31sJow3fah7FV8SpsdVwRuEkQuCGVKQrPetdL49woXr4GEdi1G6q
hNaDdCT4x/YBauibMsbKqbzK5e3tbD+eBR1YpE9YB1ZA6GqV7Gcw/4S7wUGR53wJ96B/oL2ETGhB
vZjOQfxmCKGF2rsUVUNKiB2d+uw1iL32UxTL5OEFQCUVP+A0OiyKCjMF/oNgKZnTxcw6KsqhE+6J
KUsgsoaEtiMQXZQTxKiQTA5kwwQKcA6PcuDGzXweX3R2ThdRCQgRd2gGg8c0BWQDnjkCOKmG9Vk4
7yMJo/HjAYMUmti0cYrh/ZoEIO9g3p6Lm7dpRbKUJ98vZIVfCurIFBdxQ4+0ZoOrQbQQdmhiU7W+
hQhU8GBv+hjI5r0zWq2g8UBSwX3cb4SE1OKmyW/W5NoBh9diXfFIlPquswEEy0iCTF9R+YxBiTlw
3BgKoa/SgBMFhOxfguvzcqvnzpso3EMEVQmbVeVzNJ7wMxg1wBtXE4QTREGCI9vMaQikSa0xSpZj
e36/LjB+qFZoG2Y7h3BhHsHotPtUNsfcSVDev9Qt7zq+1TB1ZhTwZOo7xVQ9QFI60ONLNPbIPyYu
RYWgLXR0mJJzxWi1FY8R5UV1vdsthk2pmOrqBTI+MF+jsCF8W8HXdK3K+jk4N2y2NGMwQqEYkF8K
NOL+7whr+aok+cux04G8xW5wJTD5nqaPUHyTzsUkWij8LCSv0KZrNlg2mwcx4uDCQObscfFRAzaX
G0U+IQHFKssuBttso4rF+o+1W/t2GTwwBGEALQ/S+Yo4xawbuVuHwy4AcYcsoYldrZsOujTT51OL
jaKBtR2g1VQEo4RC1Ou2G0mwWWLTu+3j+KEwyceARrICkLbIEhYRmzY/gsMkfoDDEO2QfcgOYiNW
j3s8aYOL+H0XbrWVs3Vo6GKzubW45GUr6lutoEfMoLliv0NPWoqJwkAZl6WUfTlb7+IOc4MNMFgq
zeN4ZdO+n1oo4odw4wFOCN+AGAYbxxdK3CMKr6FME1PnDa7scPkBrl3hfOAQIGCL17Ya4K/w1TLc
7EtwtM2JW2McDoO4j9bJZzzNFbdLNrimaIzmZT7DRd3x1ugJroe4ANkDJx7h0ooh+heGz9SoMQWs
npkQmFDixGxnjTFZ226JT5Ps+8KHpqNNMxYnuVqXrToA16xtm3Xpap0nxC7e2u7eu+5XMuvOcFaf
+QZXTs4Gh3loeZfmC0utXABXy4JbaBtcLmPBMVYh3eGQjeCTHWOkk3V0Twod4PgFXPQnOOQgWHL3
vC4g5qOz6DY36/IOJze4TmfrcPvgHkXkjoaWv8HV0lIxs+QMF6x+t2s5a7E7hS2FAxxdrfsITm9w
kIzo/bFKz6kdmFDAN5yWLLhow5kVZA6Aw217PMF9STyHnRAxugUT4LAlR7EyioDrBJHq+f+EIxxP
4LQDKx4bHEPPUOc5+7XiHeHae3AHphgcVhCDW7HDwDhtasxjgwvllgvkFj3J0wq9n68kgKZ7B67f
4A4L6MKhyTtIeOnsDkf5Ga7lh30WaEs4KfJTXiEeSIUvtK/HmCDELzgGHBuc3OGiwc13ObxNn95v
1jHgMjIB69jM260Ln9m23R3OyYLTtbzbBevSHW4t77qyu+D4Gnx+nFs2W/0Ol3e4dIZzVzj9zFkA
Jqfodzi0YezJEXA+4KSiQeCxSuaCowdaW8aC+xAQSZeExplwFAAxIPGwzttpR2/Z4CjfzLvCjY+s
88giNmmcHPDmrFiDwH67wckJLvpBccPzj1ndnQUcjj2VgiUUZ5/YVyAEYEXGEVkzMl6DZ2X7sXl9
LDhZ1i3jrtYBTodZd4TDlIufsWzzR5G6Zna4j+HCEY6geGi241j2dETtIwAO+2e2BdTO7xhnNGRP
c1rzXUvYDa5HC9lWVKMmFHbrP8ar+wzuows4npB9qMBhMc5jsHODJLJNAThnQA7kYT1+Z0oO8X8x
+7Hd'
]

{ #category : 'data' }
TextDetectionData class >> packedLv [
	"The table lv, packed."

	^ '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'
]

{ #category : 'data' }
TextDetectionData class >> packedMk [
	"The table mk, packed."

	^ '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'
]

{ #category : 'data' }
TextDetectionData class >> packedMn [
	"The table mn, packed."

	^ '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
l96nM/slD+3/AA9mbMs='
]

{ #category : 'data' }
TextDetectionData class >> packedMs [
	"The table ms, packed."

	^ 'eF5lVr1uBDcPPCMLQ4WAEAgLBVDBgkBYsGChQoUKFkGKAN8zfK+WV0uZIm+QIqPd+4l9a1h7hkWR
w5mh7kf56fbH7a/bnx//u/39+cvn7/Lzx/8/fvj89ePj87fbP8RErfbWGjd8bq1aq9SkO6uLsM/M
lWMv+zEvh7l7xLTMMT3cE8tYw2a6tip2bsy4XsPq6F1YBcd3IirRHK+m3ZsGIsa8dq4rw0i2Q62X
UK0mTVFDNrGKE2WNqX0kIs6gvYxIsiK9V7VajRlbLVpn0pFdPbXl8I0gPc/aLGkc4kpuVsJUFBmw
k0xTTcP6WmOtM8OuacXk6NSbaGu9caXSeRQGpq4KDNLz8Yxz9VUFfbTKEiUBXqsnKbNFKgoQzrR8
PRZRrDhKCmpk3F2arcZGEcMGKmq7pAvyws+MdVgBQRTTq7beO9sU7RSSEoGmAXT4/XwQaKuMCpI7
qFYhYvxh4B4Q0IFh2ta4mrruGGaLAzyjhKim3dCvVB9lnNwOl7P544nbso7Dhhe3RkO6dBoT2QhK
kZghbc5r/0U0MtQ4um7irHprUJstBIK4AQzoAWoZO9k8YWfMaoUEpMWgqYIAWiZOA5tRqu0uxUMa
ntMdoL2h78WhaUcfbVqn5jHJYvMw5lhPdWcsguQ6CzM6BaZrY6/E4F3BtW8t3Yu/dynYi8EVw3fv
mylLsvQ659SxkHEfeh1/Lp4lagy36b2KuFiDftwP6G0zLJTfnzoKZEdgGdVsm/YAcFIbHZhR0gJF
8VRfZPUCvopGA8kwX4OeYD3XBPANeqL68QhYPmrAbcDhDLMKxKMnhu4psIM06Gc8MuDzJg7S5q7Q
U4OZq/PAK2Aolx2Qd0/Pq0voNkNDcnbKTGanlRs8DoWMACfh9vQnZNlDwA1srF5RYUDeMDKw9q0H
+Ptri8LywPBi2Adem9A/dJ6qBDTcEcnvbcUQUDEaZgz5ADScQ6gEKjeDUnZz9GVrzzqLpFI6l1Ro
hNBPgSt6AjCIxx69bH0C0SyNQFyb0ln3fMXuDio309it7yVhpvC2KIL6/gAxMO02o1C3LN+2m9cC
J29P43B8aPAOApANzUbDbLvy1VXMgxvh9C6yzQOHoiBU18V0wdoAc9U/nzzEcWxj2hYqBvF2Rvbu
oPCU9fyOYWXddbAOFBNkhHskUZq1nh0mHkxfUUwu6DX4CcCILSYwjaXD+bh75qjfMvREgBEmqxoS
4fJqiqRNOZYRJqN9C+AzwPH/BggVBsWcr2jSiNUw8+jM8BBU2+irVvUmgb5jerQDGZBJGzK0BXW9
ZUDHddtY4bvdWdWFl4RPw3gJfm7MPLAeuAyaGgLkPSDWcLrmEV2BFeI+lO4B/Ayor4C6vpY0VkEG
5ooA3KJwMwkylIoA3QH8FtBkd797FZQEBpRxi/EZwPO/AVdRvEhwLe+S5MIgsvArvjO8Aq72btA7
w67EMTkQwOXYAXQPiAfol1zXge12nn5mgBDnlu8j4FHSI0NZLOeVZlKh1LobNHFXnwGMAHnLUPE1
BP4SEKcYlLgpcmeAhgRePi0qCX1e780D7EYQkm/YsAbk3c+68OUENz0yfp3d/C8zW5Ft'
]

{ #category : 'data' }
TextDetectionData class >> packedMt [
	"The table mt, packed."

	^ 'eF61WkurNDsV7WMX18CNsME9yIUIEQI3gwxyNULUqPEBDpw7Ff+H+Fv8CyIOfOHzh/gYqIgTBUFx
4NqpR1d1V9fp851jf3zV1XW6smrvrL32zk5/8+nDp+89ffrpfffB6ffuk6e/Dmkow5eHLw3t9AP3
KWefPnr67vmHw+eePj589ekTwxdOfzj95fSv03/Pvzj/8vTv4TPDF0//PP1t+Nr5N+cfn/58/t2Q
T38//+RjH5x/9t6HQ33vG+dfDx+df37+1dP59I+n7z89nf54/u3Td84/HT4/fGX4uuPTn84/Gr49
fPa9j07/Gb5FzGzZ4I2YiIxla0jj4EII3hvrjEstlFJrqa3FlkurJWec91dpLeOYccDlMp3iHR9b
rrlVfCjNJz0UXEiptYTrUb7hiwwjdybW43BmfAvtkVfdO0+qBXbsLXtnjGYK1uKIDy4YCpFhkrPj
I+KYprNyNfZo13b8ugaKjZKmZHTyXtlIzVD05BwlH33imCz5lmxe2dIxMjwEFzR/wVxh4w85b58k
NY46mkDBKx2YvdEh4MgY2LqYwuSzW6fF1u66M4xgM6gcfNNZx8ga0644OGe4RoZp0UTYFEgQZdBx
XJnf2YA62VDzzcwIC+bzPP4tNK6GLTnLzoF7pK3xmrSzZLwtETNmrVnuKnW6M+2RIG3mbPsdzFGm
6LzmEJQL2htqERynzlIq2SWQ0sTbkUsqaRys3MxRu6JGk/k0jUL2nC14l0ywlBP5SJYLWA6LBtsH
2QEKoztTvjEt3/ISFjUVY0C4eB09mKxT4mAVOGcRXsH0YXL2N95pE1AfNl97M11xxDfVMAusjfWe
oQja2gCF8CbbaCtoAmqYWmdXjANCHhDMEwPybqDexFGxTfmK0LFeEcBIJ3DPUQwJklOrd8EnfL1e
D1dnG3J+RC1ipapMLpSi047IInQbtA+sKB7qlkyqQu0yDVqXsEktjdOQStudpOvQokYuIv4xO8aR
jaBfdczOxxBjglo0l0ud4ggnabIn1ZWsin11o0j1xiIdFEevg7MKVCBY5TFNVJz3OcRkAAi1mYHK
ikY5XWhdNzSrK2pMiDHqhuhk0BlaaiCinF1gzUgSnlNEMOMRLhZdhO0yNXlkYznyXAuZG1SbxVkO
QkdKEElwnXc5eWOsscuDlR0RWAflBqouYtIdwFnlnHXOyH1CNk0w0UEZWoQoJDvddSOdZZa9vCtH
W6si7lcNEw4PAcU6C+luknORL7xIaeS1ULfrD2vr0iG9U9NNGWe0t9A7IzkdAYuItQEykZH3AsIK
j7eoQKqTD0vMYxYv4/Ov5yguET6/h6aLdiZqG0BvTIwVZhMyBqI4JKQJL/yayZDLQu+cBSH21NFu
8+1CmzlNVF2VTZlE5bxH2gbXySMNmSCRBIukdLBz0llzeCJu2ctHawGZ4mgoKA+gZ8AIko+CQTkE
NLbZZsyRM94t4SgC1x2WrzSp7Cj8prjo6p2jVR7yihIlOwpQWVjS64GwpPJ4f+7TLkvilnc+gwwJ
84O514k5ACHAPkhT6E+JeGVbVpwtq4z0ANsuuCoSCkRyAGNkbUxQtMmwj1BX2zTLg/rYXvpKVyeI
o4IywQgZJL1igmxjBv9ihFRA/GoXqtkBoQW3+MkdAF0HuGvcUAUhkYJsykPgwADRUmRIP7Ts7XWg
+0W8ZsrnfVdtb0ztJISTAII2iOjBe7gSYA2qupAQts63A4m787ouTnJT0FNr2MB9Vup9KfKNYNog
GVxZaMbijrBxin8WLixHcFlDTCV0vEaccseTRYU1KSLJRjyB7bb0AK1xDJuyjZZV2Xen6k/5BG95
OMgHqBByg3fJyZUQa80OJWuKeRkkyjkQS50rj7rOrXVZwSxPUCc3opBvg2lMyBfskgG9mxebOqVx
i2MXW2lv8JL00xgFflCUmRzn7FrFZPWKmxi0vMzsmmH+xUCIHKOQwBU11HIY10K1EawYP2SXM+0P
ml8IhESHo8J0DRqURuUDSUdUjkxGWdSafufB1481SBCBEFMc4R11ghFS9HoOH104yq8Pv045Ykkb
kcZizjH5lGtKLgVZ/wSXdK613leWF7yGwXegXEICUEyuJueTFyCkGFSx96Lj6LUzqSpK+qZE2Ut9
R2yKFvJJVs3NcMr5XZCavY5ZLFZi11Esj3EaQsyQ1pC7CytWMXnqKZim9TwGCenHvgC1zqbpArfl
L/JHN+dNEIqCw9AASVKc4l/McoQelJRQEeEJ0mgS6tfxQXkFhNAemxA8BcvaFD1+MJ3WfARUt0Da
Tt2NC5Citm558GTfZLqdL44WhSzjxxkojUCpxLVFSsMgO8f4xUF2soHuR6oZ7wFQegBIX4DWrhNL
7GXyeYvRhX8CQp3KCctw5AOW3kwA35CR7AiE6wjhUum1klrsgFJxtMisLLKjRTUMlzl6HRDqKSnq
EUBYGmG6kSdgD1aW1nQg5L9kSq2vB6JgUIl4qXqg3+iXxKTRo4NF6AEUT6NF9V4gPg6kgpZiHq7T
gURWUZBAHjBHJsZi9DXQSDO7AqRNS++uUOg167DWB+Gg3L7P0Z5F65e+QPUA4s475gmYV0RUE73d
BOS3QOh6zkDgttarbDlj2ckkmke1NwE7Ag0LEAmQMRuLkON3LLLvMkd8ZFHxPANpo8fCSx7bSkpe
ycvdmZkfiRCwQQFIzRZpAPEFCG3V3TmyL7XKHM8RyLBYpPQ8MSsB6mfm2KJOkc46qRE6EGmvvHRz
jbCtEIBCOGDdy+LI226RitYjdiF2CfLpzWSRlo5Qfj1QbijiOSk0bdGxw0GjMSOFOIYnBpB/QyDs
EMAiWVBq8gKkZMEHTohF5jEg89y1vLguiOuwKprIEO+7jm6kwfQApgNQZCM6Bjp0HW3w+KIO21K4
V3XtNANJV3UFFEYg9WZzpFcWTUBuBMrRiDJMQEpyyFyB8Iuqe9wFoWUB8vtAExmilJBaYQlj5hrt
1n18ZwkxfQP3YG0MIIzIaEibQeJIOqqoHGd6x/z6XG6EdejgwxBkbVlHYGQtNIdFoUvQ2wDlRqPr
BGhyXVy7jhfXQZj07C2zcNg8t8wbvwK3D2LRPpBYNLyZRfoeUOxAO3N0mXZNaxmgHk90zRKaMqzx
A3akkIaEDIBQHYgOgK41xjzrvP4ldGQA9BKLVgl1nWf3dWFZ70kc7QC5GWiJI4WtGJrjiPcj5v5V
g96WtFCF3rLX4syAkR2aNjOQHoHK25BhsQhLcORatGhGoLC4ruyq91x/aXO1Rpo6JRt/IwEBSFp1
qgOxACkzAmXHb2YRXVlk1hZlt2MR38kT+khrhy3rxHV+A2ReaNFwh+KQ5GMgmoGQJeYn1ktd/YCW
Tv/5OYv8iyy6k6lg0WmKIzsBuRsgPwLV3YDVuzGzTY+8SNAI5J8Bwr428VYP2vFqfCN4erHIP2zR
BYf0+hIdYavngPjIdQuQvlRBd1iC/TBvZGt8BMKmJYQbHequ3iysuwV61k/7i8MB+zYHFolkyGZf
fb3WyUMz5CfIDiz0FEDY7cPw/Aogvt0UQYOTu0Ui4YxNNxRARG5sp2VppbyJRagzZL5ZXGecwz4s
XEdOYXk+WuTeCChJ826aIyNzg15+lCOA8h0gvSeqepVheUclsPx3GkCoFwLI1jeUATTwDMTvbhG/
1qLhdix+LqVLn+EYSF+AmK+68vvPzy+eo7RxHYqTeXT1ONeWIh+Pdgy0dt1ei+ZqNUFbi2huIONk
4BGIg0a/jiYg3gN6C3qLMnC3aLjjuvr/i6OtRXUnTSxu0ruaypvaWwuQewRIfuVwS1vedPL3+3lj
hj0GEq3DCgasAxUUH4XKYeCmZyziBai2V2WkQeg98AiEbVKnBQi7LWvXPQ50+FOQY9fpNZC6iaLj
idn0WHTp+9fyswnZTmb5kRj2fd24+eb7przsuMlj2CC/BLA2+mkbxTWPLSmPd1zDAR0sg22oINv4
VnZY8Vd58uaVVfLrAivtZ3QggYD9eYOmsbXYbcHICv3vXJ7ZhXqgMUn8P1Xd1vk='
]

{ #category : 'data' }
TextDetectionData class >> packedNl [
	"The table nl, packed."

	^ 'eF6NVrGOLEUMnCdN0EEjtYQDIzlw4MCBgw466KCD/hX+jB8g4YcQCAkQQgRIRASUZ3fv9r23T2Lu
dud2b2psl8vloeP344/jB/36+O349/jr+Of47vjp+OX4+/jz+F6/+fDV8fOHb48fj18bUePamFoT
pjwCJ24UTm7Gsbfvvde+HRM/O6KcY4Rz7x1frTF3XxEx8K+9e3DFlbYfb/djBfUqRMJs7IhZnKMi
uripRjfZI6+L+/UD9x2jbx6VzUpY1PAWXueuYs1j64xwdWSEPJDJeIsFVDQXq9HP1onMaze2RhZb
IvoNdUUaezxwvms0cznDcH8z8+Y7Ezbd5h5Kd8SdjXF/L0NECPwpd25cVEa9PqpJD+Ur0LrXtdZF
51rFmybtLMWFPJruZMN0qA6gknZz3L6/1xW7dmRIpwu3MFYhm2ghWtUVHXDqWf3I1NZ4tK0vmhVV
n6OPuqaZ1DHJs8f7QknmBhpiz3Fl59nGxZuVqCp1q0xSSNBa1NVtSEyXIXveO7wu0ieEADYqiGvo
smTnKuoyMmLbk/sOmSmjgRC95+V35gu0EV5cpUEjJM02uCEI0JAibnArP3af44mNWUVbZdZqYN6a
bDSZRJeYo+PJYcpyj5gdMh1XmhWyMy4m3pbj1o2QIZj0KdE7urx4LeQHSsa8tQt3OUdTqc2akrMa
c0xDl1W6GTJs/TEmKHBeMOBxJ4XgkZOKc2u1tllzyiB6xIOwxu3Ch+avX3S5aigGhKDDatraRgcI
qs1YN22MjNR7IMcsCmxgdJG+jd5p9BS5bg8/tF9aEH4axq1v5zKbSK0KDjEpiCgQcSMW6BB1XbGu
+Ur+0LIsEl1e6JEgNQErBPkTmlQg+S2IKdekQOor2XjvV8YyT703M4VMssuMZkzJuhK1LkbmnI8x
G1Dv5UzgvSYjDVMFHkkb5it9I5mHFew3Lkemq3GCg4LOt+i0EXVj/BXl+FjT84/UOTQ1bvRfNNIs
Nvm0kAo1wKZsqyhmv8ccXeVuL30/pHsBC7iA+lBRBVo6te1SRECPY1zbfnGk5uEt0B2CdbSYGoF5
UhUDWi4X3X4bMOv3eNF5N0Nd3Q1ZwqRq7NWdAiLGHLvcb/7kpEnMZUhMcByxDCqyc6BxcqWtTV5k
aLtYKgKX43Wzboj4OmWSUvbLo6bCWzaWs3Ep3FwvsI/OAWt+M+n9rI0DQtK0TNSEhQAa0lY9zRB1
Shv74/2QAvMJzQoiQIXggtIKNiIrDYN9wSDrywyLoekY4ZyUUaTCIxrWUx+y4CDrS3WFY95yvvya
L9TisFXY7eW1x2vUWYCCWYYkStyBUs/VmU42+TVKEQutGi1jYtC860mMHG+oeI1iR1EoCyMFr2ko
cxeIPmKNvtbwzxGUL6DgAN0dSuQGWW2qKPbLqBxTuOC19LhhM1cMCiMWY5fMRImvlyiuiqnncKBP
q2qQLXL2G2q8RFX0SzFFEoRlwM0LTKlixbjPzjx7Wx/D+BarmV5qxWi5E/YyRg4f4LsY5tlprc+j
zUSRKwc2MVCUqFrUHih7QrX3gMVqxoAI1XPrKS+MAL4cF4o/icW3N+zITBKuoW7NEGZpeUOxzRcp
zlwFjgyxQRRJpu0sOmGi91h1vqzrNPQZOwWOkfsLPCxVrOU7qr2OhQzdrlh5zoYBdVqiarLxGtWw
j03rFSsXbCOgCh5TbrE+RdG9LiwTkxNuAU+EVYktSQ81PGvieZOwFD4LNjZpQXJ4coAlwTfg3f8H
hacaSXuBG8588AUPeGPsOJg4/PDJpvVtkums6Z2aT5QCqQOBRzQJEUwKTODNbOTJTqv8B0RSBBw=
'
]

{ #category : 'data' }
TextDetectionData class >> packedNo [
	"The table no, packed."

	^ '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'
]

{ #category : 'data' }
TextDetectionData class >> packedPl [
	"The table pl, packed."

	^ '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'
]

{ #category : 'data' }
TextDetectionData class >> packedPt [
	"The table pt, packed."

	^ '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
AVkKhMs='
]

{ #category : 'data' }
TextDetectionData class >> packedRarities [
	"The table rarities, packed."

	^ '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
4DbAXQ53BdxGuMfx2ec4zDjcwP8B46Le1A=='
]

{ #category : 'data' }
TextDetectionData class >> packedRo [
	"The table ro, packed."

	^ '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
HTNi'
]

{ #category : 'data' }
TextDetectionData class >> packedRu [
	"The table ru, packed."

	^ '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
fv9Yz+4Zs0QDJX/YGPkN2gnypcbt/wBkKx4n'
]

{ #category : 'data' }
TextDetectionData class >> packedSk [
	"The table sk, packed."

	^ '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
JsZD'
]

{ #category : 'data' }
TextDetectionData class >> packedSl [
	"The table sl, packed."

	^ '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
8d3E/wf6OaPP'
]

{ #category : 'data' }
TextDetectionData class >> packedSq [
	"The table sq, packed."

	^ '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
HA9jWi0xMaDfioyMfns/Odz8hfL/APTqZEs='
]

{ #category : 'data' }
TextDetectionData class >> packedSr [
	"The table sr, packed."

	^ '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'
]

{ #category : 'data' }
TextDetectionData class >> packedSv [
	"The table sv, packed."

	^ 'eF5lljGObLkNRZ+BChQoEGwFCmhAAQMGDBQoUKBAG5g9egmzpYFtGA4cGAMMDMOBD19V/+mu1u/f
VdWlK1KXl5fvj9ffrt+uv19/uX7uf7r+ef3r+uX69frf9Z/rr/3P17+v/17/+MNPpZba+NVqkcpL
qR5/qX2oTdVWReToOuucfeZh2UyPMaavs+/Pc/LdmnuvM87xUQt/7KOdT2vvPEykqFTtSoDsbeVS
pBif1zB2r/URIQ7eHCaeq0ry6aVrGZb7yb0X4hViWW85YBHe/SNS82Ldio9HGbmplzFEpbGpG9tK
XIT9puQa+XLAybN0bw9Vrd2kS/VZSbX57mO4QkHEca44IjHyG2Ak7tOadoO01GWlmlXA23KTuf3c
e+8Vgeapyqmr1LgG9/G8PPfSbBzOn95bEjZa7F83gJV3VucLKiNatVY9hWKZz+7brHbeU4Iz3Me8
c7OTPDlH+/HaXWBsLDgo3o+wdfRaJTg4Y3KfxRvoS6dS/0pButfcEshWSq8DFazpTe2uNXHuC83B
naonQhBnNO/iyjsVSXyt7PKW83nGMdfXm1Nm0gkP5KOK0LKeWnOtYzcoUG7Zoyb7lsIORYxTdhar
lL7nRs2l9AkRrYGZA64pUOhywMCzPuSWR66mlCVEB3tEQMvV9pEVemtSOV+hwPdTE8vSKV1y6fyz
RkR0oJAtY3dztypGbtvXQM9gCEZNZ8iQKpBdKyn3OrkNH5X+GS72LON6dgGgwHi22ZMAsF60l3zA
UNljK7SjKOPW9LqVE+11RPIYqBYJT4fPPuDaHmXfTQgXY+zzttKkA+AtGKsCBTqRKq29++SQ2nqN
soy1ZjTx3dD0gggMRCUyHJcK14leOG1M0xZ2AAd65h52F2minSxqCQKoUaOyNsNWxI8osq6A0APy
BHPXBwbbjMPJwNqzf8rMOXv17n3S2+R0y8x/9M9Y2ZMOSaaW1Vq/k+IEeONnkLXFfab5i+9bByuR
BJibByGtwPTVwg+i4SlltBy5/uAt99xFczQCra/RbqqJFggZ4wsrevv4F67zoHeQZ+l94qWU82Sk
1M2mGZaC5dz5zA8AnxOcGXGskFvDEvpBr3XaQRhGk1hcI3D9BQJDj7KpIeYpIf1+WipYFbWLGjs6
eBfCQ0KRwv8QagN8SJGQJwQtkNmfYT7fJ1TMeS1+RbPVXnMWvMujuWWbvEXRc0UTsFQposbLUulq
dOaausltz5cp7qf3Qg5919rWOilmbpkyPEod9VkOTPd8Xw0n7ZnL44xxr1kDc8q4y47N2fh980sJ
6VgbYSPcs1ZLBpWw/LzEAjPHtzhaZMsce+nEt6pNCJtjfUw2C5e69A3DhmsaU4lah8EyqZQOs+e9
b8z7ejycDa4Mwg0iTMP7mP3myg69sL5hkkt0qITxeJVEMalYzI/FnaSEFb4vfGcIHlKcBn0UaD6F
SeJPD8Hrv2mnH6TfnJlAh6NreHOkAe9gYGeVW2/7rToW06ALV8KyGKzlZE4J45Wzl7j7Gw2UGyfE
3HkW0UFdkspJPItgiPjahp1vmH1iVsWI4yFiWC3o+G6PyigGM+Nqa71jmNfkZDTlYOD3C36jS4mD
A852Y9ZXTKJbCk8tTPvRaNQSDcrYX/EQtDAXpvFXzDpNH9H3GEeFii4POxLmOG8MoTGGSXLtC0Za
YOqNycz2Ux9F0wvTPjCf41TiQHVc5Y6TlDh8BMOo+T1OrPLCpNhALjzy4TxMXN08ioFh2J8ZPIKZ
n9kO/UtfWJ/yepsuoV/DIHSSXgR8cpEHTSkWgxSz5jGJ7GogPzgI3uwbb/8HH0nW2g=='
]

{ #category : 'data' }
TextDetectionData class >> packedTg [
	"The table tg, packed."

	^ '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
'
]

{ #category : 'data' }
TextDetectionData class >> packedTh [
	"The table th, packed."

	^ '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
bqVAbV+hbvLjng/zo2nn/h++yuS5'
]

{ #category : 'data' }
TextDetectionData class >> packedTr [
	"The table tr, packed."

	^ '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'
]

{ #category : 'data' }
TextDetectionData class >> packedTt [
	"The table tt, packed."

	^ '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'
]

{ #category : 'data' }
TextDetectionData class >> packedUk [
	"The table uk, packed."

	^ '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
ZbuZZQ=='
]

{ #category : 'data' }
TextDetectionData class >> packedVi [
	"The table vi, packed."

	^ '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'
]

{ #category : 'accessing' }
TextDetectionData class >> rarities [

	| result stream |
	result := Dictionary new.
	stream := (self tableNamed: 'rarities') readStream.
	[ stream atEnd ] whileFalse: [ result at: stream next * 256 + stream next put: stream next ].
	^ result
]

{ #category : 'private' }
TextDetectionData class >> selectorOfTableNamed: aString [
	"Answer the selector of my method that holds a packed table."

	^ (#packed , ('' join: ((aString splitOn: $-) collect: [ :each | each capitalized ]))) asSymbol
]

{ #category : 'private' }
TextDetectionData class >> tableNamed: aString [

	^ (ZLibReadStream on: (ZnBase64Encoder new decode: (self perform: (self selectorOfTableNamed: aString)))) upToEnd asByteArray
]
