SuperStrict

Framework BRL.StandardIO

Struct SComponent
	Method New(value:Int = 1)
	End Method

	Method New(value:String = "")
	End Method
End Struct

Function Make<T>:T()
	Return New T
End Function

Local component:SComponent = Make<SComponent>()
