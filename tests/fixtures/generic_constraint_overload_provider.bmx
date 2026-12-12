SuperStrict

Function PickKind<T>:Int(value:T) Where T Is Numeric
	Return 1
End Function

Function PickKind<T>:Int(value:T) Where T Extends String
	Return 2
End Function

Function FormatValue<T>:String(value:T) Where T Is Numeric
	Return String(value)
End Function

Function FormatValue<T>:String(value:T) Where T Extends String
	Return "Hello " + value
End Function

Function NumericTextArgument:String(value:String)
	Return value
End Function

Function FormatIntegral<T>:String(value:T) Where T Is Integral
	Return NumericTextArgument(value)
End Function

Function FormatFloating<T>:String(value:T) Where T Is Floating
	Local text:String = value
	Return text
End Function

Function ForwardNumeric<T>:Int(value:T) Where T Is Numeric
	Return PickKind<T>(value)
End Function

Function ForwardString<T>:Int(value:T) Where T Extends String
	Return PickKind(value)
End Function

Function Overlap<T>:Int(value:T) Where T Is Numeric
	Return 3
End Function

Function Overlap<T>:Int(value:T) Where T Is Integral
	Return 4
End Function

Function Ranked<T>:Int(value:T, rank:Int) Where T Is Numeric
	Return 5
End Function

Function Ranked<T>:Int(value:T, rank:Long) Where T Is Integral
	Return 6
End Function

Type TConstraintPicker
	Method Pick<T>:Int(value:T) Where T Is Numeric
		Return 7
	End Method

	Method Pick<T>:Int(value:T) Where T Extends String
		Return 8
	End Method
End Type

Interface INumericConstraintDefault
	Method Pick<T>:Int(value:T) Where T Is Numeric Default
		Return 9
	End Method
End Interface

Interface IStringConstraintDefault
	Method Pick<T>:Int(value:T) Where T Extends String Default
		Return 10
	End Method
End Interface

Interface IConstraintDefaults Extends INumericConstraintDefault, IStringConstraintDefault
End Interface

Type TConstraintDefaults Implements IConstraintDefaults
End Type
