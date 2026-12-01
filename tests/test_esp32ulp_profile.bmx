SuperStrict

Framework BRL.StandardIO
Import BlitzMax.Compiler

Function Check(condition:Int, message:String)
	If Not condition Then Throw message
End Function

Type TLpTestResolver Extends TSnapshotResolver
	Field moduleInterface:String
	Method ResolveInclude:TSnapshotText(includingPath:String, includePath:String)
		Return Null
	End Method
	Method ResolveInterface:TSnapshotText(importingPath:String, target:String, isFileImport:Int, isFramework:Int)
		If target.ToLower() = "brl.blitz" Then Return TSnapshotText.Create("sdk/brl.blitz.i", "superstrict~n")
		If target.ToLower() = "test.math" And moduleInterface.length Then Return TSnapshotText.Create("sdk/test.math.i", moduleInterface)
		If target.ToLower() = "test.badnative" Then Return TSnapshotText.Create("sdk/test.badnative.i", "superstrict~nBadCall%()=~qmalloc~q~n")
		Return Null
	End Method
	Method ResolveCoreInterface:TSnapshotText(targetPlatform:String)
		Return Null
	End Method
End Type

Function CompileLp:TCompilerResult(name:String, body:String, platform:String = "esp32ulp", resolver:TLpTestResolver = Null)
	Local options:TCompilerOptions = TCompilerOptions.CreateDefault()
	options.targetPlatform = platform
	options.targetArchitecture = "riscv32"
	options.requireCoreInterface = False
	options.implicitRuntime = False
	If body.StartsWith("Module ") Then options.sourceModuleName = body.Split("~n")[0][7..].ToLower()
	options.RefreshConditionalSymbols()
	If Not resolver Then resolver = New TLpTestResolver
	Return TBlitzMaxCompiler.Compile(name + ".bmx", "SuperStrict~n" + body, resolver, options)
End Function

Function HasCode:Int(result:TCompilerResult, emission:TCompilerDiagnostic[], code:String)
	For Local diagnostic:TCompilerDiagnostic = EachIn result.diagnostics
		If diagnostic.code = code Then Return True
	Next
	For Local diagnostic:TCompilerDiagnostic = EachIn emission
		If diagnostic.code = code Then Return True
	Next
	If result.analysis And result.analysis.model Then
		For Local diagnostic:TDiagnostic = EachIn result.analysis.model.diagnostics
			If diagnostic.code = code Then Return True
		Next
	End If
	Return False
End Function

Function Accept(name:String, body:String, requiredC:String = "")
	Local result:TCompilerResult = CompileLp(name, body)
	Check(result.Succeeded(), name + ": IR compilation failed")
	Local diagnostics:TCompilerDiagnostic[]
	Local generated:String = TBlitzMaxCompiler.EmitC(result, diagnostics)
	Check(diagnostics.length = 0, name + ": C emission failed")
	Check(generated.length > 0, name + ": no C emitted")
	Check(generated.Find("blitzmax/embedded_runtime.h") < 0, name + ": runtime header leaked")
	If requiredC.length Then Check(generated.Find(requiredC) >= 0, name + ": expected C fragment missing")
End Function

Function Reject(name:String, body:String, expectedCode:String)
	Local result:TCompilerResult = CompileLp(name, body)
	Local diagnostics:TCompilerDiagnostic[]
	If result.Succeeded() Then TBlitzMaxCompiler.EmitC(result, diagnostics)
	Check(HasCode(result, diagnostics, expectedCode), name + ": expected " + expectedCode)
End Function

