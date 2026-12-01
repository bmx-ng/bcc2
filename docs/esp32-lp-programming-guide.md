# Programming ESP32 LP Cores in BlitzMax

The low-power core (LP Core) is a small processor inside selected ESP32 chips.
It can monitor pins, read a sensor over I²C and decide when to wake the main
CPU while the latter is in deep sleep. Use ordinary BlitzMax source for both
processors. The compiler builds the LP program with a smaller, freestanding
language profile designed for a few kilobytes of memory.

## 1. Your first LP program

Create two files in your project. The main program runs on the high-performance
processor (HP); the LP program is compiled and linked separately, then embedded
in the same firmware image.

**counter_lp.bmx**

```blitzmax
SuperStrict

Import ESP32.LP

Global counter:Int {lp_shared}

While counter < 3
    Delay 1000
    counter :+ 1
Wend

LPWakeMainCPU()
While True
    Delay 1000
Wend
```

**main.bmx**

```blitzmax
SuperStrict
Import BRL.StandardIO

Import ESP32.LP

Global counter:Int {lp_shared}

Delay 1500
If LPWokeMainCPU() Then
    While True
        Print "LP counter=" + counter
        Delay 1000
    Wend
End If

If LPEnableWakeup() <> 0 Then RuntimeError "Wake setup failed"
If LPStart() <> 0 Then RuntimeError "LP start failed"
Print "Entering deep sleep"
LPDeepSleep()
```

From your project directory:

```sh
bmk makeapp -r -l esp32 -board esp32c6_n16 \
  -ulp-source counter_lp.bmx -o ulp_counter main.bmx
```

Use the appropriate board profile, for example `xiao_esp32c5` or
`waveshare_esp32_p4_nano`. The `-ulp-source` option names exactly one separate
LP source file. The ordinary positional source file remains the HP program.
ESP-IDF embeds the linked LP binary in the application, so flash the resulting
application using the flash arguments from the build.

