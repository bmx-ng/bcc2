SuperStrict

Type TBoundLinkageB
	Field calls:Int

	Method Bind:Closure<(value:Int)>()
		Return Self.RemoveClicked
	End Method

	Method RemoveClicked(value:Int)
		calls :+ 2 * value
	End Method
End Type
