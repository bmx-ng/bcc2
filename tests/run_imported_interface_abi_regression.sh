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
module_root="$sdk_root/mod/bcc2interfaceabi.mod"
box_dir="$module_root/box.mod"
owner_dir="$module_root/owner.mod"
constructor_dir="$module_root/constructor.mod"
constructor_child_dir="$module_root/constructorchild.mod"
private_function_dir="$module_root/privatefunction.mod"

test ! -e "$module_root"
mkdir -p "$box_dir" "$owner_dir" "$constructor_dir" "$constructor_child_dir" "$private_function_dir" "$output_root"

cleanup_module()
{
	rm -rf "$module_root"
}
trap cleanup_module 0 HUP INT TERM

cp "$fixture_dir/module_interface_abi_box.bmx" "$box_dir/box.bmx"
cp "$fixture_dir/module_interface_abi_owner.bmx" "$owner_dir/owner.bmx"
sed '/^SuperStrict$/a\
Module Bcc2InterfaceAbi.Constructor
' "$fixture_dir/compiler_generic_new_struct_provider.bmx" > "$constructor_dir/constructor.bmx"
sed -e '/^SuperStrict$/a\
Module Bcc2InterfaceAbi.ConstructorChild
' -e 's/^Import "compiler_generic_new_struct_provider\.bmx"$/Import Bcc2InterfaceAbi.Constructor/' \
	"$fixture_dir/compiler_generic_inherited_child.bmx" > "$constructor_child_dir/constructorchild.bmx"
constructor_source="$output_root/generic-new-struct-module.bmx"
sed -e 's/^Import "compiler_generic_new_struct_provider\.bmx"$/Import Bcc2InterfaceAbi.Constructor/' \
	-e 's/^Import "compiler_generic_inherited_child\.bmx"$/Import Bcc2InterfaceAbi.ConstructorChild/' \
	"$fixture_dir/compiler_generic_new_struct_runtime.bmx" > "$constructor_source"
sed '/^SuperStrict$/a\
Module Bcc2InterfaceAbi.PrivateFunction
' "$fixture_dir/compiler_private_type_function_base.bmx" > "$private_function_dir/privatefunction.bmx"
private_function_source="$output_root/private-type-function-module.bmx"
sed 's/^Import "compiler_private_type_function_base\.bmx"$/Import Bcc2InterfaceAbi.PrivateFunction/' \
	"$fixture_dir/compiler_private_type_function_app.bmx" > "$private_function_source"

check_output()
{
	executable=$1
	if test -f "$executable.exe"
	then
		executable="$executable.exe"
	fi
	result=$("$executable" | tail -n 1 | tr -d '\r')
	test "$result" = "$2"
}

for mode in debug release
do
	if test "$mode" = release
	then
		set -- -r
	else
		set --
	fi
	"$bmk" makemods -a -bcc2 "$@" Bcc2InterfaceAbi.Box
	"$bmk" makemods -a -bcc2 "$@" Bcc2InterfaceAbi.Owner
	"$bmk" makemods -a -bcc2 "$@" Bcc2InterfaceAbi.Constructor
	"$bmk" makemods -a -bcc2 "$@" Bcc2InterfaceAbi.ConstructorChild
	application="$output_root/imported-interface-abi-$mode"
	"$bmk" makeapp -a -bcc2 -single "$@" -o "$application" "$fixture_dir/compiler_imported_interface_abi_app.bmx"
	check_output "$application" imported-interface-abi-ok
	constructor_application="$output_root/generic-new-struct-module-$mode"
	"$bmk" makeapp -a -bcc2 "$@" -o "$constructor_application" "$constructor_source"
	check_output "$constructor_application" generic-struct-new-ok
	private_function_application="$output_root/private-type-function-source-$mode"
	"$bmk" makeapp -bcc2 -single "$@" -o "$private_function_application" "$fixture_dir/compiler_private_type_function_app.bmx"
	check_output "$private_function_application" private-type-function-ok
	private_function_application="$output_root/private-type-function-module-$mode"
	"$bmk" makeapp -bcc2 "$@" -o "$private_function_application" "$private_function_source"
	check_output "$private_function_application" private-type-function-ok
done

echo "bcc2 imported interface ABI regression passed"
