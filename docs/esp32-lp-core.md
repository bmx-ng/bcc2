# ESP32 LP Core prototype

For practical examples and a BlitzMax-oriented introduction, see the
[LP programming guide](esp32-lp-programming-guide.md).

## Source and build convention

The main CPU program and LP Core program are separate ordinary `.bmx` files.
Build them together with:

```sh
bmk makeapp -r -l esp32 -board esp32c6_n16 \
  -ulp-source counter_lp.bmx -o ulp_counter main.bmx
```

`-l esp32` selects the main application target. `-ulp-source` selects the
freestanding LP program, which bmk compiles internally with bcc's `esp32ulp`
profile. That profile selects the LP ABI, 32-bit RISC-V C output, no implicit
runtime, and the `?esp32ulp`, `?esp32lp`, `?esp32`, `?embedded`, `?riscv32`,
and `?ptr32` conditional symbols. Adding a conditional symbol alone does not
change the ABI. bmk passes the generated LP C to ESP-IDF's separate LP image
build, embeds its binary in the ESP32 firmware, and reports the LP ELF's
section sizes, static footprint including alignment, and stack headroom. The
build rejects an image whose static data reaches the stack top before copying
the firmware to the requested output or flashing it. Positive headroom only
measures available space. The LP program's C entry point is its top-level statements.

`-ulp-source` is accepted only with `makeapp -l esp32` and an explicit C5, C6 or P4
board profile. It must name an existing `.bmx` file distinct from the main
source. ESP32-C5, ESP32-C6 and ESP32-P4 are hardware verified for the counter-and-wake
example. S31 requires individual memory and peripheral checks. S2/S3 ULP RISC-V is a
separate later backend; legacy FSM is outside this prototype.

## Freestanding module builds

The LP source uses normal module imports. A user module marks its LP support
with `ModuleInfo "LPCompatible: 1"`. bmk scans the active release LP source
and Include graph, rejects unmarked modules and cyclic imports, then builds
dependencies before importers. Each source is first checked by scalar C
emission, then its LP-specific interface is generated. All emitted LP units
are supplied to the ESP-IDF LP image build, never the HP image. The seven
existing LP API modules remain native-interface-only imports.

The scalar compiler emits module-named initialization routines rather than
a second main. Direct imported modules are initialized using the IR
dependency plan; guarded module initialization is dependency ordered.
Canonical imported module function symbols are accepted in addition to
the exact native ABI allowlist. Public mutable module globals are unavailable;
module-level private storage is distinct from the application's shared
memory.

The `ulp_modules` example imports `Embedded.Math.Filters` on both CPUs;
that module imports `Embedded.Math.Integer`. The P4 hardware test uses an
imported value Struct and a Var parameter, with the LP result published to
a shared application Global. The test reports `LP modules pass=1, main=800,
LP=800` after a deep-sleep reset. The final image reports a 1688-byte
static footprint and 2392 bytes of stack headroom. The LP ELF has no
undefined symbols or normal BlitzMax runtime symbol references. The C6
I²C regression example still builds with 316 bytes of stack headroom.
The compiler profile suite and bmk module, target, and LP RAM reservation
rejection checks pass.

## LP UART

LP UART reuses Embedded.Hardware.UART with the dedicated LP controller 0.
HP prepares it using LPPrepareUART before starting the image. Transfers
operate on caller-owned byte buffers with bounded timeout reads, FIFO
status, TX completion and error flags. The usual UART configuration
functions remain HP-only. The P4 Nano loopback uses its LP GPIO matrix
to route TX GPIO5 and RX GPIO4 rather than using GPIO14/15, which connect
to the onboard wireless companion. C5/C6 use fixed TX5/RX4.

P4 hardware loopback passed on 30 November 2026, including three consecutive
cold-start/deep-sleep/wake cycles. Initial tests found ASCII startup data
(including the LP entry address) in the RX FIFO despite successful transfers.
After HP has prepared UART, the P4 uses ESP-IDF's supported direct LP boot
option rather than executing the LP ROM boot path. This prevented startup
logging from polluting the application UART. RX is biased high and matrix
TX output is explicitly enabled. Ordinary non-UART LP starts retain their
previous boot path.

