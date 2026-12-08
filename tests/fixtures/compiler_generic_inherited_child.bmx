SuperStrict

Import "compiler_generic_new_struct_provider.bmx"

Type TSeparateConstructorChild Extends TOrdinaryConstructorLeaf
	Field child:String = "separate child"
End Type

Type TClosedBaseConstructorChild Extends TSpecializedConstructorBase<Int>
	Field childLabel:String = "ordinary child"
End Type

Type TClosedStringBaseChild Extends TSpecializedConstructorBase<String>
End Type

Type TClosedMixedConstructorChild Extends TMixedConstructorChild<Int>
	Field closedLabel:String = "closed mixed child"
End Type
