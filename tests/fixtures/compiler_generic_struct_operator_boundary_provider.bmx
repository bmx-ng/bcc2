SuperStrict

Struct SBoundaryPosition
	Field x:Float

	Method Operator =:Int(other:Int)
		Return False
	End Method

	Method Operator =:Int(other:SBoundaryPosition)
		Return x = other.x
	End Method
End Struct

Type TBoundaryComparator<T>
	Method Equal:Int(left:T, right:T)
		If left = right Then Return True
		Return False
	End Method
End Type

Struct SBoundaryVector<T>
	Field x:T
	Field y:T

	Method Operator +:SBoundaryVector<T>(other:SBoundaryVector<T>)
		Local result:SBoundaryVector<T>
		result.x = x + other.x
		result.y = y + other.y
		Return result
	End Method

	Method Operator *:SBoundaryVector<T>(scale:T)
		Local result:SBoundaryVector<T>
		result.x = x * scale
		result.y = y * scale
		Return result
	End Method

	Method AddTwice:SBoundaryVector<T>(other:SBoundaryVector<T>)
		Return Self + other + other
	End Method

	Method Scaled:SBoundaryVector<T>(scale:T)
		Return Self * scale
	End Method
End Struct