The final expanded test verified exact binary data, no initial or unexpected
RX bytes, empty and partial timeouts, recovery, a blocking read of a ready
byte, zero-length writes, invalid arguments, and no UART errors.
Static footprint/headroom: P4 2872/1208 bytes; C5 and C6 3380/700 bytes
(compile-only). The P4 LP ELF has no undefined symbols.

## LP ADC

The P4 LP ADC1 uses the existing Embedded.Hardware.ADC interface for raw
12-bit samples. HP prepares ADC1 channels with LPPrepareADC(pin) at 12 dB,
and publishes a prepared-channel mask after loading the LP binary. This
prevents unconfigured-pin reads and avoids allocating LP memory in builds
that do not import ADC. ADC2 is unsupported; bmk rejects C5/C6 LP ADC
imports, including transitive module imports. The native LP read uses the
ESP-IDF oneshot sequence with bounded polling and leaves the output Var
unchanged on failure. Native ABI validation now distinguishes value and
Var parameters. The HP ADC and internal RNG entropy source cannot use the
reserved ADC concurrently. The optional runtime ADC-backed entropy source
was observed to leave LP conversions timing out even after it was disabled;
LPPrepareADC rejects any boot on which that source has been used. Normal
random-number generation is unaffected. Ownership clears on HP reset.

P4 hardware validation measured 16 readings at a nominal 1650 mV divider.
The first test measured LP mean 1743, min/max 1742/1746, HP raw 1731
and HP calibrated voltage 1645 mV. LP static footprint is 1956 bytes,
with 2124 bytes of stack headroom and no undefined/runtime symbols.
Three final cold-start/deep-sleep cycles each returned an LP mean of
1743, with HP calibrated voltage 1640–1643 mV. The separate HP entropy
conflict example passed both active and previously-used rejection checks;
the divider example verifies the reverse conflict. The C6 I²C regression
build retains 316 bytes of headroom.

## LP SPI

The P4-only LP SPI master is exposed through Embedded.Hardware.SPI.
HP prepares four distinct LP GPIOs, clock mode, bit order and nominal
8-bit clock rate via LPPrepareSPI. Its hardware CS is disabled; CS is
an ordinary GPIO initially driven high, retaining portable SPI semantics.
bmk includes the LP SPI wrapper and HP-side configuration metadata only
if the LP dependency graph imports SPI. C5/C6 imports are rejected.

The native transfer adapter packs only valid caller bytes into hardware
FIFO words, splits larger transfers at 60 bytes, sets the actual bit
length for each segment, and copies only filled bytes back to the caller.
Both configuration and transaction-completion waits are bounded. The
wrapper deliberately avoids the SDK LP master transfer helper's word
accesses beyond odd-length caller buffers and its large transfer
chunking assumptions.

P4 Nano hardware testing passed during HP deep sleep for lengths 1, 3,
5, 59, 60, 61 and 123 bytes (312 bytes total), including misaligned
buffers, sentinels, repeated-byte reads, write-only and in-place
transfers and argument rejection. Loopback passed in modes 0, 1, 2 and 3
at requested rates 100 kHz, 250 kHz, 500 kHz and 1 MHz, respectively,
alternating MSB- and LSB-first. Reported nominal rates were 100000,
250000, 500000 and 972222 Hz; no independent clock measurement was made.
P4 footprint 3120 bytes and stack headroom 960 bytes. No undefined
symbols or managed runtime references. C5/C6 SPI rejection tests and
the existing C6 I²C build (316 bytes stack headroom) passed.

The optional P4 interrupt API uses a driver-owned LP SPI ISR. It only
acknowledges completion and records an event; foreground Poll or Wait copies
received bytes and starts subsequent 60-byte chunks. The blocking APIs keep
their existing polling implementation and reject concurrent use. A P4
GPIO5-to-GPIO4 loopback test passed a 123-byte, three-chunk interrupt transfer,
an interrupt-driven read and write, and five observed hardware interrupts.
The final example reserves 8192 bytes of LP RAM through `esp32.lp.ram` and
reports 3660 bytes static footprint with 4516 bytes of stack headroom. The
headroom check does not prove worst-case stack use. No undefined symbols were
reported. Wait can block indefinitely if SPI does not signal completion;
Poll enforces a per-chunk timeout when called.

