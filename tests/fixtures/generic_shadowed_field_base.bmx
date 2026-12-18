SuperStrict

Type THandler
	Field offset:Int

	Method Add:Int(amount:Int)
		Return offset + amount
	End Method
End Type

Type TBase
	Field handler:THandler = New THandler
	Field inheritedOnly:Int = 7

	Method New()
		handler.offset = 10
	End Method
End Type

Function BindBase<T>:Closure<Int(value:Int)>(receiver:TBase, unused:T)
	Return receiver.handler.Add
End Function
