#!/bin/sh
set -eu

if [ "$#" -ne 2 ]; then
	echo "usage: $0 <bmk> <output-root>" >&2
	exit 2
fi

bmk_dir=$(CDPATH= cd -- "$(dirname -- "$1")" && pwd)
bmk_path="$bmk_dir/$(basename -- "$1")"
sdk_root=$(CDPATH= cd -- "$bmk_dir/.." && pwd)
fixture_dir=$(CDPATH= cd -- "$(dirname -- "$0")/fixtures" && pwd)

mkdir -p "$2"
output_root=$(CDPATH= cd -- "$2" && pwd)
module_root="$sdk_root/mod/bcc2objectslottest.mod"
module_dir="$module_root/provider.mod"
mkdir "$module_root"
trap 'rm -rf "$module_root"' EXIT
trap 'exit 1' HUP INT TERM
mkdir "$module_dir"

provider="$fixture_dir/generic_object_overrides_provider.bmx"
consumer="$fixture_dir/generic_object_overrides_consumer.bmx"
{
	printf 'SuperStrict\nModule Bcc2ObjectSlotTest.Provider\nImport BRL.Blitz\n\n'
	cat "$provider"
} > "$module_dir/provider.bmx"

mkdir -p "$output_root/same" "$output_root/source" "$output_root/module"
{
	printf 'SuperStrict\nFramework BRL.StandardIO\n\n'
	cat "$provider" "$consumer"
} > "$output_root/same/app.bmx"
{
	printf 'SuperStrict\nImport BRL.Blitz\n\n'
	cat "$provider"
} > "$output_root/source/provider.bmx"
{
	printf 'SuperStrict\nFramework BRL.StandardIO\nImport "provider.bmx"\n\n'
	cat "$consumer"
} > "$output_root/source/app.bmx"
{
	printf 'SuperStrict\nFramework BRL.StandardIO\nImport Bcc2ObjectSlotTest.Provider\n\n'
	cat "$consumer"
} > "$output_root/module/app.bmx"

for mode in debug release; do
	if [ "$mode" = release ]; then set -- -r; else set --; fi
	for boundary in same source module; do
		application="$output_root/$boundary/app-$mode"
		"$bmk_path" makeapp -bcc2 "$@" -o "$application" "$output_root/$boundary/app.bmx"
		test ! -f "$application.exe" || application="$application.exe"
		result=$("$application" | tr -d '\r\n')
		if [ "$result" != "generic Object overrides passed" ]; then
			echo "$boundary $mode failed: $result" >&2
			exit 1
		fi
	done
done

echo "generic Object override regression passed"