## Foreground synchronization

ESP32.LP.Sync opts in to retained, zero-initialized shared synchronization
words. A two-participant Peterson lock with explicit RISC-V fences supports
bounded acquisition and a non-overwriting, single-slot software mailbox
in each direction. One foreground task per processor is required; nesting,
interrupt handlers, and nesting are outside this API. P4 can opt into the
hardware mailbox controller: shared slots still own the values, and one
mailbox register in each direction provides an interrupt doorbell. The LP
processor registers through ESP-IDF's mailbox interrupt hook; the main CPU
installs an interrupt and signals a FreeRTOS semaphore. The LP wait uses WFI
with interrupts masked around the empty check to preserve pending wakeups.
This reserves hardware mailbox entries 0 and 8 and their interrupts. The
separate `LPAsyncMailbox*` API uses ESP-IDF's `lp_core_mailbox` driver and
rejects use alongside P4 notification doorbells. IDF's async callback runs
in interrupt context and writes into a 16-word foreground queue; the public
BlitzMax read or callback dispatcher drains that queue. The LP callback
dispatcher uses a compiler-generated direct call to a single
`{lp_mailbox_callback}` Function. A P4 hardware test passed bidirectional
async callback delivery and a UART receive interrupt on 1 December 2026.
The confirmed-send API waits for peer mailbox acceptance with a bounded
timeout; a separate shared acknowledgement is needed for application
processing. A 32-message test passed on P4, C5 and C6, with a 16-message
receive per round and mailbox deinitialization and reinitialization on both
cores. The C5/C6 software mailbox routes its interrupt through the LP PMU
vector, masks that source while the IDF handler runs, and rearms from
foreground code to prevent recursive entry during its critical section.
The P4 notification example passed five immediate round trips with five
interrupts observed on each processor. After the async ownership guard was
added, the P4 notification regression still passed five round trips with
2216 bytes of reported stack headroom. The earlier polled example verified three consecutive cold boots,
each with 2000 successful protected increments and bidirectional messages.
Static footprint 1840 bytes, stack headroom 2240 bytes.

The P4 LP interrupt I²C path supports bounded writes and reads of up to
15 bytes. It recovered from two NACK address probes, then completed a wired
write and read against a C6 slave; the returned byte was `$5a`. P4 ADC1
completion and touch scan interrupts also ran on hardware. The GPIO2 touch
electrode produced finite baseline values and a roughly 500-unit rise during
finger contact. A 20-unit relative threshold produced active and inactive
interrupts on P4 hardware during a subsequent contact test.
The C5 and C6 LP I²C handlers each completed two NACK probes and recovered
between them using their chip-specific fixed pins.

## Language boundary

See the [LP language and API reference](esp32-lp-language.md) for the full
supported-syntax table, rejected features, and current GPIO/I²C surface.

The supported subset uses 8-, 16-, 32-, and 64-bit integer scalars, `Float`,
`Double`, and `Float64`, control
flow, functions, value structs, and `StaticArray` fixed-size storage. The compiler rejects
managed strings and arrays, objects, allocation, exceptions, closures,
indirect calls, recursion (including cycles between functions), external
globals, 128-bit numeric types, and native calls outside the
explicit LP allowlist. The LP unit cannot import the normal BlitzMax runtime.
The allowed surface includes delay/wake, portable GPIO and I²C calls,
P4 ADC and SPI, LP UART, interrupts, and synchronization. The LP I²C read
path was tested between two physical ESP32-C6 boards through deep sleep
and wake.

This is a prototype boundary, not a full static resource proof. Stack bounds
still need a whole-program audit. 64-bit integer division and floating-point
arithmetic use freestanding toolchain helpers; `^` and floating `Mod` link the
LP toolchain math library. The small power example builds for P4, C6 and C5
and passes on P4 hardware. Combining `pow` with the larger numeric example
exceeds its LP RAM reservation. The linked numeric example has no undefined symbols
or normal BlitzMax runtime symbols. Its P4 LP image was tested on hardware;
the example reserves 16,256 bytes of LP RAM and reports stack headroom.
A `StaticArray` of value structs was separately compiled with the LP RISC-V
toolchain and produced no undefined object symbols.

