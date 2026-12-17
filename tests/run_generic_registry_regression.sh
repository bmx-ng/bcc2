#!/bin/sh
set -eu

if [ "$#" -ne 2 ]; then
	echo "usage: $0 <bmk> <output-root>" >&2
	exit 2
fi

bmk_dir=$(CDPATH= cd -- "$(dirname -- "$1")" && pwd)
bmk="$bmk_dir/$(basename -- "$1")"
fixture_dir=$(CDPATH= cd -- "$(dirname -- "$0")/fixtures" && pwd)
output_root=$2
module_root="$bmk_dir/../mod/bcc2registryregression.mod"
mkdir "$module_root"
trap 'rm -rf "$module_root"' 0
trap 'exit 1' HUP INT TERM
mkdir -p "$module_root/provider.mod" "$output_root/source" "$output_root/module"

provider="$fixture_dir/generic_registry_provider.bmx"
consumer="$fixture_dir/generic_registry_app.bmx"
cp "$provider" "$output_root/source/generic_registry_provider.bmx"
cp "$consumer" "$output_root/source/app.bmx"
cp "$provider" "$module_root/provider.mod/registry_impl.bmx"
printf 'SuperStrict\nModule Bcc2RegistryRegression.Provider\nImport "registry_impl.bmx"\n' > "$module_root/provider.mod/provider.bmx"
sed 's/Import "generic_registry_provider.bmx"/Import Bcc2RegistryRegression.Provider/' "$consumer" > "$output_root/module/app.bmx"

for mode in debug release; do
	if [ "$mode" = release ]; then set -- -r; else set --; fi
	for boundary in source module; do
		app="$output_root/$boundary/app-$mode"
		"$bmk" makeapp -bcc2 "$@" -o "$app" "$output_root/$boundary/app.bmx"
		test ! -f "$app.exe" || app="$app.exe"
		test "$("$app" | tr -d '\r\n')" = "generic registry passed"
	done
done

# The transported implementation template must not become a language declaration.
cat > "$output_root/source/private_access.bmx" <<'SOURCE'
SuperStrict
Framework BRL.StandardIO
Import "generic_registry_provider.bmx"
Local illegal:TTypedEntry<Int> = New TTypedEntry<Int>
SOURCE
if "$bmk" makeapp -bcc2 -r -o "$output_root/source/private_access" "$output_root/source/private_access.bmx" > "$output_root/private_access.log" 2>&1; then
	echo "an importing source could name the private generic type" >&2
	exit 1
fi
grep -Eq 'error .*TTypedEntry' "$output_root/private_access.log"

echo "bcc2 generic registry regression passed"
