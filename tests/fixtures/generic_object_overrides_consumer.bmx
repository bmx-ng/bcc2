Type TObjectOverrideChild Extends TGenericObjectOverride<Int>
	Method ToString:String() Override
		Return "child"
	End Method
End Type

Type TObjectOverrideGrandchild Extends TObjectOverrideChild
End Type

Type TImportedObjectOverrideGrandchild Extends TProviderObjectOverrideChild
End Type

Function RequireObjectSlots(value:Object, message:Object, expected:String)
	If value.ToString() <> expected Then RuntimeError "Object.ToString: " + value.ToString()
	If value.Compare(message) <> 123 Then RuntimeError "Object.Compare"
	If value.SendMessage(message, value) <> message Then RuntimeError "Object.SendMessage"
	If value.HashCode() <> 789 Then RuntimeError "Object.HashCode"
	If Not value.Equals(value) Or value.Equals(message) Then RuntimeError "Object.Equals"
End Function

Function RequireBaseSlots(value:TObjectOverrideBase, message:Object, expected:String)
	If value.ToString() <> expected Then RuntimeError "base ToString"
	If value.Compare(message) <> 123 Then RuntimeError "base Compare"
	If value.SendMessage(message, value) <> message Then RuntimeError "base SendMessage"
	If value.HashCode() <> 789 Then RuntimeError "base HashCode"
	If Not value.Equals(value) Or value.Equals(message) Then RuntimeError "base Equals"
End Function

Function RequireConcreteSlots(value:TGenericObjectOverride<Int>, message:Object, expected:String)
	If value.ToString() <> expected Then RuntimeError "generic ToString"
	If value.Compare(message) <> 123 Then RuntimeError "generic Compare"
	If value.Compare("overload") <> 456 Then RuntimeError "generic Compare overload"
	If value.SendMessage(message, value) <> message Then RuntimeError "generic SendMessage"
	If value.HashCode() <> 789 Then RuntimeError "generic HashCode"
	If Not value.Equals(value) Or value.Equals(message) Then RuntimeError "generic Equals"
	If value.ThroughSelf() <> expected Then RuntimeError "generic Self.ToString"
End Function

Function GenericCaller<T>:String(value:TGenericObjectOverride<T>, asObject:Object)
	Return value.ToString() + "/" + asObject.ToString()
End Function

Local message:TObjectOverrideBase = New TObjectOverrideBase
Local concrete:TGenericObjectOverride<Int> = New TGenericObjectOverride<Int>
Local genericChild:TInheritedGenericObjectOverride<Int> = New TInheritedGenericObjectOverride<Int>
Local providerChild:TImportedObjectOverrideGrandchild = New TImportedObjectOverrideGrandchild
Local child:TObjectOverrideGrandchild = New TObjectOverrideGrandchild
For Local value:TGenericObjectOverride<Int> = EachIn [concrete, TGenericObjectOverride<Int>(genericChild)]
	RequireConcreteSlots(value, message, "base:generic")
	RequireBaseSlots(value, message, "base:generic")
	RequireObjectSlots(value, message, "base:generic")
Next

RequireConcreteSlots(providerChild, message, "provider child")
RequireBaseSlots(providerChild, message, "provider child")
RequireObjectSlots(providerChild, message, "provider child")
RequireConcreteSlots(child, message, "child")
RequireBaseSlots(child, message, "child")
RequireObjectSlots(child, message, "child")
If GenericCaller<Int>(child, child) <> "child/child" Then RuntimeError "generic caller dispatch"
If concrete.Object_ToString() <> "ordinary method" Then RuntimeError "ordinary method beside Object slots"

Local fallback:TGenericInheritsOrdinarySlots<Int> = New TGenericInheritsOrdinarySlots<Int>
Local fallbackObject:Object = fallback
If fallbackObject.ToString() <> "base" Or fallbackObject.Compare(message) <> -1 Then RuntimeError "ordinary base fallback"
If fallback.ThroughSelf() <> "base" Then RuntimeError "inherited generic Self.ToString"

Local root:TRootGenericObjectOverride<Int> = New TRootGenericObjectOverride<Int>
Local rootObject:Object = root
If root.ToString() <> "root generic" Or rootObject.ToString() <> "root generic" Then RuntimeError "root generic override"

Local explicitRoot:TExplicitRoot = New TExplicitRoot
Local explicitObject:Object = explicitRoot
If explicitRoot.Record<Int>(42) <> 42 Or explicitObject.ToString() <> "count=2" Then RuntimeError "explicit Object base"

Local explicitBox:TExplicitGenericRoot<String> = New TExplicitGenericRoot<String>
explicitBox.item = "stored"
Local boxedObject:Object = explicitBox
If explicitBox.item <> "stored" Or Not boxedObject.ToString().StartsWith("explicit:") Then RuntimeError "explicit generic Object base"

Type TCustomItem Extends TCreatedItem Implements ICreatedItem
	Method Choose:Int(n:Int) Override
		Return 3
	End Method

	Method OnCreate() Override
		count :+ 10
	End Method
End Type

Local factory:TConstrainedFactory = New TConstrainedFactory
Local plainItem:TCreatedItem = factory.CreateItem<TCreatedItem>()
If plainItem.count <> 1 Then RuntimeError "constraint method skipped or repeated"
Local custom:TCustomItem = factory.CreateItem<TCustomItem>()
If custom.parent <> factory Then RuntimeError "constraint field write lost declaring type"
If custom.count <> 10 Then RuntimeError "constraint method lost override"
Local initializer:TInitializer<TCreatedItem> = New TInitializer<TCreatedItem>
initializer.Initialize(custom)
If custom.count <> 20 Then RuntimeError "constraint parameter lost virtual dispatch"
InitializeItem<TCustomItem>(custom)
If custom.count <> 30 Then RuntimeError "interface constraint used the wrong slot"

If ChooseItem<TCustomItem,Int>(custom, 42) <> 3 Then RuntimeError "constrained overload lost override"
If ChooseItem<TCustomItem,String>(custom, "x") <> 2 Then RuntimeError "constrained overload lost base method"

If DescribeItem<TObjectOverrideBase>(child) <> "child" Then RuntimeError "Object constraint lost override"

Print "generic Object overrides passed"
