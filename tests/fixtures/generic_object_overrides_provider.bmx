Import BRL.StringBuilder

Type TObjectOverrideBase
	Method ToString:String() Override
		Return "base"
	End Method

	Method Compare:Int(other:Object) Override
		Return -1
	End Method
End Type

Type TGenericObjectOverride<T> Extends TObjectOverrideBase
	Method ToString:String() Override
		Return Super.ToString() + ":generic"
	End Method

	Method Compare:Int(other:Object) Override
		Return 123
	End Method

	Method Compare:Int(other:String)
		Return 456
	End Method

	Method SendMessage:Object(message:Object, source:Object) Override
		Return message
	End Method

	Method HashCode:UInt() Override
		Return 789
	End Method

	Method Equals:Int(other:Object) Override
		Return other = Object(Self)
	End Method

	Method ThroughSelf:String()
		Return Self.ToString()
	End Method

	Method Object_ToString:String()
		Return "ordinary method"
	End Method
End Type

Type TInheritedGenericObjectOverride<T> Extends TGenericObjectOverride<T>
End Type

Type TProviderObjectOverrideChild Extends TGenericObjectOverride<Int>
	Method ToString:String() Override
		Return "provider child"
	End Method
End Type

Type TGenericInheritsOrdinarySlots<T> Extends TObjectOverrideBase
	Method ThroughSelf:String()
		Return Self.ToString()
	End Method
End Type

Type TRootGenericObjectOverride<T>
	Method ToString:String() Override
		Return "root generic"
	End Method
End Type

Type TExplicitRoot Extends Object
	Field count:Int = 1

	Method Record<T>:T(item:T)
		count :+ 1
		Return item
	End Method

	Method ToString:String() Override
		Return "count=" + count
	End Method
End Type

Type TExplicitGenericRoot<T> Extends Object
	Field item:T

	Method ToString:String() Override
		Return "explicit:" + Super.ToString()
	End Method
End Type

Type TConstrainedFactory Extends TStringBuilder
	Method CreateItem<T>:T() Where T Extends TCreatedItem
		Local item:T = New T()
		item.parent = Self
		If item.parent <> Self Then RuntimeError "constraint field read failed"
		item.OnCreate()
		Return item
	End Method
End Type

Type TCreatedItem
	Field parent:TConstrainedFactory
	Field count:Int

	Method Choose:Int(n:Int)
		Return 1
	End Method

	Method Choose:Int(s:String)
		Return 2
	End Method

	Method OnCreate()
		count :+ 1
	End Method
End Type

Interface ICreatedItem
	Method OnCreate()
End Interface

Function InitializeItem<T>(item:T) Where T Extends ICreatedItem
	item.OnCreate()
End Function

Type TInitializer<T> Where T Extends TCreatedItem
	Method Initialize(item:T)
		item.OnCreate()
	End Method
End Type

Function ChooseItem<T,V>:Int(item:T, value:V) Where T Extends TCreatedItem
	Return item.Choose(value)
End Function

Function DescribeItem<T>:String(item:T) Where T Extends Object
	Return item.ToString()
End Function
