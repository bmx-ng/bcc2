# BlitzMax on ESP32 LP Cores

For practical examples and a BlitzMax-oriented introduction, see the
[LP programming guide](esp32-lp-programming-guide.md).

This is the language and API contract for the **current prototype**. The LP
program is an ordinary, separate `.bmx` file selected with `-ulp-source` in a
`bmk makeapp -l esp32 -board esp32c6_n16` build. bmk compiles that file with
the internal `esp32ulp/riscv32` profile and embeds its freestanding ESP-IDF LP
image. `?esp32ulp` can choose source code, but cannot select the LP ABI by
itself. See [the build notes](esp32-lp-core.md) and
[the counter example](../../BlitzMax-bcc2/mod/esp32.mod/examples/ulp_counter/README.md).

## Supported BlitzMax syntax

The table describes the tested subset. Anything outside it is not yet part of
the LP language contract, even if the general BlitzMax parser accepts it.

| Area | Available now | Notes |
| --- | --- | --- |
| Source form | `SuperStrict`, comments, top-level statements, `?esp32ulp` and the other LP target conditionals | No implicit runtime import. |
| Numeric types | `Byte`, `Short`, `Int`, `UInt`, `Long`, `ULong`, `Float`, `Double`, `Float64`, `LongInt`, `ULongInt`, `Size_T` | `Long` and `ULong` are 64 bits; `Float` is 32-bit; `Double` and `Float64` are 64-bit. On this 32-bit ABI, `LongInt`, `ULongInt`, and `Size_T` occupy 32 bits. `Byte` and `Short` follow the existing unsigned BlitzMax ABI. |
| Values | numeric literals, `Const`, `Enum` with supported integer backing type, `Local`, `Global`, assignment | LP globals are emitted as `volatile` storage. Use `{lp_shared}` on matching top-level numeric Globals, fixed-width StaticArrays, and plain value Structs in both sources for HP access. The HP declaration has no initializer. |
| Expressions | arithmetic, comparisons, Boolean and bitwise integer operations, numeric casts, `^`, floating `Mod`, fixed-array indexing, value-struct field access | Division by zero and out-of-range indexing have no managed runtime handler. `^` and floating `Mod` use the LP math library. |
| Control flow | `If`/`Else`, `Select`/`Case`, `For`/`Next`, `While`/`Wend`, `Repeat`/`Forever`, `Exit`, `Continue`, `Return` | Ordinary loops may be unbounded; the programmer controls timing. |
| Routines | named functions and value-struct methods with supported value parameters and return types | The compiler rejects direct and mutual recursion, indirect calls, and closures. |
| Value layout | `Struct` fields and methods, global and local `StaticArray` with compile-time length | `Global values:Int[4]` is a managed array; use `Global StaticArray values:Int[4]`. Shared Struct fields and StaticArray elements may be supported numeric types or nested local value Structs. Layout mismatches are rejected; HP declarations have no initializer. |
| Pointers | raw pointer types such as `Byte Ptr` for native buffers | There is no heap allocation or pointer lifetime tracking in LP mode. Never share a managed pointer with the main CPU. |
| Native declarations | `Extern "C"` declarations for the explicitly allowed LP symbols below | The compiler checks each allowed symbol's argument and return types against its C ABI. A native name with a familiar prefix is not automatically allowed. |
| Modules | Ordinary `Module` and `Import`; `ModuleInfo "LPCompatible: 1"` on freestanding modules | bmk builds opted-in modules, including their transitive LP dependencies, separately for LP. Native API modules listed below are already supported. |

## Rejected or unavailable

| Area | Status in LP mode |
| --- | --- |
| `String`, string concatenation, formatting, `Print`, `DebugLog` | No managed string or standard I/O runtime. |
| `Type`, `Interface`, `New`, `Object`, managed references, reflection, GC | Rejected, including unused `Type` and `Interface` declarations. |
| Managed arrays, dynamic arrays, slices, array allocation | Rejected. Use `StaticArray` with a constant length. |
| Heap allocation, `MemAlloc` and other normal native runtime calls | Rejected by type or native-call validation. |
| `Try`, `Catch`, `Throw`, exception objects, `Assert` | Exception handling and runtime assertions are rejected. Use explicit conditions and error returns. |
| Closures, function literals and indirect calls | Rejected; they prevent a closed static call graph. A function pointer value can currently be stored, but cannot be invoked in LP mode. |
| Recursive functions, including cycles through multiple functions | Rejected because the stack bound is unknown. |
| `Int128`, `Float128`, `Double128` and other 128-bit arithmetic | Rejected; the LP helper and ABI requirements have not been audited. |
| `Incbin`, `DefData`/`ReadData`/`RestoreData`, other resource/runtime facilities | Rejected by LP diagnostics. |
| `Framework`, quoted `Import`, normal BRL runtime imports, modules without LP opt-in, circular module dependencies | Rejected. Use named freestanding modules or `Include` for source in the same compilation unit. |
| Public mutable globals, `{lp_shared}` declarations and `{lp_interrupt}` handlers inside LP modules | Rejected in the initial module profile. Keep module storage private and expose functions; put shared globals and interrupt entry points in the LP application source. |
| Threads, async tasks, managed collections, networking, filesystem, graphics | No LP runtime or hardware support in this profile. |

