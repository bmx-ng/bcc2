SuperStrict

Framework BRL.StandardIO
Import "compiler_private_type_function_base.bmx"

Type TPrivateFunctionDerived Extends TPrivateFunctionBase
	Method Extra:Int()
		Return 99
	End Method

	Method AfterPrivate:Int() Override
		Return 8
	End Method
End Type

Local plain:TPrivateFunctionBase = New TPrivateFunctionBase
Local child:TPrivateFunctionDerived = New TPrivateFunctionDerived
Local derived:TPrivateFunctionBase = child
If plain.Value() <> 42 Or derived.Value() <> 42 Then Throw "private Type function dispatched to the wrong slot"
If plain.AfterPrivate() <> 7 Or derived.AfterPrivate() <> 8 Or child.Extra() <> 99 Then Throw "a slot after the private Type function dispatched incorrectly"
Print "private-type-function-ok"
