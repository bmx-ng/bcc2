#!/bin/sh
set -eu

if [ "$#" -ne 2 ]; then
    echo "usage: $0 <sdk/bin/bmk> <output-root>" >&2
    exit 2
fi

sdk=$(CDPATH= cd -- "$(dirname -- "$1")/.." && pwd)
bmk="$sdk/bin/$(basename -- "$1")"
modules="$sdk/mod/blitzmax.mod"
locale="$modules/locale.mod"
fixtures="$locale/tests/fixtures"
mkdir -p "$2"
out=$(CDPATH= cd -- "$2" && pwd)
export BMXPATH="$sdk" BMX_LOCALE=en
unset BMX_LOCALE_PATH

build() {
    "$bmk" makeapp -bcc2 -single -r -h -source-root "$locale" -o "$out/$1" "$locale/$2.bmx"
}

build bmxlocale tools/bmxlocale
tool="$out/bmxlocale"
mkdir -p "$out/sdk" "$out/regional/de-de" "$out/base/de" "$out/empty"

# Test the real translations and the regional precedence fixture without
# relying on or changing any installed SDK catalogues.
for pair in language:language compiler:bcc lsp:bls; do
    sources="$modules/${pair%:*}.mod/locales"
    domain=${pair#*:}
    "$tool" compile "$sources/en/$domain.bmxloc.toml" "$sources/de/$domain.bmxloc.toml" "$out/$domain.bmxcat"
done
"$tool" install "$out/sdk" "$out/language.bmxcat" "$out/bcc.bmxcat" "$out/bls.bmxcat"
"$tool" compile "$fixtures/toolchain_language_en.bmxloc.toml" "$fixtures/toolchain_language_de_de.bmxloc.toml" "$out/regional/de-de/language.bmxcat"
"$tool" compile "$fixtures/toolchain_language_en.bmxloc.toml" "$fixtures/toolchain_language_de.bmxloc.toml" "$out/base/de/language.bmxcat"

run_test() {
    name=$1
    shift
    echo "Running BlitzMax.Locale $name"
    build "$name" "tests/$name"
    "$out/$name" "$@"
}

run_test plural_fallback
run_test vertical_slice "$out/language.bmxcat"
run_test compiler_vertical_slice "$out/bcc.bmxcat"
run_test toolchain_loading "$out/sdk" "$out/regional" "$out/base" "$out/empty"
