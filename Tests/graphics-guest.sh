#!/bin/bash
# Run both shadow implementations against the same packaged DXMT in a fresh prefix.
set -euo pipefail
umask 077
cd -P "$(dirname "$0")/.."
base="$(cd -P "${1:?Supply the completed Task 003 build directory}" && pwd)"
[[ "$base" == "$(cd -P ../FineWine && pwd)"/build/idv.* && -f "$base/compile-resume.log" ]]
work="$(mktemp -d "$PWD/.build/graphics-guest.XXXXXXXX")"
echo "Evidence: $work"
app="$work/IdentityV.app"
codesign --verify --strict --deep IdentityV.app
cp -cR IdentityV.app "$app"
plutil -replace CFBundleIdentifier -string local.identityv.graphics-guest "$app/Contents/Info.plist"
plutil -remove CFBundleURLTypes "$app/Contents/Info.plist"
codesign --force --sign - "$app"
runtime="$app/Contents/Resources/Runtime"
launcher="$app/Contents/MacOS/IdentityV"
test "$(plutil -extract graphics.dxmt.shadowSelection raw "$runtime/runtime.json")" = v1
"$base/llvm-mingw/bin/x86_64-w64-mingw32-clang++" -std=c++17 -Wall -Werror -O2 -static \
    Tests/DepthGuest.cpp -o "$work/depth.exe" -ld3d11 -ldxguid -ld3dcompiler_47 -luser32
mkdir "$work/home" "$work/tmp"
export HOME="$work/home" TMPDIR="$work/tmp/"
"$launcher" --check-loadingbay "$runtime"
export WINEPREFIX="$work/.identityv/loadingbay/prefix" WINEMSYNC=1 WINEDEBUG=fixme-all
export WINELOADER="$runtime/bin/wine" WINESERVER="$runtime/bin/wineserver" WINEDLLPATH="$runtime/lib/dxmt"
export DYLD_FALLBACK_LIBRARY_PATH="$runtime/lib:/usr/lib" FINEWINE_VULKAN_DRIVER=kosmickrisp
export WINEDLLOVERRIDES='winemenubuilder.exe=d;winedbg.exe=d'
export IDV_NATIVE_RENDER=v4 FINEWINE_METALFX_AUTO=0 DXMT_LOG_LEVEL=info
export DXMT_IDV_DEPTH=flow IDV_FLOW_FIXTURE=1 IDV_SSAO_FIXTURE=1

render() { "$launcher" --render "$@" "$runtime"; }
advance_fixture() {
    local label=$1
    shift
    for ((i=0; i<400; ++i)); do
        if grep -q "ready $label" contact.log; then break; fi
        kill -0 "$pid" || break
        sleep .1
    done
    grep -q "ready $label" contact.log
    render "$@"
    touch "$label"
}

for shadow in ssao nnao; do
    unset IDV_GRAPHICS_FIXTURE
    if [[ "$shadow" == nnao ]]; then export IDV_GRAPHICS_FIXTURE=1; fi
    for scale in 0 1; do
        mkdir "$work/$shadow-$scale"
        cd "$work/$shadow-$scale"
        export DXMT_METALFX_SPATIAL_SWAPCHAIN="$scale"
        render super --strength 100 --full "--no-$shadow" --no-anime --no-detail
        "$WINELOADER" "$work/depth.exe" >contact.log 2>&1 &
        pid=$!
        advance_fixture enable super "--$shadow" --anime --detail
        advance_fixture split super --split --anime-aa
        advance_fixture zero super --strength 0
        advance_fixture basic on --strength 100
        advance_fixture disable super --full "--no-$shadow" --no-anime --no-detail
        wait "$pid"
        grep -q 'SSAO guest OK' contact.log
        grep -iq "split=1 .*$shadow=active" contact.log
        grep -iq "$shadow=no-match" contact.log
        grep -q 'Detail=active' contact.log
        grep -q 'OFF 0% .*Detail=off' contact.log
        grep -q 'ON 100% .*Detail=off' contact.log
        if [[ "$scale" == 1 ]]; then
            grep -q 'Anime4K=3d' contact.log
            grep -q 'Anime4K=aa' contact.log
        else
            grep -q 'Anime4K=fallback' contact.log
        fi
        echo "PASS $shadow spatial=$scale"
    done
done
