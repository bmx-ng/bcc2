Include "payload.bmx"

Function IncludedIdentity<T>:T(value:T)
	Return value
End Function

Type TIncludedBox<T>
	Field value:T
End Type
