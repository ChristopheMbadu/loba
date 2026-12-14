#!/bin/bash
# Render the scene without Unity. usage: Tools/Preview/preview.sh checks|anatomy|gait|missions [shots...]
# Needs .NET 8, Node 18+, `npm i three@0.170 playwright-core` in this folder and a Chromium (set CHROME).
set -e
here="$(cd "$(dirname "$0")" && pwd)"; game="$here/../.."; mode=${1:-checks}; shift || true
out="$here/out/$mode"; mkdir -p "$out/snap"
dotnet build "$here/Preview.csproj" -nologo -v q -o "$here/bin" >/dev/null
dotnet "$here/bin/Preview.dll" "$game" "$out/snap" "$mode"
python3 "$here/build_shaders.py" "$game/Assets/Resources" "$here/shaders.json" >/dev/null
[ $# -gt 0 ] || set -- $(cd "$out/snap" && ls *.json | sed 's/.json$//')
(cd "$here" && node render.mjs "$game/Assets/Resources" "$out/snap" "$out" "$@")
