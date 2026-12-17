SuperStrict
Framework BRL.StandardIO
Import "generic_registry_provider.bmx"

Type TDerivedRegistry Extends TRegistry
	Method Install(value:Int) Override
		last = value + 100
	End Method
End Type

Local registry:TRegistry = New TDerivedRegistry
registry.RegisterLiteral<String>("unused")
If registry.last <> 142 Then Throw "resolved generic Self call lost virtual dispatch"
registry.RegisterValue<Int>(21)
If registry.last <> 121 Then Throw "deferred generic Self call lost virtual dispatch"
registry.RegisterValue<String>("abc")
If registry.last <> -3 Then Throw "closed type did not select the String overload"

Local other:TRegistry = New TDerivedRegistry
registry.RegisterOn<Int>(other, 22)
If other.last <> 122 Or registry.last <> -3 Then Throw "deferred call selected the wrong receiver"

registry.RegisterValue<TRegistry>(other)
If registry.last <> 77 Then Throw "deferred call lost the Object parameter conversion"
If registry.RouteValue<Int>(3) <> 13 Or registry.RouteValue<String>("abc") <> 3 Then Throw "deferred member and free routine overloads were not ranked by scope"

registry.RegisterEntry<Int>(42)
If Not registry.entry Or registry.entry.Number() <> 42 Then Throw "private generic entry failed to specialize"
Print "generic registry passed"
