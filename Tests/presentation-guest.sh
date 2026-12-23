#!/bin/bash
# The probe creates its own prefix. It never launches the client or writes to its controls.
set -euo pipefail
umask 077
cd -P "$(dirname "$0")/.."
base="$(cd -P "${1:?Supply the locked Task 003 build directory}" && pwd)"
shift
[[ $# == 0 || ( $# == 1 && "$1" == --stick ) || ( $# == 2 && "$1" == --timing ) ]] || exit 2
[[ "$base" == "$(cd -P ../FineWine && pwd)"/build/idv.* && -f "$base/compile-resume.log" ]]
app="$PWD/IdentityV.app"
codesign --verify --strict --deep "$app"
rt="$app/Contents/Resources/Runtime"
timing=false
if [[ "${1:-}" == --timing ]]; then
    timing=true
    rt="$(cd -P "$2" && pwd)"
    REPO="$(cd -P ../FineWine && pwd)"
    [[ "$rt" == "$PWD"/.build/native.????????/Runtime ||
       "$rt" == "$REPO"/build/idv-render.????????/Runtime ]]
    [[ "$(plutil -extract graphics.dxmt.timing raw "$rt/runtime.json")" == v1 ]]
    . "$REPO/scripts/lib/sources-lock.sh"
    lock_load
    cmp "$REPO/finewine-sources.lock" "$rt/share/finewine/finewine-sources.lock"
    python3 -I -B "$REPO/scripts/identityv/verify.py" "$rt"
    shift 2
fi
work="$(mktemp -d "$PWD/.build/presentation.XXXXXXXX")"
echo "Evidence: $work"
"$base/llvm-mingw/bin/x86_64-w64-mingw32-clang++" -std=c++17 -Wall -Werror -O2 -static \
    Tests/PresentationGuest.cpp -o "$work/probe.exe" -ld3d11 -ldxguid -lxinput1_4 -luser32
swift -e 'import AppKit; import MetalFX
print("Max FPS", NSScreen.main!.maximumFramesPerSecond,
      "CG mode Hz", CGDisplayCopyDisplayMode(CGMainDisplayID())!.refreshRate,
      "MetalFX interpolation", MTLFXFrameInterpolatorDescriptor.supportsDevice(MTLCreateSystemDefaultDevice()!))' \
    | tee "$work/host.log"
cd "$work"
mkdir home tmp
export HOME="$work/home" TMPDIR="$work/tmp/" WINEPREFIX="$work/prefix"
export WINELOADER="$rt/bin/wine" WINESERVER="$rt/bin/wineserver" WINEDLLPATH="$rt/lib/dxmt"
export DYLD_FALLBACK_LIBRARY_PATH="$rt/lib:/usr/lib" FINEWINE_VULKAN_DRIVER=kosmickrisp
export WINEDLLOVERRIDES='winemenubuilder.exe=d;winedbg.exe=d;mscoree=d;mshtml=d'
export WINEMSYNC=1 WINEDEBUG=fixme-all FINEWINE_METALFX_AUTO=0
export DXMT_LOG_LEVEL=info MTL_HUD_ENABLED=1 MTL_HUD_LOG_ENABLED=1 FINEWINE_METAL_HUD=1
unset DXMT_CONFIG DXMT_CONFIG_FILE IDV_NATIVE_RENDER DXMT_IDV_DEPTH
"$WINELOADER" "$work/probe.exe" "$@" 2>"$work/wine.log" | tee "$work/results.log"
if "$timing"; then
    awk '/IDV Timing / {
        split($5, sync, "="); split($6, hz, "="); split($7, minimum, "=")
        if (hz[2] <= 0 || $8 != "n=120") exit 1
        delta = minimum[2] - 1000 * sync[2] / hz[2]
        if (delta < -0.001 || delta > 0.001) exit 1
        if (last != $5) sequence = sequence sync[2]
        last = $5
    } END { if (sequence != "1201") exit 1 }' "$work/wine.log"
fi
