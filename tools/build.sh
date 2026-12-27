#!/usr/bin/env sh
# Builds plugins/vices_pause.asi and the release zip into dist/.
# Needs clang, lld-link and llvm-dlltool (LLVM 17+), and the VISE SDK headers:
#   VISE_SDK=/path/to/VISE/sdk/include sh tools/build.sh
set -eu
cd "$(dirname "$0")/.."
: "${VISE_SDK:?set VISE_SDK to the VISE sdk/include folder}"
VERSION=$(sed -n 's/^local VERSION = "\(.*\)"/\1/p' src/scripts/vices.luau)
OUT=build
rm -rf "$OUT" && mkdir -p "$OUT/pkg/scripts/lib" "$OUT/pkg/plugins"
llvm-dlltool -m i386:x86-64 -d src/plugin/user32.def -l "$OUT/user32.lib"
llvm-dlltool -m i386:x86-64 -d src/plugin/kernel32.def -l "$OUT/kernel32.lib"
clang --target=x86_64-pc-windows-msvc -O2 -ffreestanding -fno-stack-protector -fno-builtin \
    -I"$VISE_SDK" -c src/plugin/vices_pause.c -o "$OUT/vices_pause.obj"
lld-link /dll /noentry /nodefaultlib /noimplib /out:"$OUT/pkg/plugins/vices_pause.asi" \
    "$OUT/vices_pause.obj" "$OUT/user32.lib" "$OUT/kernel32.lib"
cp src/scripts/vices.luau "$OUT/pkg/scripts/"
cp src/scripts/lib/*.luau "$OUT/pkg/scripts/lib/"
mkdir -p dist
rm -f "dist/VICES-$VERSION.zip"
(cd "$OUT/pkg" && zip -qr "../../dist/VICES-$VERSION.zip" scripts plugins)
echo "dist/VICES-$VERSION.zip"
