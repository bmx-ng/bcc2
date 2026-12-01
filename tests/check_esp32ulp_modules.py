#!/usr/bin/env python3
"""Exercise bmk's LP module discovery and early rejection, without flashing.

Usage: python3 tests/check_esp32ulp_modules.py /path/to/BlitzMax/bin/bmk
Use the usual ESP32_BCC and ESP-IDF environment for this bmk installation.
The temporary module namespace is removed on exit.
"""

import os
from pathlib import Path
import subprocess
import sys
import tempfile


def main():
    bmk = Path(sys.argv[1]).resolve()
    sdk = bmk.parent.parent
    with tempfile.TemporaryDirectory(prefix="lptest", suffix=".mod", dir=sdk / "mod") as namespace, \
            tempfile.TemporaryDirectory(prefix="lp-module-tests-") as work:
        namespace = Path(namespace)
        work = Path(work)
        name = namespace.name.removesuffix(".mod")

        def module(ident, body, compatible=True):
            directory = namespace / (ident + ".mod")
            directory.mkdir()
            source = directory / (ident + ".bmx")
            header = f'SuperStrict\nModule {name}.{ident}\n'
            if compatible:
                header += 'ModuleInfo "LPCompatible: 1"\n'
            source.write_text(header + body + "\n")
            return directory

        module("unmarked", "Function Value:Int()\nReturn 1\nEnd Function", False)
        module("managed", "Type TManaged\nEnd Type")
        module("recursive", "Function Count:Int(n:Int)\nReturn Count(n - 1)\nEnd Function")
        module("first", f"Import {name}.second")
        module("second", f"Import {name}.first")
        conditional = module("conditional", '?esp32ulp\nInclude "dependency.bmx"\n?')
        (conditional / "dependency.bmx").write_text(f"Import {name}.unmarked\n")
        module("native", 'Import "native.c"')

        hp = work / "main.bmx"
        hp.write_text("SuperStrict\n")
        cases = [
            ("opt-in", f"Import {name}.unmarked", "LP Core module must declare ModuleInfo"),
            ("runtime", "Import BRL.StandardIO", "LP Core module must declare ModuleInfo"),
            ("managed", f"Import {name}.managed", "BMXC2110"),
            ("recursion", f"Import {name}.recursive", "BMXC2110"),
            ("cycle", f"Import {name}.first", "Circular LP Core module dependency"),
            ("conditional-include", f"Import {name}.conditional", f"{name}.unmarked"),
            ("native-import", f"Import {name}.native", "not Framework or quoted Import"),
        ]
        for case, body, expected in cases:
            lp = work / (case + ".bmx")
            lp.write_text("SuperStrict\n" + body + "\n")
            output = work / case
            result = subprocess.run(
                [str(bmk), "makeapp", "-r", "-l", "esp32", "-board",
                 os.environ.get("LP_TEST_BOARD", "waveshare_esp32_p4_nano"),
                 "-ulp-source", str(lp), "-o", str(output), str(hp)],
                stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                text=True, timeout=90,
            )
            assert result.returncode != 0, (case, result.stdout)
            assert expected.lower() in result.stdout.lower(), (case, result.stdout)
            assert not output.with_suffix(".bin").exists(), case
            print(f"PASS: {case}")

        adc_lp = work / "adc.bmx"
        adc_lp.write_text("SuperStrict\nImport Embedded.Hardware.ADC\n")
        for board in ("esp32c6_n16", "xiao_esp32c5"):
            output = work / ("adc-" + board)
            result = subprocess.run(
                [str(bmk), "makeapp", "-r", "-l", "esp32", "-board", board,
                 "-ulp-source", str(adc_lp), "-o", str(output), str(hp)],
                stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                text=True, timeout=90,
            )
            assert result.returncode != 0, (board, result.stdout)
            assert "LP ADC is currently supported only on ESP32-P4" in result.stdout, (board, result.stdout)
            assert not output.with_suffix(".bin").exists(), board
            print(f"PASS: unsupported LP ADC on {board}")

        spi_lp = work / "spi.bmx"
        spi_lp.write_text("SuperStrict\nImport Embedded.Hardware.SPI\n")
        for board in ("esp32c6_n16", "xiao_esp32c5"):
            output = work / ("spi-" + board)
            result = subprocess.run(
                [str(bmk), "makeapp", "-r", "-l", "esp32", "-board", board,
                 "-ulp-source", str(spi_lp), "-o", str(output), str(hp)],
                stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                text=True, timeout=90,
            )
            assert result.returncode != 0, (board, result.stdout)
            assert "LP SPI is currently supported only on ESP32-P4" in result.stdout, (board, result.stdout)
            assert not output.with_suffix(".bin").exists(), board
            print(f"PASS: unsupported LP SPI on {board}")

        # LP reservations use their own 512-byte minimum, not Pico heap sizing.
        (work / "pre.bmk").write_text("setoption esp32.lp.ram 511\n")
        lp = work / "ram-limit.bmx"
        lp.write_text("SuperStrict\n")
        output = work / "ram-limit"
        result = subprocess.run(
            [str(bmk), "makeapp", "-r", "-l", "esp32", "-board", "esp32c6_n16",
             "-ulp-source", str(lp), "-o", str(output), str(hp)],
            stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
            text=True, timeout=90,
        )
        assert result.returncode != 0, result.stdout
        assert "ESP32 LP RAM reservation must be" in result.stdout, result.stdout
        assert "Pico heap" not in result.stdout, result.stdout
        assert not output.with_suffix(".bin").exists()
        print("PASS: LP RAM reservation validation")

    print("ESP32 LP module build rejection tests passed")


if __name__ == "__main__":
    main()