' Accepted syntax and freestanding ABI.
Accept("scalars-control", "Global value:Int~nFunction Step:Int(x:Int)~nReturn x + 1~nEnd Function~nFor Local i:Int = 0 Until 3~nIf i < 2 Then value = Step(value) Else value = i~nNext~nWhile value < 4~nvalue :+ 1~nWend~nSelect value~nCase 4~nvalue = 5~nEnd Select", "int32_t")
Accept("target-width-integers", "Global signed:LongInt = 1~nGlobal unsigned:ULongInt = 2~nGlobal count:Size_T = 3", "size_t")
Accept("fixed-storage", "Struct SReading~nField value:Int~nField sequence:UInt~nEnd Struct~nGlobal StaticArray samples:SReading[4]~nsamples[0].value = 3", "samples[4]")
Accept("constants-enums", "Const Limit:Int = 4~nEnum EState:Byte~nIdle = 0~nReady = 1~nEnd Enum~nGlobal state:EState = EState.Ready~nGlobal count:Int = Limit", "count")
Accept("local-static-array", "Function Sum:Int()~nLocal StaticArray values:Int[3]~nvalues[0] = 1~nvalues[1] = 2~nReturn values[0] + values[1]~nEnd Function~nGlobal total:Int = Sum()", "values[3]")
Accept("repeat-exit-continue", "Global value:Int~nRepeat~nvalue :+ 1~nIf value < 2 Then Continue~nIf value > 3 Then Exit~nForever", "value")
Accept("lp-conditional", "?esp32ulp~nGlobal present:Int = 1~n?~n", "present")
Accept("inactive-runtime-syntax", "?not esp32ulp~nAssert 1~n?~nGlobal present:Int = 1", "present")
Accept("native-delay-wake", "Extern ~qC~q~nFunction ulp_lp_core_delay_us(us:UInt)~nFunction ulp_lp_core_wakeup_main_processor()~nEnd Extern~nulp_lp_core_delay_us(1)~nulp_lp_core_wakeup_main_processor()", "ulp_lp_core_wakeup_main_processor")
Accept("gpio-native-alias", "Extern ~qC~q~nFunction GPIOGet:Int(pin:UInt) = ~qbmx_embedded_gpio_get~q~nEnd Extern~nGlobal sample:Int = GPIOGet(0)", "bmx_embedded_gpio_get")
Accept("gpio-native-setters", "Extern ~qC~q~nFunction GPIOInit:Int(pin:UInt) = ~qbmx_embedded_gpio_init~q~nFunction GPIOSetOutput:Int(pin:UInt) = ~qbmx_embedded_gpio_set_output~q~nFunction GPIOPut:Int(pin:UInt, level:Int) = ~qbmx_embedded_gpio_put~q~nFunction GPIOSetInput:Int(pin:UInt) = ~qbmx_embedded_gpio_set_input~q~nEnd Extern~nGPIOInit(0)~nGPIOSetOutput(0)~nGPIOPut(0, 1)~nGPIOSetInput(0)", "bmx_embedded_gpio_put")
Accept("i2c-native-transfer", "Extern ~qC~q~nFunction I2CWriteReadBlocking:Int(controller:Int, address:UInt, tx:Byte Ptr, txLength:Int, rx:Byte Ptr, rxLength:Int) = ~qbmx_embedded_i2c_write_read_blocking~q~nEnd Extern~nLocal tx:Byte Ptr~nLocal rx:Byte Ptr~nGlobal count:Int = I2CWriteReadBlocking(0, $23, tx, 0, rx, 0)", "bmx_embedded_i2c_write_read_blocking")
Accept("i2c-keyword-parameter-name", "Extern ~qC~q~nFunction I2CWriteReadBlocking:Int(controller:Int, address:UInt, writeData:Byte Ptr, writeLength:Int, readData:Byte Ptr, readLength:Int) = ~qbmx_embedded_i2c_write_read_blocking~q~nEnd Extern~nLocal tx:Byte Ptr~nLocal rx:Byte Ptr~nGlobal count:Int = I2CWriteReadBlocking(0, $23, tx, 0, rx, 0)", "bmx_embedded_i2c_write_read_blocking")
Accept("spi-native-byte-transfers", "Extern ~qC~q~nFunction SPIWriteReadBlocking:Int(controller:Int, source:Byte Ptr, destination:Byte Ptr, length:Int) = ~qbmx_embedded_spi_write_read_blocking~q~nFunction SPIReadBlocking:Int(controller:Int, repeatedData:UInt, destination:Byte Ptr, length:Int) = ~qbmx_embedded_spi_read_blocking~q~nFunction SPIWriteBlocking:Int(controller:Int, source:Byte Ptr, length:Int) = ~qbmx_embedded_spi_write_blocking~q~nEnd Extern~nLocal StaticArray bytes:Byte[3]~nSPIWriteReadBlocking(0, Varptr bytes[0], Varptr bytes[0], 3)~nSPIReadBlocking(0, 42, Varptr bytes[0], 3)~nSPIWriteBlocking(0, Varptr bytes[0], 3)", "bmx_embedded_spi_write_read_blocking")
Accept("spi-native-metadata", "Extern ~qC~q~nFunction SPIControllerCount:Int() = ~qbmx_embedded_spi_controller_count~q~nFunction SPIDefaultRXPin:UInt() = ~qbmx_embedded_spi_default_rx_pin~q~nFunction SPIGetBaudrate:UInt(controller:Int) = ~qbmx_embedded_spi_get_baudrate~q~nEnd Extern~nLocal count:Int = SPIControllerCount()~nLocal pin:UInt = SPIDefaultRXPin()~nLocal baud:UInt = SPIGetBaudrate(0)", "bmx_embedded_spi_get_baudrate")
Reject("spi-unsupported-init", "Extern ~qC~q~nFunction SPIInit:UInt(controller:Int, baudrate:UInt) = ~qbmx_embedded_spi_init~q~nEnd Extern~nSPIInit(0, 100000)", "BMXC2110")
Reject("spi-unsupported-format", "Extern ~qC~q~nFunction SPISetFormat:Int(controller:Int, bits:UInt, polarity:UInt, phase:UInt, order:UInt) = ~qbmx_embedded_spi_set_format~q~nEnd Extern~nSPISetFormat(0, 8, 0, 0, 1)", "BMXC2110")
Reject("spi-wrong-pointer-type", "Extern ~qC~q~nFunction SPIWriteReadBlocking:Int(controller:Int, source:Short Ptr, destination:Short Ptr, length:Int) = ~qbmx_embedded_spi_write_read_blocking~q~nEnd Extern~nLocal value:Short~nSPIWriteReadBlocking(0, Varptr value, Varptr value, 1)", "BMXC2110")
Accept("spi-interrupt-transfer", "Extern ~qC~q~nFunction SPIWriteReadStart:Int(controller:Int, source:Byte Ptr, destination:Byte Ptr, length:Int) = ~qbmx_embedded_spi_write_read_start~q~nFunction SPITransferPoll:Int(controller:Int) = ~qbmx_embedded_spi_transfer_poll~q~nFunction SPITransferWait:Int(controller:Int) = ~qbmx_embedded_spi_transfer_wait~q~nFunction SPITransferInterruptCount:UInt() = ~qbmx_embedded_spi_transfer_interrupt_count~q~nEnd Extern~nLocal StaticArray bytes:Byte[3]~nSPIWriteReadStart(0, Varptr bytes[0], Varptr bytes[0], 3)~nSPITransferPoll(0)~nSPITransferWait(0)~nSPITransferInterruptCount()", "bmx_embedded_spi_write_read_start")
Accept("spi-interrupt-write-read", "Extern ~qC~q~nFunction SPIWriteStart:Int(controller:Int, source:Byte Ptr, length:Int) = ~qbmx_embedded_spi_write_start~q~nFunction SPIReadStart:Int(controller:Int, repeatedData:UInt, destination:Byte Ptr, length:Int) = ~qbmx_embedded_spi_read_start~q~nEnd Extern~nLocal StaticArray bytes:Byte[3]~nSPIWriteStart(0, Varptr bytes[0], 3)~nSPIReadStart(0, 42, Varptr bytes[0], 3)", "bmx_embedded_spi_read_start")
Reject("spi-interrupt-wrong-pointer", "Extern ~qC~q~nFunction SPIWriteReadStart:Int(controller:Int, source:Short Ptr, destination:Short Ptr, length:Int) = ~qbmx_embedded_spi_write_read_start~q~nEnd Extern~nLocal value:Short~nSPIWriteReadStart(0, Varptr value, Varptr value, 1)", "BMXC2110")
Reject("spi-interrupt-count-wrong-result", "Extern ~qC~q~nFunction SPITransferInterruptCount:Int() = ~qbmx_embedded_spi_transfer_interrupt_count~q~nEnd Extern~nSPITransferInterruptCount()", "BMXC2110")
Reject("spi-unsupported-word-transfer", "Extern ~qC~q~nFunction SPIWrite16Blocking:Int(controller:Int, source:Short Ptr, length:Int) = ~qbmx_embedded_spi_write16_blocking~q~nEnd Extern~nLocal value:Short~nSPIWrite16Blocking(0, Varptr value, 1)", "BMXC2110")
Accept("adc-native-raw-var", "Extern ~qC~q~nFunction ADCReadRaw:Int(pin:UInt, value:UInt Var) = ~qbmx_embedded_adc_read_raw~q~nEnd Extern~nLocal value:UInt~nADCReadRaw(20, value)", "bmx_embedded_adc_read_raw")
Accept("adc-pin-metadata", "Extern ~qC~q~nFunction ADCIsValidPin:Int(pin:UInt) = ~qbmx_embedded_adc_is_valid_pin~q~nFunction ADCResolutionBitsForPin:UInt(pin:UInt) = ~qbmx_embedded_adc_resolution_bits~q~nFunction ADCMaximumValueForPin:UInt(pin:UInt) = ~qbmx_embedded_adc_maximum_value~q~nEnd Extern~nIf ADCIsValidPin(20) Then Local bits:UInt = ADCResolutionBitsForPin(20)~nLocal maximum:UInt = ADCMaximumValueForPin(20)", "bmx_embedded_adc_maximum_value")
Reject("adc-wrong-value-mode", "Extern ~qC~q~nFunction ADCReadRaw:Int(pin:UInt, value:UInt) = ~qbmx_embedded_adc_read_raw~q~nEnd Extern~nADCReadRaw(20, 0)", "BMXC2110")
Reject("adc-wrong-var-type", "Extern ~qC~q~nFunction ADCReadRaw:Int(pin:UInt, value:Int Var) = ~qbmx_embedded_adc_read_raw~q~nEnd Extern~nLocal value:Int~nADCReadRaw(20, value)", "BMXC2110")
Reject("adc-unsupported-init", "Extern ~qC~q~nFunction ADCInitPin:Int(pin:UInt) = ~qbmx_embedded_adc_init_pin~q~nEnd Extern~nADCInitPin(20)", "BMXC2110")
Reject("adc-unsupported-deinit", "Extern ~qC~q~nFunction ADCDeinitPin:Int(pin:UInt) = ~qbmx_embedded_adc_deinit_pin~q~nEnd Extern~nADCDeinitPin(20)", "BMXC2110")
Reject("uart-var-pin-abi", "Extern ~qC~q~nFunction UARTPutByte:Int(controller:Int Var, value:UInt) = ~qbmx_embedded_uart_put_byte~q~nEnd Extern~nLocal controller:Int~nUARTPutByte(controller, 42)", "BMXC2110")
Accept("uart-native-transfers", "Extern ~qC~q~nFunction UARTWriteBlocking:Int(controller:Int, source:Byte Ptr, length:Int) = ~qbmx_embedded_uart_write_blocking~q~nFunction UARTReadTimeout:Int(controller:Int, destination:Byte Ptr, length:Int, us:UInt) = ~qbmx_embedded_uart_read_timeout_us~q~nEnd Extern~nLocal StaticArray bytes:Byte[4]~nUARTWriteBlocking(0, Varptr bytes[0], 4)~nUARTReadTimeout(0, Varptr bytes[0], 4, 10000)", "bmx_embedded_uart_read_timeout_us")
Accept("uart-native-status", "Extern ~qC~q~nFunction UARTControllerCount:Int() = ~qbmx_embedded_uart_controller_count~q~nFunction UARTIsEnabled:Int(controller:Int) = ~qbmx_embedded_uart_is_enabled~q~nFunction UARTPutByte:Int(controller:Int, value:UInt) = ~qbmx_embedded_uart_put_byte~q~nFunction UARTTXWaitBlocking:Int(controller:Int) = ~qbmx_embedded_uart_tx_wait_blocking~q~nEnd Extern~nIf UARTControllerCount() = 1 And UARTIsEnabled(0) Then UARTPutByte(0, 42)~nUARTTXWaitBlocking(0)", "bmx_embedded_uart_tx_wait_blocking")
Reject("uart-unsupported-init", "Extern ~qC~q~nFunction UARTInit:UInt(controller:Int, baud:UInt) = ~qbmx_embedded_uart_init~q~nEnd Extern~nUARTInit(0, 9600)", "BMXC2110")
Reject("uart-wrong-buffer-type", "Extern ~qC~q~nFunction UARTReadTimeout:Int(controller:Int, destination:Int Ptr, length:Int, us:UInt) = ~qbmx_embedded_uart_read_timeout_us~q~nEnd Extern~nLocal value:Int~nUARTReadTimeout(0, Varptr value, 1, 1000)", "BMXC2110")
Reject("uart-wrong-timeout-type", "Extern ~qC~q~nFunction UARTReadTimeout:Int(controller:Int, destination:Byte Ptr, length:Int, us:Int) = ~qbmx_embedded_uart_read_timeout_us~q~nEnd Extern~nLocal value:Byte~nUARTReadTimeout(0, Varptr value, 1, 1000)", "BMXC2110")
Accept("raw-pointer-storage", "Local pointer:Byte Ptr~nLocal value:UInt = 3", "void *")

