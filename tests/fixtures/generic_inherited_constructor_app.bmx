SuperStrict

Framework BRL.Blitz
Import BRL.StandardIO
Import "generic_inherited_constructor_provider.bmx"

Type TConsumerGenericConstructor<T> Extends TRegistryConstructorBase<T>
	Field childStamp:Int

	Method New()
		New(7)
		childStamp :+ 100
	End Method

	Method New(value:Int)
		childStamp = value
	End Method
End Type

Type TConsumerGenericEmptyConstructor<T> Extends TRegistryConstructorBase<T>
	Method New()
	End Method
End Type

Type TConsumerGenericNoDefault<T> Extends TRegistryConstructorNoDefault<T>
	Field childStamp:Int

	Method New()
		childStamp = 100
	End Method
End Type

Local deepDefault:TInheritedDeep<String> = New TInheritedDeep<String>("hello")
If deepDefault.value <> "hello" Or deepDefault.note <> "!" Or deepDefault.middleText <> "middle" Or deepDefault.middleValue <> 42 Or deepDefault.RuntimeKind() <> "deep" Then Throw "deep inherited constructor lost its default, intermediate field initializers, or runtime identity"

Local deepExplicit:TInheritedDeep<String> = New TInheritedDeep<String>("hello", "?")
If deepExplicit.value <> "hello" Or deepExplicit.note <> "?" Or deepExplicit.middleText <> "middle" Or deepExplicit.middleValue <> 42 Then Throw "deep inherited constructor lost its explicit optional argument or intermediate field initializers"

Local implicitDefault:TInheritedDeep<String> = New TInheritedDeep<String>()
If implicitDefault.note <> "" Or implicitDefault.RuntimeKind() <> "deep" Then Throw "inherited optional constructor replaced implicit New()"

Local shadowDirect:TInheritedShadow<String> = New TInheritedShadow<String>(7)
If shadowDirect.note <> "direct-7" Or shadowDirect.RuntimeKind() <> "shadow" Then Throw "derived constructor did not shadow its matching inherited overload"

Local shadowInherited:TInheritedShadow<String> = New TInheritedShadow<String>("base")
If shadowInherited.value <> "base" Or shadowInherited.note <> "!" Or shadowInherited.RuntimeKind() <> "shadow" Then Throw "unshadowed inherited overload was not retained"

Local source:Int = 41
Local varForwarded:TVarConstructorDerived<Int> = New TVarConstructorDerived<Int>(source)
If varForwarded.value <> 41 Then Throw "inherited Var constructor argument was not forwarded"

Local zeroForwarded:TZeroConstructorDerived<String> = New TZeroConstructorDerived<String>()
If zeroForwarded.initialized <> 41 Then Throw "inherited zero-argument constructor was not invoked"

Local zeroShadowed:TZeroConstructorShadow<String> = New TZeroConstructorShadow<String>()
If zeroShadowed.initialized <> 7 Then Throw "derived zero-argument constructor did not shadow its base overload"

Local implicitChild:TRegistryConstructorImplicit = New TRegistryConstructorImplicit()
If implicitChild.stamp <> 11 Or implicitChild.labelText <> "middle" Or implicitChild.childField <> 18 Then Throw "concrete child lost inherited construction or field defaults"
If TRegistryConstructorBase<String>.Registered() <> implicitChild Or implicitChild.previous Or TRegistryConstructorBase<String>.ConstructorCalls() <> 1 Then Throw "implicit generic base New() must register the child once"

Local childWithBody:TRegistryConstructorWithBody = New TRegistryConstructorWithBody()
If childWithBody.stamp <> 111 Or childWithBody.previous <> implicitChild Then Throw "base New() must run before the child constructor body"
If TRegistryConstructorBase<String>.Registered() <> childWithBody Or TRegistryConstructorBase<String>.ConstructorCalls() <> 2 Then Throw "child constructor must register once"

Local explicitChild:TRegistryConstructorExplicit = New TRegistryConstructorExplicit()
If explicitChild.stamp <> 117 Or explicitChild.previous Then Throw "explicit Super.New(argument) must select the requested overload"
If TRegistryConstructorBase<String>.Registered() <> childWithBody Or TRegistryConstructorBase<String>.ConstructorCalls() <> 3 Then Throw "explicit Super.New(argument) must run once"

