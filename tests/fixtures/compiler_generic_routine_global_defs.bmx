SuperStrict

Global ComponentCount:Int

Function ComponentID<T>:Int()
	Global Id:Int = -1
	If Id = -1 Then
		Id = ComponentCount
		ComponentCount :+ 1
	End If
	Return Id
End Function

Function IntComponentID:Int()
	Return ComponentID<Int>()
End Function

Global InitializerCount:Int

Function RememberFirst<T>:T(initial:T, initialize:Int)
	If initialize Then
		Global saved:T = RecordInitialization<T>(initial)
		Return saved
	End If
End Function

Function RecordInitialization<T>:T(value:T)
	InitializerCount :+ 1
	Return value
End Function

Function CountBranch<T>:Int(first:Int)
	If first Then
		Global count:Int = 10
		count :+ 1
		Return count
	Else
		Global count:Int = 20
		count :+ 1
		Return count
	End If
End Function

Type TCounter<T>
	Method Increment:Int()
		Global count:Int
		count :+ 1
		Return count
	End Method

	Method Increment:Int(step:Int)
		Global count:Int
		count :+ step
		Return count
	End Method
End Type

Function MakeIncrementer<T>:Closure<Int()>()
	Global count:Int
	Return Function()
		count :+ 1
		Return count
	End Function
End Function

Function NextSlot<T>:Int()
	Global slots:Int[2]
	slots[0] :+ 1
	Return slots[0]
End Function