Accept("lp-shared-int", "Global unrelated:Int~nGlobal counter:Int {lp_shared}~ncounter = 3", "bmx_lp_shared_int_counter")
Accept("lp-shared-uint", "Global sequence:UInt {lp_shared}~nsequence = 1", "bmx_lp_shared_uint_sequence")
Reject("lp-shared-local", "Local counter:Int {lp_shared}", "BMXC2110")
Accept("lp-shared-array", "Global StaticArray values:Int[4] {lp_shared}~nvalues[0] = 42", "bmx_lp_shared_a4_int_values[4]")
Accept("lp-shared-byte-array", "Global StaticArray bytes:Byte[5] {lp_shared}~nbytes[0] = 42", "bmx_lp_shared_a5_byte_bytes[5]")
Accept("lp-shared-struct", "Struct SReading~nField flags:Byte~nField value:Int~nField channel:Short~nEnd Struct~nGlobal reading:SReading {lp_shared}~nreading.value = 42", "bmx_lp_shared_s")
Accept("lp-shared-struct-array", "Struct SReading~nField value:Int~nEnd Struct~nGlobal StaticArray readings:SReading[3] {lp_shared}~nreadings[0].value = 42", "bmx_lp_shared_a3_s")
Accept("lp-shared-nested-record", "Struct SReading~nField value:Int~nEnd Struct~nStruct SReport~nField reading:SReading~nField StaticArray codes:Byte[5]~nEnd Struct~nGlobal report:SReport {lp_shared}~nreport.reading.value = 42~nreport.codes[0] = 1", "bmx_lp_shared_s")
Accept("lp-shared-nested-record-array", "Struct SReading~nField value:Int~nEnd Struct~nStruct SReport~nField StaticArray readings:SReading[2]~nEnd Struct~nGlobal report:SReport {lp_shared}~nreport.readings[1].value = 42", "bmx_lp_shared_s")
Reject("lp-shared-pointer", "Global pointer:Byte Ptr {lp_shared}", "BMXC2110")
Reject("lp-shared-pointer-field", "Struct SReading~nField pointer:Byte Ptr~nEnd Struct~nGlobal reading:SReading {lp_shared}", "BMXC2110")
Reject("lp-shared-pointer-array", "Global StaticArray values:Byte Ptr[4] {lp_shared}", "BMXC2110")
Reject("lp-shared-managed-field", "Struct SReading~nField text:String~nEnd Struct~nGlobal reading:SReading {lp_shared}", "BMXC2110")
Reject("lp-shared-byte", "Global value:Byte {lp_shared}", "BMXC2110")

