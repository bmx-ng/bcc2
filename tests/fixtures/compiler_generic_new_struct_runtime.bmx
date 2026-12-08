SuperStrict

Framework BRL.StandardIO
Import "compiler_generic_new_struct_provider.bmx"

Struct OnScreen
End Struct

Struct SInitialized
	Field value:Int = 12

	Method New(value:Int)
		Self.value = value
	End Method
End Struct

Struct SExplicit
	Field value:Int = 11

	Method New()
		value :+ 2
	End Method
End Struct

Struct SOptional
	Field value:Int = 12

	Method New(value:Int = 42)
		Self.value = value
	End Method
End Struct

Struct SGeneric<T>
	Field value:T
End Struct

Type TComponent
End Type

Type TEntity
	Field calls:Int

	Method Set<T>()
		Set<T>(New T)
	End Method

	Method Set<T>(component:T)
		calls :+ 1
	End Method
End Type

Function Make<T>:T()
	Return New T
End Function

Function MakeInitialized<T>:SInitialized(value:Int)
	Return New SInitialized(value)
End Function

Function Compare<T>:Int(leftValue:T, rightValue:T)
	Return DefaultComparator_Compare(leftValue, rightValue)
End Function

Local entity:TEntity = New TEntity
entity.Set<OnScreen>()
entity.Set<SGeneric<Int>>()
entity.Set<TComponent>()
entity.Set<Int>(0)
If entity.calls <> 4 Then Throw "Set did not forward to its one-argument overload"

Local initialized:SInitialized = Make<SInitialized>()
If initialized.value <> 12 Then Throw "implicit New skipped field initialization"
Local explicitValue:SExplicit = Make<SExplicit>()
If explicitValue.value <> 13 Then Throw "New skipped the explicit zero-argument constructor"
Local imported:SImportedComponent = Make<SImportedComponent>()
If imported.value <> 42 Then Throw "New skipped the imported constructor"
Local localFromImport:SExplicit = MakeImportedComponent<SExplicit>()
If localFromImport.value <> 13 Then Throw "imported generic routine skipped the local constructor"

Local directOptional:SOptional = New SOptional
Local genericOptional:SOptional = Make<SOptional>()
Local crossSourceOptional:SOptional = MakeImportedComponent<SOptional>()
If directOptional.value <> 42 Or genericOptional.value <> directOptional.value Or crossSourceOptional.value <> directOptional.value Then Throw "generic New skipped the optional Int default"
Local directImported:SImportedOptional = New SImportedOptional
Local genericImported:SImportedOptional = Make<SImportedOptional>()
If directImported.text <> "imported default" Or genericImported.text <> directImported.text Then Throw "generic New skipped the imported String default"
If directImported <> genericImported Or Compare<SImportedOptional>(directImported, genericImported) <> 0 Then Throw "comparison failed for an imported Struct"
Local constructed:SInitialized = MakeInitialized<Int>(51)
If constructed.value <> 51 Then Throw "concrete Struct constructor inside a generic routine skipped its argument"

Print "generic-struct-new-ok"
