SuperStrict

Framework BRL.StandardIO

Global dWorld:TWorld = New TWorld
Global defaultCalls:Int
Global explicitCalls:Int

Type TWorld
	Method Create:Entity()
		Return New Entity(Self)
	End Method

	Method GetID:Int()
		Return 0
	End Method
End Type

Struct Entity
	Field ReadOnly id:Int = -1
	Field ReadOnly owner:TWorld

	Method New()
		defaultCalls :+ 1
		If Not dWorld Then dWorld = New TWorld
		id = dWorld.GetID()
		owner = dWorld
	End Method

	Method New(world:TWorld)
		explicitCalls :+ 1
		id = world.GetID()
		owner = world
	End Method
End Struct

Function CheckDefaultLocals()
	If defaultCalls <> 0 Or explicitCalls <> 1 Then Throw "function entry ran a constructor"
	Local fallback:Entity
	If defaultCalls <> 1 Or explicitCalls <> 1 Then Throw "implicit constructor did not run once at its declaration"
	If fallback.id <> 0 Or fallback.owner <> dWorld Then Throw "implicit constructor did not use dWorld"

	If True
		If defaultCalls <> 1 Then Throw "block entry constructed StaticArray elements"
		Local StaticArray entities:Entity[2]
		If defaultCalls <> 3 Or explicitCalls <> 1 Then Throw "expected one default constructor per StaticArray element"
		If entities[0].owner <> dWorld Or entities[1].owner <> dWorld Then Throw "StaticArray elements were not initialized"
	End If
End Function

Local level:TWorld = New TWorld
Local e:Entity = level.Create()
If defaultCalls <> 0 Or explicitCalls <> 1 Then Throw "expected only Entity.New(world)"
If e.id <> 0 Or e.owner <> level Or e.owner = dWorld Then Throw "explicit constructor did not use level"
CheckDefaultLocals()
Print "debug-local-initialization-ok"