Accept("lp-retained-initializer", "Global count:Int = 10 {lp_shared}~ncount :+ 1", "bmx_lp_init_")
Accept("lp-sleep", "Extern ~qC~q~nFunction LPSleep() = ~qbmx_esp32_lp_sleep~q~nFunction LPStop() = ~qbmx_esp32_lp_stop~q~nEnd Extern~nLPSleep()", "bmx_esp32_lp_sleep")
Accept("lp-timer-isr", "Global ticks:Int~nFunction OnTimer() {lp_interrupt=~qtimer~q}~nticks :+ 1~nEnd Function", "LP_CORE_ISR_ATTR ulp_lp_core_lp_timer_intr_handler")
Reject("lp-timer-isr-argument", "Function OnTimer(value:Int) {lp_interrupt=~qtimer~q}~nEnd Function", "BMXC2110")
Reject("lp-timer-isr-return", "Function OnTimer:Int() {lp_interrupt=~qtimer~q}~nReturn 1~nEnd Function", "BMXC2110")
Reject("lp-timer-isr-duplicate", "Function OnTimer() {lp_interrupt=~qtimer~q}~nEnd Function~nFunction OtherTimer() {lp_interrupt=~qtimer~q}~nEnd Function", "BMXC2110")
Accept("lp-gpio-isr", "Global pulses:Int~nFunction OnGPIO() {lp_interrupt=~qgpio~q}~npulses :+ 1~nEnd Function", "LP_CORE_ISR_ATTR ulp_lp_core_lp_io_intr_handler")
Accept("lp-two-interrupt-sources", "Function OnGPIO() {lp_interrupt=~qgpio~q}~nEnd Function~nFunction OnTimer() {lp_interrupt=~qtimer~q}~nEnd Function", "ulp_lp_core_lp_timer_intr_handler")
Accept("lp-uart-interrupt", "Function OnUART() {lp_interrupt=~quart~q}~nEnd Function", "bmx_esp32_lp_irq_capture(1)")
Accept("lp-i2c-interrupt", "Function OnI2C() {lp_interrupt=~qi2c~q}~nEnd Function", "bmx_esp32_lp_irq_capture(2)")
Accept("lp-adc-interrupt", "Function OnADC() {lp_interrupt=~qadc~q}~nEnd Function", "bmx_esp32_lp_irq_capture(3)")
Accept("lp-touch-interrupt", "Function OnTouch() {lp_interrupt=~qtouch~q}~nEnd Function", "bmx_esp32_lp_irq_capture(4)")
Reject("lp-duplicate-uart-interrupt", "Function First() {lp_interrupt=~quart~q}~nEnd Function~nFunction Second() {lp_interrupt=~quart~q}~nEnd Function", "BMXC2110")
Reject("lp-adc-interrupt-argument", "Function OnADC(value:Int) {lp_interrupt=~qadc~q}~nEnd Function", "BMXC2110")
Reject("lp-duplicate-gpio-interrupt", "Function First() {lp_interrupt=~qgpio~q}~nEnd Function~nFunction Second() {lp_interrupt=~qgpio~q}~nEnd Function", "BMXC2110")
Reject("lp-unknown-interrupt", "Function OnEvent() {lp_interrupt=~qunknown~q}~nEnd Function", "BMXC2110")
Accept("lp-mailbox-callback", "Function OnMessage(value:UInt) {lp_mailbox_callback}~nEnd Function", "bmx_esp32_lp_async_mailbox_dispatch(void)")
Reject("lp-mailbox-callback-wrong-type", "Function OnMessage(value:Int) {lp_mailbox_callback}~nEnd Function", "BMXC2110")
Reject("lp-mailbox-callback-no-value", "Function OnMessage() {lp_mailbox_callback}~nEnd Function", "BMXC2110")
Reject("lp-mailbox-callback-var", "Function OnMessage(value:UInt Var) {lp_mailbox_callback}~nEnd Function", "BMXC2110")
Reject("lp-mailbox-callback-return", "Function OnMessage:Int(value:UInt) {lp_mailbox_callback}~nReturn 1~nEnd Function", "BMXC2110")
Reject("lp-mailbox-callback-duplicate", "Function First(value:UInt) {lp_mailbox_callback}~nEnd Function~nFunction Second(value:UInt) {lp_mailbox_callback}~nEnd Function", "BMXC2110")

