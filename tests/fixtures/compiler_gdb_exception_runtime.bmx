SuperStrict

Framework BRL.Blitz
Import BRL.BankStream
Import BRL.StandardIO

Local bank:TBank = CreateBank(8192)
Local stream:TStream = CreateBankStream(bank)
Local utf8:String = "caf" + Chr(233)
If Not stream.WriteLine("Testing") Then Throw "ASCII WriteLine failed"
If Not stream.WriteLine(utf8, True) Then Throw "UTF-8 WriteLine failed"
stream.Seek(0)
If stream.ReadLine() <> "Testing" Or stream.ReadLine(True) <> utf8 Then Throw "WriteLine did not preserve the string buffers"
stream.Close()

Global cleanupCount:Int

Function CheckCleanup(raise:Int)
	Local jmp_status:Int = 41
	Try
		Try
			If jmp_status <> 41 Then Throw "Try shadowed jmp_status"
			If raise Then Throw "expected"
		Finally
			If jmp_status <> 41 Then Throw "Finally shadowed jmp_status"
			cleanupCount :+ 1
		End Try
	Catch err:String
		If Not raise Or err <> "expected" Then Throw err
		Return
	End Try
	If raise Then Throw "The original exception was lost"
End Function

CheckCleanup(False)
CheckCleanup(True)
If cleanupCount <> 2 Then Throw "Finally did not run once on both paths"
Print "gdb-exception-runtime-ok"
