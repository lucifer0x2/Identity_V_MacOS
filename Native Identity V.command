#!/bin/bash
# Standalone trial with its own preferences, launcher, working copy and prefix.
set -euo pipefail
umask 077
cd -P "$(dirname "$0")"
name=native-trial
if [[ "${1:-}" = --depth ]]; then
    name=depth-trial
    shift
elif [[ "${1:-}" = --super ]]; then
    name=super-trial
    shift
elif [[ "${1:-}" = --flow ]]; then
    name=flow-trial
    shift
elif [[ "${1:-}" = --ssao ]]; then
    name=ssao-distance-trial
    shift
elif [[ "${1:-}" = --graphics ]]; then
    name=graphics-trial
    shift
elif [[ "${1:-}" = --detail ]]; then
    name=detail-trial
    shift
elif [[ "${1:-}" = --timing ]]; then
    name=timing-trial
    shift
fi
graphics_trial=false
if [[ "$name" = graphics-trial || "$name" = detail-trial || "$name" = timing-trial ]]; then graphics_trial=true; fi
trial="$PWD/.build/$name"
identifier="local.identityv.$name"
check_variant() {
    local marker comparison contact graphics timing
    timing="$(plutil -extract graphics.dxmt.timing raw "$1/runtime.json" 2>/dev/null || true)"
    if [[ "$name" = timing-trial ]]; then
        [[ "$timing" == v1 ]] || return 1
    elif [[ -n "$timing" ]]; then return 1
    fi
    graphics="$(plutil -extract graphics.dxmt.nativeGraphics raw "$1/runtime.json" 2>/dev/null || true)"
    if [[ "$name" = detail-trial ]]; then
        [[ "$(plutil -extract graphics.dxmt.nativeDetail raw "$1/runtime.json")" = v1 ]] || return 1
    fi
    if "$graphics_trial"; then
        [[ "$graphics" == v1 ]] || return 1
    elif [[ -n "$graphics" ]]; then return 1
    fi
    contact="$(plutil -extract graphics.dxmt.nativeSSAO raw "$1/runtime.json" 2>/dev/null || true)"
    if [[ "$name" == ssao-distance-trial ]] || "$graphics_trial"; then
        [[ "$contact" == v1 ]] || return 1
    elif [[ -n "$contact" ]]; then return 1
    fi
    comparison="$(plutil -extract graphics.dxmt.nativeComparison raw "$1/runtime.json" 2>/dev/null || true)"
    marker="$(plutil -extract environment.DXMT_IDV_DEPTH raw "$1/runtime.json" 2>/dev/null || true)"
    if [[ "$name" == depth-trial ]]; then
        [[ "$marker" == v1 && -z "$comparison" ]]
    elif [[ "$name" == super-trial ]]; then
        [[ -z "$marker" && "$comparison" == v2 ]]
    elif [[ "$name" == flow-trial || "$name" == ssao-distance-trial ]] || "$graphics_trial"; then
        [[ "$marker" == flow && "$comparison" == v2 ]]
    else
        [[ -z "$marker" && -z "$comparison" ]]
    fi
}
app="$trial/IdentityV.app"
launcher="$app/Contents/MacOS/IdentityV"
rt="$trial/Runtime"
prefix="$trial/.identityv/loadingbay/prefix"
client="$prefix/drive_c/IDV-Check"
[[ "$(uname -m)" = arm64 && ! -L .build && ! -L "$trial" ]] || exit 1
if [[ "${1:-}" = --prepare ]]; then
    [[ $# = 2 && ! -e "$trial" ]] || {
        echo "Preparation needs a runtime path and a new trial directory. Existing trials are preserved." >&2
        exit 1
    }
    source_rt="$(cd -P "$2" && pwd)"
    [[ "$source_rt" = "$PWD"/.build/native.????????/Runtime ||
       "$source_rt" = "$(cd -P ../FineWine && pwd)"/build/idv-render.????????/Runtime ]] || exit 1
    check_variant "$source_rt" || exit 1
    codesign --verify --strict IdentityV.app
    mkdir "$trial"
    mkdir "$trial"/{home,tmp}
    cp -cR "$source_rt" "$rt"
    cp -cR IdentityV.app "$app"
    plutil -replace CFBundleIdentifier -string "$identifier" "$app/Contents/Info.plist"
    plutil -remove CFBundleURLTypes "$app/Contents/Info.plist"
    codesign --force --sign - "$app"
    if [[ "$name" == super-trial ]]; then python3 -I -B Tools/Render/clone-prefix.py; fi
    if [[ "$name" == ssao-distance-trial ]]; then python3 -I -B Tools/Render/clone-prefix.py --ssao; fi
    if "$graphics_trial"; then python3 -I -B Tools/Render/clone-prefix.py "--${name%-trial}"; fi
fi
[[ "$(realpath "$launcher")" = "$launcher" && "$(realpath "$rt")" = "$rt" ]] || exit 1
test "$(plutil -extract graphics.dxmt.nativeControl raw "$rt/runtime.json")" = v1
check_variant "$rt" || exit 1
test "$(plutil -extract CFBundleIdentifier raw "$app/Contents/Info.plist")" = "$identifier"
codesign --verify --strict "$app"
export HOME="$trial/home" TMPDIR="$trial/tmp/"
case "${1:---ui}" in
    --prepare|--check) "$launcher" --check-loadingbay "$rt" ;;
    --render|--status) exec "$launcher" "$@" "$rt" ;;
    --client|--ui) ;;
    *) echo "Use --prepare Runtime, --check, --ui, --client, --status or --render off|on|super [--strength 0-100] [--split|--full]" >&2; exit 2 ;;
esac
if [[ "${1:-}" = --check ]]; then exit 0; fi
if [[ "${1:-}" = --prepare ]]; then
    if [[ "$name" == timing-trial ]]; then exec "$launcher" --render off "$rt"; fi
    if [[ "$name" == super-trial ]]; then exec "$launcher" --render off "$rt"; fi
    if [[ "$name" == ssao-distance-trial ]]; then exec "$launcher" --render super --strength 100 --full --no-ssao "$rt"; fi
    if [[ "$name" == detail-trial ]]; then
        exec "$launcher" --render super --strength 100 --full --no-anime --no-nnao --detail "$rt"
    fi
    if [[ "$name" == graphics-trial ]]; then
        exec "$launcher" --render super --strength 100 --full --no-anime --no-nnao "$rt"
    fi
    source_client="$PWD/.identityv/loadingbay/prefix/drive_c/IDV-Check"
    [[ "$(realpath "$source_client")" = "$source_client" ]] || exit 1
    [[ "$(realpath "$prefix/dosdevices/c:")" = "$prefix/drive_c" ]] || exit 1
    [[ ! -e "$client" && ! -L "$client" ]] || exit 1
    cp -cR "$source_client" "$trial/IDV-Check"
    cmp "$source_client/dwrg.exe" "$trial/IDV-Check/dwrg.exe"
    mv "$trial/IDV-Check" "$client"
    exec "$launcher" --render off "$rt"
fi
[[ "$(realpath "$client")" = "$client" ]] || exit 1
if [[ "${1:-}" = --client ]]; then exec "$launcher" --client "$rt"; fi
exec open "$app" --args -useLoadingBay YES -runtimePath "$rt"
