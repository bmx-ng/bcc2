SuperStrict

Struct SImportedComponent
	Field value:Int = 40

	Method New()
		value :+ 2
	End Method
End Struct

Struct SImportedOptional
	Field text:String

	Method New(text:String = "imported default")
		Self.text = text
	End Method
End Struct

Function MakeImportedComponent<T>:T()
	Return New T
End Function
