SuperStrict
Framework BRL.StandardIO

Import Math.Vector
Import Bcc2GenericCoverage.Owner

Local entity:TBoundaryEntity = New TBoundaryEntity
Local vector:SVec2F = New SVec2F(20.4, 40.8)
entity.Set<SVec2F>(vector)
Local component:SVec2F = entity.Get<SVec2F>()
If component.x <> vector.x Or component.y <> vector.y Or entity.writes <> 1 Then Throw "published Type generic methods did not use the module layout"

Local receiver:SBoundaryGenericReceiver
receiver.number = 42
If receiver.Read<String>("test") <> 42 Then Throw "published Struct generic method did not use the module layout"
If BoundaryReadPrivateOwner() <> 43 Then Throw "private generic method receiver lost its local layout"

Include "generic_pointer_method_boundary_consumer.bmx"
