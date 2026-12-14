SuperStrict

Framework BRL.StandardIO

Local add:Closure<Int(value:Int)> = Function(value:Int)
	Return value + 2
End Function

Local notify:Closure<()> = Function()
	Print "managed closure"
End Function

If Not add Then Throw "managed closure should be truthy"
If notify = Null Then Throw "managed no-return closure should be truthy"

Print add(40)
notify()

Local fail:Closure<()> = Function()
	Throw "closure throw"
End Function

Try
	fail()
	Throw "closure exception did not propagate"
Catch message:String
	If message <> "closure throw" Then Throw message
End Try

Local missing:Closure<()> = Null
If missing Then Throw "null closure should be false"
Local sawNullClosureAsFalse:Int
If Not missing Then sawNullClosureAsFalse = True
If Not sawNullClosureAsFalse Then Throw "Not null closure should be true"
Try
	missing()
	Throw "null closure invocation did not throw"
Catch error:TNullFunctionException
	Print "null closure rejected"
End Try

Type TClosureTask
	Field callback:Closure<()>

	Method New(callback:Closure<()>)
		Self.callback = callback
		callback()
	End Method

	Method New(value:Int)
		Throw "selected the non-callable constructor"
	End Method
End Type

Struct SClosureResult
	Field value:Int

	Method New(callback:Closure<Int(input:Int)>, input:Int)
		value = callback(input)
	End Method
End Struct

Type TGenericClosureResult<T>
	Field value:T

	Method New(callback:Closure<T()>)
		value = callback()
	End Method
End Type

Local calls:Int
Local task:TClosureTask = New TClosureTask(Function()
	calls :+ 1
End Function)
If calls <> 1 Then Throw "constructor did not invoke the capturing Closure"
task.callback()
If calls <> 2 Then Throw "constructor did not retain the capturing Closure"

Local computed:SClosureResult = New SClosureResult(Function(input)
	Return input + calls
End Function, 40)
If computed.value <> 42 Then Throw "struct constructor did not supply the Closure parameter type"

Local genericResult:TGenericClosureResult<String> = New TGenericClosureResult<String>(Function()
	Return "generic closure"
End Function)
If genericResult.value <> "generic closure" Then Throw "generic constructor did not supply the concrete Closure return type"

Print "closure-ok"