Local explicitZeroChild:TRegistryConstructorExplicitZero = New TRegistryConstructorExplicitZero()
If explicitZeroChild.stamp <> 111 Or explicitZeroChild.previous <> childWithBody Then Throw "explicit Super.New() must initialize and run once"
If TRegistryConstructorBase<String>.Registered() <> explicitZeroChild Or TRegistryConstructorBase<String>.ConstructorCalls() <> 4 Then Throw "explicit Super.New() must register once"
If TRegistryConstructorBase<Int>.Registered() Or TRegistryConstructorBase<Int>.ConstructorCalls() Then Throw "constructor state must be local to the specialization"

Local noDefault:TRegistryConstructorNoDefaultChild = New TRegistryConstructorNoDefaultChild()
If noDefault.stamp <> 10 Then Throw "implicit chaining must only run a true zero-argument base constructor"

Local mixed:TConcreteConstructorLeaf = New TConcreteConstructorLeaf()
If mixed.rootValue <> 21 Or mixed.bridgeValue <> 22 Or mixed.leafValue <> 23 Then Throw "mixed constructor chain lost field initialization"
If OrdinaryBaseConstructorCalls() <> 1 Then Throw "forwarded ordinary base constructor must run once"

Local genericImplicit:TGenericConstructorImplicit<String> = New TGenericConstructorImplicit<String>()
If genericImplicit.stamp <> 110 Or genericImplicit.labelText <> "middle" Or genericImplicit.previous <> explicitZeroChild Then Throw "implicit generic base constructor must run before the generic child body"
If TRegistryConstructorBase<String>.Registered() <> genericImplicit Or TRegistryConstructorBase<String>.ConstructorCalls() <> 5 Then Throw "implicit base chaining in a generic child must run once"

Local genericExplicit:TGenericConstructorExplicit<String> = New TGenericConstructorExplicit<String>()
If genericExplicit.stamp <> 110 Or genericExplicit.previous <> genericImplicit Then Throw "explicit Super.New() in a generic child must run before its body"
If TRegistryConstructorBase<String>.Registered() <> genericExplicit Or TRegistryConstructorBase<String>.ConstructorCalls() <> 6 Then Throw "explicit base chaining in a generic child must run once"

Local genericOverload:TGenericConstructorExplicitOverload<String> = New TGenericConstructorExplicitOverload<String>()
If genericOverload.stamp <> 170 Or genericOverload.previous Or TRegistryConstructorBase<String>.Registered() <> genericExplicit Then Throw "explicit Super.New(argument) in a generic child must select only the requested overload"
If TRegistryConstructorBase<String>.ConstructorCalls() <> 7 Then Throw "explicit base overload in a generic child must run once"

Local genericDelegated:TConsumerGenericConstructor<String> = New TConsumerGenericConstructor<String>()
If genericDelegated.stamp <> 11 Or genericDelegated.childStamp <> 107 Or genericDelegated.previous <> genericExplicit Then Throw "New(argument) must reach the base through the delegated constructor"
If TRegistryConstructorBase<String>.Registered() <> genericDelegated Or TRegistryConstructorBase<String>.ConstructorCalls() <> 8 Then Throw "delegated base constructor must run once"

Local genericEmpty:TConsumerGenericEmptyConstructor<String> = New TConsumerGenericEmptyConstructor<String>()
If genericEmpty.stamp <> 11 Or genericEmpty.previous <> genericDelegated Then Throw "an empty generic child constructor must still chain to the base"
If TRegistryConstructorBase<String>.Registered() <> genericEmpty Or TRegistryConstructorBase<String>.ConstructorCalls() <> 9 Then Throw "empty generic child constructor must invoke the base once"

Local genericNoDefault:TConsumerGenericNoDefault<String> = New TConsumerGenericNoDefault<String>()
If genericNoDefault.stamp <> 10 Or genericNoDefault.childStamp <> 100 Then Throw "implicit generic base chaining must not select an overload with optional arguments"

Print "generic-inherited-constructor-ok"
