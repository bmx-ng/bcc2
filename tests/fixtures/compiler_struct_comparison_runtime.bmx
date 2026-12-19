SuperStrict

Framework BRL.StandardIO
Import Collections.TreeMap
Import Collections.TreeSet
Import Collections.ArraySort
Import Collections.HashSet
Import Math.Vector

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

	Method HashCode:UInt(seed:UInt)
		Return seed
	End Method
End Struct

Struct SHashedKey
	Field key:Int
	Field payload:Int

	Method Operator=:Int(other:SHashedKey)
		Return key = other.key
	End Method

	Method HashCode:UInt()
		Return UInt(key) + 10:UInt
	End Method
End Struct

Struct SGenericHashedKey<T>
	Field key:Int
	Field payload:T

	Method Operator=:Int(other:SGenericHashedKey<T>)
		Return key = other.key
	End Method

	Method HashCode:UInt()
		Return UInt(key) + 20:UInt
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

Struct SEmpty
End Struct

Struct SNullOperators
	Field rank:Int

	Method Operator=:Int(other:SNullOperators)
		rank :+ 1
		Return 4 + other.rank
	End Method

	Method Operator<>:Int(other:SNullOperators)
		rank :+ 1
		Return 7 + other.rank
	End Method
End Struct

Struct SVarNullOperator
	Method Operator=:Int(other:SVarNullOperator Var)
		Return 8
	End Method
End Struct

Struct SStoredValue<T>
	Field value:T
End Struct

Struct SGenericNullOperators<T>
	Field rank:Int
	Field value:T

	Method Operator=:Int(other:SGenericNullOperators<T>)
		rank :+ 1
		Return 5 + other.rank
	End Method
End Struct

Struct SFloatKey
	Field value:Float
End Struct

Type TReverseComparator Implements IComparator<SKey>
	Method Compare:Int(a:SKey, b:SKey)
		Return DefaultComparator_Compare(b, a)
	End Method
End Type

Type TPointEquality Implements IEqualityComparator<SVec2D>
	Field equalityCalls:Int
	Field hashCalls:Int

	Method Equals:Int(a:SVec2D, b:SVec2D) Override
		equalityCalls :+ 1
		Return a.x = b.x And a.y = b.y
	End Method

	Method HashCode:UInt(value:SVec2D) Override
		hashCalls :+ 1
		Return UInt(value.x) * UInt(31) + UInt(value.y)
	End Method
End Type

Type TPointOrder Implements IComparator<SVec2D>
	Field compareCalls:Int

	Method Compare:Int(a:SVec2D, b:SVec2D) Override
		compareCalls :+ 1
		If a.x < b.x Then Return -1
		If a.x > b.x Then Return 1
		If a.y < b.y Then Return -1
		If a.y > b.y Then Return 1
		Return 0
	End Method
End Type

Function HashValue<T>:UInt(value:T)
	Return DefaultComparator_HashCode(value)
End Function

Function Equal<T>:Int(a:T, b:T)
	Return a = b
End Function

Function Unequal<T>:Int(a:T, b:T)
	Return a <> b
End Function

Function CountSetInequalities<T>:Int(iterable:IIterable<T>, concrete:THashSet<T>)
	Return (iterable <> concrete) + (concrete <> iterable)
End Function

Function CompareValues<T>:Int(a:T, b:T)
	Return DefaultComparator_Compare(a, b)
End Function

Function EqualNull<T>:Int(value:T Var)
	Return value = Null
End Function

Function UnequalNull<T>:Int(value:T Var)
	Return value <> Null
End Function

Function NullEqual<T>:Int(value:T)
	Return Null = value
End Function

Function NullUnequal<T>:Int(value:T)
	Return Null <> value
End Function

Function CountedValue<T>:T(value:T, calls:Int Var)
	calls :+ 1
	Return value
End Function

Function EqualTemporaryNull<T>:Int(value:T, calls:Int Var)
	Return CountedValue<T>(value, calls) = Null
End Function

Function StoreValue<T>:SStoredValue<T>(value:T)
	Local stored:SStoredValue<T>
	stored.value = value
	Return stored
End Function

Function EqualTemporaryMemberNull<T>:Int(value:T)
	Return StoreValue<T>(value).value = Null
End Function

Function GridValue<T>:T[,](grid:T[,], calls:Int Var)
	calls :+ 1
	Return grid
End Function

