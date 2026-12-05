SuperStrict

Framework BRL.StandardIO
Import "compiler_gdb_local_names.h"

Extern "C"
	Function NativeProbe:Int(value:Int) = "int gdb_native_probe(GdbNativeNumber)!"
End Extern

Function VerifyNames:String(safeArgument:Int, bbStringConcat:Int)
	Local safeLocal:Int = safeArgument + bbStringConcat
	Local BBINT:Int = 7
	Local gdb_native_probe:Int = 11
	Local gdbNativeMacro:Int = 13
	Local GdbNativeNumber:Int = 17
	If safeLocal <> 42 Or BBINT <> 7 Or gdb_native_probe <> 11 Or gdbNativeMacro <> 13 Then Throw "wrong local value"
	If NativeProbe(GdbNativeNumber) <> 94 Then Throw "wrong native value"
	Local prefix:String = "a"
	Return prefix + "b"
End Function

Print VerifyNames(40, 2)
