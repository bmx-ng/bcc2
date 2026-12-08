SuperStrict

Framework BRL.StandardIO

Type TEntity
	Method Set<T>()
		Set<T>(New T)
	End Method

	Method Set<T>(component:T)
	End Method
End Type

Local entity:TEntity = New TEntity
entity.Set<Int>()