The compiler emits diagnostics for the runtime-dependent forms above. The
prototype still lacks a calculated worst-case stack bound for nonrecursive
programs. Its linked LP ELF is checked for undefined symbols and normal
BlitzMax runtime references in the example build. bmk prints LP section sizes and the space
between static data and the stack top. A build with zero or negative stack
headroom fails before publication. Check the reported space against your
program’s stack needs within the LP RAM reservation (4 KiB by default;
`setoption esp32.lp.ram 8k` in a project `pre.bmk` selects 8 KiB).
64-bit division and software floating point may require additional compiler
helpers and stack. Even when 64-bit and floating shared fields have matching
layouts, their accesses are not guaranteed atomic across the two processors.
Use the LP lock or a single-writer publication protocol for concurrent access.
The `^` operator follows the normal BlitzMax double-precision `pow` behavior,
then converts to the expression's result type. It links a substantial math
routine. A small power program fits on P4, C6, and C5; combining it with
other software arithmetic can exhaust LP RAM. bmk rejects an image that does
not fit. See the [power example](../../BlitzMax-bcc2/mod/esp32.mod/examples/ulp_power/README.md).

## Freestanding module contract

A module can provide the same public routines, constants and plain value
Structs to both processors. Declare `ModuleInfo "LPCompatible: 1"` in its
ordinary module source and import it by name. The opt-in is a declaration
of intent, not an exemption from the LP compiler checks. Active LP code,
including private functions and the entire dependency graph, is compiled
with the freestanding profile. bmk rejects unmarked dependencies and cycles.
It generates separate LP C and `release.esp32ulp.riscv32.i` interfaces;
the HP build continues using its ordinary interfaces and runtime.

Private scalar and fixed-size storage belongs to the processor whose image
contains it. Module initialization is guarded and dependencies initialize
before the importing unit's top-level code. It is not a mechanism to share
state between the processors. Shared data still uses matching application
declarations with `{lp_shared}`. Keep module initialization short; keep
per-wake work and interrupt registration in the application.

