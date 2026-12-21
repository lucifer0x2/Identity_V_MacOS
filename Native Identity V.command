#!/bin/bash
# Standalone trial with its own preferences, launcher, working copy and prefix.
set -euo pipefail
umask 077
cd -P "$(dirname "$0")"
trial="$PWD/.build/native-trial"
app="$trial/IdentityV.app"
launcher="$app/Contents/MacOS/IdentityV"
rt="$trial/Runtime"
prefix="$trial/.identityv/loadingbay/prefix"
client="$prefix/drive_c/IDV-Check"
[[ "$(uname -m)" = arm64 && ! -L .build && ! -L "$trial" ]]
if [[ "${1:-}" = --prepare ]]; then
    [[ $# = 2 && ! -e "$trial" ]]
    source_rt="$(cd -P "$2" && pwd)"
    [[ "$source_rt" = "$PWD"/.build/native.*/Runtime ]]
    codesign --verify --strict IdentityV.app
    mkdir -p "$trial"/{home,tmp}
    cp -cR "$source_rt" "$rt"
    cp -cR IdentityV.app "$app"
    plutil -replace CFBundleIdentifier -string local.identityv.native-trial "$app/Contents/Info.plist"
    plutil -remove CFBundleURLTypes "$app/Contents/Info.plist"
    codesign --force --sign - "$app"
fi
[[ "$(realpath "$launcher")" = "$launcher" && "$(realpath "$rt")" = "$rt" ]]
test "$(plutil -extract graphics.dxmt.nativeControl raw "$rt/runtime.json")" = v1
test "$(plutil -extract CFBundleIdentifier raw "$app/Contents/Info.plist")" = local.identityv.native-trial
codesign --verify --strict "$app"
export HOME="$trial/home" TMPDIR="$trial/tmp/"
case "${1:---ui}" in
    --prepare|--check) "$launcher" --check-loadingbay "$rt" ;;
    --render) test $# = 2; exec "$launcher" --render "$2" "$rt" ;;
    --client|--ui) ;;
    *) echo "Use --prepare Runtime, --check, --ui, --client or --render off|on|super" >&2; exit 2 ;;
esac
if [[ "${1:-}" = --check ]]; then exit 0; fi
if [[ "${1:-}" = --prepare ]]; then
    source_client="$PWD/.identityv/loadingbay/prefix/drive_c/IDV-Check"
    [[ "$(realpath "$source_client")" = "$source_client" ]]
    [[ "$(realpath "$prefix/dosdevices/c:")" = "$prefix/drive_c" ]]
    [[ ! -e "$client" && ! -L "$client" ]]
    cp -cR "$source_client" "$trial/IDV-Check"
    cmp "$source_client/dwrg.exe" "$trial/IDV-Check/dwrg.exe"
    mv "$trial/IDV-Check" "$client"
    exec "$launcher" --render off "$rt"
fi
[[ "$(realpath "$client")" = "$client" ]]
if [[ "${1:-}" = --client ]]; then exec "$launcher" --client "$rt"; fi
exec open "$app" --args -useLoadingBay YES -runtimePath "$rt"
