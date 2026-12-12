SuperStrict

Framework BRL.Blitz

Interface IFirst
End Interface

Interface ISecond
End Interface

Function Duplicate<T, V>(value:T, other:V) Where T Extends IFirst And ISecond, V Is Integral
End Function

Function Duplicate<A, B>(value:A, other:B) Where B Is Integral, A Extends ISecond And IFirst
End Function
