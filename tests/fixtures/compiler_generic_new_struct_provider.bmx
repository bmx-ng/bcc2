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

Struct SImportedArguments
	Field value:Long
	Field label:String

	Method New(value:Long, label:String = "numeric")
		Self.value = value
		Self.label = label
	End Method

	Method New(label:String)
		Self.label = label
	End Method

	Method New(component:SImportedComponent)
		Self.value = component.value
		Self.label = "component"
	End Method
End Struct

Struct SImportedGenericArgument<T>
	Field value:T

	Method New(value:T)
		Self.value = value
	End Method
End Struct

Type TImportedArguments
	Field value:Int

	Method New(value:Int)
		Self.value = value
	End Method
End Type

Function MakeImportedWithArgument<T, V>:T(value:V)
	Return New T(value)
End Function

Function MakeImportedWithOmission<T>:T()
	Return New T(, 42)
End Function
