SuperStrict

Framework BRL.StandardIO

Type TObjectSlotBase
	Method ToString:String() Override
		Return "base"
	End Method

	Method Compare:Int(other:Object) Override
		Return 1
	End Method

	Method SendMessage:Object(message:Object, source:Object) Override
		Return source
	End Method

	Method HashCode:UInt() Override
		Return 2
	End Method

	Method Equals:Int(other:Object) Override
		Return False
	End Method
End Type

Type TObjectSlotDerived Extends TObjectSlotBase
	Method ToString:String() Override
		Return "derived"
	End Method

	Method Compare:Int(other:Object) Override
		Return 11
	End Method

	Method SendMessage:Object(message:Object, source:Object) Override
		Return message
	End Method

	Method HashCode:UInt() Override
		Return 12
	End Method

	Method Equals:Int(other:Object) Override
		Return Self = other
	End Method
End Type

Function ExerciseObjectSlots<T>:Int(value:TObjectSlotBase, other:Object)
	If value.ToString() <> "derived" Then Return 1
	If value.Compare(other) <> 11 Then Return 2
	If value.SendMessage(other, Null) <> other Then Return 3
	If value.HashCode() <> 12 Then Return 4
	If Not value.Equals(other) Then Return 5
	Return 0
End Function

Type TGenericRootSlot<T> Where T Extends Object
	Method ToString:String() Override Final
		Return Super.ToString()
	End Method

	Method ParentText:String()
		Return "root:" + Super.ToString()
	End Method
End Type

Type TGenericBaseSlot<T> Extends TObjectSlotBase
	Method ParentText:String()
		Return Super.ToString()
	End Method
End Type

Type TGenericBaseSlotChild Extends TGenericBaseSlot<String>
	Method ToString:String() Override
		Return "child"
	End Method
End Type

Local value:TObjectSlotBase = New TObjectSlotDerived
Local result:Int = ExerciseObjectSlots<String>(value, value)
If result Then RuntimeError "generic Object-slot dispatch failed: " + result

Local root:TGenericRootSlot<TObjectSlotBase> = New TGenericRootSlot<TObjectSlotBase>
Local rootText:String = root.ParentText()
If Not rootText.StartsWith("root:") Or rootText.Length <= 5 Then RuntimeError "generic Super/Object dispatch failed: " + rootText

Local child:TGenericBaseSlotChild = New TGenericBaseSlotChild
If child.ToString() <> "child" Then RuntimeError "child Object-slot override failed"
If child.ParentText() <> "base" Then RuntimeError "generic Super/base dispatch failed"

Print "generic Object-slot dispatch passed"
