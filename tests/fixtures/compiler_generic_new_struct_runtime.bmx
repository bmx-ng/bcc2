SuperStrict

Framework BRL.StandardIO
Import "compiler_generic_new_struct_provider.bmx"
Import "compiler_generic_inherited_child.bmx"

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

Struct SByteArgument
	Field value:Byte

	Method New(value:Byte)
		Self.value = value
	End Method
End Struct

Struct SOptionalArguments
	Field value:Int

	Method New(offset:Int = 5, value:Int = 0)
		Self.value = offset + value
	End Method
End Struct

Struct SVarArgument
	Field value:Int

	Method New(value:Int Var)
		value :+ 1
		Self.value = value
	End Method
End Struct

Struct SGenericArgument<T>
	Field value:T

	Method New(value:T)
		Self.value = value
	End Method
End Struct

Struct SGeneric<T>
	Field value:T
End Struct

Type TComponent
End Type

Type TLocalConstructorBase
	Field value:Int

	Method New(value:Int)
		Self.value = value
	End Method
End Type

Global defaultBaseCalls:Int
Global parameterizedBaseCalls:Int

Type TLocalMixedBase
	Field value:Int

	Method New()
		defaultBaseCalls :+ 1
	End Method

	Method New(value:Int)
		parameterizedBaseCalls :+ 1
		Self.value = value
	End Method
End Type

Type TLocalMixedChild<V> Extends TLocalMixedBase
	Field label:String = "local mixed child"
	Field payload:V
End Type

Type TLocalConstructorChild Extends TLocalConstructorBase
	Field label:String = "local child"
End Type

Type TLocalImportedConstructorChild Extends TSeparateConstructorChild
	Field localLabel:String = "local from imported"
End Type

Type TLocalConstructorShadow Extends TOrdinaryConstructorBase
	Method New(value:Int, note:String = "shadow default")
		Super.New(value * 2, note)
	End Method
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

Function MakeWithLiteral<T>:T()
	Return New T(42)
End Function

Function MakeWithArgument<T, V>:T(value:V)
	Return New T(value)
End Function

Function MakeWithOmittedArgument<T>:T()
	Return New T(, 42)
End Function

Function MakeWithVarArgument<T>:T(value:Int Var)
	Return New T(value)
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

Local fromLiteral:SInitialized = MakeWithLiteral<SInitialized>()
If fromLiteral.value <> 42 Then Throw "New T lost its literal argument"
Local byteLiteral:SByteArgument = MakeWithLiteral<SByteArgument>()
If byteLiteral.value <> 42 Then Throw "New T failed to narrow a fitting literal"
Local omitted:SOptionalArguments = MakeWithOmittedArgument<SOptionalArguments>()
If omitted.value <> 47 Then Throw "New T lost the omitted argument slot"
Local importedOmission:SOptionalArguments = MakeImportedWithOmission<SOptionalArguments>()
If importedOmission.value <> 47 Then Throw "imported New T lost the omitted argument slot"
Local byReference:Int = 41
Local mutated:SVarArgument = MakeWithVarArgument<SVarArgument>(byReference)
If mutated.value <> 42 Or byReference <> 42 Then Throw "New T did not pass Var storage"
Local genericArgument:SGenericArgument<Int> = MakeWithLiteral<SGenericArgument<Int>>()
If genericArgument.value <> 42 Then Throw "New T lost an argument for a generic Struct"
Local widenedGenericArgument:SImportedGenericArgument<Long> = MakeWithLiteral<SImportedGenericArgument<Long>>()
If widenedGenericArgument.value <> 42 Then Throw "New T lost a conversion for an imported generic Struct"

Local fromImportedFactory:SInitialized = MakeImportedWithArgument<SInitialized, Int>(43)
If fromImportedFactory.value <> 43 Then Throw "imported New T selected the wrong local constructor"
Local numericArgument:SImportedArguments = MakeWithArgument<SImportedArguments, Int>(44)
If numericArgument.value <> 44 Or numericArgument.label <> "numeric" Then Throw "New T lost a conversion or optional argument across an import"
Local textArgument:SImportedArguments = MakeImportedWithArgument<SImportedArguments, String>("chosen")
If textArgument.label <> "chosen" Then Throw "imported New T selected the wrong overload"
Local structArgument:SImportedArguments = MakeWithArgument<SImportedArguments, SImportedComponent>(imported)
If structArgument.value <> 42 Or structArgument.label <> "component" Then Throw "New T lost a struct argument"
Local importedObject:TImportedArguments = MakeWithLiteral<TImportedArguments>()
If importedObject.value <> 42 Then Throw "New T lost an argument for an imported Type"

