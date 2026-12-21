#!/bin/bash
# Run a disposable x64 fixture in the prepared depth trial's prefix.
set -euo pipefail
umask 077
if [[ "${1:-}" == --guest && "$0" == */DepthFixture.app/Contents/Resources/guest ]]; then
    cd -P "$(dirname "$0")/../../.."
    root="$(cd ../../.. && pwd)"
    trial="$root/.build/depth-trial"
    if [[ -f comparison ]]; then trial="$root/.build/super-trial"; fi
    if [[ -f flow ]]; then trial="$root/.build/flow-trial"; fi
    if [[ -f ssao ]]; then trial="$root/.build/ssao-distance-trial"; fi
    if [[ -f graphics ]]; then trial="$root/.build/graphics-trial"; fi
    if [[ -f detail ]]; then trial="$root/.build/detail-trial"; fi
    rt="$trial/Runtime"
    export HOME="$trial/home" TMPDIR="$trial/tmp/"
    export WINEPREFIX="$trial/.identityv/loadingbay/prefix"
    export WINELOADER="$rt/bin/wine" WINESERVER="$rt/bin/wineserver" WINEDLLPATH="$rt/lib/dxmt"
    export DYLD_FALLBACK_LIBRARY_PATH="$rt/lib:/usr/lib" WINEDEBUG=fixme-all
    export FINEWINE_VULKAN_DRIVER=kosmickrisp WINEDLLOVERRIDES='winemenubuilder.exe=d;winedbg.exe=d'
    export IDV_NATIVE_RENDER=v1 FINEWINE_METALFX_AUTO=0 DXMT_LOG_LEVEL=info
    if [[ -f ssao ]]; then
        # Match the probe server that can still be idle just after --prepare.
        export WINEMSYNC=1 IDV_NATIVE_RENDER=v3 DXMT_IDV_DEPTH=flow IDV_FLOW_FIXTURE=1 IDV_SSAO_FIXTURE=1
        if [[ -f graphics ]]; then export IDV_NATIVE_RENDER=v4 IDV_GRAPHICS_FIXTURE=1; fi
        export DXMT_METALFX_SPATIAL_SWAPCHAIN="$(cat ssao)"
        "$WINELOADER" "$PWD/depth.exe" > contact.log 2>&1
        touch passed
        exit
    fi
    if [[ -f comparison || -f flow ]]; then
        if [[ -f flow ]]; then
            export IDV_FLOW_FIXTURE=1 IDV_NATIVE_RENDER=v2
            "$WINELOADER" "$PWD/depth.exe" > disabled.log 2>&1
            if grep -q 'IDV Depth' disabled.log; then exit 1; fi
            export DXMT_IDV_DEPTH=flow
        else
            "$WINELOADER" "$PWD/depth.exe" > legacy.log 2>&1
            grep -q 'IDV Native:' legacy.log
        fi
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
profile="${2:-}"
if [[ "$profile" == --detail ]]; then set -- "$1" --graphics; fi
[[ "$(uname -m)" == arm64 && ( $# == 1 || ( $# == 2 && ( "$2" == --super || "$2" == --flow || "$2" == --ssao || "$2" == --graphics ) ) ) ]] || exit 1
base="$(cd -P "$1" && pwd)"
[[ "$base" == "$(cd -P ../FineWine && pwd)"/build/idv.* && -f "$base/compile-resume.log" ]] || exit 1
trial="$PWD/.build/depth-trial"
control=idv-render-v1.bin
if [[ "${2:-}" == --super ]]; then trial="$PWD/.build/super-trial"; fi
if [[ "${2:-}" == --flow ]]; then trial="$PWD/.build/flow-trial"; control=idv-render-v2.bin; fi
if [[ "${2:-}" == --ssao ]]; then trial="$PWD/.build/ssao-distance-trial"; control=idv-render-v3.bin; fi
if [[ "${2:-}" == --graphics ]]; then trial="$PWD/.build/graphics-trial"; control=idv-render-v4.bin; fi
if [[ "$profile" == --detail ]]; then trial="$PWD/.build/detail-trial"; fi
[[ "$(realpath "$trial")" == "$trial" && -f "$trial/.identityv/loadingbay/prefix/drive_c/$control" ]] || exit 1
if /usr/sbin/lsof -nP -t +D "$trial/.identityv/loadingbay/prefix" >/dev/null; then
    echo "Close the trial client and gamepad before running the fixture." >&2
    exit 1
fi
if [[ "${2:-}" == --graphics ]]; then
    test "$(plutil -extract graphics.dxmt.nativeGraphics raw "$trial/Runtime/runtime.json")" = v1
elif [[ "${2:-}" == --ssao ]]; then
    test "$(plutil -extract graphics.dxmt.nativeSSAO raw "$trial/Runtime/runtime.json")" = v1
elif [[ "${2:-}" == --super || "${2:-}" == --flow ]]; then
    test "$(plutil -extract graphics.dxmt.nativeComparison raw "$trial/Runtime/runtime.json")" = v2
    if [[ "$2" == --flow ]]; then
        test "$(plutil -extract environment.DXMT_IDV_DEPTH raw "$trial/Runtime/runtime.json")" = flow
    fi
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
if [[ "${2:-}" == --ssao || "${2:-}" == --graphics ]]; then
    echo "${IDV_TEST_SPATIAL:-0}" > "$work/ssao"
    launcher=(./Native\ Identity\ V.command "$profile")
    enable=(--ssao); split=(--split); disable=(--no-ssao); shadow=SSAO
    if [[ "$2" == --graphics ]]; then
        touch "$work/graphics"
        enable=(--nnao --anime); split=(--split --anime-aa); disable=(--no-nnao --no-anime); shadow=NNAO
        if [[ "$profile" == --detail ]]; then
            touch "$work/detail"
            enable+=(--detail)
            disable+=(--no-detail)
        fi
    fi
    "${launcher[@]}" --render super --strength 100 --full "${disable[@]}"
    open -W -n -g "$app" --stderr "$work/app.log" &
    pid=$!
    advance_contact_test() {
        local label=$1
        shift
        for ((i=0; i<400; ++i)); do
            if grep -q "ready $label" "$work/contact.log" 2>/dev/null; then break; fi
            kill -0 "$pid" || break
            sleep .1
        done
        grep -q "ready $label" "$work/contact.log"
        "${launcher[@]}" --render "$@"
        touch "$work/$label"
    }
    advance_contact_test enable super "${enable[@]}"
    advance_contact_test split super "${split[@]}"
    advance_contact_test zero super --strength 0
    advance_contact_test basic on --strength 100
    advance_contact_test disable super --full "${disable[@]}"
    wait "$pid"
    test -f "$work/passed"
    grep -q 'SSAO guest OK' "$work/contact.log"
    grep -q "$shadow=active" "$work/contact.log"
    grep -q "$shadow=no-match" "$work/contact.log"
    if [[ "$profile" == --detail ]]; then
        grep -q 'split=1 .*NNAO=active Detail=active' "$work/contact.log"
        grep -q 'OFF 0% .*Detail=off' "$work/contact.log"
        grep -q 'ON 100% .*Detail=off' "$work/contact.log"
        "${launcher[@]}" --render super --detail
    fi
    if [[ "$2" == --graphics ]]; then
        if [[ "${IDV_TEST_SPATIAL:-0}" == 1 ]]; then
            grep -q 'Anime4K=3d NNAO=active' "$work/contact.log"
            grep -q 'Anime4K=aa NNAO=active' "$work/contact.log"
        else
            grep -q 'Anime4K=fallback NNAO=active' "$work/contact.log"
        fi
        grep -q 'Anime4K=off NNAO=off' "$work/contact.log"
    fi
    echo "$shadow live toggles, split, HUD, reverse depth bypass, resize and pixel checks passed"
    exit
fi
if [[ "${2:-}" == --super || "${2:-}" == --flow ]]; then
    if [[ "$2" == --flow ]]; then touch "$work/flow"; else touch "$work/comparison"; fi
    launcher=(./Native\ Identity\ V.command "$2")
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
    if [[ "$2" == --flow ]]; then
        for mode in normal spatial; do
            python3 -B Tools/Render/flow.py "$work/$mode.log" > "$work/$mode.txt"
            grep -Eq 'f=1 .*reads=0(,[0-9]+){18}$' "$work/$mode.log"
            grep -q 'f=1 .*forward .*copy.*sample.*depth-input=1 later=1' "$work/$mode.txt"
            grep -q 'f=3 .*reverse .*copy.*sample.*later=1' "$work/$mode.txt"
            grep -q 'f=4 .*no-route' "$work/$mode.txt"
            grep -q 'f=5 160x90.*forward .*copy.*sample.*later=1' "$work/$mode.txt"
        done
        grep -q 'f=5 160x90->320x180' "$work/spatial.txt"
        .build/contact-tests "$work/contact.bin"
    fi
    echo "Live changes, zero, resize and spatial comparison passed for $2"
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