The default LP RAM reservation is 4 KiB. For a larger LP program, add a
project-local `pre.bmk` containing `setoption esp32.lp.ram 8k` (or another
16-byte-aligned size within the chip's supported range). bmk checks the
selected reservation against the linked LP image and reports stack headroom.
The [SPI interrupt example](../../BlitzMax-bcc2/mod/esp32.mod/examples/ulp_spi_interrupt/README.md)
uses 8 KiB. Reserving more LP RAM reduces the amount available to other
RTC/LP data; it does not prove worst-case stack use.

On UART, the expected output is a sleep reset followed by the counter value 3.
Native USB Serial/JTAG can disconnect during deep sleep, and opening a
re-enumerated port can reset the HP CPU. See the tested
[counter example](../../BlitzMax-bcc2/mod/esp32.mod/examples/ulp_counter/README.md)
for monitoring details.

The LP entry point is the top-level code in the source file. Returning from
that entry point lets ESP-IDF finish the LP execution. With the current HP
wake source configuration, the examples keep the LP alive after requesting
wake. Their delay is a busy wait and does not itself put the LP Core to sleep.
For a production low-power application, use periodic LP wakeups and LPSleep
or LPStop, described below. The counter above uses busy waits for simplicity.

## 2. Which boards and peripherals work?

| Chip | Counter and wake | LP GPIO | LP I²C |
| --- | --- | --- | --- |
| ESP32-C6 | Hardware passed | Hardware passed | Read, write, repeated-start and timeout recovery passed |
| ESP32-C5 | Hardware passed | Hardware passed | I²C interrupt NACK and recovery passed; successful device transfer not yet tested |
| ESP32-P4 | Hardware passed | Hardware passed (GPIO5 self-triggered interrupt) | I²C interrupt NACK and recovery, plus a P4-to-C6 write/read transfer, passed |

C5, C6 and P4 use the same RISC-V LP profile. ESP32-S31 and the separate
S2/S3 ULP RISC-V implementation are future targets. The original ESP32 ULP
FSM is outside this profile.

LP GPIO numbers are chip GPIO numbers, not header labels. The current
ESP-IDF 6.1 target definitions give these LP pin ranges and default I²C pins:

| Target | LP GPIO range | LP SDA | LP SCL |
| --- | --- | --- | --- |
| C6 | GPIO 0–7 | 6 | 7 |
| C5 | GPIO 0–6 | 2 | 3 |
| P4 | GPIO 0–15 | 5 | 4 |

The board may expose fewer pins or reserve them for onboard hardware. For
example, the XIAO C5's D0 and D1 are GPIO1 and GPIO0; its LP I²C pins are
underside JTAG pads. Its ordinary D4/D5 I²C header is driven by the HP
controller. Check the board pinout and power/strapping constraints before
connecting anything.

## 3. Variables and arithmetic

The LP profile uses fixed-width values. The normal BlitzMax assignment,
comparison and bitwise operators work.

| Type | Width | Typical use |
| --- | ---: | --- |
| Byte | 8 bits, unsigned | Register bytes, buffer contents |
| Short | 16 bits, unsigned | Sensor samples |
| Int | 32 bits, signed | Counts, error codes, fixed-point values |
| UInt | 32 bits, unsigned | Bit masks, pins, addresses |
| Long, ULong | 64 bits | Wide counters and integer calculations |
| Float | 32 bits | Fractional measurements |
| Double, Float64 | 64 bits | Higher precision calculations |
| LongInt, ULongInt, Size_T | 32 bits on LP | Target-sized integers |

Use `Int` or `UInt` when a 32-bit value is sufficient. The LP RISC-V core
uses software routines for 64-bit division and floating-point arithmetic;
`^` and floating `Mod` link the LP math library. `^` evaluates through
double-precision `pow`, as in ordinary BlitzMax. Its library code can consume
several kilobytes of LP RAM, so multiply explicitly for a fixed small exponent
when space matters. Reserve enough LP RAM for
the resulting image and stack. The build prints both measurements.

```blitzmax
SuperStrict

Const Threshold:Int = 250
Global readingTenths:Int = 265
Global aboveLimit:Int

If readingTenths >= Threshold Then aboveLimit = True
```

Integer division discards the fractional part. Ensure intermediate results fit
their integer type and check a divisor before dividing. For example:

```blitzmax
Function Average:Int(total:Int, count:Int)
    If count <= 0 Then Return 0
    Return total / count
End Function
```

For a fractional sensor reading, a shared value struct can hold both the
sample and its scale:

```blitzmax
Struct SSample
    Field ticks:Long
    Field volts:Double
End Struct

Global sample:SSample {lp_shared}
sample.ticks = Long(1) Shl 40
sample.volts = Double(7.5) Mod Double(2)
```

Declare the same struct and `{lp_shared}` global in the main CPU source.
Neither a 64-bit read nor a multi-field update is guaranteed atomic between
processors. Use `LPLock` or publish the values with a single-writer
completion flag after writing all fields. The
[numeric example](../../BlitzMax-bcc2/mod/esp32.mod/examples/ulp_numeric/README.md)
tests wide division, floating operations, conversions, and shared fields.

## 4. Flow control and functions

Use If/Else, Select/Case, For/Next, While/Wend and Repeat/Forever as usual.
Exit and Continue work in loops, and ordinary named functions can accept
and return fixed-width values.

```blitzmax
SuperStrict

Global result:Int

Function Clamp:Int(value:Int, minimum:Int, maximum:Int)
    If value < minimum Then Return minimum
    If value > maximum Then Return maximum
    Return value
End Function

For Local index:Int = 0 Until 8
    result :+ Clamp(index, 2, 5)
Next
```

The compiler rejects recursion, including functions that call each other in a
cycle. Rewrite recursive algorithms as bounded loops or use explicit fixed
storage. Indirect function calls, closures and function literals are also
unavailable.

## 5. Fixed-size arrays and value structs

Ordinary BlitzMax arrays such as `Local samples:Int[8]` are managed.
Use the StaticArray declaration for data with a fixed capacity.

```blitzmax
SuperStrict
Global StaticArray samples:Int[8]

Function StoreSample:Int(index:Int, value:Int)
    If index < 0 Or index >= 8 Then Return False
    samples[index] = value
    Return True
End Function

StoreSample(0, 42)
```

Index bounds are your responsibility. Local StaticArrays live in a function's
stack frame; global StaticArrays consume static LP memory. Use the appropriate
storage for the array's lifetime and size.

Use Struct to group value fields:

```blitzmax
SuperStrict

Struct SReading
    Field value:Int
    Field sequence:UInt
End Struct

Global StaticArray readings:SReading[4]

readings[0].value = 42
readings[0].sequence = 1
```

Value struct methods are supported in the profile. Type, managed instances,
Interface and New are unavailable. An Enum with a supported backing type
is useful for representing program state:

```blitzmax
SuperStrict

Enum EState:Byte
    Idle = 0
    Ready = 1
End Enum

Global state:EState = EState.Idle
state = EState.Ready
```

Pointers such as Byte Ptr are available for native buffers and fixed storage.
They do not manage memory or extend the lifetime of a local variable. Avoid
sharing pointer values between the processors.

## 6. Read and drive GPIO

Import Embedded.Hardware.GPIO on either processor. The LP build chooses the
LP implementation of these supported calls:

- GPIOIsValid(pin:UInt), GPIOInit(pin:UInt)
- GPIOSetInput(pin:UInt), GPIOSetOutput(pin:UInt)
- GPIOGet(pin:UInt), GPIOPut(pin:UInt, value:Int)

Prepare each pin from the HP program before starting the LP image. Import
ESP32.LP in the HP program and call LPPrepareGPIOInput before LPStart():

```blitzmax
If Not LPPrepareGPIOInput(0) Then RuntimeError "GPIO setup failed"
```

On the LP, poll the prepared pin until it goes high:

```blitzmax
SuperStrict
Import Embedded.Hardware.GPIO

Import ESP32.LP

Global level:Int {lp_shared}

Delay 1000
If GPIOIsValid(0) And GPIOInit(0) And GPIOSetInput(0)
    Repeat
        level = GPIOGet(0)
        If level Then Exit
        Delay 10
    Forever
End If
LPWakeMainCPU()
While True
    Delay 1000
Wend
```

For an output, prepare it using the HP helper with signature
`LPPrepareGPIOOutput:Int(pin:UInt)`, then use GPIOInit,
GPIOSetOutput and GPIOPut on LP. Check return codes when changing direction or
setting a level. Use a correctly wired input with a defined logic level; do not
rely on a floating pin.

See the [bidirectional loopback](../../BlitzMax-bcc2/mod/esp32.mod/examples/ulp_gpio_loopback/README.md)
for a tested complete example. GPIOIsIRQCapable and GPIOSetIRQEnabled support LP interrupt handlers as
described below. Pull configuration and drive strength remain unavailable.

## 7. Read a sensor over I²C

Import Embedded.Hardware.I2C. Initialize the LP peripheral on HP before
starting the LP program. Import ESP32.LP on HP. For the C6, prepare the
dedicated pins at 100 kHz:

```blitzmax
If Not LPPrepareDefaultI2C() Then RuntimeError "I2C setup failed"
```

Use the corresponding pins for C5 or P4. The helper accepts 100000 and
400000. Use external pull-ups suitable for the chosen bus speed.

The LP module exposes I2CControllerCount(), I2CDefaultController(),
I2CDefaultSDAPin() and I2CDefaultSCLPin(), plus the three blocking
transfer functions. Controller 0 is the LP controller. Device addresses are
7-bit.

Here is an example of reading two bytes from a register using repeated Start.
The device address and register are illustrative; substitute the values from
your sensor's datasheet.

```blitzmax
SuperStrict
Import Embedded.Hardware.I2C

Global StaticArray tx:Byte[1]
Global StaticArray rx:Byte[2]
Global reading:Int {lp_shared}
Global transferResult:Int {lp_shared}

tx[0] = $10
transferResult = I2CWriteReadBlocking(0, $23, Byte Ptr(tx), 1, Byte Ptr(rx), 2)
If transferResult = 2 Then
    reading = (Int(rx[0]) Shl 8) | Int(rx[1])
End If
```

The individual write and read calls have the same buffer convention:

```blitzmax
' With tx and rx declared as above:
Local written:Int = I2CWriteBlocking(0, $23, Byte Ptr(tx), 1)
Local received:Int = I2CReadBlocking(0, $23, Byte Ptr(rx), 2)
```

A successful call returns the transferred byte count (read count for the
combined call). Errors return negative values: -1 generic/NACK, -2 timeout,
-5 invalid argument. Do not interpret received data after a failed read.
Use fixed buffers and lengths within those buffers. The LP blocking calls
have an approximately 500 ms timeout per hardware segment. Long transfers
may take longer overall. I2CInit, I2CConfigurePins, I2CDeinit, baud changes
and the explicit timeout variants are unavailable on LP.

A bounded retry pattern using the previous buffer declarations is:

```blitzmax
For Local attempt:Int = 0 Until 3
    transferResult = I2CReadBlocking(0, $23, Byte Ptr(rx), 2)
    If transferResult = 2 Then Exit
    Delay 10
Next
```

Import ESP32.LP to use Delay, as in the counter example. The C6 hardware test
held SCL low, observed timeouts, released SCL, and successfully read again
without reinitializing the controller. See the
[two-board test](../../BlitzMax-bcc2/mod/esp32.mod/examples/ulp_i2c_two_c6/README.md)
for the complete wiring and source.

## 8. Sleep between readings

The main CPU and the LP Core can sleep independently. On the main CPU,
LPStart() loads the LP image and starts it immediately. LPStartPeriodic()
loads it once and arranges for the LP Core to start after each interval
in milliseconds. Enable main-CPU wakeup before starting either mode.

For an external LP GPIO event, prepare the pin and select GPIO wake. The
following starts the LP program on a falling edge at GPIO4; it does not run
the LP entry immediately:

```blitzmax
Import ESP32.LP
Import Embedded.Hardware.GPIO

If Not LPPrepareGPIOWake(4, GPIOIRQEdgeFall, True) Then
    RuntimeError "LP GPIO wake setup failed"
End If
If LPStartOnGPIO() <> 0 Then RuntimeError "LP GPIO wake start failed"
```

`LPPrepareGPIOWake` accepts low/high level, falling/rising edge, or both
edge flags. Only one internal pull may be selected. Use `LPDisableGPIOWake`
to remove a prepared source. To wake the main CPU from the LP entry, call
`LPEnableWakeup` on HP before sleeping it, then call `LPWakeMainCPU` on LP.
The [GPIO wake example](../../BlitzMax-bcc2/mod/esp32.mod/examples/ulp_gpio_wake/README.md)
uses GPIO5-to-GPIO4 loopback and verifies the P4 electrical behavior.

For UART receive wake, call `LPPrepareUART`, then
`LPPrepareUARTWakeBytes(count)`, then `LPStartOnUART`. The count must fit the
LP UART FIFO. The [UART wake example](../../BlitzMax-bcc2/mod/esp32.mod/examples/ulp_uart_wake/README.md)
tests configuration and startup on P4; an external UART byte is still needed
to verify the wake event. `LPStartWithWakeSources(mask, timerMilliseconds)`
can combine `LPWakeSourceMainCPU`, `LPWakeSourceGPIO`, `LPWakeSourceUART` and
`LPWakeSourceTimer`. Select a positive interval exactly when the timer flag
is present. ETM and P4 VAD flags are available for applications that have
configured those peripherals separately; this module does not yet configure
their event sources.

For an LP program that should read once per second, use the following HP
startup sequence after preparing any required peripherals:

```blitzmax
If LPEnableWakeup() <> 0 Then RuntimeError "Wakeup setup failed"
If LPStartPeriodic(1000) <> 0 Then RuntimeError "Periodic start failed"
LPDeepSleep()
```

The interval must be positive and at most 4294967 milliseconds. The first
invocation occurs after the interval. Each subsequent interval starts when
the LP invocation ends or calls LPSleep. It is a sleep duration, so the time
spent executing the LP work is additional.

On the LP, use LPSleep() to finish this invocation and power down the LP
Core until its next configured wake. LPStop() finishes the invocation and
disables LP wake sources. Neither function returns. Returning from the
top-level LP entry also lets ESP-IDF schedule the next periodic wake.

```blitzmax
SuperStrict
Import ESP32.LP

Global count:Int {lp_shared}

count :+ 1
If count >= 3 Then
    LPWakeMainCPU()
    LPStop()
End If

LPSleep()
```

Declare the same shared counter on HP, as in the first example. Global
storage is initialized when the image is loaded. Uninitialized integer
globals and fixed integer arrays start at zero. Explicit global initializers
in the LP entry run once during the lifetime of the loaded image. A
subsequent LP timer wake executes the top-level statements again, with
globals retaining their previous values. Local variables and function
frames are created afresh. Calling LPStart or LPStartPeriodic on HP again
reloads the image and resets its state.

See the complete [periodic example](../../BlitzMax-bcc2/mod/esp32.mod/examples/ulp_periodic/README.md).
The P4 Nano reported count=3 after three separate LP executions on
30 November 2026.

## 9. Interrupt-driven LP programs

Interrupt-driven code can run while the LP CPU is active or waiting for
an interrupt. LPWaitForInterrupt() executes the processor wait instruction.
It returns on an interrupt, while LPSleep() powers down the LP and starts
the program from its entry on its next wake.

Declare a handler as an ordinary parameterless Function with metadata
`{lp_interrupt="timer"}`, `"gpio"`, `"uart"`, `"i2c"`, `"adc"` or `"touch"`. The compiler generates
the ESP-IDF interrupt entry using the chip's interrupt calling convention
and clears its interrupt status before calling your function. Each source
can have one handler. A handler takes no arguments and returns no value.

### LP timer interrupt

LPSetTimer(milliseconds:Int) arms a one-shot timer and returns True on
success. Enable the timer interrupt and global interrupts explicitly.
For repeated alarms, arm the next alarm in the handler.

```blitzmax
SuperStrict
Import ESP32.LP

Global ticks:Int {lp_shared}

Function OnTimer() {lp_interrupt="timer"}
    If ticks < 3 Then ticks :+ 1
    LPSetTimer(500)
End Function

Delay 1000
If LPSetTimer(500) Then
    LPEnableTimerInterrupt(True)
    LPEnableInterrupts()
    While ticks < 3
        LPWaitForInterrupt()
    Wend
    LPDisableInterrupts()
    LPEnableTimerInterrupt(False)
End If

LPWakeMainCPU()
LPStop()
```

Start this LP program with LPStart() on HP. The initial Delay gives HP time
to enter deep sleep. The timer is rearmed even after the count reaches
three, so a timer arriving between the foreground condition check and the
wait instruction cannot leave it asleep indefinitely. Disable the source
once the foreground is done. Avoid enabling a source without a handler.
The ESP-IDF default handler may abort on an unexpected interrupt.

### GPIO interrupt

The existing portable GPIO API supports GPIOIsIRQCapable and
GPIOSetIRQEnabled on LP. Configure one LP input pin for this initial
handler API. Use an edge trigger for a pulse count.

```blitzmax
SuperStrict
Import ESP32.LP
Import Embedded.Hardware.GPIO

Global pulses:Int {lp_shared}

Function OnGPIO() {lp_interrupt="gpio"}
    pulses :+ 1
End Function

Delay 1000
If GPIOInit(1) And GPIOSetInput(1)
    If GPIOSetIRQEnabled(1, GPIOIRQEdgeRise, True)
        LPEnableInterrupts()
        For Local attempt:Int = 0 Until 5000
            If pulses >= 3 Then Exit
            Delay 1
        Next
        LPDisableInterrupts()
        GPIOSetIRQEnabled(1, GPIOIRQEdgeRise, False)
    End If
End If
LPWakeMainCPU()
LPStop()
```

The foreground waits at most approximately five seconds for three pulses.
A one-shot GPIO event can arrive between a condition check and a wait
instruction, so this example uses a bounded poll instead.
Prepare the input on HP with LPPrepareGPIOInput(1). A real input requires a
defined electrical level and valid edges. The GPIO handler acknowledges the
controller-wide GPIO status, so this first API is suited to one configured
input per handler. Per-pin pending event bits and low-power GPIO wake-source
configuration are future work. Supported masks are falling, rising, both
edges, low level and high level; a level interrupt can repeatedly fire while
the input remains at the selected level.

Keep handlers short. They execute asynchronously and consume stack on top
of the interrupted program's stack. Avoid blocking calls, long delays,
sleep calls and unbounded work in a handler. Transfer data through a small
global flag or counter, then do longer work in the foreground. Volatile
visibility does not make an arbitrary read-modify-write sequence atomic.
If foreground and an interrupt handler both write the same state, use
appropriate synchronization. The examples use a single writer.

See the [timer interrupt example](../../BlitzMax-bcc2/mod/esp32.mod/examples/ulp_timer_interrupt/README.md)
and [GPIO interrupt example](../../BlitzMax-bcc2/mod/esp32.mod/examples/ulp_gpio_interrupt/README.md)
for complete two-source programs. These additions build on C5, C6 and P4. The P4 Nano reported three
timer interrupts and three GPIO interrupts in separate tests and woke HP
on 30 November 2026. C5/C6 hardware checks for these new interrupt and
periodic-sleep features remain pending.

### UART, I²C, ADC and touch interrupts

These handlers use the same parameterless `Function` syntax. Import `ESP32.LP`,
enable the peripheral source, then call `LPEnableInterrupts()`. The generated
entry captures and clears the peripheral status before calling your function.
Use `LPInterruptEvents(source)` inside the handler to inspect the captured bits.

```blitzmax
Import ESP32.LP
Import Embedded.Hardware.UART

Global received:UInt {lp_shared}
Function OnUART() {lp_interrupt="uart"}
    If LPInterruptEvents(LPIrqUART) & LPUARTEventReceive Then
        received :+ 1
        LPEnableUARTInterrupt(False)
    End If
End Function

LPEnableUARTInterrupt(True)
LPEnableInterrupts()
UARTPutByte(0, $5a) ' With TX wired to RX for a loopback test.
```

Prepare the LP UART on HP with `LPPrepareUART` first. Enabling its LP interrupt
sets the receive FIFO threshold and timeout for a single byte. The event bits
are `LPUARTEventReceive` and `LPUARTEventError`; read or drain the FIFO in
foreground code after the handler records an event. A receive event can recur
while unread data remains. The [P4 async mailbox and UART example](../../BlitzMax-bcc2/mod/esp32.mod/examples/ulp_async_mailbox_irq/README.md)
demonstrates a full round trip and electrical loopback.

After HP calls `LPPrepareDefaultI2C()` or `LPPrepareI2C` with the chip's
fixed pins, use `LPI2CWriteStart(address, data, length)`
or `LPI2CReadStart(address, length)` for a bounded interrupt-driven transfer.
Both support at most 15 data bytes, and a zero-length write probes an address.
An `"i2c"` handler can inspect
`LPI2CEventComplete`, `LPI2CEventNack`, `LPI2CEventTimeout` and
`LPI2CEventArbitrationLost` and `LPI2CEventEndDetect`. Poll
`LPI2CInterruptPoll()` from foreground code: 0 means pending, 1 completed,
and -1 means an error; inspect the event bits for its cause. After a read,
copy bytes with `LPI2CReadResult(data, capacity)`. Call
`LPI2CInterruptReset()` before using the blocking I²C functions again.
The P4 hardware test observed NACK interrupts on two unused addresses and
recovered for a second transaction. A wired P4-to-C6 test then completed
an interrupt-driven two-byte write and one-byte read, receiving `$5a` with
two completion interrupts. C5 and C6 each passed two NACK and recovery
probes on their fixed LP I²C pins. See the [I²C interrupt examples](../../BlitzMax-bcc2/mod/esp32.mod/examples/ulp_i2c_interrupt/README.md).

P4 offers `"adc"` and `"touch"` handlers. After HP calls `LPPrepareADC(pin)`,
start a one-shot ADC conversion with `LPADCStartInterrupt(pin)` and poll
`LPADCInterruptPoll(value)` from LP foreground code. It returns 0 while
pending, 1 on success, and a negative result on error. Call
`LPADCInterruptCancel()` before switching back to `ADCReadRaw`. The ADC event
bits are `LPADCEventDone` and `LPADCEventError`. Import
`Embedded.Hardware.ADC` in the LP source to select the P4 ADC driver even
when using only the interrupt functions.

For touch, HP calls `LPPrepareTouch(pin, threshold)` before `LPStart`;
the default threshold is 100 raw units above the benchmark. LP calls
`LPEnableTouchInterrupt(mask)` and reads filtered and baseline values with
`LPTouchReadSmooth(pin, value)` and `LPTouchReadBenchmark(pin, value)`. The
mask accepts selected touch
event bits (`LPTouchEventScanDone`, `LPTouchEventDone`, `LPTouchEventActive`,
`LPTouchEventInactive`, `LPTouchEventTimeout`, `LPTouchEventProximityDone`).
The current setup supports one GPIO2–15 touch channel. For example, the HP
program can prepare GPIO2 with `LPPrepareTouch(2, 20)` before `LPStart()`, and
the LP program can count touch transitions:

```blitzmax
Function OnTouch() {lp_interrupt="touch"}
    Local events:UInt = LPInterruptEvents(LPIrqTouch)
    If events & LPTouchEventActive Then touchCount :+ 1
End Function

If Not LPEnableTouchInterrupt(LPTouchEventActive) Then LPStop()
LPEnableInterrupts()
```

Declare `touchCount` as a shared `Int` in both sources if HP must read it.
P4 hardware tests
observed an ADC completion interrupt and repeated touch scan interrupts with
finite readings on a GPIO2 jumper electrode. A finger-contact run changed
the filtered reading by about 500 units, against less than 10 units of
untouched drift. With a 20-unit threshold on that loose jumper, a subsequent
contact run produced 5 active and 4 inactive interrupts and a 6,555 peak
reading. Tune the threshold for the electrode and environment.
C5/C6 builds reject ADC and touch handlers with a
target error. See the [ADC and touch interrupt example](../../BlitzMax-bcc2/mod/esp32.mod/examples/ulp_adc_touch_interrupt/README.md).
The P4 HP setup uses ESP-IDF 6.1's private touch-driver structure solely to
disable its HP interrupt handler after public driver initialization; otherwise
that handler clears touch status before the LP handler can observe it. This
dependency is version-sensitive and must be checked when upgrading ESP-IDF.

## 10. Sharing results with the main CPU

Declare the same named shared variable in both source files using
BlitzMax declaration metadata:

```blitzmax
Global counter:Int {lp_shared}
```

Both declarations refer to the same retained storage in LP memory. The LP
program owns storage and initialization. The HP declaration must omit an
initializer so it does not overwrite the value on wake. Declare the same
name and type on both sides. Reordering or adding other globals does not
affect the binding.

### Shared static arrays

Use exactly the same StaticArray declaration in both source files:

```blitzmax
Global StaticArray readings:Int[8] {lp_shared}
Global StaticArray registerBytes:Byte[16] {lp_shared}
```

The LP can fill these arrays before it requests a wakeup. For example:

```blitzmax
For Local index:Int = 0 Until 8
    readings[index] = index * 10
Next
```

The HP can then read ordinary BlitzMax array elements after LP wake. Both
arrays have fixed capacity. Byte, Short, Int and UInt element types are
supported.

### Shared value structs

Put the shared Struct definitions and declarations in a common source
file, for example shared.bmx. Use the same type name, field names, order,
types and array extents on both processors.

```blitzmax
Struct SReading
    Field flags:Byte
    Field value:Int
    Field channel:Short
End Struct

Struct SReport
    Field sequence:UInt
    Field reading:SReading
    Field StaticArray samples:Int[3]
End Struct

Global report:SReport {lp_shared}
Global StaticArray history:SReading[4] {lp_shared}
```

Each application source can then use the same definitions:

```blitzmax
Include "shared.bmx"
```

In LP code, write fields and array elements in the usual way:

```blitzmax
report.sequence :+ 1
report.reading.flags = $A5
report.reading.value = -1234
report.reading.channel = 60000
report.samples[0] = 42
history[0].value = report.reading.value
```

On HP, access those same fields after wake:

```blitzmax
Print "Sequence: " + report.sequence
Print "Value: " + report.reading.value
Print "First sample: " + report.samples[0]
```

Shared Struct fields may be Byte, Short, Int, UInt, other locally declared
fixed-width value Structs, or StaticArray fields of those types. Top-level
StaticArrays can contain scalar values or value Structs, including nested
fixed arrays. The compiler includes the full structural layout and array
extents in the binding. bmk compares the HP and LP declarations before
linking and reports the BlitzMax name of a missing or incompatible
declaration. The linker also checks the actual binding. A different field
order, field type, or array length is rejected, even if the total size
would be the same.

The standalone shared scalar contract remains Int and UInt. Shared
arrays and records cannot contain raw pointers, managed objects, strings,
dynamic arrays or callable values. Imported or generic Struct layouts
are outside this initial shared contract; use local value Struct
declarations. Ordinary globals without the metadata remain private to the
LP program as far as the supported HP API is concerned.

The LP owns initialization, including implicit value struct defaults.
After the image is loaded, the HP must wait until the LP has initialized
its shared state before writing any shared value. Use direct field accesses
or copy a record into a local value before calling its methods. Volatile
storage does not provide a transaction or a memory-ordering protocol.

The [shared aggregate example](../../BlitzMax-bcc2/mod/esp32.mod/examples/ulp_shared_aggregates/README.md)
tests a nested record, a record array, Short and Byte arrays, and fixed
arrays within a record. The P4 Nano verified every value after deep sleep.

Keep the simple pattern used by the counter example: LP is the sole writer,
publishes its result, then wakes HP; HP reads the result after wake and LP
does not change it again. Volatile keeps individual accesses visible to the
compiler, but does not provide atomic multi-field publication or a locking
protocol. If both processors need to read/write while running, use a properly
designed synchronization protocol. `ESP32.LP.Sync` provides a bounded
two-processor lock and mailbox for this case (Section 18).

For debugging, share a numeric status and result, then print them from the
main CPU. Format strings and convert scaled integers on HP.

## 11. Features unavailable in the LP profile

| Normal BlitzMax feature | LP alternative |
| --- | --- |
| String, concatenation, Print, DebugLog | Fixed numeric status; print on HP |
| Type, Object, Interface, New, GC | Struct, scalar fields, fixed storage |
| Int[], array literals, slicing, resizing | StaticArray with constant capacity |
| MemAlloc, managed lists/maps, dynamic allocation | Preallocated buffers |
| Try/Catch/Throw, Assert, RuntimeError | Explicit checks and status codes |
| Int128, Float128, Double128 | 64-bit types or smaller values where sufficient |
| Recursion, closures, indirect calls | Named functions, loops |
| DefData/ReadData/RestoreData, Incbin | Constants and fixed arrays |
| BRL.*, framework imports, arbitrary native calls | ESP32.LP and the supported GPIO/I²C API |
| Threads, networking, files, graphics, audio | Main CPU |

Use SuperStrict, explicit types and the supported subset. The absence of a
garbage collector or bounds/exception runtime means code must check indexes,
integer arithmetic, and native buffer lengths explicitly. Do not depend on
an unsupported construct merely because the general parser understands it.
The compiler diagnoses runtime-dependent forms and native calls with
unsupported or incompatible signatures. See the detailed
[syntax and API reference](esp32-lp-language.md).

## 12. LP memory and timing

The initial bmk profile reserves 4096 bytes of LP memory. ESP-IDF reserves
some bytes for its own shared data. The code, read-only data, globals,
alignment gaps and stack all fit in that reservation. bmk reports the
static footprint and available stack headroom from the linked LP ELF.

For example, the P4 counter reports 1424 bytes of static footprint and
2656 bytes of stack headroom. A zero or negative headroom build is rejected
before firmware publication. Positive headroom tells you the available
space, not the maximum stack used by your application. Large local arrays,
nested calls, native driver frames and interrupt handlers can consume that
space. Avoid recursion and size arrays carefully.

The LP clock differs from the HP clock. Delay takes milliseconds,
but its accuracy depends on the LP clock source. A simple busy wait is
appropriate for a quick demonstration, whereas low-power production
applications should spend as little time awake as possible.

## 13. Conditional compilation and VS Code

The LP build enables `?esp32ulp`, `?esp32lp`, `?esp32`, `?embedded`,
`?riscv32`, and `?ptr32` (along with the normal compiler symbols).
Use a conditional for source differences. The `-ulp-source` build option
selects the actual profile and ABI.

```blitzmax
?esp32ulp
    Global lpState:Int
?
```

The VS Code extension and BlitzMax language server presently select the
analysis target per workspace folder. They share the language parser and
semantic analyzer with the compiler, so formatting, navigation and ordinary
scalar language features have a common foundation. They do not yet detect
the LP file from the build task or apply the LP-specific compiler diagnostics.
In a workspace targeting ESP32, the LP document can therefore receive HP
conditional symbols, interface resolution and runtime assumptions.

A proper mixed project integration should analyze the path named by
`-ulp-source` using an independent `esp32ulp/riscv32` configuration with
no implicit runtime, resolve the LP-specific GPIO/I²C/UART/ADC/SPI interfaces, and reuse
the compiler's LP validation for live diagnostics. Completion should only
offer APIs supported by LP; the HP source should keep its normal target.
For an interim LP-only workspace, place LP sources in a separate workspace
folder and manually configure its language-server settings:

```json
{
    "blitzmax.lsp.targetPlatform": "esp32ulp",
    "blitzmax.lsp.targetArchitecture": "riscv32",
    "blitzmax.lsp.buildMode": "release",
    "blitzmax.lsp.requireCoreInterface": false,
    "blitzmax.lsp.conditionalSymbols": [
        "bmxng", "bmxng2", "esp32ulp", "esp32lp", "esp32",
        "embedded", "riscv32", "ptr32"
    ]
}
```

The current extension schema does not list esp32ulp, so VS Code may flag
that settings value. The server reads the platform string and uses it in
its interface filename; a prior bmk LP build generates the GPIO and I²C
interfaces and any imported freestanding module interfaces. This is a configuration workaround inferred from the current
server code, not an end-to-end editor tested configuration. Do not apply
these overrides to a workspace containing the HP program.

Until that integration is implemented, use a real bmk build as the authority
for LP diagnostics. Merely setting the LP conditional directive in the
editor cannot reproduce the ABI or compiler enforcement.

## 14. Writing freestanding modules

You do not need a new source language, a separate namespace for LP drivers
or native glue for pure BlitzMax functions. A module can be imported in
the normal way by both processors.

Create the file `mod/embedded.mod/math.mod/integer.mod/integer.bmx` in the
BlitzMax installation, or use your own module namespace following the usual
BlitzMax module directory layout:

```blitzmax
SuperStrict
Module Embedded.Math.Integer
ModuleInfo "LPCompatible: 1"

Function ClampInt:Int(value:Int, lower:Int, upper:Int)
    If value < lower Then Return lower
    If value > upper Then Return upper
    Return value
End Function
```

The only new convention is the module information entry. It tells bmk
that the author intends this module to support the LP profile.
It does not change the ABI, and it does not suppress compiler diagnostics.

A module can import another compatible module. For example, this is the
filter in `Embedded.Math.Filters`:

```blitzmax
SuperStrict
Module Embedded.Math.Filters
ModuleInfo "LPCompatible: 1"

Import Embedded.Math.Integer

Struct SFilterState
    Field previous:Int
End Struct

Function FilterNext:Int(state:SFilterState Var, reading:Int)
    Local current:Int = ClampInt(reading, 0, 1000)
    Local previous:Int = ClampInt(state.previous, 0, 1000)
    state.previous = current
    Return (current + previous) / 2
End Function
```

Both `main.bmx` and `filter_lp.bmx` can contain this same code:

```blitzmax
Import Embedded.Math.Filters

Local filter:SFilterState
filter.previous = 600
Local filtered:Int = FilterNext(filter, 1250) ' 800
```

The `Var` parameter updates the caller's value Struct. It requires no
allocation or GC. The main CPU and LP Core each have their own instance;
neither processor can see the other's local variables.

The [complete dual-core example](../../BlitzMax-bcc2/mod/esp32.mod/examples/ulp_modules/README.md)
uses the filter from each processor. The LP result is published through a
matching declaration in the application's shared include:

```blitzmax
Global filteredReading:Int {lp_shared}
```

The LP program delays briefly to allow the HP CPU to enter deep sleep,
computes and publishes the result, wakes HP, then calls LPStop. HP runs
the same filter and verifies its result against the shared LP result.

Build it just like any other LP application:

```sh
bmk makeapp -r -l esp32 -board waveshare_esp32_p4_nano \
  -ulp-source filter_lp.bmx -o ulp_modules main.bmx
```

bmk discovers dependencies from active LP branches, including imports in
`Include` files, builds each module once for the LP image, and separately
builds the HP import graph. It does not reuse a HP module object or link the
normal runtime into the LP image. The same module can be imported from one
processor without being imported by the other.

### Conditional code in a module

Use the same API in both variants, and keep the implementation differences
behind conditionals where needed. For example:

```blitzmax
?esp32ulp
Function TraceReading(value:Int)
    ' No standard output on the LP Core.
End Function
?Not esp32ulp
Function TraceReading(value:Int)
    Print value
End Function
?
```

If the HP implementation needs `BRL.StandardIO`, put that import in an
active HP-only branch near the start of the module. An unconditional
runtime import is not permitted in the LP build. Use the existing portable
GPIO, I²C and UART APIs when accessing supported LP peripherals.

### Module storage and initialization

Constants, private Globals and private StaticArrays are supported. Module
initialization runs once per loaded image, while its initialization guard
and data are retained; dependencies initialize before their importers.
Prefer explicit initialization of application state and keep startup code
short. For example:

```blitzmax
Private
Global limit:Int = 1000
Global StaticArray scratch:Int[4]

Public
Function LimitReading:Int(value:Int)
    Return ClampInt(value, 0, limit)
End Function
```

There are two copies of this private storage if the module is used on both
processors. Do not use module Globals for communication between processors.
For now, public mutable Globals, `{lp_shared}` declarations and
`{lp_interrupt}` handlers are not supported inside LP modules. Keep those
application-specific declarations and handlers in the LP program (or its
Includes). A module function can be called by the application's handler.

### What gets checked?

- Modules and dependencies must opt in to this profile, except the seven
  built-in LP API modules (ADC and SPI are P4-only). Circular module imports are rejected.
- The compiler applies the same restrictions to module code as to your
  LP application, including unused managed declarations and recursive
  routines. ModuleInfo cannot permit managed objects, strings, heap
  allocation or any other unavailable feature.
- Access to native functions is still limited to the audited LP ABI.
  Arbitrary native/quoted imports and Framework are unavailable.
- The whole linked LP image, including the modules and their storage,
  counts against the LP memory reservation. Stack headroom is still
  reported for the final image, not per module.

## 15. Using the LP UART

The portable `Embedded.Hardware.UART` module exposes the dedicated LP UART
as controller 0. It is not the main CPU's controller 0. Prepare the peripheral
on HP before calling LPStart or LPStartPeriodic:

```blitzmax
Import ESP32.LP

If Not LPPrepareUART(5, 4, 9600) Then RuntimeError "LP UART setup failed"
```

The initial setup supports 1200–115200 baud, eight data bits, no parity,
one stop bit, and no hardware flow control. On P4, calling LPPrepareUART
before starting the LP image selects direct LP boot to keep LP ROM startup
logs out of the UART data stream. C5 and C6 use fixed TX GPIO5
and RX GPIO4. P4 can route the signals to valid LP pins through its LP
GPIO matrix. Check board wiring; the P4 Nano uses GPIO14 and GPIO15 for
its onboard wireless companion, so the example instead uses 5 and 4.

On LP, write and read caller-owned byte buffers just as on HP:

```blitzmax
Import Embedded.Hardware.UART
Import ESP32.LP

Local controller:Int = UARTDefaultController()
Local StaticArray outgoing:Byte[2]
Local StaticArray incoming:Byte[2]
outgoing[0] = $55
outgoing[1] = $AA

Local written:Int = UARTWriteBlocking(controller, Varptr outgoing[0], 2)
Local ready:Int = UARTTXWaitBlocking(controller)
Local received:Int = UARTReadTimeout(controller, Varptr incoming[0], 2, 50000)
```

UARTReadTimeout and UARTReadAvailable return the number of bytes read,
including zero or a partial count. Timeout is in approximate microseconds
and applies to the whole request rather than restarting after each byte.
Always check the returned count before inspecting data. UARTReadBlocking
waits for the requested bytes indefinitely; use a timeout when a missing
peripheral or cable must not prevent the LP program from sleeping.
UARTWriteBlocking waits for FIFO space and fails if no progress is made
for approximately half a second. UARTTXWaitBlocking waits for physical
transmission to complete and returns False if the bounded wait expires.

Other supported calls are UARTControllerCount, UARTDefaultController,
UARTDefaultBaudrate (the nominal default, not the configured rate),
UARTIsEnabled, UARTIsReadable, UARTIsWritable, UARTIsReadableWithin,
UARTPutByte, UARTGetErrors and UARTClearErrors. Error flags use the
portable UARTError constants. Invalid controller/buffer arguments
return UARTErrorInvalidArgument for buffer operations.

Peripheral configuration (UARTInit, UARTConfigurePins, UARTSetFormat,
UARTSetBaudrate and UARTDeinit), flow control, break generation, CR/LF
translation are unavailable in the LP program. Perform configuration on HP
using LPPrepareUART. UART receive/error interrupts are described in Section 9;
UART-triggered LP wake is configured on HP using LPPrepareUARTWakeBytes.
StandardIO, Print and dynamic Strings remain unavailable on LP.

See the [UART loopback example](../../BlitzMax-bcc2/mod/esp32.mod/examples/ulp_uart_loopback/README.md)
for testing transfers during HP deep sleep, partial reads, timeout and
subsequent recovery.

## 16. Using the LP ADC

ESP32-P4 has a dedicated LP ADC accessible while the main CPU is in deep
sleep. The current binding supports ADC1 only, channels 0–7 (GPIO16–23).
ADC2 is not supported by ESP-IDF in LP sleep. C5 and C6 do not have the
dedicated LP ADC peripheral; bmk rejects LP ADC imports on those targets.

Set up each pin on the main CPU before loading and starting the LP image:

```blitzmax
Import ESP32.LP

If Not LPPrepareADC(20) Then RuntimeError "LP ADC setup failed"
```

This uses 12-bit resolution and 12 dB attenuation, like the normal ESP32
ADC default. Never connect a voltage outside the chip's safe input range.
On the P4 Nano, GPIO20 is ADC1 channel 4 and is available on the header.
Other valid ADC pins can be occupied by onboard devices.

On LP, use the portable ADC module:

```blitzmax
Import Embedded.Hardware.ADC

Local sample:UInt
If ADCReadRaw(20, sample) Then
    ' sample contains an integer in the range 0..4095.
End If
```

ADCIsValidPin checks the device pin mapping, not whether a pin has been
prepared. ADCResolutionBitsForPin and ADCMaximumValueForPin return 12
and 4095 respectively for valid ADC1 pins, or zero for an invalid pin.
ADCReadRaw returns True on success. An invalid or unprepared pin, or
a conversion timeout, returns False without changing its Var argument.
The conversion wait is bounded to approximately 10 ms.

ADCInitPin and ADCDeinitPin, which belong to the normal HP API, are
unavailable inside the LP image. Do not use the same ADC unit from HP
and LP concurrently. The ADC is reserved during LP operation; the optional
HP internal RNG entropy source cannot use the ADC while it is reserved.
On P4, prepare LP ADC before using the optional ADC-backed internal entropy
source at all. Enabling and disabling that source at runtime was observed
to leave LP conversions timing out; LPPrepareADC therefore returns False
until the next HP reset if the source was enabled on the current boot.
This does not restrict ordinary random-number generation.
In the initial profile HP resets on deep-sleep wake, at which point it can
prepare its own ADC handle after LP has stopped.

### Test with a voltage divider

Connect two 10 kΩ resistors in series from the board's 3V3 output to GND.
Connect the centre junction to GPIO20. This gives approximately 1.65 V
without requiring a potentiometer. Disconnect power while wiring and do
not use the 5 V pin.

```text
3V3 ---- 10k ----+---- 10k ---- GND
                |
              GPIO20
```

The [LP ADC divider example](../../BlitzMax-bcc2/mod/esp32.mod/examples/ulp_adc_divider/README.md)
averages 16 samples on LP while HP sleeps, then reports their minimum and
maximum and compares the mean to a freshly obtained HP ADC reading.
HP also obtains a calibrated millivolt result using ESP32.Hardware.ADC.

LP raw samples are not calibrated voltages. Keep threshold decisions in
raw units or calibrate the threshold externally. Hardware attenuation and
reference uncertainty prevent a simple full-scale voltage assumption from
being accurate. Calibrated millivolt conversion and dynamic attenuation
configuration are later extensions. The separate P4 ADC1 completion interrupt
was tested on hardware; see Section 9. Do not mix it with the polling
`ADCReadRaw` conversion.

## 17. Using LP SPI

ESP32-P4 has a dedicated LP SPI controller. The initial BlitzMax binding
supports that controller in master mode; C5 and C6 LP builds reject SPI
imports. Main-CPU SPI remains available on those chips.

Prepare the LP bus on HP before starting the LP image:

```blitzmax
Import ESP32.LP

' MISO, MOSI, SCK, GPIO chip-select, baudrate, mode, bit order
If Not LPPrepareSPI(4, 5, 2, 3, 100000) Then RuntimeError "LP SPI setup failed"
```

The initial profile supports 8-bit full-duplex mode with a nominal clock
between 10 kHz and 1 MHz. The optional mode is 0..3 (default 0); bit order
is 0 for LSB-first or 1 for MSB-first (default 1). Choose distinct,
available LP GPIOs; do not use pins occupied by board peripherals.
HP prepares the CS pin as an ordinary output, initially high.

On the LP Core, use the same portable SPI and GPIO APIs as on HP:

```blitzmax
Import Embedded.Hardware.SPI
Import Embedded.Hardware.GPIO

Local controller:Int = SPIDefaultController()
Local cs:UInt = SPIDefaultChipSelectPin()
Local StaticArray outgoing:Byte[3]
Local StaticArray incoming:Byte[3]
outgoing[0] = $55
outgoing[1] = $AA
outgoing[2] = $42

GPIOPut(cs, 0)
Local count:Int = SPIWriteReadBlocking(controller, Varptr outgoing[0], Varptr incoming[0], 3)
GPIOPut(cs, 1)
If count = 3 Then
    ' Three bytes have been received.
End If
```

SPIWriteBlocking sends bytes without copying the received data.
SPIReadBlocking sends a repeated byte (0..255) while receiving bytes.
SPIGetBaudrate reports the nominal clock configured by HP rather than a
physical frequency measurement. The pin queries identify the prepared
pins, or SPIUnavailablePin when no configuration was published.

Like the HP portable SPI interface, chip-select is under application
control, not automatically pulsed for each transfer. This lets you hold
CS low across several operations, for example while sending a command
and receiving its response. Large transfers are split into segments of
up to 60 bytes internally; CS remains unchanged, but there may be gaps
in SCK between segments. Check the peripheral's timing requirements.
Unaligned buffers and odd lengths are supported. A transfer returns the
requested byte count on success, SPIErrorInvalidArgument for invalid
arguments or unprepared controllers, or SPIErrorGeneric for a failed or
timed-out transaction. Zero-length calls are legal on a prepared controller.
The hardware waits are bounded; an absent SPI slave does not itself cause
a timeout because the master generates the clock.

The [loopback example](../../BlitzMax-bcc2/mod/esp32.mod/examples/ulp_spi_loopback/README.md)
connects MOSI GPIO5 to MISO GPIO4 through a 1 kΩ resistor. SCK GPIO2 and
CS GPIO3 remain unconnected. Disconnect power when wiring. LP transfers
synthetic binary data, including odd and multi-segment buffers, sets
sentinel bytes around the buffers, checks all returned data and wakes HP.
No external SPI sensor or logic analyser is required for this test.

HP-side configuration, dynamic baudrate and format changes inside LP,
The P4 also supports an opt-in interrupt transfer. It uses the same prepared
controller and caller-owned fixed buffers:

```blitzmax
If SPIWriteReadStart(controller, Varptr outgoing[0], Varptr incoming[0], 3) = 1 Then
    Local result:Int = SPITransferWait(controller)
    If result = 3 Then
        ' incoming now contains the three received bytes.
    End If
End If
```

`SPIWriteStart` and `SPIReadStart` work the same way. `SPITransferPoll`
advances a transfer without waiting; it returns 0 while pending, the byte
count on completion, or a negative error. Poll checks a 500 ms timeout for
each hardware chunk. `SPITransferWait` uses a race-safe interrupt wait and
can wait indefinitely if the peripheral never signals completion. Use Poll
when a bounded wait is required. The interrupt handler acknowledges the
peripheral and leaves buffer copying and later chunks to foreground code.
Keep source and destination storage valid until Poll or Wait completes. Only
one LP SPI transfer can be active at once. The existing blocking calls keep
their polling behavior and reject calls while an interrupt transfer is active.
This path enables LP global interrupts and owns the SPI ISR; raw
`{lp_interrupt="spi"}` handlers are not exposed. See [the P4 interrupt
example](../../BlitzMax-bcc2/mod/esp32.mod/examples/ulp_spi_interrupt/README.md).

16-bit word APIs, slave mode and DMA remain outside this
initial profile. A real SPI device still needs the proper clock, chip-select,
voltage and protocol wiring; the loopback verifies the data path, not
interoperability with a particular sensor or absolute SCK timing.

## 18. Foreground interprocessor synchronization

Import `ESP32.LP.Sync` in both processor programs. Both may access the
same application-level `{lp_shared}` fields, but volatile storage alone
does not make multi-field updates atomic.

```blitzmax
Import ESP32.LP.Sync

If LPLock(100) Then
    counter :+ 1
    mirror = counter
    LPUnlock()
End If
```

LPLock returns True on acquisition, False on timeout or nested acquisition.
The timeout is in milliseconds, 0..10000; zero is a nonblocking attempt.
LPUnlock returns False if not held. The single lock uses a two-participant
Peterson protocol with RISC-V memory barriers. Use only one foreground task
on HP and one foreground execution on LP. It is not a FreeRTOS thread mutex,
is not reentrant, and must not be called in interrupt handlers. Never sleep,
stop, reset or do prolonged work while holding it.

```blitzmax
Local message:UInt
If LPMailboxSend(42) Then
    ' Message published to the other processor.
End If
If LPMailboxReceive(message) Then
    ' A message was available.
End If
```

The software mailbox has a single UInt slot in each direction. Both calls
return immediately. A full slot rejects sends without overwriting; an empty
slot rejects reads without changing the argument. The sender and receiver
must poll or retry as appropriate. LPMemoryBarrier orders shared-memory
accesses, but it is not a mutex. Locks and mailbox publication already include
barriers. On P4, the same slots can also use a hardware mailbox doorbell:

```blitzmax
' Main CPU, after LPStart(); LP program calls this during startup too.
If LPMailboxEnableNotifications() Then
    If LPMailboxSend(42) Then
        LPMailboxWait()  ' Block until an LP-to-main message is present.
        If LPMailboxReceive(message) Then Print message
    End If
End If
```

`LPMailboxEnableNotifications()` returns False where the hardware mailbox is
unavailable. Call it on both processors after starting the LP image. Once both
have enabled it, each successful send rings the peer's hardware doorbell.
`LPMailboxWait()` returns immediately for a pending message; otherwise it waits
for the mailbox interrupt. `LPMailboxNotificationCount()` reports interrupts
handled by the local processor, useful for testing. The one-slot send and
receive calls retain their immediate full/empty results and work without
notifications. Only one foreground participant per processor may use this
API; do not call it from an ISR. This is an active LP interrupt wait, not LP
deep-sleep wakeup. Use `LPWakeMainCPU()` separately for main CPU deep sleep.
See [the P4 notification example](../../BlitzMax-bcc2/mod/esp32.mod/examples/ulp_mailbox_notifications/README.md).

### ESP-IDF asynchronous mailbox

For message callbacks, use `LPAsyncMailboxInit()` on LP first, then on HP
after `LPStart()`. Start a receive with `LPAsyncMailboxStart(count)`. ESP-IDF
invokes a native callback in interrupt context; it copies each UInt into a
16-message queue. Call `LPAsyncMailboxRead(value)` from foreground BlitzMax to
drain it directly, or declare one
`Function OnMessage(value:UInt) {lp_mailbox_callback}` in the LP source and
call `LPAsyncMailboxDispatch()`
in foreground code. The compiler emits a direct call to that function, keeping
the freestanding call graph static. On HP, call
`LPAsyncMailboxDispatch(OnMessage)` with an ordinary BlitzMax function.
`LPAsyncMailboxDropped()` reports a full queue. The LP wrapper
enables global interrupts when it arms the callback. No managed BlitzMax code
runs in the ISR.

```blitzmax
' LP source, after Import ESP32.LP.Sync
Global command:UInt
Function OnCommand(value:UInt) {lp_mailbox_callback}
    command = value
End Function

If Not LPAsyncMailboxInit() Then LPStop()
If Not LPAsyncMailboxStart(1) Then LPStop()
ready = 1 ' A shared variable tells HP that LP initialization is complete.
While command = 0
    LPAsyncMailboxDispatch()
    Delay 1
Wend
```

`LPAsyncMailboxSend(value)` sends without waiting for acknowledgement. Keep the
send rate below the hardware mailbox capacity; retry or handshake at the
application level. `LPAsyncMailboxSendConfirmed(value, timeoutMilliseconds)`
waits for the peer to accept the value and returns false on timeout. Use it
when delivery matters; timeout is limited to 10 seconds. This confirms mailbox
acceptance, not processing by the peer's BlitzMax callback. A shared
application-level acknowledgement is still needed for that. Call
`LPAsyncMailboxCancel(remaining)` to stop an active receive and
`LPAsyncMailboxDeinit()` when shutting down or before reinitializing a mailbox.
The IDF driver allows one async receive or a send per endpoint at a time:
after a receive count is exhausted (or cancelled), that endpoint may send.
Arm the peer's receive before sending to it. On C5/C6 the software backend
requires LP initialization before HP initialization. This mode can coexist
with the shared-slot polled calls, but **do not call**
`LPMailboxEnableNotifications()` in the same image: the old P4 doorbell and
the IDF driver both own the hardware mailbox interrupts. Both APIs reject
enabling the conflicting mode. A 16-message queue adds LP memory use; the
combined C5/C6 async UART example builds with only 84 bytes of default
stack headroom. Its `pre.bmk` reserves 8 KiB for these builds.

The [P4 hardware example](../../BlitzMax-bcc2/mod/esp32.mod/examples/ulp_async_mailbox_irq/README.md)
received the HP command through an LP async callback, returned a reply
through an HP async callback, and observed a UART receive interrupt on the
GPIO5-to-GPIO4 loopback on 1 December 2026.
The [confirmed mailbox example](../../BlitzMax-bcc2/mod/esp32.mod/examples/ulp_async_mailbox_confirmed/README.md)
delivered 32 messages on P4, C5 and C6 hardware and deinitialized and
reinitialized both endpoints between two rounds. Each LP receive remained
armed for 16 messages. On C5/C6, the LP PMU interrupt routes to ESP-IDF's
software mailbox handler; it is masked during the handler and rearmed from
foreground code after the callback is drained.

The shared synchronization state is initialized by LP image loading.
Do not reload the LP image while its previous execution is active.
The example demonstrates both processors updating a shared counter and mirror.

## Further reading

- [LP build and implementation notes](esp32-lp-core.md)
- [LP syntax and API reference](esp32-lp-language.md)
- [Compiler profile tests](../tests/test_esp32ulp_profile.bmx)
- [LP module build enforcement tests](../tests/check_esp32ulp_modules.py)
