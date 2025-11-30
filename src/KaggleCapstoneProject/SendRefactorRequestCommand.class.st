Class {
	#name : 'SendRefactorRequestCommand',
	#superclass : 'SycMethodCommand',
	#category : 'KaggleCapstoneProject',
	#package : 'KaggleCapstoneProject'
}

{ #category : 'activation' }
SendRefactorRequestCommand class >> methodContextMenuActivation [
	<classAnnotation>
	
	"This registers the command in the method list context menu"
	^ SycMethodMenuActivation 
		byRootGroupItemOrder: 100 
		for: ClyMethod asCalypsoItemContext
]

{ #category : 'accessing' }
SendRefactorRequestCommand >> defaultMenuItemName [
	^ 'Send to Refactor Server'
]

{ #category : 'execution' }
SendRefactorRequestCommand >> execute [
	self methods do: [ :eachMethod | 
		self sendRequestFor: eachMethod ]
]

{ #category : 'execution' }
SendRefactorRequestCommand >> sendRequestFor: aMethod [
	| requestData |
	
	"1. Prepare the data"
	requestData := Dictionary new
		at: 'refactor_request' put: (Dictionary new
			at: 'class_name' put: aMethod methodClass name;
			at: 'method_name' put: aMethod selector;
			yourself);
		yourself.

	"2. Immediate Feedback (This runs on the UI thread immediately)"
	UIManager default inform: 'Refactor request scheduled...'.

	"3. Background Process"
	[
		| client |
		client := ZnClient new.
		client 
			url: 'http://localhost:8000/api/v1/refactor';
			"SET TIMEOUT HERE (in seconds)"
			timeout: 120; 
			entity: (ZnEntity json: (STON toJsonString: requestData)).

		[
			client post.
			
			"Check HTTP Status Code"
			client isSuccess
				ifTrue: [ 
					"Success: Defer UI update to main thread"
					UIManager default defer: [ 
						UIManager default inform: 'Success: Refactor performed for ', aMethod selector ] 
				]
				ifFalse: [ 
					"HTTP Error (4xx, 5xx)"
					UIManager default defer: [ 
						UIManager default alert: 'Server returned error: ', client response statusLine asString ] 
				].
				
		] on: Error do: [ :ex |
			"Network/Connection Error"
			UIManager default defer: [ 
				UIManager default alert: 'Connection Failed: ', ex messageText ]
		]

	] forkAt: Processor userBackgroundPriority named: 'RefactorRequest'
]