Local retained:TCompilerResult = CompileLp("lp-retained", "Global count:Int {lp_shared}~nGlobal StaticArray samples:Int[4]~ncount :+ 1~nsamples[0] :+ 1")
Check(retained.Succeeded(), "LP retained declarations must lower")
Local retainedDiagnostics:TCompilerDiagnostic[]
Local retainedC:String = TBlitzMaxCompiler.EmitC(retained, retainedDiagnostics)
Check(retainedDiagnostics.length = 0, "LP retained declarations must emit")
Check(retainedC.Find("bmx_lp_shared_int_count = 0") < 0, "Implicit LP global initialization must not run on every wake")
Check(retainedC.Find("samples[4]") >= 0, "LP retained static storage must exist")
Check(retainedC.Find("for (") < 0, "Implicit LP static array initialization must not run on every wake")

' Freestanding module source, interface and consumer are separate ABI units.
Local moduleSource:String = "Module Test.Math~nModuleInfo ~qLPCompatible: 1~q~nPrivate~nGlobal seed:Int = 5~nGlobal StaticArray values:Int[2]~nPublic~nFunction Adjust:Int(value:Int)~nvalues[0] = seed~nReturn value + values[0]~nEnd Function"
Local moduleResult:TCompilerResult = CompileLp("math", moduleSource)
Check(moduleResult.Succeeded(), "LP module must compile")
Local moduleDiagnostics:TCompilerDiagnostic[]
Local moduleC:String = TBlitzMaxCompiler.EmitC(moduleResult, moduleDiagnostics)
Check(moduleDiagnostics.length = 0, "LP module must emit C")
Check(moduleC.Find("int main(void)") < 0, "LP module may not define a second main")
Check(moduleC.Find("__bb_test_math_math") >= 0, "LP module initializer missing")
Check(moduleC.Find("static volatile") >= 0, "LP module private storage must not be exported")
Local moduleResolver:TLpTestResolver = New TLpTestResolver
moduleResolver.moduleInterface = TBlitzMaxCompiler.EmitInterface(moduleResult, moduleDiagnostics)
Check(moduleDiagnostics.length = 0, "LP module interface emission failed")
Local moduleConsumer:TCompilerResult = CompileLp("module-consumer", "Import Test.Math~nLocal value:Int = Adjust(3)", "esp32ulp", moduleResolver)
Check(moduleConsumer.Succeeded(), "LP module import must resolve")
Local moduleConsumerC:String = TBlitzMaxCompiler.EmitC(moduleConsumer, moduleDiagnostics)
Check(moduleDiagnostics.length = 0 And moduleConsumerC.Find("test_math_Adjust") >= 0, "LP module call must use the published ABI")
Check(moduleConsumerC.Find("    __bb_test_math_math();") >= 0, "LP application must initialize imported modules")
Reject("module-managed-type", "Module Test.Math~nType TThing~nEnd Type", "BMXC2110")
Reject("module-managed-string", "Module Test.Math~nFunction Text:String()~nReturn ~qhello~q~nEnd Function", "BMXC2025")
Reject("module-runtime-import", "Module Test.Math~nImport BRL.StandardIO", "BMXC2110")
Reject("module-runtime-native", "Module Test.Math~nPrivate~nExtern ~qC~q~nFunction Fake:Int() = ~qtest_math_Fake~q~nEnd Extern~nPublic~nFunction Invoke:Int()~nReturn Fake()~nEnd Function", "BMXC2110")
Reject("module-public-global", "Module Test.Math~nGlobal value:Int", "BMXC2110")
Reject("module-shared-global", "Module Test.Math~nPrivate~nGlobal value:Int {lp_shared}", "BMXC2110")
Reject("module-interrupt", "Module Test.Math~nFunction OnTimer() {lp_interrupt=~qtimer~q}~nEnd Function", "BMXC2110")
Reject("module-recursion", "Module Test.Math~nFunction RepeatCall:Int(value:Int)~nReturn RepeatCall(value)~nEnd Function", "BMXC2110")
Reject("module-unknown-import", "Import Test.Unknown", "BMXC2110")
Reject("module-native-import", "Import ~qnative.c~q", "BMXC2110")
Reject("module-native-interface", "Import Test.BadNative~nLocal value:Int = BadCall()", "BMXC2110")

' Managed/runtime-dependent language forms.
Reject("string", "Global text:String = ~qhello~q", "BMXC2025")
Reject("managed-array", "Global values:Int[4]", "BMXC2028")
Reject("object", "Type TThing~nField value:Int~nEnd Type~nGlobal thing:TThing", "BMXC2110")
Reject("new-object", "Type TThing~nField value:Int~nEnd Type~nLocal thing:TThing = New TThing", "BMXC2110")
Reject("unused-type", "Type TUnused~nField value:Int~nEnd Type", "BMXC2110")
Reject("unused-interface", "Interface IUnused~nMethod Value:Int()~nEnd Interface", "BMXC2110")
Reject("incbin", "Incbin ~qtest_esp32ulp_profile.bmx~q", "BMXC2110")
Reject("defdata", "DefData 1, 2", "BMXC2110")
Reject("readdata", "Local value:Int~nReadData value", "BMXC2110")
Reject("restoredata", "RestoreData values", "BMXC2110")
Reject("assert", "Assert 1", "BMXC2110")
Reject("nested-assert", "Function CheckValue()~nAssert 1~nEnd Function", "BMXC2110")
Reject("nested-defdata", "Function Values()~nDefData 1~nEnd Function", "BMXC2110")
Reject("runtime-import", "Import BRL.StandardIO~nPrint ~qhello~q", "BMXC2110")
Reject("runtime-framework", "Framework BRL.StandardIO", "BMXC2110")
Reject("try-catch", "Try~nThrow ~qproblem~q~nCatch error:String~nEnd Try", "BMXC2081")
Reject("closure", "Local callback:Closure<Int()> = Function()~nReturn 1~nEnd Function~ncallback()", "BMXC2110")
Accept("wide-signed-arithmetic", "Function Wide:Long(value:Long)~nReturn (value * Long(7) + Long(3)) / Long(2)~nEnd Function~nGlobal value:Long = Wide(Long(1) Shl 40)", "int64_t")
Accept("wide-unsigned-arithmetic", "Function Wide:ULong(value:ULong)~nReturn (value Shl 33) / ULong(3)~nEnd Function~nGlobal value:ULong = Wide(ULong(7))", "uint64_t")
Accept("float-arithmetic", "Function Scale:Float(value:Float)~nReturn value * Float(1.5) + Float(0.25)~nEnd Function~nGlobal value:Float = Scale(Float(2))", "float")
Accept("double-arithmetic", "Function Scale:Double(value:Double)~nReturn value / Double(2.5) + Double(0.25)~nEnd Function~nGlobal value:Double = Scale(Double(5))", "double")
Accept("float64-arithmetic", "Global value:Float64 = Float64(3.5) * Float64(2)", "double")
Accept("floating-power", "Global value:Double = Double(2) ^ Double(3)", "pow((double)")
Accept("float-power", "Global base:Float = 4~nGlobal exponent:Float = 0.5~nGlobal value:Float = base ^ exponent", "((float)pow((double)")
Accept("floating-mod", "Global value:Float = Float(7.5) Mod Float(2)", "fmod((double)")
Accept("floating-mod-assignment", "Global value:Double = Double(7.5)~nvalue :Mod Double(2)", "fmod((double)")
Accept("wide-and-float-storage", "Struct SSample~nField ticks:Long~nField scaled:Double~nField fraction:Float~nEnd Struct~nGlobal StaticArray values:SSample[2]~nvalues[0].ticks = Long(1) Shl 40~nvalues[0].scaled = Double(1.25)~nvalues[0].fraction = Float(0.5)", "values[2]")
Accept("wide-and-float-shared", "Global ticks:Long {lp_shared}~nGlobal period:ULong {lp_shared}~nGlobal ratio:Float {lp_shared}~nGlobal voltage:Double {lp_shared}", "bmx_lp_shared_long_ticks")

