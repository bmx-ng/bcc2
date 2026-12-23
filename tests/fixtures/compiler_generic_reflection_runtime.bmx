SuperStrict

Framework BRL.StandardIO

Import BRL.Reflection
Import Collections.HashMap

Function AddReflectionMarker:String(value:String)
	Return value + "!"
End Function

Function IncrementReflectionValue:Int(value:Int Var)
	value :+ 1
	Return value
End Function

Function PickGenericCallback<T>:Int(value:Int Var)(enabled:Int)
	If enabled Then Return IncrementReflectionValue
	Return Null
End Function

Interface IGenericCallbackChooser<T>
	Method Choose:Int(value:Int Var)(enabled:Int)
End Interface

Type TGenericCallbackChooser<T> Implements IGenericCallbackChooser<T>
	Method Choose:Int(value:Int Var)(enabled:Int)
		If enabled Then Return IncrementReflectionValue
		Return Null
	End Method
End Type

Function ForwardGenericCallback<T>:Int(value:Int Var)(chooser:IGenericCallbackChooser<T>, enabled:Int)
	Return chooser.Choose(enabled)
End Function

Struct SGenericCallbackChooser<T>
	Method Choose:Int(value:Int Var)(enabled:Int)
		If enabled Then Return IncrementReflectionValue
		Return Null
	End Method
End Struct

Type TReflectionCallbackSource
	Field Callback:String(value:String) = AddReflectionMarker
End Type

Type TReflected<T> { entity="generic" }
	ThreadedGlobal Current:Int = 7 { reflect category="tls" }
	Field Value:T { reflect category="state" }

	Method New(input:T) { role="constructor" }
		Value = input
	End Method

	Method Echo:T(input:T) { role="method" }
		Return input
	End Method

	Method Apply:T(callback:T(value:T), input:T) { role="callable-method" }
		Return callback(input)
	End Method

	Method ChooseCallback:String(value:String)(enabled:Int) { role="callable-return" }
		If enabled Then Return AddReflectionMarker
		Return Null
	End Method
End Type

' Force the canonical specialization and its registration unit into the app.
Global reflectedValue:TReflected<String> = New TReflected<String>("direct")

Local typeId:TTypeId = TTypeId.ForName("TReflected<string>")
If Not typeId Then RuntimeError "specialized Type was not registered for reflection"
If Not typeId.HasMetaData("entity") Or typeId.MetaData("entity") <> "generic" Then RuntimeError "specialized Type metadata was not retained"

Local field:TField = typeId.FindField("Value")
If Not field Or field.MetaData("category") <> "state" Then RuntimeError "specialized field metadata was not retained"

Local constructor:TMethod = typeId.FindMethod("New")
Local instance:Object = typeId.NewObject(constructor, ["constructed"])
If field.GetString(instance) <> "constructed" Then RuntimeError "specialized constructor reflection wrapper returned an invalid object"

Local echo:TMethod = typeId.FindMethod("Echo")
If Not echo Or echo.MetaData("role") <> "method" Then RuntimeError "specialized method metadata was not retained"
If String(echo.Invoke(instance, ["invoked"])) <> "invoked" Then RuntimeError "specialized method reflection wrapper returned an invalid value"

Local apply:TMethod = typeId.FindMethod("Apply")
If Not apply Or apply.MetaData("role") <> "callable-method" Then RuntimeError "specialized callable method metadata was not retained"
Local callbackSourceType:TTypeId = TTypeId.ForName("TReflectionCallbackSource")
Local callbackSource:TReflectionCallbackSource = New TReflectionCallbackSource
Local callbackValue:Object = callbackSourceType.FindField("Callback").Get(callbackSource)
If String(apply.Invoke(instance, [callbackValue, "invoked"])) <> "invoked!" Then RuntimeError "specialized callable method reflection invocation failed"

Local chooseCallback:TMethod = typeId.FindMethod("ChooseCallback")
If Not chooseCallback Or chooseCallback.MetaData("role") <> "callable-return" Then RuntimeError "specialized callable-return method metadata was not retained"
callbackSourceType.FindField("Callback").Set(callbackSource, chooseCallback.Invoke(instance, ["1"]))
If String(callbackSourceType.FindField("Callback").Invoke(callbackSource, ["returned"])) <> "returned!" Then RuntimeError "specialized callable-return method reflection invocation failed"

Local routineCallback:Int(value:Int Var) = PickGenericCallback<String>(True)
Local directValue:Int = 39
If routineCallback(directValue) <> 40 Then RuntimeError "generic routine callable-return ABI failed"
Local chooser:IGenericCallbackChooser<String> = New TGenericCallbackChooser<String>
Local interfaceCallback:Int(value:Int Var) = ForwardGenericCallback<String>(chooser, True)
If interfaceCallback(directValue) <> 41 Then RuntimeError "generic Interface callable-return ABI failed"
Local structChooser:SGenericCallbackChooser<String>
Local structCallback:Int(value:Int Var) = structChooser.Choose(True)
If structCallback(directValue) <> 42 Then RuntimeError "generic Struct callable-return ABI failed"

