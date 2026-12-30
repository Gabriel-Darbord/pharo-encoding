"
I hold the names, the labels and the characters of the encodings of TextCodePage. TextCodePageDataGenerator, of the package Encoding-Generator, writes my methods from the file `data/codepages/encodings.json` of the repository. Do not change them by hand.

The characters of an encoding are the code points of its bytes from 128 to 255. 0 stands for a byte without a character. They are packed as TextEncodingData says.

```smalltalk
((TextCodePageData indexNamed: 'IBM850') at: 1) asCharacter. ""$Ç""
```

The file is made from the codecs of Python, Copyright © Python Software Foundation. They are under the PSF License Version 2. The file and the licence are in the folder data/codepages of the repository.
"
Class {
	#name : 'TextCodePageData',
	#superclass : 'Object',
	#category : 'Encoding-CodePages',
	#package : 'Encoding-CodePages'
}

{ #category : 'data' }
TextCodePageData class >> encodings [
	"An array for each encoding: its name, then its labels."

	^ #(#('IBM437' '437' 'cp437' 'cspc8codepage437' 'ibm437') #('IBM737' 'cp737' 'ibm737') #('IBM775' '775' 'cp775' 'cspc775baltic' 'ibm775') #('IBM850' '850' 'cp850' 'cspc850multilingual' 'ibm850') #('IBM852' '852' 'cp852' 'cspcp852' 'ibm852') #('IBM855' '855' 'cp855' 'csibm855' 'ibm855') #('IBM857' '857' 'cp857' 'csibm857' 'ibm857') #('IBM00858' '858' 'ccsid00858' 'cp00858' 'cp858' 'csibm00858' 'csibm858' 'ibm00858' 'ibm858' 'pc-multilingual-850+euro') #('IBM860' '860' 'cp860' 'csibm860' 'ibm860') #('IBM861' '861' 'cp-is' 'cp861' 'cp_is' 'csibm861' 'ibm861') #('IBM862' '862' 'cp862' 'cspc862latinhebrew' 'dos-862' 'ibm862') #('IBM863' '863' 'cp863' 'csibm863' 'ibm863') #('IBM864' '864' 'cp864' 'csibm864' 'ibm864') #('IBM865' '865' 'cp865' 'csibm865' 'ibm865') #('IBM869' '869' 'cp-gr' 'cp869' 'cp_gr' 'csibm869' 'ibm869') #('IBM1125' '1125' 'cp1125' 'cp866u' 'ibm1125' 'ruscii') #('KZ-1048' 'cskz1048' 'kz-1048' 'kz1048' 'kz_1048' 'rk1048' 'strk1048-2002' 'strk1048_2002') #('PTCP154' 'cp154' 'csptcp154' 'cyrillic-asian' 'cyrillic_asian' 'pt154' 'ptcp154') #('KOI8-T' 'koi8-t' 'koi8_t'))
]

{ #category : 'accessing' }
TextCodePageData class >> indexNamed: aString [
	"Answer the code points of the bytes from 128 of an encoding, by its name. It is 0 when a byte has none."

	| end |
	end := (self encodings findFirst: [ :each | each first = aString ]) * 128.
	^ (TextEncodingData unpack: self packedIndexes) copyFrom: end - 127 to: end
]

{ #category : 'data' }
TextCodePageData class >> packedIndexes [
	"The 128 upper code points of each encoding, in the order of #encodings."

	^ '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
hSOk6llbGY0cPWqE5X/cfnAm'
]

{ #category : 'data' }
TextCodePageData class >> pythonVersion [
	"The version of Python that my tables come from."

	^ '3.14.5'
]