' Calls must have a known, bounded freestanding target.
Reject("native-malloc", "Extern ~qC~q~nFunction malloc:Byte Ptr(n:Size_T)~nEnd Extern~nLocal p:Byte Ptr = malloc(4)", "BMXC2110")
Reject("native-fake-prefix", "Extern ~qC~q~nFunction ulp_lp_core_fictional_api()~nEnd Extern~nulp_lp_core_fictional_api()", "BMXC2110")
Reject("native-wrong-return", "Extern ~qC~q~nFunction ulp_lp_core_wakeup_main_processor:Int()~nEnd Extern~nulp_lp_core_wakeup_main_processor()", "BMXC2110")
Reject("native-wrong-parameter", "Extern ~qC~q~nFunction ulp_lp_core_delay_us(us:Long)~nEnd Extern~nulp_lp_core_delay_us(1)", "BMXC2110")
Accept("gpio-pulls", "Extern ~qC~q~nFunction GPIOSetPulls:Int(pin:UInt, up:Int, down:Int) = ~qbmx_embedded_gpio_set_pulls~q~nFunction GPIOIsPulledUp:Int(pin:UInt) = ~qbmx_embedded_gpio_is_pulled_up~q~nEnd Extern~nGPIOSetPulls(0, 1, 0)~nLocal up:Int = GPIOIsPulledUp(0)", "bmx_embedded_gpio_set_pulls")
Accept("gpio-direction-and-open-drain", "Extern ~qC~q~nFunction GPIOSetDirection:Int(pin:UInt, direction:Int) = ~qbmx_embedded_gpio_set_direction~q~nFunction GPIOGetDirection:Int(pin:UInt) = ~qbmx_embedded_gpio_get_direction~q~nFunction LPSetGPIOOpenDrain:Int(pin:UInt, enabled:Int) = ~qbmx_esp32_lp_gpio_set_open_drain~q~nEnd Extern~nGPIOSetDirection(0, 1)~nLPSetGPIOOpenDrain(0, 1)~nLocal output:Int = GPIOGetDirection(0)", "bmx_esp32_lp_gpio_set_open_drain")
Reject("gpio-pulls-wrong-signature", "Extern ~qC~q~nFunction GPIOSetPulls:Int(pin:UInt, up:UInt, down:Int) = ~qbmx_embedded_gpio_set_pulls~q~nEnd Extern~nGPIOSetPulls(0, 1, 0)", "BMXC2110")
Reject("i2c-unsupported-init", "Extern ~qC~q~nFunction I2CInit:UInt(controller:Int, speed:UInt) = ~qbmx_embedded_i2c_init~q~nEnd Extern~nI2CInit(0, 400000)", "BMXC2110")
Reject("i2c-unsupported-timeout", "Extern ~qC~q~nFunction I2CReadTimeout:Int(controller:Int, address:UInt, data:Byte Ptr, length:Int, timeout:UInt) = ~qbmx_embedded_i2c_read_timeout_us~q~nEnd Extern~nLocal value:Byte~nI2CReadTimeout(0, $23, Varptr value, 1, 1000)", "BMXC2110")
Reject("i2c-wrong-buffer-type", "Extern ~qC~q~nFunction I2CReadBlocking:Int(controller:Int, address:UInt, data:Int Ptr, length:Int) = ~qbmx_embedded_i2c_read_blocking~q~nEnd Extern~nLocal value:Int~nI2CReadBlocking(0, $23, Varptr value, 1)", "BMXC2110")
Reject("i2c-wrong-arity", "Extern ~qC~q~nFunction I2CReadBlocking:Int(controller:Int, address:UInt, data:Byte Ptr) = ~qbmx_embedded_i2c_read_blocking~q~nEnd Extern~nLocal value:Byte~nI2CReadBlocking(0, $23, Varptr value)", "BMXC2110")
Reject("external-global", "Extern ~qC~q~nGlobal external_value:Int~nEnd Extern~nLocal x:Int = external_value", "BMXC2110")
Reject("indirect-call", "Function Step:Int(x:Int)~nReturn x + 1~nEnd Function~nLocal callback:Int(x:Int) = Step~ncallback(2)", "BMXC2110")
Reject("direct-recursion", "Function Count:Int(n:Int)~nIf n = 0 Then Return 0~nReturn Count(n - 1)~nEnd Function~nCount(2)", "BMXC2110")
Reject("mutual-recursion", "Function A:Int(n:Int)~nIf n = 0 Then Return 0~nReturn B(n - 1)~nEnd Function~nFunction B:Int(n:Int)~nIf n = 0 Then Return 0~nReturn A(n - 1)~nEnd Function~nA(2)", "BMXC2110")