Local localInherited:TLocalConstructorChild = MakeWithLiteral<TLocalConstructorChild>()
If localInherited.value <> 42 Or localInherited.label <> "local child" Then Throw "New T skipped a local derived initializer"
Local directInherited:TOrdinaryConstructorLeaf = New TOrdinaryConstructorLeaf(42)
If directInherited.value <> 42 Or directInherited.note <> "base default" Or directInherited.middle <> "middle" Or directInherited.leaf <> 9 Then Throw "direct New skipped an imported initializer"
Local inherited:TOrdinaryConstructorLeaf = MakeImportedWithArgument<TOrdinaryConstructorLeaf, Int>(43)
If inherited.value <> 43 Or inherited.note <> "base default" Or inherited.middle <> "middle" Or inherited.leaf <> 9 Or inherited.RuntimeKind() <> "leaf" Then Throw "New T skipped an imported initializer or lost the runtime type"
Local inheritedAcrossUnits:TSeparateConstructorChild = MakeWithLiteral<TSeparateConstructorChild>()
If inheritedAcrossUnits.value <> 42 Or inheritedAcrossUnits.middle <> "middle" Or inheritedAcrossUnits.leaf <> 9 Or inheritedAcrossUnits.child <> "separate child" Then Throw "New T skipped intermediate initializers across units"
Local localImported:TLocalImportedConstructorChild = MakeImportedWithArgument<TLocalImportedConstructorChild, Int>(44)
If localImported.value <> 44 Or localImported.middle <> "middle" Or localImported.leaf <> 9 Or localImported.child <> "separate child" Or localImported.localLabel <> "local from imported" Then Throw "New T skipped an initializer for a local child of an imported Type"
Local shadowed:TLocalConstructorShadow = MakeWithLiteral<TLocalConstructorShadow>()
If shadowed.value <> 84 Or shadowed.note <> "shadow default" Then Throw "New T selected a shadowed inherited constructor"
Local ctorVar:Int = 41
Local inheritedVar:TOrdinaryVarChild = MakeWithVarArgument<TOrdinaryVarChild>(ctorVar)
If ctorVar <> 42 Or inheritedVar.value <> 42 Or inheritedVar.constructed <> "var child" Then Throw "New T did not forward an inherited Var constructor argument"
Local inheritedOptional:TOrdinaryOptionalChild = New TOrdinaryOptionalChild()
If inheritedOptional.value <> 0 Then Throw "inherited optional parameters replaced implicit New()"
Local specializedChild:TSpecializedConstructorChild<Int> = MakeWithLiteral<TSpecializedConstructorChild<Int>>()
If specializedChild.value <> 42 Or specializedChild.baseLabel <> "specialized base" Or specializedChild.childLabel <> "specialized child" Then Throw "New T skipped an initializer in generic inheritance"
Local closedBaseChild:TClosedBaseConstructorChild = MakeWithLiteral<TClosedBaseConstructorChild>()
If closedBaseChild.value <> 42 Or closedBaseChild.baseLabel <> "specialized base" Or closedBaseChild.childLabel <> "ordinary child" Then Throw "New T skipped an initializer in a closed generic base"
Local closedStringBase:TClosedStringBaseChild = New TClosedStringBaseChild()
closedStringBase.value = "closed field"
closedStringBase.baseLabel :+ " updated"
If closedStringBase.value <> "closed field" Or closedStringBase.baseLabel <> "specialized base updated" Then Throw "direct field access lost the closed generic field's type or storage"

Local localMixed:TLocalMixedChild<Int> = MakeWithLiteral<TLocalMixedChild<Int>>()
If localMixed.value <> 42 Or localMixed.label <> "local mixed child" Or defaultBaseCalls <> 0 Or parameterizedBaseCalls <> 1 Then Throw "New T did not run the selected base constructor exactly once"
Local localMixedDefault:TLocalMixedChild<Int> = New TLocalMixedChild<Int>()
If defaultBaseCalls <> 1 Or localMixedDefault.value <> 0 Or localMixedDefault.label <> "local mixed child" Then Throw "implicit New did not call the default base constructor"

Local directMixed:TMixedConstructorChild<String> = New TMixedConstructorChild<String>(42, "explicit note")
If directMixed.value <> 42 Or directMixed.note <> "explicit note" Or directMixed.mixedLabel <> "mixed child" Or directMixed.RuntimeKind() <> "mixed" Then Throw "direct generic New lost the inherited constructor or runtime type"
Local mixed:TMixedConstructorGrandchild<Int> = MakeImportedWithArgument<TMixedConstructorGrandchild<Int>, Int>(43)
If mixed.value <> 43 Or mixed.note <> "base default" Or mixed.middle <> "middle" Or mixed.leaf <> 9 Or mixed.mixedLabel <> "mixed child" Or mixed.grandchildLabel <> "mixed grandchild" Then Throw "imported New T skipped an initializer in mixed inheritance"
Local mixedVarArgument:Int = 41
Local mixedVar:TMixedVarChild<String> = MakeWithVarArgument<TMixedVarChild<String>>(mixedVarArgument)
If mixedVarArgument <> 42 Or mixedVar.value <> 42 Or mixedVar.constructed <> "var child" Then Throw "New T lost a Var argument for a generic subclass"
Local closedMixed:TClosedMixedConstructorChild = MakeWithLiteral<TClosedMixedConstructorChild>()
If closedMixed.value <> 42 Or closedMixed.note <> "base default" Or closedMixed.mixedLabel <> "mixed child" Or closedMixed.closedLabel <> "closed mixed child" Then Throw "ordinary subclass skipped a mixed generic base initializer"

Print "generic-struct-new-ok"
