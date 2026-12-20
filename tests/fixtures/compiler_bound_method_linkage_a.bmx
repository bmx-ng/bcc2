SuperStrict

Type TBoundLinkageA
	Field calls:Int

	Method Bind:Closure<(value:Int)>()
		Return Self.RemoveClicked
	End Method

	Method RemoveClicked(value:Int)
		calls :+ value
	End Method
End Type