Local hp:TCompilerResult = CompileLp("hp-shared", "Global unrelated:Int~nGlobal counter:UInt {lp_shared}~nunrelated = Int(counter)", "esp32")
Check(hp.Succeeded(), "HP shared declaration must lower")
Local hpDiagnostics:TCompilerDiagnostic[]
Local hpC:String = TBlitzMaxCompiler.EmitC(hp, hpDiagnostics)
Check(hpDiagnostics.length = 0, "HP shared declaration must emit")
Check(hpC.Find("extern volatile uint32_t ulp_bmx_lp_shared_uint_counter;") >= 0, "HP must reference the typed shared symbol")
Check(hpC.Find("ulp_bmx_lp_shared_uint_counter =") < 0, "HP must not initialize shared storage")

Local initializedHp:TCompilerResult = CompileLp("hp-shared-initializer", "Global counter:Int = 1 {lp_shared}", "esp32")
Local initializedDiagnostics:TCompilerDiagnostic[]
If initializedHp.Succeeded() Then TBlitzMaxCompiler.EmitC(initializedHp, initializedDiagnostics)
Check(HasCode(initializedHp, initializedDiagnostics, "BMXC2110"), "HP shared initializer must be rejected")

Function SharedBinding:String(body:String, platform:String)
	Local compiled:TCompilerResult = CompileLp("shared-layout", body, platform)
	Check(compiled.Succeeded(), "Shared layout must lower for " + platform)
	Local emission:TCompilerDiagnostic[]
	Local generated:String = TBlitzMaxCompiler.EmitC(compiled, emission)
	Check(emission.length = 0, "Shared layout must emit for " + platform)
	Local start:Int = generated.Find("bmx_lp_shared_")
	Check(start >= 0, "Missing shared layout binding")
	Local finish:Int = start
	While finish < generated.length
		Local character:Int = generated[finish]
		If character <> 95 And (character < 48 Or character > 57) And (character < 97 Or character > 122) Then Exit
		finish :+ 1
	Wend
	Return generated[start..finish]
End Function

Local layout:String = "Struct SReading~nField flags:Byte~nField value:Int~nField channel:Short~nEnd Struct~nStruct SReport~nField reading:SReading~nField StaticArray samples:Int[3]~nEnd Struct~nGlobal report:SReport {lp_shared}"
Local lpBinding:String = SharedBinding(layout, "esp32ulp")
Check(lpBinding = SharedBinding("Global unrelated:Int~n" + layout, "esp32"), "Matching nested layouts must use the same binding despite declaration order")
Check(lpBinding <> SharedBinding(layout.Replace("Field channel:Short", "Field channel:UInt"), "esp32"), "Nested field type mismatch must use a different binding")
Check(lpBinding <> SharedBinding(layout.Replace("Field flags:Byte~nField value:Int", "Field value:Int~nField flags:Byte"), "esp32"), "Field order mismatch must use a different binding")
Check(lpBinding <> SharedBinding(layout.Replace("samples:Int[3]", "samples:Int[4]"), "esp32"), "Nested array length mismatch must use a different binding")
Local arrayBinding:String = SharedBinding("Global StaticArray values:Int[4] {lp_shared}", "esp32ulp")
Check(arrayBinding = SharedBinding("Global StaticArray values:Int[4] {lp_shared}", "esp32"), "Matching arrays must use the same binding")
Check(arrayBinding <> SharedBinding("Global StaticArray values:Int[5] {lp_shared}", "esp32"), "Array length mismatch must use a different binding")
Check(arrayBinding <> SharedBinding("Global StaticArray values:UInt[4] {lp_shared}", "esp32"), "Same-size array element type mismatch must use a different binding")
Local wideBinding:String = SharedBinding("Global ticks:Long {lp_shared}", "esp32ulp")
Check(wideBinding = SharedBinding("Global ticks:Long {lp_shared}", "esp32"), "Matching 64-bit shared types must use the same binding")
Check(wideBinding <> SharedBinding("Global ticks:ULong {lp_shared}", "esp32"), "Signedness mismatch must use a different shared binding")
Local floatBinding:String = SharedBinding("Global sample:Float {lp_shared}", "esp32ulp")
Check(floatBinding = SharedBinding("Global sample:Float {lp_shared}", "esp32"), "Matching float shared types must use the same binding")
Check(floatBinding <> SharedBinding("Global sample:Double {lp_shared}", "esp32"), "Float width mismatch must use a different shared binding")
Local sameSize:String = "Struct SPair~nField first:Int~nField second:UInt~nEnd Struct~nGlobal pair:SPair {lp_shared}"
Check(SharedBinding(sameSize, "esp32ulp") <> SharedBinding(sameSize.Replace("Field first:Int~nField second:UInt", "Field second:UInt~nField first:Int"), "esp32"), "Same-size record field reorder must use a different binding")
Local hpAggregates:TCompilerResult = CompileLp("hp-aggregates", "Struct SReading~nField value:Int~nEnd Struct~nGlobal reading:SReading {lp_shared}~nGlobal StaticArray values:Int[4] {lp_shared}~nreading.value = values[0]", "esp32")
Check(hpAggregates.Succeeded(), "HP aggregate declarations must lower")
Local hpAggregateDiagnostics:TCompilerDiagnostic[]
Local hpAggregateC:String = TBlitzMaxCompiler.EmitC(hpAggregates, hpAggregateDiagnostics)
Check(hpAggregateDiagnostics.length = 0, "HP aggregate declarations must emit")
Check(hpAggregateC.Find("extern volatile struct ") >= 0, "HP reference must be an external volatile record")
Check(hpAggregateC.Find("extern volatile int32_t ulp_bmx_lp_shared_a4_int_values[4];") >= 0, "HP array must reference external retained storage")

