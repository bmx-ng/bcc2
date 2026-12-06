SuperStrict

Framework BRL.StandardIO

?debug
Const assertsEnabled:Int = True
?Not debug
Const assertsEnabled:Int = False
?

Global checked:Int, messages:Int

Function CheckCondition:Int(value:Int)
	checked :+ 1
	Return value
End Function

Function MakeMessage:String()
	messages :+ 1
	Return "computed message"
End Function

Type TGenericAssert<T>
	Function Check(kind:Int, value:Int)
		Select kind
			Case 0
				Assert CheckCondition(value)
			Case 1
				Assert CheckCondition(value), "Café, ~qmessage~q"
			Case 2
				Assert CheckCondition(value), ""
			Case 3
				Assert CheckCondition(value), MakeMessage()
		End Select
	End Function
End Type

Function CheckFailure(kind:Int, expected:String)
	Local caught:Int
	Try
		TGenericAssert<String>.Check(kind, False)
	Catch failure:TRuntimeException
		If failure.ToString() <> expected Then Throw "Wrong Assert message: " + failure.ToString()
		caught = True
	End Try
	If caught <> assertsEnabled Then Throw "Wrong Assert behavior for the build mode"
End Function

TGenericAssert<String>.Check(3, True)
If messages <> 0 Then Throw "A passing Assert evaluated its message"
CheckFailure(0, "Assert failed")
CheckFailure(1, "Café, ~qmessage~q")
CheckFailure(2, "")
CheckFailure(3, "computed message")
If checked <> 5 * assertsEnabled Or messages <> assertsEnabled Then Throw "Wrong number of Assert condition or message evaluations"
Print "generic-assert-ok"