Function EqualGridElementNull<T>:Int(grid:T[,], calls:Int Var)
	Return GridValue<T>(grid, calls)[0, 0] = Null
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

Local empty:SEmpty
If empty = Null Or Null = empty Then Throw "a value Struct equalled Null"
If Not (empty <> Null) Or Not (Null <> empty) Then Throw "a value Struct was not distinct from Null"
If EqualNull<SEmpty>(empty) Or Not UnequalNull<SEmpty>(empty) Then Throw "generic value Struct comparison with Null failed"
If NullEqual<SGenericKey<Int>>(genericLeft) Or Not NullUnequal<SGenericKey<Int>>(genericLeft) Then Throw "generic Null comparison with a specialized Struct failed"
If genericLeft = Null Or Null = genericLeft Or Not (genericLeft <> Null) Or Not (Null <> genericLeft) Then Throw "specialized Struct comparison with Null failed"

evaluationOrder = 0
If MakeKey(1) = Null Or Not (Null <> MakeKey(2)) Then Throw "Struct-returning call compared incorrectly with Null"
If evaluationOrder <> 12 Then Throw "Struct comparison skipped or repeated a call"
If False And (MakeKey(3) <> Null) Then Throw "short-circuited Struct comparison ran"
If evaluationOrder <> 12 Then Throw "short-circuited Struct comparison evaluated its operand"
Local genericCalls:Int
If EqualTemporaryNull<SKey>(a, genericCalls) Or genericCalls <> 1 Then Throw "generic Struct comparison skipped or repeated a call"

Local overloaded:SNullOperators
If (overloaded = Null) <> 4 Or (overloaded <> Null) <> 7 Or overloaded.rank <> 2 Then Throw "Struct Null comparison bypassed its operator"
If (Null = overloaded) Or Not (Null <> overloaded) Or overloaded.rank <> 2 Then Throw "Null became an operator receiver"
If EqualNull<SNullOperators>(overloaded) <> 4 Or UnequalNull<SNullOperators>(overloaded) <> 7 Or overloaded.rank <> 4 Then Throw "generic Struct Null comparison bypassed its operator"
If EqualTemporaryNull<SNullOperators>(overloaded, genericCalls) <> 4 Or overloaded.rank <> 4 Or genericCalls <> 2 Then Throw "temporary Struct receiver lost its generic operator"
If EqualTemporaryMemberNull<SNullOperators>(overloaded) <> 4 Then Throw "temporary Struct field lost its generic operator"
Local grid:SNullOperators[,] = New SNullOperators[1, 1]
If EqualGridElementNull<SNullOperators>(grid, genericCalls) <> 4 Or grid[0, 0].rank <> 1 Or genericCalls <> 3 Then Throw "computed array receiver lost its operator or evaluated twice"
Local varOnly:SVarNullOperator
If varOnly = Null Or EqualNull<SVarNullOperator>(varOnly) Then Throw "an inapplicable Var operator displaced the fallback"
Local genericOverloaded:SGenericNullOperators<Int>
If EqualNull<SGenericNullOperators<Int>>(genericOverloaded) <> 5 Or genericOverloaded.rank <> 1 Then Throw "specialized generic Struct lost its Null operator"
If Not UnequalNull<SGenericNullOperators<Int>>(genericOverloaded) Or genericOverloaded.rank <> 1 Then Throw "missing inequality operator did not fall back"

Local valuePointer:SKey Ptr
If Not (valuePointer = Null) Or Not (Null = valuePointer) Then Throw "a Null Struct pointer compared as a value"
valuePointer = Varptr a
If valuePointer = Null Or Null = valuePointer Then Throw "a valid Struct pointer compared as Null"

Local pointEquality:TPointEquality = New TPointEquality
Local hashPoints:THashSet<SVec2D> = New THashSet<SVec2D>(pointEquality)
Local firstPoint:SVec2D = New SVec2D(1, 2)
Local secondPoint:SVec2D = New SVec2D(2, 1)
If Not hashPoints.Add(firstPoint) Or Not hashPoints.Add(secondPoint) Then Throw "hash set rejected distinct vector values"
If hashPoints.Add(New SVec2D(1, 2)) Or Not hashPoints.Contains(firstPoint) Or Not hashPoints.Remove(secondPoint) Then Throw "hash set lost vector equality"
If Not pointEquality.hashCalls Or Not pointEquality.equalityCalls Then Throw "hash set bypassed the custom vector comparator"

