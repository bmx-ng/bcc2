SuperStrict
Framework BRL.StandardIO
Import BRL.Reflection

Type TReflectedModel Final { table = "example_rows" label = "Example rows" marker }
	Field id:Long { pk auto }
End Type

Local info:TTypeId = TTypeId.ForObject(New TReflectedModel)
If info.Name() <> "TReflectedModel" Then Throw "class metadata changed the reflected name"
If Not info.IsFinal() Then Throw "class metadata changed the reflected modifiers"
If info.Metadata("table") <> "example_rows" Then Throw "class metadata was lost"
If info.Metadata("label") <> "Example rows" Then Throw "class metadata lost spaces"
If info.Metadata("marker") <> "1" Then Throw "flag metadata was lost"
If Not info.FindField("id").HasMetadata("pk") Then Throw "field metadata was lost"

Print "class-metadata-ok"
