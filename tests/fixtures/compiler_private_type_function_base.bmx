SuperStrict

Type TPrivateFunctionBase
	Method Value:Int()
		Return Identity(42)
	End Method

	Private

	Function Identity:Int(value:Int)
		Return value
	End Function

	Public

	Method AfterPrivate:Int()
		Return 7
	End Method
End Type
