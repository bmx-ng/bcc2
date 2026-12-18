SuperStrict

Import "base.bmx"

Type TChild Extends TBase
	Field handler:THandler = New THandler

	Method New()
		handler.offset = 20
	End Method
End Type

Function BindChild<T>:Closure<Int(value:Int)>(receiver:TChild, unused:T)
	Return receiver.handler.Add
End Function
