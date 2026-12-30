"
I run the examples of the class comments, of the README and of the pages in `docs`. An example is a block of code marked `smalltalk`. A line that ends with a comment, after its full stop, says what the expression prints:

    3 + 4. ""7""

A block that has no such line is not run, but it must compile.
"
Class {
	#name : 'TextEncodingExamplesTest',
	#superclass : 'TestCase',
	#category : 'Encoding-Tests-Tests',
	#package : 'Encoding-Tests',
	#tag : 'Tests'
}

{ #category : 'running' }
TextEncodingExamplesTest >> examplesIn: aString [
	"Answer the lines of each block marked as smalltalk."

	| blocks lines |
	blocks := OrderedCollection new.
	aString lines do: [ :line |
			lines ifNil: [ line = '```smalltalk' ifTrue: [ lines := OrderedCollection new ] ] ifNotNil: [
					line = '```'
						ifFalse: [ lines add: line ]
						ifTrue: [
								blocks add: lines.
								lines := nil ] ] ].
	^ blocks
]

{ #category : 'running' }
TextEncodingExamplesTest >> resultIn: aLine [
	"Answer what is between the quotes at the end of the line, or nil."

	| start |
	(aLine endsWith: '"') ifFalse: [ ^ nil ].
	start := aLine findString: '. "'.
	^ start = 0
		  ifTrue: [ nil ]
		  ifFalse: [ aLine copyFrom: start + 3 to: aLine size - 1 ]
]

{ #category : 'running' }
TextEncodingExamplesTest >> runExample: lines from: aSource [
	"Each result is that of all the lines before it, as a reader would run them."

	| count code |
	count := 0.
	code := WriteStream on: String new.
	lines do: [ :line |
			code
				nextPutAll: line;
				cr.
			(self resultIn: line) ifNotNil: [ :result |
					count := count + 1.
					self assert: aSource -> line -> (self class compiler evaluate: code contents) printString equals: aSource -> line -> result ] ].
	self class compiler compile: 'example' , String cr , code contents.
	^ count
]

{ #category : 'running' }
TextEncodingExamplesTest >> runExamplesIn: aString from: aSource [
	"Answer how many results were checked."

	^ (self examplesIn: aString) inject: 0 into: [ :count :lines | count + (self runExample: lines from: aSource) ]
]

{ #category : 'tests' }
TextEncodingExamplesTest >> testClassComments [

	| count |
	count := #( 'Encoding-Core' 'Encoding-CodePages' 'Encoding-Zinc' 'Encoding-Inspector' 'Encoding-Generator' 'Encoding-Detection'
	            'Encoding-Detection-Inspector' 'Encoding-Detection-Generator' 'Encoding-Tests' 'Encoding-Detection-Tests' )
		         inject: 0
		         into: [ :sum :packageName |
				         (PackageOrganizer default packageNamed: packageName) definedClasses
					         inject: sum
					         into: [ :subsum :class | subsum + (self runExamplesIn: class comment from: class name) ] ].
	self assert: count > 20
]

{ #category : 'tests' }
TextEncodingExamplesTest >> testReadmeAndPages [

	| directory count |
	directory := TextEncodingFiles directory.
	count := { (directory / 'README.md') } , (directory / 'docs') files
		         inject: 0
		         into: [ :sum :file | sum + (self runExamplesIn: file contents from: file basename) ].
	self assert: count > 20
]
