#!/usr/bin/env bash
# Build the candidate compiler and its matching build manager with the legacy SDK.
set -euo pipefail
unset BMXPATH

if [[ $# != 3 ]]; then
    echo "usage: $0 <new work directory> <blitzmax.mod checkout> <bmk2 checkout>" >&2
    exit 2
fi

if [[ $(uname -s):$(uname -m) != Linux:x86_64 ]]; then
    echo "The pinned bootstrap SDK requires Linux x86-64." >&2
    exit 2
fi

bcc2=$(cd -- "$(dirname -- "$0")/.." && pwd)
modules=$(cd -- "$2" && pwd)
bmk2=$(cd -- "$3" && pwd)
mkdir -- "$1"
work=$(cd -- "$1" && pwd)

# The release is only the seed. Both executables tested below are built from source.
version=0.165.3.61.202612131340
archive_name=BlitzMax_linux_x64_${version}.tar.xz
checksum=a1a63133f6bd107e455767b76055de12b1add657fade82a6212d2382f595a9e4
archive=${BCC2_CI_SEED_ARCHIVE:-"$work/seed.tar.xz"}
if [[ -z ${BCC2_CI_SEED_ARCHIVE:-} ]]; then
    curl --fail --location --retry 3 --output "$archive" \
        "https://github.com/bmx-ng/bmx-ng/releases/download/v${version}.linux.x64/$archive_name"
fi
printf '%s  %s\n' "$checksum" "$archive" | sha256sum --check
tar -xJf "$archive" -C "$work"
sdk="$work/BlitzMax"

printf 'bcc2 %s\n' "$(git -C "$bcc2" rev-parse HEAD)"
printf 'blitzmax.mod %s\n' "$(git -C "$modules" rev-parse HEAD)"
printf 'bmk2 %s\n' "$(git -C "$bmk2" rev-parse HEAD)"

# Match release assembly. Compile both initial tools before replacing either
# legacy executable. Archive the selected module commit without stale .bmx files.
if [[ -e "$sdk/mod/blitzmax.mod" ]]; then
    mv -- "$sdk/mod/blitzmax.mod" "$work/seed-blitzmax.mod"
fi
mkdir "$sdk/mod/blitzmax.mod"
git -C "$modules" archive HEAD | tar -xf - -C "$sdk/mod/blitzmax.mod"

"$sdk/bin/bmk" makeapp -r -single -o "$work/bcc-stage1" "$bcc2/compiler/bcc.bmx"
"$sdk/bin/bmk" makeapp -r -single -o "$work/bmk-stage1" "$bmk2/bmk.bmx"
install -m 755 "$work/bcc-stage1" "$sdk/bin/bcc"
install -m 755 "$work/bmk-stage1" "$sdk/bin/bmk"
cp -- "$bmk2"/{core,custom,make}.bmk "$sdk/bin/"
if [[ -e "$sdk/resources" ]]; then
    mv -- "$sdk/resources" "$work/seed-resources"
fi
cp -R -- "$bmk2/resources" "$sdk/resources"

# Self-host with the new pair, so the checks exercise the current C backend when
# building the compiler itself as well as the test applications.
"$sdk/bin/bmk" makeapp -bcc2 -a -r -single -h -o "$work/bcc-stage2" "$bcc2/compiler/bcc.bmx"
install -m 755 "$work/bcc-stage2" "$sdk/bin/bcc"
"$sdk/bin/bcc" --version
"$sdk/bin/bmk" -v
sha256sum "$sdk/bin/bcc" "$sdk/bin/bmk"
