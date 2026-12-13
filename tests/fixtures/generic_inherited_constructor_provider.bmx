SuperStrict

Type TInheritedBase<T>
	Field value:T
	Field note:String

	Method New(value:T, suffix:String = "!")
		Self.value = value
		note = suffix
	End Method

	Method RuntimeKind:String()
		Return "base"
	End Method
End Type

Type TInheritedMiddle<T> Extends TInheritedBase<T>
	Field middleText:String = "middle"
	Field middleValue:Int = 42
End Type

Type TInheritedDeep<T> Extends TInheritedMiddle<T>
	Method RuntimeKind:String()
		Return "deep"
	End Method
End Type

Type TInheritedShadow<T> Extends TInheritedBase<T>
	Method New(value:Int)
		note = "direct-" + value
	End Method

	Method RuntimeKind:String()
		Return "shadow"
	End Method
End Type

Type TVarConstructorBase<T>
	Field value:T

	Method New(value:T Var)
		Self.value = value
	End Method
End Type

Type TVarConstructorDerived<T> Extends TVarConstructorBase<T>
End Type

Type TZeroConstructorBase<T>
	Field initialized:Int

	Method New()
		initialized = 41
	End Method
End Type

Type TZeroConstructorDerived<T> Extends TZeroConstructorBase<T>
End Type

Type TZeroConstructorShadow<T> Extends TZeroConstructorBase<T>
	Method New()
		initialized = 7
	End Method
End Type

Type TRegistryConstructorBase<T>
	Global head:TRegistryConstructorBase<T>
	Global calls:Int

	Field previous:TRegistryConstructorBase<T>
	Field stamp:Int = 10

	Method New()
		calls :+ 1
		stamp :+ 1
		previous = head
		head = Self
	End Method

	Method New(value:Int)
		calls :+ 1
		stamp :+ value
	End Method

	Function Registered:TRegistryConstructorBase<T>()
		Return head
	End Function

	Function ConstructorCalls:Int()
		Return calls
	End Function
End Type

Type TRegistryConstructorMiddle<T> Extends TRegistryConstructorBase<T>
	Field labelText:String = "middle"
End Type

Type TGenericConstructorImplicit<T> Extends TRegistryConstructorMiddle<T>
	Method New()
		stamp :* 10
	End Method
End Type

Type TGenericConstructorExplicit<T> Extends TRegistryConstructorBase<T>
	Method New()
		Super.New()
		stamp :* 10
	End Method
End Type

Type TGenericConstructorExplicitOverload<T> Extends TRegistryConstructorBase<T>
	Method New()
		Super.New(7)
		stamp :* 10
	End Method
End Type

Type TRegistryConstructorImplicit Extends TRegistryConstructorMiddle<String>
	Field childField:Int = 18
End Type

Type TRegistryConstructorWithBody Extends TRegistryConstructorBase<String>
	Method New()
		stamp :+ 100
	End Method
End Type

Type TRegistryConstructorExplicit Extends TRegistryConstructorBase<String>
	Method New()
		Super.New(7)
		stamp :+ 100
	End Method
End Type

Type TRegistryConstructorExplicitZero Extends TRegistryConstructorBase<String>
	Method New()
		Super.New()
		stamp :+ 100
	End Method
End Type

Type TRegistryConstructorNoDefault<T>
	Field stamp:Int = 10

	Method New(value:Int = 5)
		stamp :+ value
	End Method
End Type

Type TRegistryConstructorNoDefaultChild Extends TRegistryConstructorNoDefault<String>
End Type

Global ordinaryBaseCalls:Int

Type TOrdinaryConstructorRoot
	Field rootValue:Int

	Method New()
		ordinaryBaseCalls :+ 1
		rootValue = 21
	End Method
End Type

Type TGenericConstructorBridge<T> Extends TOrdinaryConstructorRoot
	Field bridgeValue:Int = 22
End Type

Type TConcreteConstructorLeaf Extends TGenericConstructorBridge<String>
	Field leafValue:Int = 23
End Type

Function OrdinaryBaseConstructorCalls:Int()
	Return ordinaryBaseCalls
End Function
