#!/bin/sh
set -eu

if [ "$#" -ne 2 ] && { [ "$#" -ne 3 ] || [ "$3" != "--default-threading-only" ]; }; then
	echo "usage: $0 <bmk> <output-root> [--default-threading-only]" >&2
	exit 1
fi

bmk_path=$1
output_root=$2
fixture_dir=$(CDPATH= cd -- "$(dirname -- "$0")/fixtures" && pwd)

mkdir -p "$output_root"

build_and_run()
{
	case_name=$1
	source_name=$2
	expected=$3
	shift 3
	application="$output_root/$case_name"
	build_log="$application.build.log"
	if ! "$bmk_path" makeapp -a -bcc2 -t console "$@" -o "$application" "$fixture_dir/$source_name" >"$build_log" 2>&1; then
		cat "$build_log"
		exit 1
	fi
	cat "$build_log"
	if grep -q 'warning: comparison of distinct pointer types' "$build_log"; then
		echo "$case_name emitted an incompatible pointer comparison" >&2
		exit 1
	fi
	# Older GCC and Clang can link a prototype-scoped struct tag despite
	# treating the interface slot and its call helper as different types.
	if grep -E 'warning:.*bmx_gen_.*(will not be visible|declared inside parameter list)|warning:.*incompatible pointer type.*bmx_gen_' "$build_log"; then
		echo "$case_name emitted incompatible generic declarations" >&2
		exit 1
	fi
	executable=$application
	if test -f "$application.exe"
	then
		executable="$application.exe"
	fi
	result=$("$executable" | tail -n 1 | tr -d '\r')
	if test "$result" != "$expected"
	then
		echo "$case_name produced '$result', expected '$expected'" >&2
		exit 1
	fi
}

run_configuration()
{
	configuration=$1
	shift
	build_and_run "composition-$configuration" compiler_generic_composition_matrix_runtime.bmx generic-composition-matrix-runtime-ok "$@"
	build_and_run "method-imported-base-$configuration" compiler_generic_method_imported_base_runtime.bmx generic-method-imported-base-ok "$@"
	build_and_run "boundary-$configuration" compiler_generic_boundary_stress_runtime.bmx generic-boundary-stress-ok "$@"
	build_and_run "statements-$configuration" generic_statement_boundaries.bmx "bcc2 generic statement boundaries ok" "$@"
	build_and_run "lifecycle-$configuration" generic_lifecycle_boundaries.bmx "bcc2 generic lifecycle boundaries ok" "$@"
	build_and_run "initialization-$configuration" generic_initialization_ordering.bmx "bcc2 generic initialization ordering ok" "$@"
	build_and_run "threaded-global-$configuration" generic_threaded_global_runtime.bmx "bcc2 generic ThreadedGlobal runtime ok" "$@"
	build_and_run "string-operations-$configuration" compiler_generic_string_operations_runtime.bmx "root|tail|2|114|alue|1|42" "$@"
	build_and_run "struct-new-$configuration" compiler_generic_new_struct_runtime.bmx generic-struct-new-ok "$@"
	build_and_run "struct-comparison-$configuration" compiler_struct_comparison_runtime.bmx struct-comparison-ok "$@"
	build_and_run "interface-class-$configuration" compiler_generic_interface_class_runtime.bmx generic-interface-class-ok "$@"
	build_and_run "array-methods-$configuration" compiler_generic_array_methods_runtime.bmx "alpha|charlie|1|3|3|1|3" "$@"
	build_and_run "pointer-index-$configuration" compiler_generic_pointer_index_runtime.bmx generic-pointer-index-ok "$@"
	build_and_run "linkedlist-$configuration" linkedlist_pilot.bmx "linkedlist-pilot-ok" "$@"
}

# Modern NG bmk builds are threaded by default. `-single` selects a single
# application source root; it does not disable runtime threading. Keep default
# and explicit `-h` rows to verify their equivalence while debug/release retain
# distinct canonical configurations.
run_configuration debug-default -single
run_configuration release-default -single -r
if [ "${3:-}" != "--default-threading-only" ]; then
	run_configuration debug-explicit-threaded -single -h
	run_configuration release-explicit-threaded -single -h -r
fi

"$(dirname -- "$0")/run_imported_interface_abi_regression.sh" "$bmk_path" "$output_root/imported-interface-abi"
"$(dirname -- "$0")/run_generic_shadowed_field_regression.sh" "$bmk_path" "$output_root/shadowed-field"

echo "bcc2 generic production matrix passed: $(uname -s) $(uname -m)"
