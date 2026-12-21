#!/bin/bash
# Run a disposable x64 fixture in the prepared depth trial's prefix.
set -euo pipefail
umask 077
if [[ "${1:-}" == --guest && "$0" == */DepthFixture.app/Contents/Resources/guest ]]; then
    cd -P "$(dirname "$0")/../../.."
    root="$(cd ../../.. && pwd)"
    trial="$root/.build/depth-trial"
    if [[ -f comparison ]]; then trial="$root/.build/super-trial"; fi
    rt="$trial/Runtime"
    export HOME="$trial/home" TMPDIR="$trial/tmp/"
    export WINEPREFIX="$trial/.identityv/loadingbay/prefix"
    export WINELOADER="$rt/bin/wine" WINESERVER="$rt/bin/wineserver" WINEDLLPATH="$rt/lib/dxmt"
    export DYLD_FALLBACK_LIBRARY_PATH="$rt/lib:/usr/lib" WINEDEBUG=fixme-all
    export FINEWINE_VULKAN_DRIVER=kosmickrisp WINEDLLOVERRIDES='winemenubuilder.exe=d;winedbg.exe=d'
    export IDV_NATIVE_RENDER=v1 FINEWINE_METALFX_AUTO=0 DXMT_LOG_LEVEL=info
    if [[ -f comparison ]]; then
        "$WINELOADER" "$PWD/depth.exe" > legacy.log 2>&1
        grep -q 'IDV Native:' legacy.log
        export IDV_NATIVE_RENDER=v2 IDV_COMPARE_LOOP=1 DXMT_METALFX_SPATIAL_SWAPCHAIN=0
        "$WINELOADER" "$PWD/depth.exe" > normal.log 2>&1
        unset IDV_COMPARE_LOOP
        export DXMT_METALFX_SPATIAL_SWAPCHAIN=1
        "$WINELOADER" "$PWD/depth.exe" > spatial.log 2>&1
        touch passed
        exit
    fi
    for mode in disabled normal spatial; do
        export DXMT_IDV_DEPTH=v1 DXMT_METALFX_SPATIAL_SWAPCHAIN=0
        if [[ "$mode" == disabled ]]; then unset DXMT_IDV_DEPTH; fi
        if [[ "$mode" == spatial ]]; then export DXMT_METALFX_SPATIAL_SWAPCHAIN=1; fi
        "$WINELOADER" "$PWD/depth.exe" > "$mode.log" 2>&1
        grep -q 'Depth guest OK' "$mode.log"
    done
    touch passed
    exit
fi
cd -P "$(dirname "$0")/.."
[[ "$(uname -m)" == arm64 && ( $# == 1 || ( $# == 2 && "$2" == --super ) ) ]] || exit 1
base="$(cd -P "$1" && pwd)"
[[ "$base" == "$(cd -P ../FineWine && pwd)"/build/idv.* && -f "$base/compile-resume.log" ]] || exit 1
trial="$PWD/.build/depth-trial"
if [[ "${2:-}" == --super ]]; then trial="$PWD/.build/super-trial"; fi
[[ "$(realpath "$trial")" == "$trial" && -f "$trial/.identityv/loadingbay/prefix/drive_c/idv-render-v1.bin" ]] || exit 1
if /usr/sbin/lsof -nP -t +D "$trial/.identityv/loadingbay/prefix" >/dev/null; then
    echo "Close the trial client and gamepad before running the fixture." >&2
    exit 1
fi
if [[ "${2:-}" == --super ]]; then
    test "$(plutil -extract graphics.dxmt.nativeComparison raw "$trial/Runtime/runtime.json")" = v2
else
    test "$(plutil -extract environment.DXMT_IDV_DEPTH raw "$trial/Runtime/runtime.json")" = v1
fi
mkdir -p .build/depth
work="$(mktemp -d "$PWD/.build/depth/fixture.XXXXXXXX")"
echo "Fixture directory: $work"
"$base/llvm-mingw/bin/x86_64-w64-mingw32-clang++" -std=c++17 -Wall -Werror -O2 -static \
    Tests/DepthGuest.cpp -o "$work/depth.exe" -ld3d11 -ldxguid -ld3dcompiler_47 -luser32
app="$work/DepthFixture.app"
mkdir -p "$app/Contents"/{MacOS,Resources}
cp Tests/depth-guest.sh "$app/Contents/Resources/guest"
clang -arch arm64 -Wall -Werror -x c -o "$app/Contents/MacOS/run" - <<'C'
#include <libgen.h>
#include <stdlib.h>
#include <unistd.h>
int main(int argc, char **argv) {
    if (chdir(dirname(argv[0]))) return 1;
    char script[4096];
    if (!realpath("../Resources/guest", script)) return 1;
    execl("/bin/bash", "bash", script, "--guest", NULL);
    return 1;
}
C
plutil -create xml1 "$app/Contents/Info.plist"
plutil -insert CFBundleIdentifier -string local.identityv.depth-fixture "$app/Contents/Info.plist"
plutil -insert CFBundleExecutable -string run "$app/Contents/Info.plist"
plutil -insert CFBundlePackageType -string APPL "$app/Contents/Info.plist"
codesign --force --sign - "$app"
if [[ "${2:-}" == --super ]]; then
    touch "$work/comparison"
    launcher=(./Native\ Identity\ V.command --super)
    "${launcher[@]}" --render off --strength 100 --full
    open -W -n -g "$app" --stderr "$work/app.log" &
    pid=$!
    for ((i=0; i<600; ++i)); do
        if grep -q 'OFF 100% split=0 160x90 direct' "$work/normal.log" 2>/dev/null; then break; fi
        kill -0 "$pid" || break
        sleep .1
    done
    grep -q 'OFF 100% split=0 160x90 direct' "$work/normal.log"
    "${launcher[@]}" --render on --strength 50
    sleep .3
    "${launcher[@]}" --render super --strength 0
    sleep .3
    "${launcher[@]}" --render super --strength 85 --split
    sleep .3
    "${launcher[@]}" --status | grep 'Active · SUPER 85% right · Direct 160×90'
    wait "$pid"
    test -f "$work/passed"
    grep -q 'ON 50% split=0 160x90 direct' "$work/normal.log"
    grep -q 'OFF 0% split=0 160x90 direct reason=zero' "$work/normal.log"
    grep -q 'SUPER 85% split=1 320x180 MetalFX' "$work/spatial.log"
    "${launcher[@]}" --render off --strength 100 --full
    echo "Legacy, live changes, zero, resize and spatial comparison passed"
    exit
fi
open -W -n -g "$app" --stderr "$work/app.log"
test -f "$work/passed"
if grep -q 'IDV Depth' "$work/disabled.log"; then exit 1; fi
for mode in normal spatial; do
    python3 -B Tools/Render/depth.py "$work/$mode.log" > "$work/$mode.txt"
    grep -q 'f=1 .*forward=2 .*later-color=1' "$work/$mode.txt"
    grep -q 'f=3 .*reverse=2' "$work/$mode.txt"
    grep -q 'f=4 .*draws=1 no-current-direct-depth$' "$work/$mode.txt"
done
grep -q 'f=5 160x90->160x90 draws=4 later-color ' "$work/normal.txt"
grep -q 'f=5 160x90->320x180 draws=4 scaled ' "$work/spatial.txt"
echo "Depth guest passed with tracing disabled, enabled and spatially scaled"
