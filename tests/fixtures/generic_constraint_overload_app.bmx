SuperStrict

Framework BRL.StandardIO

Import "generic_constraint_overload_provider.bmx"

If PickKind(10) <> 1 Or PickKind("text") <> 2 Then Throw "inferred arguments chose the wrong constraint"
If PickKind<Double>(10.0) <> 1 Or PickKind<String>("text") <> 2 Then Throw "explicit arguments chose the wrong constraint"
If ForwardNumeric<Int>(10) <> 1 Or ForwardString("text") <> 2 Then Throw "generic caller chose the wrong specialization"
If Overlap(1.5) <> 3 Then Throw "an inapplicable Integral overload participated"
Local narrow:Int = 1
Local wide:Long = 1
If Ranked(10, narrow) <> 5 Or Ranked(10, wide) <> 6 Then Throw "constraints interfered with the usual conversion ranking"
Local picker:TConstraintPicker = New TConstraintPicker
If picker.Pick(10) <> 7 Or picker.Pick<String>("text") <> 8 Then Throw "generic methods chose the wrong constraint"

If FormatValue(123) <> "123" Or FormatValue("World") <> "Hello World" Then Throw "numeric String cast failed in the constrained overload"
Local large:ULong = $FFFFFFFFFFFFFFFF
Local fraction:Double = 1.25
If FormatValue<ULong>(large) <> String(large) Then Throw "generic String cast changed an unsigned value"
If FormatIntegral(large) <> String(large) Or FormatFloating(fraction) <> String(fraction) Then Throw "implicit numeric String conversion failed"

Local defaults:IConstraintDefaults = New TConstraintDefaults
If defaults.Pick(10) <> 9 Or defaults.Pick<String>("text") <> 10 Then Throw "inherited interface defaults chose the wrong constraint"

Print "generic-constraint-overloads-ok"
