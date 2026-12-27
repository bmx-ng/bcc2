SuperStrict
Framework BRL.StandardIO
Import Collections.ArrayList

Type TListOrder Implements IComparator<TArrayList<Int>>
	Method Compare:Int(a:TArrayList<Int>, b:TArrayList<Int>) Override
		Return a.Count() - b.Count()
	End Method
End Type

Local lists:TArrayList<TArrayList<Int>> = New TArrayList<TArrayList<Int>>
Local view:IList<TArrayList<Int>> = lists
Local full:TArrayList<Int> = New TArrayList<Int>
full.Add(42)
view.Add(full)
view.Add(New TArrayList<Int>)
lists.Sort(New TListOrder)
If view.Get(0).Count() <> 0 Or view.Get(1).Get(0) <> 42 Then Throw "Incorrect nested list order"
Print "generic-interface-class-ok"
