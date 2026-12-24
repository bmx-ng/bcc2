# bcc2

`bcc2` is the next-generation BlitzMax NG compiler. The repository also
contains `bls`, the BlitzMax language server used by editor integrations.

The installed compiler executable remains named `bcc` so that it works with
`bmk2` and the established BlitzMax SDK layout.

## Repository layout

```text
compiler/  Compiler command-line application and persistent build engine
lsp/       Language-server command-line application
tests/     Compiler, language-model, LSP, and runtime regression tests
examples/  Small programs demonstrating bcc2 language features
```

The compiler and language server use the `BlitzMax.Compiler`,
`BlitzMax.Language`, and `BlitzMax.LSP` modules from the matching
`blitzmax.mod` source tree.

## Building

A matching bmk2 and BlitzMax NG SDK are required. From this repository, build
the release executables with:

```sh
/path/to/bmk makeapp -a -r -h -o /path/to/sdk/bin/bcc compiler/bcc.bmx
/path/to/bmk makeapp -a -r -h -o /path/to/sdk/bin/bls lsp/bls.bmx
```

Verify the compiler installation with:

```sh
/path/to/sdk/bin/bcc --version
```

The compiler reports release version `1.06`. Build-manager compatibility is
defined by the matched bmk2/compiler protocol and generated-artifact formats,
so bcc2 and bmk2 should be installed and updated together.

## Language support

bcc2 preserves ordinary BlitzMax NG source compatibility while adding the new
compiler architecture and language work developed for this toolchain,
including generic Types and routines, Closures, resumable `Yield` generators,
sequence optimisations, EachIn deconstruction, and arbitrary-depth module
namespaces.

The compiler pipeline keeps semantic analysis, typed intermediate
representation, and native code generation as separate stages. The language
server shares the parser and semantic model with the compiler rather than
maintaining an independent interpretation of the language.

As with production bcc, a source file without an explicit `Strict` or
`SuperStrict` declaration defaults to `SuperStrict`. Pass `-nas` to bmk2 (or
`-nas`/`--no-auto-superstrict` to bcc2 directly) to use `Strict` for such files.
An explicit source-mode declaration always takes precedence. BLS uses the same
default; workspaces built with `-nas` can set `noAutoSuperStrict: true` in their
language-server configuration.

### Numeric generic constraints

Use a capability clause after the type parameter list, for example
`Struct SVec2<T> Where T Is Floating`. The three built-in capabilities are:

| Capability | Admitted scalar types | Available operations |
| --- | --- | --- |
| `Numeric` | Integral and floating types | Arithmetic and comparisons |
| `Integral` | Integer types | Numeric operations, remainder, shifts, and bitwise operations |
| `Floating` | `Float` and `Double` | Numeric operations and floating conversions |

An `Integral` or `Floating` parameter also satisfies `Numeric`. A `Floating`
parameter converts implicitly to `Double`, and a `Float` value converts
implicitly to a `Floating` parameter. Assignments and returns may narrow a
`Double` value to a `Floating` parameter, following ordinary `Double` to
`Float` behavior. A typed `Double` passed as an ordinary argument requires an
explicit `T(value)` cast; a fitting numeric literal can be passed directly.
For `Numeric` alone, use explicit casts for conversions between `T` and
`Double`, since `T` could be an integer type.

## Tests

Focused tests are ordinary BlitzMax applications. For example:

```sh
/path/to/bmk makeapp -a -r -h -o /tmp/test_compiler_ir tests/test_compiler_ir.bmx
/tmp/test_compiler_ir
```

The `tests/run_*.sh` scripts provide runtime, module-boundary, incremental-build,
debugger, and generated-matrix coverage. They accept explicit SDK, compiler,
build-manager, and output paths according to the needs of each test so that
validation can run without modifying a production SDK.

The embedded generic C syntax check compiles release application and
specialization units for managed Functions, Struct String literals, and ordinary calls:

```sh
tests/run_embedded_generic_c_syntax_regression.sh /path/to/bcc /path/to/sdk /tmp/embedded-generic-c
```

Use a fresh output directory for each run so old generated units cannot affect the check.

The numeric generic constraint matrix checks every admitted scalar type and
supported operator across local and imported generic specializations, plus
literal, typed-value, argument, assignment, return, and explicit-cast cases.
Run its compiler, native-runtime, and real-module checks together with:

```sh
tests/run_numeric_generic_constraint_matrix_regression.sh /path/to/bmk /tmp/numeric-constraint-matrix
```

### Compiler CI

Run the same desktop checks used in CI with a private SDK containing the
candidate `bin/bcc` and `bin/bmk`. Give each run a new output directory.

```sh
python3 tests/run_tests.py /path/to/BlitzMax /tmp/bcc2-desktop-results
```

The desktop suite builds the compiler and LSP test programs and runs the
desktop, generic, closure, protocol, and incremental build checks, along with
targeted numeric, reflection, and ORM regressions. Both suites also run
standalone `blitzmax.mod/*/tests/test_*.bmx` programs, including the formatter.
The locale regression builds `bmxlocale` from source and runs the four locale
tests with freshly compiled catalogues in the output directory. To run it alone,
use `tests/run_locale_regression.sh /path/to/BlitzMax/bin/bmk /tmp/locale-results`.

The runner prints a summary
and writes one log per check. Use `--suite full` to include the other shell
regressions and the explicit-threading rows of the generic production matrix.
The full suite reports checks that need a different host,
`--reference-sdk` for legacy comparisons, or `--esp32` for ESP-IDF checks.
Run sequentially within each SDK because some tests create temporary modules
or change SDK configuration.

On Linux x64, bootstrap the SDK with the same checksum-pinned release as CI.

```sh
tests/bootstrap_linux_ci.sh /tmp/bcc2-sdk ../blitzmax.mod ../bmk2
mkdir /tmp/bcc2-sdk/BlitzMax/mod/ecs.mod
git -C ../ecs.mod archive HEAD | tar -xf - -C /tmp/bcc2-sdk/BlitzMax/mod/ecs.mod
python3 tests/run_tests.py /tmp/bcc2-sdk/BlitzMax /tmp/bcc2-desktop-results
```

The bootstrap uses the committed `blitzmax.mod` revision from the supplied
checkout and builds bcc2 and bmk2 before replacing the release binaries. It
then rebuilds bcc2 with the new pair. Before running the LSP tests, copy
`ecs.mod` into the SDK's `mod` directory. The workflow uses the pinned ECS
checkout in `.github/workflows/compiler-ci-linux.yml`. Set `BCC2_CI_SEED_ARCHIVE` to use an
already downloaded copy of the same archive.

The reusable workflow lives in this repo. The `blitzmax.mod` caller needs that
workflow on bcc2's `master` branch, so merge the bcc2 CI changes first. Both
callers run on pull requests and on pushes to `master`. Pull request runs test
GitHub's proposed merge, including when a contributor pushes to the PR branch.
Both callers default to `master` for the companion repository. Use manual
dispatch to choose a companion ref when testing paired changes. The Tuesday run
and manual full runs also provision a separate legacy SDK for differential checks.
