SuperStrict

Type TEntry Abstract
	Method Number:Int() Abstract
End Type

Private
Type TTypedEntry<T> Extends TEntry
	Field value:T
	Field numberValue:Int

	Method Number:Int() Override
		Return numberValue
	End Method
End Type

Public
Function Route:Int(value:String)
	Return value.Length
End Function

Type TRegistry
	Field last:Int
	Field entry:TEntry

	Method RegisterLiteral<T>(ignored:T)
		Install(42)
	End Method

	Method RegisterValue<T>(value:T)
		Install(value)
	End Method

	Method RegisterOn<T>(other:TRegistry, value:T)
		other.Install(value)
	End Method

	Method RegisterEntry<T>(value:T)
		Local typed:TTypedEntry<T> = New TTypedEntry<T>
		typed.value = value
		typed.numberValue = 42
		entry = typed
	End Method

	Method RouteValue<T>:Int(value:T)
		Return Route(value)
	End Method

	Method Route:Int(value:Int)
		Return value + 10
	End Method

	Method Install(value:Int)
		last = value
	End Method

	Method Install(value:String)
		last = -value.Length
	End Method

	Method Install(value:Object)
		last = 77
	End Method
End Type
