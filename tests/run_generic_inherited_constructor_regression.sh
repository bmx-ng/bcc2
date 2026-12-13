#!/bin/sh
set -eu

if test "$#" -ne 2
then
	echo "usage: $0 <bmk> <output-root>" >&2
	exit 1
fi

bmk_dir=$(CDPATH= cd -- "$(dirname -- "$1")" && pwd)
bmk="$bmk_dir/$(basename -- "$1")"
sdk_root=$(CDPATH= cd -- "$bmk_dir/.." && pwd)
output_root=$2
fixture_dir=$(CDPATH= cd -- "$(dirname -- "$0")/fixtures" && pwd)

test ! -e "$output_root"
mkdir -p "$output_root/source" "$output_root/module"
cp "$fixture_dir/generic_inherited_constructor_provider.bmx" "$output_root/source/generic_inherited_constructor_provider.bmx"
cp "$fixture_dir/generic_inherited_constructor_app.bmx" "$output_root/source/app.bmx"

module_root="$sdk_root/mod/bcc2constructorregression.mod"
mkdir "$module_root"
trap 'rm -rf "$module_root"' 0
trap 'exit 1' HUP INT TERM
mkdir "$module_root/provider.mod"
sed '1a\
Module Bcc2ConstructorRegression.Provider
' "$fixture_dir/generic_inherited_constructor_provider.bmx" > "$module_root/provider.mod/provider.bmx"
sed 's/Import "generic_inherited_constructor_provider.bmx"/Import Bcc2ConstructorRegression.Provider/' \
	"$fixture_dir/generic_inherited_constructor_app.bmx" > "$output_root/module/app.bmx"

for mode in debug release; do
	if test "$mode" = release; then set -- -r; else set --; fi
	for boundary in source module; do
		application="$output_root/$boundary/app-$mode"
		log="$application.log"
		if ! "$bmk" makeapp -a -bcc2 "$@" -o "$application" "$output_root/$boundary/app.bmx" > "$log" 2>&1; then
			echo "$boundary $mode generic inherited-constructor regression failed to compile; log: $log" >&2
			exit 1
		fi
		executable=$application
		test ! -f "$application.exe" || executable="$application.exe"
		result=$("$executable" | tail -n 1 | tr -d '\r')
		if test "$result" != "generic-inherited-constructor-ok"; then
			echo "$boundary $mode generic inherited-constructor regression produced '$result'; retained under $output_root" >&2
			exit 1
		fi
	done
done

echo "bcc2 generic inherited-constructor regression passed"
