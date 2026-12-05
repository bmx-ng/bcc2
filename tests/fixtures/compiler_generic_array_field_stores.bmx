Type TArrayStoreBase
	Method Marker:Int()
		Return 0
	End Method
End Type

Interface IArrayStore
	Method Marker:Int()
End Interface

Type TDerivedArrayStore<T> Extends TArrayStoreBase
	Field dense:T[16]
	Field grid:T[2, 3]
	Field empty:T[0]

	Method Marker:Int() Override
		Return dense.Length
	End Method
End Type

Type TImplementingArrayStore<T> Implements IArrayStore
	Field dense:T[16]
	Field grid:T[2, 3]
	Field empty:T[0]
	Global values:T[2]

	Method Marker:Int() Override
		Return dense.Length
	End Method

	Method SharedLength:Int()
		Return values.Length
	End Method
End Type

Type TArrayStoreFactory
	Method Derived<T>:TArrayStoreBase()
		Return New TDerivedArrayStore<T>
	End Method

	Method Implementing<T>:IArrayStore()
		Return New TImplementingArrayStore<T>
	End Method
End Type
