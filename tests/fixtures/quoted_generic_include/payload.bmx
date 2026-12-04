Struct SQuotedPayload
	Field number:Int
End Struct

Struct SQuotedGenericOwner
	Field marker:Int

	Method Echo<T>:T(value:T)
		Return value
	End Method
End Struct
