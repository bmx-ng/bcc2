SuperStrict

Framework BRL.StandardIO
Import "compiler_bound_method_linkage_a.bmx"
Import "compiler_bound_method_linkage_b.bmx"

Local first:TBoundLinkageA = New TBoundLinkageA
Local second:TBoundLinkageB = New TBoundLinkageB
Local firstCallback:Closure<(value:Int)> = first.Bind()
Local secondCallback:Closure<(value:Int)> = second.Bind()

firstCallback(3)
secondCallback(5)
If first.calls <> 3 Or second.calls <> 10 Then Throw "bound callbacks used the wrong receiver or method"
Print "bound-method-linkage-ok"
