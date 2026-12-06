SuperStrict

Framework BRL.StandardIO
Import "compiler_generic_routine_global_defs.bmx"

If IntComponentID() <> 0 Then Throw "wrong first component ID"
If ComponentID<String>() <> 1 Then Throw "specializations shared a component ID"
If ComponentID<Int>() <> 0 Then Throw "component ID did not persist"
If ComponentCount <> 2 Then Throw "component count did not match the number of specializations"

If RememberFirst<Int>(7, False) <> 0 Then Throw "wrong default return"
If InitializerCount <> 0 Then Throw "initializer ran before its declaration was reached"
If RememberFirst<Int>(42, True) <> 42 Then Throw "initializer did not use the first argument"
If RememberFirst<String>("first", True) <> "first" Then Throw "generic Global did not use the closed String type"
If RememberFirst<Int>(99, True) <> 42 Then Throw "Int Global was reinitialized"
If RememberFirst<String>("second", True) <> "first" Then Throw "String Global was reinitialized"
If InitializerCount <> 2 Then Throw "initializer did not run once per specialization"

If CountBranch<Int>(True) <> 11 Then Throw "wrong first branch initializer"
If CountBranch<Int>(False) <> 21 Then Throw "sibling branch shared storage"
If CountBranch<Int>(True) <> 12 Then Throw "first branch Global did not persist"
If CountBranch<Int>(False) <> 22 Then Throw "second branch Global did not persist"

Local first:TCounter<Int> = New TCounter<Int>
Local second:TCounter<Int> = New TCounter<Int>
Local strings:TCounter<String> = New TCounter<String>
If first.Increment() <> 1 Then Throw "wrong method Global default"
If second.Increment() <> 2 Then Throw "method Global was stored on the instance"
If first.Increment(5) <> 5 Then Throw "method overloads shared storage"
If second.Increment(10) <> 15 Then Throw "overload Global did not persist"
If strings.Increment() <> 1 Then Throw "method Global leaked into a different type specialization"

Local increment:Closure<Int()> = MakeIncrementer<Int>()
Local anotherIncrement:Closure<Int()> = MakeIncrementer<Int>()
Local incrementString:Closure<Int()> = MakeIncrementer<String>()
If increment() <> 1 Or anotherIncrement() <> 2 Or increment() <> 3 Then Throw "closures did not share the routine Global"
If incrementString() <> 1 Then Throw "closure Global leaked into another specialization"

If NextSlot<Int>() <> 1 Or NextSlot<Int>() <> 2 Or NextSlot<String>() <> 1 Then Throw "array Global was reallocated or shared across specializations"

Print "generic-routine-global-ok"