See [writing modules in the developer guide](esp32-lp-programming-guide.md#14-writing-freestanding-modules).

## API surface and hardware access

The **ESP32-C6 hardware and ESP-IDF offer more than this BlitzMax binding**.
ESP-IDF 6.1 documents LP IO (GPIO), LP I²C, and LP UART on the C6, plus LP
timer/wakeup, GPIO interrupts, mailbox, and inter-CPU critical-section
examples. The C6 has LP GPIO pins 0–7. Normal HP GPIOs outside that set are
not LP pins. ESP-IDF's LP ADC, LP SPI, and LP touch examples target other
chips; do not assume those blocks exist on C6. See Espressif's
[C6 LP Core guide](https://docs.espressif.com/projects/esp-idf/en/stable/esp32c6/api-reference/system/ulp-lp-core.html)
and [C6 GPIO pin table](https://docs.espressif.com/projects/esp-idf/en/v6.0/esp32c6/api-reference/peripherals/gpio.html).

| Capability | BlitzMax LP status | Native implementation |
| --- | --- | --- |
| Delay and wake main CPU | Available and tested on hardware | `Delay(milliseconds:Int)` and `LPWakeMainCPU()` from ESP32.LP. |
| Portable GPIO calls | Input/output, direction and output getters, pull-up/down configuration and getters, pin capability queries, GPIO interrupts | Same `Embedded.Hardware.GPIO` names and signatures as the main CPU. `LPSetGPIOOpenDrain` selects normal or open-drain LP output mode on either processor. P4 GPIO5-to-GPIO4 wake and electrical open-drain loopback passed. |
| Portable I²C calls | Controller/default metadata and blocking write, read, and write/read calls compile and link; all three transfer forms were tested between two C6 boards through deep sleep and wake | The same `Embedded.Hardware.I2C` declarations and `bmx_embedded_i2c_*` names are used on both CPUs. The LP implementation uses ESP-IDF's LP I²C driver and caller-owned fixed-size byte buffers. |
| LP sleep and periodic timer | LPStartPeriodic on HP; LPSleep, LPStop on LP | Build tested on C5/C6/P4; periodic wake hardware tested on P4. |
| LP interrupt handlers | Parameterless `Function` with `{lp_interrupt="timer"}`, `"gpio"`, `"uart"`, `"i2c"`, `"adc"` or `"touch"` | Compiler emits the ESP-IDF ISR entry and acknowledges its source. UART and I²C build on C5/C6/P4; ADC and touch are P4-only. Timer, GPIO and UART were hardware tested on P4. |
| Foreground synchronization | `ESP32.LP.Sync`: bounded lock, bidirectional single-slot mailbox, optional P4 hardware notifications, ESP-IDF async receive queue, memory barrier | IDF callback stores values in a fixed queue. Foreground code can read it or dispatch to an LP `{lp_mailbox_callback}` Function or an HP callback. Do not combine IDF async mode with the P4 notification doorbell. |
| Portable SPI | P4 LP SPI master, 8-bit full-duplex/write/read transfers, optional interrupt Start/Poll/Wait, GPIO-controlled CS | Same `Embedded.Hardware.SPI` module. HP prepares pins, clock mode and speed using `LPPrepareSPI`. C5/C6 LP SPI imports are rejected. |
| Portable ADC | P4 ADC1 raw 12-bit conversions and pin metadata | Same `Embedded.Hardware.ADC` interface; HP uses `LPPrepareADC(pin)` at 12 dB before starting LP. C5/C6 LP builds reject ADC imports. |
| Portable UART | LP controller 0, byte-buffer transfers, bounded read timeout, status, TX wait and error flags | Same `Embedded.Hardware.UART` API. HP uses `LPPrepareUART(tx, rx, baudrate)` before LP starts. |
| LP wake-source configuration | `LPPrepareGPIOWake` and `LPStartOnGPIO` are hardware tested on P4; `LPPrepareUARTWakeBytes` and UART wake startup are configured and started on P4 | `LPStartWithWakeSources` combines HP, GPIO, UART and timer sources; ETM and P4 VAD source selection still requires separately configured peripherals. GPIO wake builds for C5/C6. UART RX stimulus has not yet been hardware tested. |
| HP-side LP setup | The counter example loads, starts, and wakes the main CPU; GPIO preparation helpers cover the chip-specific LP pin range; `LPPrepareI2C(6, 7, baudrate)` configures LP I²C | Prepare peripherals on the main CPU before starting the LP image. LP I²C on C6 requires SDA 6 and SCL 7; the helper accepts 100000 or 400000 baud. The normal HP GPIO/I²C setup does not configure LP peripherals. |

This shared API pattern keeps BlitzMax call sites familiar. The LP build
generates `esp32ulp` interfaces for `ESP32.LP`, `Embedded.Hardware.GPIO`,
`Embedded.Hardware.I2C`, `Embedded.Hardware.UART`, and (on P4)
`Embedded.Hardware.ADC` and `Embedded.Hardware.SPI`, and links LP-specific C implementations into the LP
image. The main CPU build keeps its existing C implementations. The LP
compiler allows only functions with an LP implementation; unsupported
functions in either portable module produce a diagnostic when called.

LP SPI provides SPIControllerCount, SPIDefaultController, the four
SPIDefault*Pin queries, SPIGetBaudrate, SPIWriteReadBlocking,
SPIWriteBlocking and SPIReadBlocking. On P4, an opt-in interrupt path adds
SPIWriteReadStart, SPIWriteStart, SPIReadStart, SPITransferPoll,
SPITransferWait and SPITransferInterruptCount. Start returns 1 if accepted,
0 when another interrupt transfer is active, and a negative error on failure.
Poll returns 0 while pending, the byte count when complete, or a negative
error; it checks a per-chunk timeout. Wait uses WFI and can wait indefinitely
if the peripheral fails to interrupt. Keep buffers alive until completion.
It supports 8-bit master transfers only; words, slave operation, DMA, and
LP-side reconfiguration are not in this profile. HP prepares the single LP
controller using LPPrepareSPI. Use GPIO to assert/deassert CS around transfers.

LP ADC supports ADCIsValidPin, ADCResolutionBitsForPin,
ADCMaximumValueForPin and ADCReadRaw(pin:UInt, value:UInt Var).
HP prepares each P4 ADC1 pin (GPIO16–23) before LPStart or LPStartPeriodic.
ADCInitPin and ADCDeinitPin are HP-only; LP ADC2, calibrated millivolt
conversion is not supported by this initial binding. A separate P4 ADC1
completion/error interrupt entry builds; its completion event was tested on
P4 hardware. Do not mix it with the polling `ADCReadRaw` conversion.
Unprepared pins and failed conversions return False without changing value.
No LP ADC import is supported on C5 or C6.

LP UART supports the following portable functions: UARTControllerCount,
UARTDefaultController, UARTDefaultBaudrate, UARTIsEnabled, UARTIsReadable,
UARTIsWritable, UARTIsReadableWithin, UARTWriteBlocking, UARTReadBlocking,
UARTReadTimeout, UARTReadAvailable, UARTPutByte, UARTTXWaitBlocking,
UARTGetErrors and UARTClearErrors. UART configuration, flow control, break,
CR/LF translation and character-sequence wake are not supported on LP.
UART receive/error interrupts use an LP handler and `LPEnableUARTInterrupt`.
Use LPPrepareUART on HP for 8N1 configuration. For FIFO-threshold wake,
call LPPrepareUARTWakeBytes before LPStartOnUART or LPStartWithWakeSources.

LP GPIO pull controls use the portable `GPIOSetPulls`, `GPIOPullUp`,
`GPIOPullDown`, `GPIODisablePulls`, `GPIOIsPulledUp` and
`GPIOIsPulledDown` functions. Direction and output getters reflect changes
made through that module. `LPSetGPIOOpenDrain(pin, enabled)` is available on
both CPUs for LP pins. The [GPIO wake example](../../BlitzMax-bcc2/mod/esp32.mod/examples/ulp_gpio_wake/README.md)
tests the line electrically on P4. `LPPrepareGPIOWake` configures an LP pin
from HP; `GPIOSetIRQEnabled` instead controls interrupts while the LP is
running. The two settings serve different purposes.

For example, after the main CPU calls
`LPPrepareGPIOInput(0)` and starts the LP image, the LP source
can use the same GPIO call names as main-CPU code:

```blitzmax
Import Embedded.Hardware.GPIO

GPIOInit(0)
GPIOSetInput(0)
Global level:Int = GPIOGet(0)
```

For I²C, call `LPPrepareI2C(6, 7, I2CSpeedStandard)` on the main
CPU before starting the LP image. The LP source can then use the portable
blocking transfer names. Controller 0 is the only LP controller; device
addresses are 7-bit. Buffers must be caller-owned `Byte Ptr` memory, such as
global `StaticArray` storage. Successful calls return the number of bytes
transferred (the read count for a combined transfer); invalid arguments
return `I2CErrorInvalidArgument`. Timeout variants, `I2CInit`, pin
configuration, baud changes, and deinitialization are not available in LP
source. Each ESP-IDF hardware wait has a finite limit of approximately
500 ms, based on the LP clock estimate, and reports `I2CErrorTimeout` on
expiry. A transfer larger than one hardware FIFO segment may take longer
overall because ESP-IDF applies the limit to each segment. An address that
does not acknowledge can instead return `I2CErrorGeneric`.

## Verification

`tests/test_esp32ulp_profile.bmx` contains 147 focused LP cases plus retained-state, shared-layout matching and HP declaration checks for accepted language forms and
diagnostics for managed values, runtime imports, resource directives,
unsupported native calls, indirect calls, and recursion. Build and run it
against this SDK with:

```sh
bmk makeapp -a -r -h -o /tmp/test_esp32ulp_profile tests/test_esp32ulp_profile.bmx
/tmp/test_esp32ulp_profile
```

An earlier LP source importing `Embedded.Hardware.GPIO` and calling the
initial six GPIO functions was compiled and linked by the bmk/ESP-IDF path;
its LP ELF had no undefined or normal BlitzMax runtime symbols. The newer
GPIO wake and open-drain example was also tested on P4 hardware. The counter
example was flashed to an
ESP32-C6-N16 and showed `SLEEP_WAKEUP` and `counter=3` over the UART bridge.
An I²C LP source calling all four metadata functions and all three blocking
transfer functions also compiled and linked. Its ELF had no undefined or
normal BlitzMax runtime symbols. Its `_bss_end` was `0x50000c9c` and stack
top `0x50000ff0`, leaving 852 bytes of static-to-stack headroom within the
4096-byte reservation. This is not a measured stack high-water mark. The
[two-board I²C example](../../BlitzMax-bcc2/mod/esp32.mod/examples/ulp_i2c_two_c6/README.md)
then used all three transfer forms with a second C6's I²C slave at 100 kHz
and 10 kΩ pull-ups. The N16 UART showed `rst:0x5 (SLEEP_WAKEUP)` and
`LP I2C read=1, first=90, write=1, combined=1, combinedByte=90, missing=-1`.
The unused address returned a NACK error, and the slave logged the written
bytes `0xA5` and `0x10`. The final example's LP ELF had
no undefined or ordinary BlitzMax runtime symbols; `_bss_end` was
`0x50000d30`, leaving 704 bytes of static-to-stack headroom. This is not a
measured worst-case stack bound. GCC's `-fstack-usage` reports a 176-byte
ordinary combined-transfer call path (32 for the BlitzMax entry, 48 for its
native wrapper, 96 for ESP-IDF's transfer routine); startup and interrupt
stack use remain outside that estimate.
