#!/bin/sh
set -eu

bmk=$1
output_root=$2
fixture_dir=$(CDPATH= cd -- "$(dirname -- "$0")/fixtures" && pwd)
application="$output_root/application-quoted-generic"

mkdir -p "$output_root"
source_dir=$(mktemp -d "$output_root/source.XXXXXX")
cp "$fixture_dir/compiler_application_quoted_generic_main.bmx" "$fixture_dir/compiler_application_quoted_generic_types.bmx" "$fixture_dir/compiler_application_included_generic_main.bmx" "$source_dir/"
cp "$fixture_dir/compiler_generic_array_field_main.bmx" "$fixture_dir/compiler_generic_array_field_stores.bmx" "$source_dir/"
cp -R "$fixture_dir/quoted_generic_include" "$source_dir/"
fixture_dir=$source_dir
"$bmk" makeapp -a -bcc2 -single -r -o "$application" "$fixture_dir/compiler_application_quoted_generic_main.bmx"

executable=$application
if test -x "$application.exe"
then
	executable="$application.exe"
fi

result=$("$executable" | tail -n 1 | tr -d '\r')
test "$result" = "application-quoted-generic-ok"

included_application="$output_root/application-included-generic"
"$bmk" makeapp -bcc2 -single -r -o "$included_application" "$fixture_dir/compiler_application_included_generic_main.bmx"
if test -x "$included_application.exe"
then
	included_application="$included_application.exe"
fi
included_result=$("$included_application" | tail -n 1 | tr -d '\r')
test "$included_result" = "application-included-generic-ok"

generic_unit=$(find "$fixture_dir/.bmx/.generics" -name '*.c' -type f -exec grep -l '#include <\.bmx/compiler_application_quoted_generic_types\.bmx\.' {} \; | head -n 1)
test -n "$generic_unit"
if find "$fixture_dir/.bmx/.generics" -name '*.c' -type f -exec grep -l '^#include <quoted_generic_include/\.bmx/' {} \; | grep -q .
then
	echo "included generic declaration used a header for an Include fragment" >&2
	exit 1
fi
if grep -q '#include <application\.mod/' "$generic_unit"
then
	echo "quoted-source generic unit used a synthetic module header" >&2
	exit 1
fi
if find "$fixture_dir/.bmx/.generics" -name '*.c' -type f -exec grep -l '#include <\.bmx/compiler_application_quoted_generic_types\.bmx\.' {} \; | xargs grep -q '^struct application_compiler_application_quoted_generic_main_TQuotedEntity_obj {'
then
	echo "quoted-source generic Method unit redefined its header-owned ordinary Type" >&2
	exit 1
fi
if find "$fixture_dir/.bmx/.generics" -name '*.c' -type f -exec grep -l '#include <\.bmx/compiler_application_quoted_generic_types\.bmx\.' {} \; | xargs grep -q '^struct application_compiler_application_quoted_generic_main_SQuotedGenericOwner {'
then
	echo "quoted-source generic Method unit redefined its header-owned ordinary Struct" >&2
	exit 1
fi

# Exercise the same declarations and assertions with and without a quoted Import.
awk -v declarations="$source_dir/compiler_generic_array_field_stores.bmx" '
	/^Import "compiler_generic_array_field_stores.bmx"[[:space:]]*$/ {
		while ((getline line < declarations) > 0) print line
		close(declarations)
		next
	}
	{ print }
' "$source_dir/compiler_generic_array_field_main.bmx" > "$source_dir/compiler_generic_array_field_local.bmx"

for source in compiler_generic_array_field_local compiler_generic_array_field_main
do
	for mode in -r -d
	do
		executable="$output_root/$source$mode"
		"$bmk" makeapp -bcc2 -single "$mode" -o "$executable" "$source_dir/$source.bmx"
		if test -x "$executable.exe"
		then
			executable="$executable.exe"
		fi
		result=$("$executable" | tail -n 1 | tr -d '\r')
		if test "$result" != "generic-array-fields-ok"
		then
			echo "$source $mode produced '$result', expected 'generic-array-fields-ok'" >&2
			exit 1
		fi
	done
done

echo "bcc2 application quoted-source generic regression passed"
