"
I am an encoding of one byte that old files have, and that the Encoding Standard leaves out: a code page of DOS, or one of four encodings of Cyrillic. Ask me for one by a name of IANA, of Python or of Windows:

```smalltalk
(TextCodePage named: 'cp850') decode: #[ 80 131 116 130 ]. ""'Pâté'""
(TextCodePage named: 'cp850') encode: 'Pâté'. ""#[80 131 116 130]""
(TextCodePage all collect: [ :each | each name ]) size. ""19""
```

A page or a server can name me, but a browser does not know me. So TextEncoding class>>#named: does not answer me, and no page and no HTTP answer is read with me:

```smalltalk
TextEncoding named: 'cp850' ifAbsent: [ 'unknown' ]. ""'unknown'""
```

The code page 866 is in the standard, so `TextEncoding named: 'cp866'` answers it, and I do not.

I do what other encodings do. See TextEncoding for files, for pieces, and for wrong bytes and characters. One thing differs: I read a byte order mark as the characters of its bytes, because no old file has one.
"
Class {
	#name : 'TextCodePage',
	#superclass : 'TextSingleByteEncoding',
	#category : 'Encoding-CodePages',
	#package : 'Encoding-CodePages'
}

{ #category : 'accessing' }
TextCodePage class >> all [
	"Answer the code pages of DOS by their number, then the encodings of Cyrillic."

	^ all ifNil: [
		  all := TextCodePageData encodings collect: [ :each | (self classFor: each first) name: each first labels: each allButFirst ] ]
]

{ #category : 'private' }
TextCodePage class >> classFor: aName [

	^ self allSubclasses detect: [ :each | each encodingNames includes: aName ] ifNone: [ self ]
]

{ #category : 'accessing' }
TextCodePage class >> named: aLabel [
	"Answer the encoding that has the label. The case of ASCII letters and the white space around the label do not matter.
	Signal TextUnknownEncoding for a label that none of my encodings has. An encoding of the Encoding Standard, such as IBM866, is one of TextEncoding."

	^ self
		  named: aLabel
		  ifAbsent: [ (TextUnknownEncoding label: aLabel) signal: 'TextCodePage has no encoding with the label ' , aLabel printString ]
]

{ #category : 'tables' }
TextCodePage >> index [

	^ TextCodePageData indexNamed: name
]

{ #category : 'reading' }
TextCodePage >> newDecoder [
	"The bytes of a byte order mark are characters here: EF BB BF are the signs of a frame. A program that wants the mark to win can send #followByteOrderMark to the answer."

	^ super newDecoder
		  keepByteOrderMark;
		  yourself
]
