#!/bin/sh
set -eu

if [ "$#" -ne 2 ]; then
	echo "usage: $0 <bmk> <output-root>" >&2
	exit 1
fi

bmk=$1
output_root=$2
fixture_dir=$(CDPATH= cd -- "$(dirname -- "$0")/fixtures" && pwd)
mkdir -p "$output_root"

build_and_run()
{
	application="$output_root/$1"
	source="$fixture_dir/$2"
	expected=$3
	shift 3
	"$bmk" makeapp -bcc2 -single -a "$@" -o "$application" "$source"
	executable=$application
	test ! -f "$application.exe" || executable="$application.exe"
	result=$("$executable" | tail -n 1 | tr -d '\r')
	if test "$result" != "$expected"; then
		echo "$application produced '$result', expected '$expected'" >&2
		exit 1
	fi
}

build_and_run compiler-managed-value-assertions compiler_managed_value_assertions_runtime.bmx managed-value-assertions-ok
echo "bcc2 managed-value debug assertions runtime regression passed"

build_and_run local-initialization-debug compiler_debug_local_initialization_runtime.bmx debug-local-initialization-ok
build_and_run local-initialization-release compiler_debug_local_initialization_runtime.bmx debug-local-initialization-ok -r
echo "bcc2 local initialization runtime regression passed in debug and release"
