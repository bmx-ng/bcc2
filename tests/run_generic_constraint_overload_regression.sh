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
output_root=$2
module_root="$sdk_root/mod/bcc2constrainttest.mod"
module_dir="$module_root/overloads.mod"

test ! -e "$module_root"
mkdir -p "$module_dir" "$output_root"
trap 'rm -rf "$module_root"' 0 HUP INT TERM

sed '/^SuperStrict$/a\
Module Bcc2ConstraintTest.Overloads
' "$fixture_dir/generic_constraint_overload_provider.bmx" > "$module_dir/overloads.bmx"
cp "$fixture_dir/generic_constraint_overload_provider.bmx" "$output_root/"
cp "$fixture_dir/generic_constraint_overload_app.bmx" "$output_root/source.bmx"
sed 's/^Import "generic_constraint_overload_provider.bmx"$/Import Bcc2ConstraintTest.Overloads/' "$output_root/source.bmx" > "$output_root/module.bmx"
# Put the same declarations and calls in one source unit.
awk 'FNR == NR { if (FNR > 1) provider = provider $0 ORS; next }
	/^Import "generic_constraint_overload_provider.bmx"$/ { printf "%s", provider; next }
	{ print }' "$fixture_dir/generic_constraint_overload_provider.bmx" "$output_root/source.bmx" > "$output_root/local.bmx"
cp "$fixture_dir/generic_constraint_overload_duplicate.bmx" "$output_root/duplicate.bmx"

expect_error()
{
	source=$1
	expected=$2
	log="$output_root/$source.log"
	if "$bmk" makeapp -bcc2 -single -r -o "$output_root/$source" "$output_root/$source.bmx" > "$log" 2>&1
	then
		echo "$source unexpectedly compiled" >&2
		exit 1
	fi
	if ! grep -q "$expected" "$log"
	then
		cat "$log" >&2
		exit 1
	fi
}

"$bmk" makemods -a -bcc2 -r Bcc2ConstraintTest.Overloads
for route in local source module
do
	executable="$output_root/$route"
	"$bmk" makeapp -a -bcc2 -single -r -o "$executable" "$output_root/$route.bmx"
	test ! -f "$executable.exe" || executable="$executable.exe"
	result=$("$executable" | tail -n 1 | tr -d '\r')
	test "$result" = "generic-constraint-overloads-ok"

	for call in 'Overlap(10)' 'Overlap<Int>(10)'
	do
		ambiguous="$route-ambiguous"
		sed "s/^Print .*/$call/" "$output_root/$route.bmx" > "$output_root/$ambiguous.bmx"
		expect_error "$ambiguous" BMX3303
		grep -q 'Where T Is Numeric' "$output_root/$ambiguous.log"
		grep -q 'Where T Is Integral' "$output_root/$ambiguous.log"
	done
done

# The overload set also spans separate quoted imports.
cat > "$output_root/numeric.bmx" <<'PROGRAM'
SuperStrict
Function SplitPick<T>:Int(value:T) Where T Is Numeric
	Return 1
End Function
PROGRAM
cat > "$output_root/string.bmx" <<'PROGRAM'
SuperStrict
Function SplitPick<T>:Int(value:T) Where T Extends String
	Return 2
End Function
PROGRAM
cat > "$output_root/split.bmx" <<'PROGRAM'
SuperStrict
Framework BRL.StandardIO
Import "numeric.bmx"
Import "string.bmx"
If SplitPick(10) <> 1 Or SplitPick<String>("text") <> 2 Then Throw "split imports chose the wrong overload"
Print "split-constraint-overloads-ok"
PROGRAM
"$bmk" makeapp -bcc2 -r -o "$output_root/split" "$output_root/split.bmx"
executable="$output_root/split"
test ! -f "$executable.exe" || executable="$executable.exe"
test "$("$executable" | tail -n 1 | tr -d '\r')" = "split-constraint-overloads-ok"

cat > "$output_root/repeated-clause.bmx" <<'PROGRAM'
SuperStrict
Framework BRL.Blitz
Function Repeated<T>(value:T) Where T Is Numeric, T Is Numeric
End Function
PROGRAM
expect_error repeated-clause BMX3208
expect_error duplicate BMX3000

cat > "$output_root/missing-override.bmx" <<'PROGRAM'
SuperStrict
Framework BRL.Blitz
Type TBase Abstract
	Method Pick<T>:Int(value:T) Where T Is Numeric Abstract
	Method Pick<T>:Int(value:T) Where T Extends String Abstract
End Type
Type TChild Extends TBase
	Method Pick<T>:Int(value:T) Where T Is Numeric Override
		Return 1
	End Method
End Type
Local child:TChild = New TChild
PROGRAM
expect_error missing-override BMX3316
cat > "$output_root/unconstrained-cast.bmx" <<'PROGRAM'
SuperStrict
Framework BRL.Blitz
Function FormatValue<T>:String(value:T)
	Return String(value)
End Function
PROGRAM
expect_error unconstrained-cast BMX3312

echo "bcc2 generic constraint overload regression passed"
