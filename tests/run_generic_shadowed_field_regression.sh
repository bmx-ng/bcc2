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
fixture_dir=$(CDPATH= cd -- "$(dirname -- "$0")/fixtures" && pwd)
root=$2
module_root="$sdk_root/mod/bcc2shadowedfield.mod"
mkdir -p "$root"
mkdir "$root/local" "$root/source" "$root/module" "$module_root"
trap 'rm -rf "$module_root"' 0
trap 'exit 1' HUP INT TERM
mkdir "$module_root/base.mod" "$module_root/child.mod"
cp "$fixture_dir/generic_inherited_field_runtime.bmx" "$root/local/app.bmx"

for component in base child app
do
	cp "$fixture_dir/generic_shadowed_field_$component.bmx" "$root/source/$component.bmx"
done

sed '2a\
Module Bcc2ShadowedField.Base
' "$root/source/base.bmx" > "$module_root/base.mod/base.bmx"
sed -e '2a\
Module Bcc2ShadowedField.Child
' -e 's/Import "base.bmx"/Import Bcc2ShadowedField.Base/' "$root/source/child.bmx" > "$module_root/child.mod/child.bmx"
sed 's/Import "child.bmx"/Import Bcc2ShadowedField.Base\
Import Bcc2ShadowedField.Child/' "$root/source/app.bmx" > "$root/module/app.bmx"

for config in release debug
do
	build_option=-d
	if test "$config" = release; then build_option=-r; fi
	for boundary in local source module
	do
		app="$root/$boundary/shadowed-field-$config"
		"$bmk" makeapp -bcc2 -single "$build_option" -o "$app" "$root/$boundary/app.bmx"
		if test -f "$app.exe"; then app="$app.exe"; fi
		test "$("$app" | tr -d '\r')" = "shadowed-fields-ok"
	done
done

echo "bcc2 shadowed imported field getter regression passed"
