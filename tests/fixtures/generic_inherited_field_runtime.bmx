SuperStrict

Framework BRL.StandardIO

Type TEditor
	Field limit:Int = 3
End Type

Type TArrayEditor Extends TEditor
End Type

Function ResetLimit(value:Int Var)
	value = 9
End Function

Type TRow<T>
	Field owner:TArrayEditor = New TArrayEditor

	Method Limit:Int()
		Return owner.limit
	End Method

	Method ChangeLimits()
		owner.limit :+ 2
		If owner.limit <> 5 Then Throw "compound assignment missed the inherited field"
		ResetLimit(owner.limit)
	End Method
End Type

Local row:TRow<Int> = New TRow<Int>
If row.Limit() <> 3 Then Throw "generic read missed the inherited field"
row.ChangeLimits()
If row.Limit() <> 9 Then Throw "Var argument missed the inherited field"
Print "shadowed-fields-ok"
