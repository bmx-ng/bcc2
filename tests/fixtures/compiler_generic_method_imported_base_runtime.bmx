Framework BRL.Blitz
Import BRL.StandardIO
Import BRL.StringBuilder
Import "generic_method_imported_base.bmx"

Type TDerivedBuilder Extends TStringBuilder
	Method Unused<T>()
	End Method

	Method Add<T>:T(item:T)
		Append("ok")
		Return item
	End Method
End Type

Type TDerivedCounter Extends TImportedMiddle
	Field previous:Int

	Method Advance<T>:T(item:T)
		previous = count
		count :+ stepSize
		Return item
	End Method
End Type

Local builder:TDerivedBuilder = New TDerivedBuilder
If builder.Add<Int>(42) <> 42 Or builder.ToString() <> "ok" Then Throw "Imported builder method failed"

Local counter:TDerivedCounter = New TDerivedCounter
If counter.Advance<String>("value") <> "value" Then Throw "Generic return failed"
If counter.previous <> 7 Or counter.count <> 9 Or counter.stepSize <> 2 Then Throw "Incorrect inherited field layout"

Print "generic-method-imported-base-ok"
