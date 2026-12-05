SuperStrict

Framework BRL.StandardIO
Import "compiler_generic_array_field_stores.bmx"

Local factory:TArrayStoreFactory = New TArrayStoreFactory

Local baseStore:TArrayStoreBase = factory.Derived<Int>()
Local derivedStore:TDerivedArrayStore<Int> = TDerivedArrayStore<Int>(baseStore)
If Not derivedStore Then Throw "Cast to the generic derived Type failed"
If baseStore.Marker() <> 16 Then Throw "Derived Type did not initialize the sized array field"
If derivedStore.empty.Length <> 0 Then Throw "Derived Type did not initialize the zero-length array field"
derivedStore.dense[15] = 42
derivedStore.grid[1, 2] = 7
If derivedStore.dense[15] <> 42 Or derivedStore.grid[1, 2] <> 7 Then Throw "Derived Type array fields did not retain their values"

Local secondStore:TDerivedArrayStore<Int> = TDerivedArrayStore<Int>(factory.Derived<Int>())
If secondStore.dense.Length <> 16 Or secondStore.dense[15] <> 0 Then Throw "Derived Type reused another instance's array"

Local interfaceStore:IArrayStore = factory.Implementing<String>()
Local implementingStore:TImplementingArrayStore<String> = TImplementingArrayStore<String>(interfaceStore)
If Not implementingStore Then Throw "Cast from the Interface to the generic Type failed"
If interfaceStore.Marker() <> 16 Then Throw "Implementing Type did not initialize the sized array field"
If implementingStore.empty.Length <> 0 Then Throw "Implementing Type did not initialize the zero-length array field"
If implementingStore.SharedLength() <> 2 Then Throw "Implementing Type did not initialize the sized array Global"
implementingStore.dense[15] = "dense"
implementingStore.grid[1, 2] = "grid"
If implementingStore.dense[15] <> "dense" Or implementingStore.grid[1, 2] <> "grid" Then Throw "Implementing Type array fields did not retain their values"

Print "generic-array-fields-ok"
