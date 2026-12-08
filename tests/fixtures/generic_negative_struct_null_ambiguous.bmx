SuperStrict

Framework BRL.StandardIO

Struct SFirst
End Struct

Struct SSecond
End Struct

Struct SAmbiguous
	Method Operator=:Int(value:SFirst)
		Return 1
	End Method

	Method Operator=:Int(value:SSecond)
		Return 2
	End Method
End Struct

Function EqualNull<T>:Int(value:T)
	Return value = Null
End Function

Local value:SAmbiguous
Print EqualNull<SAmbiguous>(value)
