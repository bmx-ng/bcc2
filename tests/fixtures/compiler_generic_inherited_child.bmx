SuperStrict

Import "compiler_generic_new_struct_provider.bmx"

Type TSeparateConstructorChild Extends TOrdinaryConstructorLeaf
	Field child:String = "separate child"
End Type

Type TClosedBaseConstructorChild Extends TSpecializedConstructorBase<Int>
	Field childLabel:String = "ordinary child"

	Method HasInitializedBase:Int()
		Return value = 42 And baseLabel = "specialized base"
	End Method
End Type
