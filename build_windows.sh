#!/usr/bin/env bash
# Usage: bash build_windows.sh /path/to/love-11.5-win64 /path/to/empty-work-directory
set -euo pipefail
runtime=${1:?LÖVE 11.5 win64 folder required}
work=${2:?Empty work folder required}
out="$work/VekZaVekom"
mkdir -p "$work" dist
mkdir "$out"
cp "$runtime"/*.dll "$runtime/license.txt" README.md TEST-REPORT.md FONT-LICENSE.txt "$out/"
zip -q "$work/normal.love" main.lua art.lua sim.lua conf.lua *.ttf FONT-LICENSE.txt
cp "$work/normal.love" "$work/safe.love"
touch "$work/compatibility.flag"
zip -qj "$work/safe.love" "$work/compatibility.flag"
cat "$runtime/love.exe" "$work/normal.love" > "$out/VekZaVekom.exe"
cat "$runtime/love.exe" "$work/safe.love" > "$out/VekZaVekom-Safe.exe"
(cd "$work" && zip -qr windows.zip VekZaVekom)
cp "$work/windows.zip" dist/VekZaVekom-Windows-x64.zip
