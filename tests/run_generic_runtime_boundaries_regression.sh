#!/bin/sh
set -eu

bmk=$1
output_root=$2
fixture_dir=$(CDPATH= cd -- "$(dirname -- "$0")/fixtures" && pwd)
application="$output_root/generic-runtime-boundaries"

mkdir -p "$output_root"
"$bmk" makeapp -a -bcc2 -single -r -o "$application" "$fixture_dir/compiler_generic_runtime_boundaries.bmx"
"$application"

test "$(nm "$application" | grep -Ec ' [BbDdSs] _?bmx_gen_.*TThreadedBoundary_int_.*_global_current$')" -eq 1
test "$(nm "$application" | grep -Ec ' [BbDdSs] _?bmx_gen_.*TThreadedBoundary_string_.*_global_current$')" -eq 1
test "$(nm "$application" | grep -Ec ' T _?bmx_gen_.*TAbstractBoundary_Pick_string_[0-9a-f]{32}$')" -eq 1

assert_source="$output_root/compiler_generic_assert_runtime.bmx"
cp "$fixture_dir/compiler_generic_assert_runtime.bmx" "$assert_source"
for mode in -d -r
do
	assert_app="$output_root/generic-assert$mode"
	"$bmk" makeapp -bcc2 -single "$mode" -o "$assert_app" "$assert_source"
	if test -x "$assert_app.exe"; then assert_app="$assert_app.exe"; fi
	result=$("$assert_app" | tr -d '\r')
	test "$result" = "generic-assert-ok"
done

global_defs="compiler_generic_routine_global_defs.bmx"
global_source="compiler_generic_routine_global_runtime.bmx"
cp "$fixture_dir/$global_defs" "$fixture_dir/$global_source" "$output_root/"
awk -v defs="$fixture_dir/$global_defs" '
	/^Import "/ {
		while ((getline line < defs) > 0) {
			if (line != "SuperStrict") print line
		}
		close(defs)
		next
	}
	{ print }
' "$fixture_dir/$global_source" > "$output_root/compiler_generic_routine_global_same_file.bmx"

for mode in -d -r
do
	for source in "$output_root/$global_source" "$output_root/compiler_generic_routine_global_same_file.bmx"
	do
		global_app="${source%.bmx}$mode"
		"$bmk" makeapp -bcc2 -single "$mode" -o "$global_app" "$source"
		if test -x "$global_app.exe"; then global_app="$global_app.exe"; fi
		result=$("$global_app" | tr -d '\r')
		test "$result" = "generic-routine-global-ok"
	done
done
