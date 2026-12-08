SuperStrict

Framework BRL.StandardIO
Import Collections.TreeMap
Import Collections.TreeSet
Import Collections.ArraySort

Struct SInner
	Field label:String
	Field StaticArray weights:Int[2]
End Struct

Struct SKey
	Field rank:Int
	Field inner:SInner
End Struct

Struct SExplicitEquality
	Field rank:Int

	Method Operator=:Int(other:SExplicitEquality)
		Return True
	End Method

	Method Operator<>:Int(other:SExplicitEquality)
		Return 3
	End Method
End Struct

Struct SReverse
	Field rank:Int

	Method Compare:Int(other:SReverse Var)
		If rank > other.rank Then Return -1
		If rank < other.rank Then Return 1
		Return 0
	End Method
End Struct

Struct SGenericKey<T>
	Field rank:T
End Struct

Struct SFloatKey
	Field value:Float
End Struct

Type TReverseComparator Implements IComparator<SKey>
	Method Compare:Int(a:SKey, b:SKey)
		Return DefaultComparator_Compare(b, a)
	End Method
End Type

Function Equal<T>:Int(a:T, b:T)
	Return a = b
End Function

Function Unequal<T>:Int(a:T, b:T)
	Return a <> b
End Function

Function CompareValues<T>:Int(a:T, b:T)
	Return DefaultComparator_Compare(a, b)
End Function

Global evaluationOrder:Int
Function MakeKey:SKey(rank:Int)
	evaluationOrder = evaluationOrder * 10 + rank
	Local result:SKey
	result.rank = rank
	Return result
End Function

Local a:SKey, b:SKey
a.rank = -2147483647
b.rank = 2147483647
If a = b Or Not (a <> b) Or DefaultComparator_Compare(a, b) >= 0 Then Throw "signed struct comparison lost ordering"
If MakeKey(1) = MakeKey(2) Or evaluationOrder <> 12 Then Throw "struct operands were evaluated out of order"
a.rank = 7
b.rank = 7
a.inner.label = "same"
b.inner.label = "sa" + Chr(109) + "e"
a.inner.weights[1] = 3
b.inner.weights[1] = 3
If a <> b Or Not Equal<SKey>(a, b) Or CompareValues<SKey>(a, b) <> 0 Then Throw "nested fields are compared by value"
b.inner.weights[1] = 4
If a = b Or Equal<SKey>(a, b) Or CompareValues<SKey>(a, b) >= 0 Then Throw "nested static array difference was lost"

Local map:TTreeMap<SKey, Int> = New TTreeMap<SKey, Int>
map.Add(a, 1)
map.Add(b, 2)
If map.Count() <> 2 Or Not map.ContainsKey(a) Or Not map.ContainsKey(b) Then Throw "tree map collapsed distinct struct keys"
Local reverseMap:TTreeMap<SKey, Int> = New TTreeMap<SKey, Int>(New TReverseComparator)
reverseMap.Add(a, 1)
reverseMap.Add(b, 2)
If reverseMap.Count() <> 2 Or Not reverseMap.ContainsKey(b) Then Throw "tree map skipped the custom comparator"
For Local entry:IMapNode<SKey, Int> = EachIn reverseMap
	Local firstKey:SKey = entry.GetKey()
	If firstKey.inner.weights[1] <> 4 Then Throw "tree map ignored the reverse ordering"
	Exit
Next

Local keys:TTreeSet<SKey> = New TTreeSet<SKey>
If Not keys.Add(a) Or Not keys.Add(b) Or keys.Add(a) Or Not keys.Contains(b) Then Throw "tree set did not distinguish struct keys"

Local first:SExplicitEquality, second:SExplicitEquality
first.rank = 9
second.rank = 1
If Not Equal<SExplicitEquality>(first, second) Then Throw "generic equality ignored the explicit operator"
If Unequal<SExplicitEquality>(first, second) <> 3 Then Throw "generic inequality ignored the explicit operator"
Local equalityMap:TTreeMap<SExplicitEquality, Int> = New TTreeMap<SExplicitEquality, Int>
equalityMap.Add(first, 9)
equalityMap.Add(second, 1)
If equalityMap.Count() <> 2 Or Not equalityMap.ContainsKey(second) Then Throw "tree map used equality in place of ordering"
Local values:SExplicitEquality[] = [first, second]
Local sorter:TArraySort<SExplicitEquality> = New TArraySort<SExplicitEquality>
sorter.Sort(values, 0, values.length - 1, 4)
If values[0].rank <> 1 Then Throw "sorting used equality in place of ordering"

Local reverseLeft:SReverse, reverseRight:SReverse
reverseLeft.rank = 1
reverseRight.rank = 2
If CompareValues<SReverse>(reverseLeft, reverseRight) <= 0 Then Throw "default ordering ignored Compare(Var)"

Local genericLeft:SGenericKey<Int>, genericRight:SGenericKey<Int>
genericLeft.rank = 1
genericRight.rank = 2
If genericLeft = genericRight Or CompareValues<SGenericKey<Int>>(genericLeft, genericRight) >= 0 Then Throw "comparison failed for a specialized generic struct"
Local genericKeys:TTreeSet<SGenericKey<Int>> = New TTreeSet<SGenericKey<Int>>
If Not genericKeys.Add(genericLeft) Or Not genericKeys.Add(genericRight) Then Throw "tree set collapsed specialized generic struct keys"

Local ordinary:SFloatKey, unordered:SFloatKey
Local zero:Float = 0
ordinary.value = 1
unordered.value = zero / zero
If unordered = unordered Or DefaultComparator_Compare(unordered, unordered) <> 0 Then Throw "floating-point equality and ordering were conflated"
If DefaultComparator_Compare(ordinary, unordered) >= 0 Or DefaultComparator_Compare(unordered, ordinary) <= 0 Then Throw "NaN did not sort after ordinary numbers"

Print "struct-comparison-ok"
