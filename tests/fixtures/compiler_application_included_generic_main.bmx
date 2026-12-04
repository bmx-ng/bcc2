SuperStrict

Framework BRL.StandardIO

Include "quoted_generic_include/declarations.bmx"

Local payload:SQuotedPayload
payload.number = 42
Local box:TIncludedBox<SQuotedPayload> = New TIncludedBox<SQuotedPayload>
box.value = IncludedIdentity<SQuotedPayload>(payload)
If box.value.number <> 42 Then Throw "primary source could not specialize included declarations"

Print "application-included-generic-ok"
