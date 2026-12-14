#!/bin/bash
# Compile only the game rules and tests using the .NET SDK bundled with Unity.
set -eu
cd "$(dirname "$0")/.."
sdk="${UNITY_SCRIPTS:-/Applications/Unity/Hub/Editor/6000.7.0f1/Unity.app/Contents/Resources/Scripting}/DotNetSdk"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export DOTNET_CLI_HOME="$tmp"
echo '{"runtimeOptions":{"tfm":"net10.0","framework":{"name":"Microsoft.NETCore.App","version":"10.0.0"}}}' > "$tmp/test.runtimeconfig.json"
printf -- '-r:"%s"\n' "$sdk"/packs/Microsoft.NETCore.App.Ref/*/ref/net10.0/*.dll > "$tmp/test.rsp"
"$sdk/dotnet" "$sdk"/sdk/*/Roslyn/bincore/csc.dll -nologo "-out:$tmp/test.dll" "@$tmp/test.rsp" Assets/Run/Trail.cs Tests/TrailChecks.cs
"$sdk/dotnet" "$tmp/test.dll"
