SuperStrict

Framework BRL.StandardIO

Struct SComponent
	Method New(value:Byte)
	End Method
End Struct

Function Make<T>:T()
	Return New T(256)
End Function

Local component:SComponent = Make<SComponent>()