Local current:TGlobal = typeId.FindGlobal("Current")
If Not current Or current.GetInt() <> 7 Or current.MetaData("category") <> "tls" Then RuntimeError "specialized ThreadedGlobal reflection address was not registered"

Type TArrayReflectionAdapter<T>
	Field info:TTypeId

	Method RoundTrip:Object(value:Object)
		Local items:T[] = New T[1]
		info = TTypeId.ForObject(items)
		info.SetArrayElement(items, 0, value)
		Return info.GetArrayElement(items, 0)
	End Method
End Type

Function RoundTripIntArray<T>:Int(items:T[], value:Int)
	Local info:TTypeId = TTypeId.ForObject(items)
	info.SetArrayElement(items, 0, value)
	Return info.GetIntArrayElement(items, 0)
End Function

Local arrayAdapter:TArrayReflectionAdapter<String> = New TArrayReflectionAdapter<String>
If String(arrayAdapter.RoundTrip("hello")) <> "hello" Then RuntimeError "generic array reflection lost the Object setter or getter"
Local numbers:Int[1]
If RoundTripIntArray<Int>(numbers, 42) <> 42 Or numbers[0] <> 42 Then RuntimeError "generic array reflection lost the Int setter overload"

Type TState<T>
	Field value:T
	Field revision:Int

	Method Get:T()
		Return value
	End Method

	Method Replace:T(input:T, nextRevision:Int)
		value = input
		revision = nextRevision
		Return value
	End Method
End Type

Local state:TState<THashMap<String,Int>> = New TState<THashMap<String,Int>>
state.value = New THashMap<String,Int>
Local stateType:TTypeId = TTypeId.ForObject(state)
Local mapType:TTypeId = TTypeId.ForObject(state.Get())
Local referencedMapGetter:TMethod = stateType.FindMethod("Get")
If Not referencedMapGetter Or referencedMapGetter.ReturnType() <> mapType Then Throw "generic Get return type was lost in reflection"
If referencedMapGetter.Invoke(state, Null) <> Object(state.value) Then Throw "reflected generic Get returned a different map"

Local replaceMap:TMethod = stateType.FindMethod("Replace")
If Not replaceMap Or replaceMap.ReturnType() <> mapType Then Throw "generic Replace was lost in reflection"
Local replaceArguments:TTypeId[] = replaceMap.ArgTypes()
If replaceArguments.Length <> 2 Or replaceArguments[0] <> mapType Or replaceArguments[1] <> IntTypeId Then Throw "reflection split a generic type argument at its comma"
Local replacement:THashMap<String,Int> = New THashMap<String,Int>
If replaceMap.Invoke(state, [Object(replacement), "7"]) <> Object(replacement) Or state.revision <> 7 Then Throw "reflected generic Replace did not receive both arguments"

Type TReadOnlyReflection
	Field ReadOnly fixed:Int = 12 { category="fixed" }
	Field writable:Int
End Type

Struct SReadOnlyReflection
	Field ReadOnly fixed:Int = 12
End Struct

Type TGenericReadOnlyReflection<T>
	Field writable:T
	Private
	Field ReadOnly fixed:T
End Type

Struct SGenericReadOnlyReflection<T>
	Field ReadOnly fixed:T
End Struct

Local readOnlyExample:TReadOnlyReflection = New TReadOnlyReflection
Local readOnlyType:TTypeId = TTypeId.ForObject(readOnlyExample)
Local fixedField:TField = readOnlyType.FindField("fixed")
If Not fixedField.IsReadOnly() Or fixedField.IsPrivate() Or fixedField.GetInt(readOnlyExample) <> 12 Or fixedField.MetaData("category") <> "fixed" Then Throw "ordinary Type lost ReadOnly reflection metadata"
If readOnlyType.FindField("writable").IsReadOnly() Then Throw "writable ordinary field was marked ReadOnly"
Local readOnlyStruct:SReadOnlyReflection
If Not TTypeId.ForName("SReadOnlyReflection").FindField("fixed").IsReadOnly() Then Throw "ordinary Struct lost ReadOnly reflection metadata"
Local genericReadOnly:TGenericReadOnlyReflection<String> = New TGenericReadOnlyReflection<String>
Local genericReadOnlyType:TTypeId = TTypeId.ForObject(genericReadOnly)
Local genericFixed:TField = genericReadOnlyType.FindField("fixed")
If Not genericFixed.IsReadOnly() Or Not genericFixed.IsPrivate() Then Throw "generic Type lost ReadOnly or Private reflection metadata"
If genericReadOnlyType.FindField("writable").IsReadOnly() Then Throw "writable generic field was marked ReadOnly"
Local genericReadOnlyStruct:SGenericReadOnlyReflection<Int>
If Not TTypeId.ForName("SGenericReadOnlyReflection<int>").FindField("fixed").IsReadOnly() Then Throw "generic Struct lost ReadOnly reflection metadata"

Print "bcc2 generic reflection runtime regression passed"