Accept("sync-mailbox-receive", "Extern ~qC~q~nFunction LPMailboxReceive:Int(value:UInt Var) = ~qbmx_esp32_lp_mailbox_receive~q~nEnd Extern~nLocal value:UInt~nLPMailboxReceive(value)", "bmx_esp32_lp_mailbox_receive")
Reject("sync-mailbox-wrong-mode", "Extern ~qC~q~nFunction LPMailboxReceive:Int(value:UInt) = ~qbmx_esp32_lp_mailbox_receive~q~nEnd Extern~nLPMailboxReceive(0)", "BMXC2110")
Accept("sync-mailbox-enable-notifications", "Extern ~qC~q~nFunction LPMailboxEnableNotifications:Int() = ~qbmx_esp32_lp_mailbox_enable_notifications~q~nEnd Extern~nLPMailboxEnableNotifications()", "bmx_esp32_lp_mailbox_enable_notifications")
Accept("sync-mailbox-notification-count", "Extern ~qC~q~nFunction LPMailboxNotificationCount:UInt() = ~qbmx_esp32_lp_mailbox_notification_count~q~nEnd Extern~nLocal count:UInt = LPMailboxNotificationCount()", "bmx_esp32_lp_mailbox_notification_count")
Accept("sync-mailbox-wait", "Extern ~qC~q~nFunction LPMailboxWait:Int() = ~qbmx_esp32_lp_mailbox_wait~q~nEnd Extern~nLPMailboxWait()", "bmx_esp32_lp_mailbox_wait")
Accept("async-mailbox-start", "Extern ~qC~q~nFunction LPAsyncMailboxStart:Int(count:UInt) = ~qbmx_esp32_lp_async_mailbox_start~q~nEnd Extern~nLPAsyncMailboxStart(1)", "bmx_esp32_lp_async_mailbox_start")
Accept("async-mailbox-confirmed-send", "Extern ~qC~q~nFunction LPAsyncMailboxSendConfirmed:Int(value:UInt, timeout:UInt) = ~qbmx_esp32_lp_async_mailbox_send_confirmed~q~nEnd Extern~nLPAsyncMailboxSendConfirmed(7, 100)", "bmx_esp32_lp_async_mailbox_send_confirmed")
Accept("async-mailbox-deinit", "Extern ~qC~q~nFunction LPAsyncMailboxDeinit:Int() = ~qbmx_esp32_lp_async_mailbox_deinit~q~nEnd Extern~nLPAsyncMailboxDeinit()", "bmx_esp32_lp_async_mailbox_deinit")
Reject("async-mailbox-confirmed-wrong-timeout", "Extern ~qC~q~nFunction LPAsyncMailboxSendConfirmed:Int(value:UInt, timeout:Int) = ~qbmx_esp32_lp_async_mailbox_send_confirmed~q~nEnd Extern~nLPAsyncMailboxSendConfirmed(7, 100)", "BMXC2110")
Accept("i2c-interrupt-write-start", "Extern ~qC~q~nFunction LPI2CWriteStart:Int(address:UInt, data:Byte Ptr, length:Int) = ~qbmx_esp32_lp_irq_i2c_write_start~q~nEnd Extern~nLocal data:Byte~nLPI2CWriteStart($23, Varptr data, 1)", "bmx_esp32_lp_irq_i2c_write_start")
Accept("i2c-interrupt-read-start", "Extern ~qC~q~nFunction LPI2CReadStart:Int(address:UInt, length:Int) = ~qbmx_esp32_lp_irq_i2c_read_start~q~nEnd Extern~nLPI2CReadStart($23, 1)", "bmx_esp32_lp_irq_i2c_read_start")
Reject("i2c-interrupt-write-wrong-pointer", "Extern ~qC~q~nFunction LPI2CWriteStart:Int(address:UInt, data:Int Ptr, length:Int) = ~qbmx_esp32_lp_irq_i2c_write_start~q~nEnd Extern~nLocal data:Int~nLPI2CWriteStart($23, Varptr data, 1)", "BMXC2110")
Accept("adc-interrupt-poll", "Extern ~qC~q~nFunction LPADCInterruptPoll:Int(value:UInt Var) = ~qbmx_esp32_lp_irq_adc_poll~q~nEnd Extern~nLocal value:UInt~nLPADCInterruptPoll(value)", "bmx_esp32_lp_irq_adc_poll")
Reject("adc-interrupt-poll-wrong-mode", "Extern ~qC~q~nFunction LPADCInterruptPoll:Int(value:UInt) = ~qbmx_esp32_lp_irq_adc_poll~q~nEnd Extern~nLPADCInterruptPoll(0)", "BMXC2110")
Accept("touch-smooth-read", "Extern ~qC~q~nFunction LPTouchReadSmooth:Int(pin:UInt, value:UInt Var) = ~qbmx_esp32_lp_touch_read_smooth~q~nEnd Extern~nLocal value:UInt~nLPTouchReadSmooth(2, value)", "bmx_esp32_lp_touch_read_smooth")
Reject("touch-smooth-wrong-type", "Extern ~qC~q~nFunction LPTouchReadSmooth:Int(pin:UInt, value:Int Var) = ~qbmx_esp32_lp_touch_read_smooth~q~nEnd Extern~nLocal value:Int~nLPTouchReadSmooth(2, value)", "BMXC2110")
Accept("async-mailbox-read", "Extern ~qC~q~nFunction LPAsyncMailboxRead:Int(value:UInt Var) = ~qbmx_esp32_lp_async_mailbox_read~q~nEnd Extern~nLocal value:UInt~nLPAsyncMailboxRead(value)", "bmx_esp32_lp_async_mailbox_read")
Reject("async-mailbox-read-wrong-mode", "Extern ~qC~q~nFunction LPAsyncMailboxRead:Int(value:UInt) = ~qbmx_esp32_lp_async_mailbox_read~q~nEnd Extern~nLPAsyncMailboxRead(0)", "BMXC2110")
Reject("async-mailbox-start-wrong-count", "Extern ~qC~q~nFunction LPAsyncMailboxStart:Int(count:Int) = ~qbmx_esp32_lp_async_mailbox_start~q~nEnd Extern~nLPAsyncMailboxStart(1)", "BMXC2110")
Reject("sync-mailbox-wait-wrong-result", "Extern ~qC~q~nFunction LPMailboxWait:UInt() = ~qbmx_esp32_lp_mailbox_wait~q~nEnd Extern~nLPMailboxWait()", "BMXC2110")
Reject("sync-mailbox-count-wrong-args", "Extern ~qC~q~nFunction LPMailboxNotificationCount:UInt(value:UInt) = ~qbmx_esp32_lp_mailbox_notification_count~q~nEnd Extern~nLPMailboxNotificationCount(1)", "BMXC2110")
Print "ESP32 LP profile unit tests passed"
