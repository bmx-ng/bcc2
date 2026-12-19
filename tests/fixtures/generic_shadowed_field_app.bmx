SuperStrict

Framework BRL.StandardIO
Import "child.bmx"

Local child:TChild = New TChild
Local base:TBase = child
Local baseAdder:Closure<Int(value:Int)> = BindBase<Int>(base, 0)
Local childAdder:Closure<Int(value:Int)> = BindChild<Int>(child, 0)
If baseAdder(1) <> 11 Or childAdder(2) <> 22 Or child.inheritedOnly <> 7 Then
	Throw "incorrect inherited field access"
End If
Print "shadowed-fields-ok"