The example uses one 32-bit shared counter written by the LP Core and read by
the main CPU after wakeup. Both sources declare `Global counter:Int {lp_shared}`. The compiler emits
a stable typed linker binding and does not initialize the HP declaration. Shared state needs
an explicit fixed-width, aligned layout. A single writer and reader suffice
for this demonstration. Multi-writer state needs a synchronization protocol,
and managed pointers cannot cross this boundary.

## Verification on 25 November 2026

ESP-IDF 6.1 built the separate LP ELF and embedded image from the bmk command
above. Its allocated LP sections total 1434 bytes: `.vector.text` 128,
`.rtc_text` 282, `.text` 972, `.rodata` 24, `.data` 4, `.bss` 8, and
`.shared_mem` 16. The LP binary is 4096 bytes. The linked ELF has no
undefined symbols or normal BlitzMax runtime symbols. Its `_bss_end` is
`0x5000058c` and `__stack_top` is `0x50000ff0`, leaving 2660 bytes between
static data and the stack top; this is headroom, not a proved worst-case stack
bound. A connected
ESP32-C6-N16 rev 0.2 was flashed. The serial monitor showed the main CPU
starting the LP Core and entering deep sleep. With the ESP-IDF console switched
to UART0 and the board's USB-to-UART port connected, the monitor stayed open
through sleep and showed `rst:0x5 (SLEEP_WAKEUP)` followed by
`LP Core woke HP CPU; counter=3`. This verifies the separately built LP
program ran, incremented shared state, woke the main CPU, and made its result
visible there. On the direct USB-Serial/JTAG port, opening the port after sleep
can reset the HP CPU and clear its recorded wake cause; the example also checks
the LP-owned counter retained in RTC memory for that connection.

The [two-board I²C example](../../BlitzMax-bcc2/mod/esp32.mod/examples/ulp_i2c_two_c6/README.md)
used the N16 LP Core as master and a second C6's HP I²C controller as slave.
The tested 100 kHz bus had 10 kΩ pull-ups. The LP Core read `0x5A`, wrote
`0xA5`, and performed a combined write of `0x10` followed by a read of
`0x5A` through `Embedded.Hardware.I2C`. The N16 UART showed
`rst:0x5 (SLEEP_WAKEUP)` and successful counts for all three calls. The
slave logged both written bytes.

On 30 November 2026, the Waveshare ESP32-P4-NANO revision 3.1, with 16 MB
flash and 32 MB PSRAM, passed the counter-and-wake test via UART. The boot
log showed `rst:0x5 (PMU_SYS_PWR_DOWN_RESET)` and the application reported
`LP Core woke HP CPU; counter=3`. The LP static footprint was 1424 bytes
and stack headroom was 2656 bytes. A later P4-to-C6 test passed an
interrupt-driven I²C write and read, returning `$5a`; C5 and C6 each passed
I²C interrupt NACK and recovery probes. See the
[I²C interrupt example](../../BlitzMax-bcc2/mod/esp32.mod/examples/ulp_i2c_interrupt/README.md).

P4 LP touch interrupt setup uses the ESP-IDF 6.1 public touch driver for
controller and channel configuration, then disables the driver's HP interrupt
through its private `touch_sens_private.h` structure. The HP handler otherwise
clears the same status before the LP vector sees it. This isolated private
dependency passed P4 hardware tests but must be reviewed on an ESP-IDF update.

On 30 November 2026, three additional P4 Nano LP hardware examples passed:
periodic sleep with retained count=3, timer interrupt count=3, and GPIO5
self-triggered rising-edge interrupt count=3. All entered main-CPU deep
sleep and subsequently reported `PMU_SYS_PWR_DOWN_RESET` with the expected
shared result. The periodic, timer and GPIO interrupt examples also build
for C5 and C6. The earlier C6 combined GPIO/I²C example builds with 316
bytes of stack headroom.

The shared declaration profile also supports value Structs and StaticArrays
of Byte, Short, Int, UInt or nested value Structs. bmk compares declared
layouts before invoking ESP-IDF, while typed linker symbols provide a second
check. The P4 Nano hardware aggregate test on 30 November 2026 verified
every element and nested field after deep sleep.
