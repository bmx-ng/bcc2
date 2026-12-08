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

Type TOrdinaryConstructorBase
	Field value:Int
	Field note:String

	Method New(value:Int, note:String = "base default")
		Self.value = value
		Self.note = note
	End Method

	Method RuntimeKind:String()
		Return "base"
	End Method
End Type

Type TOrdinaryConstructorMiddle Extends TOrdinaryConstructorBase
	Field middle:String = "middle"
End Type

Type TOrdinaryConstructorLeaf Extends TOrdinaryConstructorMiddle
	Field leaf:Int = 9

	Method RuntimeKind:String() Override
		Return "leaf"
	End Method
End Type

Type TOrdinaryVarBase
	Field value:Int

	Method New(value:Int Var)
		value :+ 1
		Self.value = value
	End Method
End Type

Type TOrdinaryVarChild Extends TOrdinaryVarBase
	Field constructed:String = "var child"
End Type

Type TMixedVarChild<V> Extends TOrdinaryVarChild
	Field payload:V
End Type

Type TOrdinaryOptionalBase
	Field value:Int

	Method New(value:Int = 42)
		Self.value = value
	End Method
End Type

Type TOrdinaryOptionalChild Extends TOrdinaryOptionalBase
End Type

Type TSpecializedConstructorBase<V>
	Field value:V
	Field baseLabel:String = "specialized base"

	Method New(value:V)
		Self.value = value
	End Method
End Type

Type TSpecializedConstructorChild<V> Extends TSpecializedConstructorBase<V>
	Field childLabel:String = "specialized child"
End Type

Type TMixedConstructorChild<V> Extends TOrdinaryConstructorLeaf
	Field payload:V
	Field mixedLabel:String = "mixed child"

	Method RuntimeKind:String() Override
		Return "mixed"
	End Method
End Type

Type TMixedConstructorGrandchild<V> Extends TMixedConstructorChild<V>
	Field grandchildLabel:String = "mixed grandchild"
End Type