Local pointOrder:TPointOrder = New TPointOrder
Local treePoints:TTreeSet<SVec2D> = New TTreeSet<SVec2D>(pointOrder)
If Not treePoints.Add(secondPoint) Or Not treePoints.Add(firstPoint) Or treePoints.Add(New SVec2D(1, 2)) Then Throw "tree set lost vector ordering or equality"
Local ordered:SVec2D[] = treePoints.ToArray()
If Not pointOrder.compareCalls Or ordered.Length <> 2 Or ordered[0].x <> 1 Or ordered[1].x <> 2 Then Throw "tree set bypassed the custom vector comparator"

Local otherHashPoints:THashSet<SVec2D> = New THashSet<SVec2D>(pointEquality)
otherHashPoints.Add(secondPoint)
If CountSetInequalities<SVec2D>(hashPoints, hashPoints) <> 0 Or CountSetInequalities<SVec2D>(otherHashPoints, hashPoints) <> 2 Then Throw "interface and class references compared incorrectly"
hashPoints.Complement(otherHashPoints)
If Not hashPoints.Contains(firstPoint) Then Throw "hash set treated another instance as Self"
hashPoints.Complement(hashPoints)
If Not hashPoints.IsEmpty() Then Throw "hash set failed to recognise Self through an Interface"

Local otherTreePoints:TTreeSet<SVec2D> = New TTreeSet<SVec2D>(pointOrder)
otherTreePoints.Add(secondPoint)
treePoints.Complement(otherTreePoints)
If Not treePoints.Contains(firstPoint) Or treePoints.Contains(secondPoint) Then Throw "tree set treated another instance as Self"
treePoints.Complement(treePoints)
If Not treePoints.IsEmpty() Then Throw "tree set failed to recognise Self through an Interface"

Local defaultFloatKeys:THashSet<SFloatKey> = New THashSet<SFloatKey>
Local positiveZero:SFloatKey, negativeZero:SFloatKey
negativeZero.value = -zero
If Not defaultFloatKeys.Add(positiveZero) Or defaultFloatKeys.Add(negativeZero) Then Throw "equal signed zeros were hashed differently"
If HashValue<SFloatKey>(positiveZero) = HashValue<SFloatKey>(ordinary) Then Throw "default struct hashing ignored the floating-point field"
Local defaultGenericKeys:THashSet<SGenericKey<Int>> = New THashSet<SGenericKey<Int>>
If Not defaultGenericKeys.Add(genericLeft) Or Not defaultGenericKeys.Add(genericRight) Or defaultGenericKeys.Add(genericLeft) Then Throw "hash set lost specialized generic struct keys"
Local explicitKeys:THashSet<SExplicitEquality> = New THashSet<SExplicitEquality>
Local explicitLeft:SExplicitEquality, explicitRight:SExplicitEquality
explicitLeft.rank = 7
explicitRight.rank = 9
If HashValue<SExplicitEquality>(explicitLeft) <> UInt(0) Then Throw "a HashCode overload with an argument replaced the default hash"
If Not explicitKeys.Add(explicitLeft) Or explicitKeys.Add(explicitRight) Then Throw "default hashing disagreed with the custom struct equality operator"

Local hashed:SHashedKey, equalHashed:SHashedKey
hashed.key = 3
equalHashed.key = 3
equalHashed.payload = 9
Local hashedKeys:THashSet<SHashedKey> = New THashSet<SHashedKey>
If HashValue<SHashedKey>(hashed) <> UInt(13) Then Throw "default hashing ignored the struct HashCode method"
If Not hashedKeys.Add(hashed) Or hashedKeys.Add(equalHashed) Or Not hashedKeys.Contains(equalHashed) Then Throw "struct HashCode disagreed with custom equality"

Local genericHashed:SGenericHashedKey<String>, equalGenericHashed:SGenericHashedKey<String>
genericHashed.key = 4
equalGenericHashed.key = 4
equalGenericHashed.payload = "ignored"
Local genericHashedKeys:THashSet<SGenericHashedKey<String>> = New THashSet<SGenericHashedKey<String>>
If HashValue<SGenericHashedKey<String>>(genericHashed) <> UInt(24) Then Throw "default hashing ignored the specialized struct HashCode method"
If Not genericHashedKeys.Add(genericHashed) Or genericHashedKeys.Add(equalGenericHashed) Then Throw "generic struct HashCode disagreed with custom equality"

Print "struct-comparison-ok"
