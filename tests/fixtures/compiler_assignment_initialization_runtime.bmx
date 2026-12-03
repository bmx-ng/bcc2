SuperStrict
Framework BRL.StandardIO

Type TMutableValue
	Field value:Int

	Method Operator :=:TMutableValue(nextValue:Int)
		value = nextValue
		Return Self
	End Method
End Type

Type THolder
	Field value:TMutableValue
End Type

Global holder:THolder = New THolder
Global receiverCalls:Int
Function GetHolder:THolder()
	receiverCalls :+ 1
	Return holder
End Function

Function InitialFieldValue:Int()
	If holder.value Then Throw "destination was initialized before evaluating the right-hand side"
	Return 44
End Function

Global indexCalls:Int
Function NextIndex:Int()
	indexCalls :+ 1
	Return 0
End Function

Local value:TMutableValue
value = 42
Local original:TMutableValue = value
value = 43
If value <> original Or value.value <> 43 Then Throw "assignment replaced an initialized receiver"

GetHolder().value = InitialFieldValue()
If receiverCalls <> 1 Or holder.value.value <> 44 Then Throw "assignment did not initialize its field exactly once"

Local values:TMutableValue[1]
values[NextIndex()] = 45
If indexCalls <> 1 Or values[0].value <> 45 Then Throw "assignment did not initialize its array element exactly once"

Print "assignment-initialization-ok"
