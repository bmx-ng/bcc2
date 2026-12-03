#!/bin/sh
set -eu

if test "$#" -ne 2
then
	echo "usage: $0 <bmk> <output-root>" >&2
	exit 1
fi

bmk=$1
output_root=$2
fixture_dir=$(CDPATH= cd -- "$(dirname -- "$0")/fixtures" && pwd)
mkdir -p "$output_root"

run_fixture()
{
	fixture=$1
	expected=$2
	mode=$3
	shift 3
	cp "$fixture_dir/$fixture.bmx" "$output_root/$fixture.bmx"
	application="$output_root/$fixture-$mode"
	"$bmk" makeapp -bcc2 "$@" -o "$application" "$output_root/$fixture.bmx"
	test ! -f "$application.exe" || application="$application.exe"
	output=$("$application")
	test "$(printf '%s' "$output" | tr -d '\r')" = "$expected"
}

run_fixture compiler_assignment_initialization_runtime assignment-initialization-ok debug
run_fixture compiler_assignment_initialization_runtime assignment-initialization-ok release -r
run_fixture compiler_class_metadata_runtime class-metadata-ok debug
run_fixture compiler_class_metadata_runtime class-metadata-ok release -r

echo "bcc2 ORM compiler regressions passed"
