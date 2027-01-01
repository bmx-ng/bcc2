#!/usr/bin/env python3
"""Build and run bcc2 checks with a private, already bootstrapped SDK."""

import argparse
import os
from pathlib import Path
import platform
import shlex
import shutil
import signal
import subprocess
import sys

TESTS = Path(__file__).resolve().parent
DESKTOP = (
    "desktop_validation_matrix",
    "engine_protocol_regression",
    "locale_regression",
    "generic_production_matrix",
    "generic_object_override_regression",
    "closure_production_matrix",
    "generic_incremental_equivalence_regression",
    "generic_reflection_runtime_regression",
    "numeric_generic_constraint_matrix_regression",
    "orm_compiler_regressions",
)
MAC_ARM64 = {
    "core_lowering_runtime_regression",
    "exception_runtime_regression",
    "generic_struct_native_regression",
    "struct_element_initializer_abi_regression",
}
REFERENCE = {
    "generic_bcc_differential_regression",
    "managed_conversion_bcc_differential_regression",
}
COMPILER_AND_SDK = {
    "compiler_configuration_regression",
    "core_lowering_runtime_regression",
    "embedded_generic_c_syntax_regression",
    "engine_protocol_regression",
    "exception_runtime_regression",
    "generic_debug_scope_regression",
    "generic_dynamic_dispatch_regression",
    "struct_element_initializer_abi_regression",
}


def run_commands(label, commands, log, timeout, environment):
    print(f"RUN  {label}", flush=True)
    with log.open("wb") as output:
        for command in commands:
            output.write((shlex.join(map(str, command)) + "\n").encode())
            output.flush()
            try:
                with subprocess.Popen(command, cwd=TESTS.parent, env=environment, stdout=output,
                                      stderr=subprocess.STDOUT, start_new_session=True) as process:
                    try:
                        succeeded = process.wait(timeout=timeout) == 0
                    except subprocess.TimeoutExpired:
                        # Stop compiler and linker subprocesses along with the test.
                        try:
                            os.killpg(process.pid, signal.SIGKILL)
                        except ProcessLookupError:
                            pass
                        output.write(f"Timed out after {timeout} seconds.\n".encode())
                        succeeded = False
            except OSError as error:
                output.write(f"{error}\n".encode())
                succeeded = False
            if not succeeded:
                break
    if succeeded:
        print(f"PASS {label}", flush=True)
    else:
        print(f"FAIL {label} ({log})", flush=True)
        print("\n".join(log.read_text(errors="replace").splitlines()[-35:]), flush=True)
    return succeeded


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("sdk", type=Path, help="private SDK with the candidate bcc and bmk in bin/")
    parser.add_argument("output", type=Path, help="new directory for binaries and logs")
    parser.add_argument("--suite", choices=("desktop", "full"), default="desktop")
    parser.add_argument("--reference-sdk", type=Path, help="legacy SDK for differential tests")
    parser.add_argument("--esp32", action="store_true", help="include the ESP-IDF module checks in the full suite")
    options = parser.parse_args()

    sdk = options.sdk.resolve()
    output = options.output.resolve()
    bmk, bcc = (sdk / "bin" / tool for tool in ("bmk", "bcc"))
    for tool in (bmk, bcc):
        if not tool.is_file():
            parser.error(f"tool not found: {tool}")
    reference_bmk = None
    if options.reference_sdk:
        reference_bmk = options.reference_sdk.resolve() / "bin/bmk"
        if not reference_bmk.is_file() or reference_bmk == bmk:
            parser.error("the reference SDK must provide a separate bin/bmk")

    if output.exists():
        parser.error(f"output directory already exists: {output}")
    logs = output / "logs"
    logs.mkdir(parents=True)
    units = output / "units"
    units.mkdir()
    failures = []
    passed = 0
    skipped = 0

    # An inherited BMXPATH would make even the legacy reference bmk use the
    # candidate SDK. Only standalone unit applications need an explicit SDK.
    environment = os.environ.copy()
    environment.pop("BMXPATH", None)
    unit_environment = dict(environment, BMXPATH=str(sdk))

    def check(label, commands, timeout=900, unit=False):
        nonlocal passed
        if run_commands(label, commands, logs / f"{label}.log", timeout,
                        unit_environment if unit else environment):
            passed += 1
        else:
            failures.append(label)

    def skip(label, reason):
        nonlocal skipped
        skipped += 1
        print(f"SKIP {label} ({reason})", flush=True)

    unit_sources = sorted((*TESTS.glob("test_*.bmx"), *(TESTS / "lsp").glob("test_*.bmx")))
    # Standalone module tests follow the same convention as bcc2 units.
    # Tests needing catalogues or other fixtures use dedicated wrappers.
    modules = sdk / "mod" / "blitzmax.mod"
    module_sources = sorted(modules.glob("*.mod/tests/test_*.bmx"))
    for source in unit_sources + module_sources:
        label = source.stem
        if source in module_sources:
            label = f"blitzmax_{source.parent.parent.stem}_{label}"
        executable = units / label
        arguments = [executable]
        if label == "test_lsp_formatting":
            arguments.extend(sorted(path for path in (TESTS.parent / "examples").glob("*.bmx") if path.is_file()))
        check(label, [
            [bmk, "makeapp", "-bcc2", "-single", "-r", "-h", "-o", executable, source],
            arguments,
        ], timeout=300, unit=True)

    wrappers = {
        script.stem.removeprefix("run_"): script for script in TESTS.glob("run_*.sh")
    }
    selected = DESKTOP if options.suite == "desktop" else sorted(wrappers)
    for name in selected:
        if name in MAC_ARM64 and (platform.system(), platform.machine()) != ("Darwin", "arm64"):
            skip(name, "requires macOS arm64 runtime archives")
            continue
        if name == "gdb_source_mapping_regression" and (platform.system() != "Darwin" or not shutil.which("dwarfdump")):
            skip(name, "requires Apple dwarfdump")
            continue
        if name in REFERENCE and not reference_bmk:
            skip(name, "requires --reference-sdk")
            continue
        destination = output / name
        arguments = [bmk, destination]
        if name in COMPILER_AND_SDK:
            arguments = [bcc, sdk, destination]
        elif name in REFERENCE:
            arguments = [reference_bmk, bmk, destination]
        elif name == "embedded_multicore_interface_regression":
            arguments = [bcc, destination]
        elif name == "generic_specialization_c_regression":
            arguments = [sdk, destination]
        elif name == "generic_struct_native_regression":
            if "test_generic_specialization" in failures:
                skip(name, "generic specialization test executable failed to build or run")
                continue
            arguments = [units / "test_generic_specialization", sdk, destination]
        elif name == "generated_generic_seed_range":
            arguments += ["1338", "1339"]
        elif name == "generic_production_matrix" and options.suite == "desktop":
            arguments.append("--default-threading-only")
        elif name == "no_runtime_interface_regression":
            check(name, [["env", f"BCC2_TEST_COMPILER={bcc}", f"BCC2_TEST_SDK={sdk}",
                          "bash", wrappers[name]]])
            continue
        check(name, [["sh", wrappers[name], *arguments]], timeout=1800)

    if options.suite == "full":
        if options.esp32:
            check("esp32ulp_modules", [[sys.executable, TESTS / "check_esp32ulp_modules.py", bmk]])
        else:
            skip("esp32ulp_modules", "requires an ESP-IDF SDK and --esp32")

    print(f"Compiler checks: {passed} passed, {len(failures)} failed, {skipped} skipped.")
    if failures:
        print("Failed: " + ", ".join(failures))
    return int(bool(failures))


if __name__ == "__main__":
    sys.exit(main())
