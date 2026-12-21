#!/bin/bash
set -euo pipefail
umask 077
cd "$(dirname "$0")"
launcher="$PWD/IdentityV.app/Contents/MacOS/IdentityV"
app="$PWD/.identityv/FineWine.app"
runtime="$app/Contents/Resources/Runtime"
bundles=("$PWD/IdentityV.app" "$app")
profile="$PWD/.identityv"
if [[ $# == 0 && -f "$profile/loadingbay/prefix/drive_c/IDV-Check/dwrg.exe" ]]; then
    exec open "$PWD/IdentityV.app"
fi
case "${1:-}" in
    --check-loadingbay|--loadingbay|--client)
        if [[ -d "$profile/Runtime-SUPER" ]]; then
            runtime="$profile/Runtime-SUPER"
            bundles=("$PWD/IdentityV.app")
        fi
        profile="$profile/loadingbay" ;;
esac
logs="$profile/logs"
[[ ! -L "$PWD/.identityv" && ! -L "$profile" && ! -L "$logs" ]] || exit 1
mkdir -p "$logs"
log="$(mktemp "$logs/terminal-$(date +%s)-XXXXXX")"
echo "Terminal log: $log"

verify_session() {
    local failed=0
    sw_vers
    uname -m
    for target in /usr/bin/true "${bundles[@]}" "$runtime/bin/wine" "$runtime/bin/wineserver"; do
        /usr/bin/codesign --verify --strict --verbose=2 "$target" || failed=1
    done
    if [[ "$failed" != 0 ]]; then
        echo "Signature verification failed. No Windows processes were started."
        return 1
    fi
    "$launcher" --doctor "$runtime"
}

verify_session 2>&1 | tee -a "$log"
case "${1:-}" in
    --check-loadingbay|--loadingbay|--client) action="$1" ;;
    --check) action=--check ;;
    --install-standalone) action=--install-standalone ;;
    --play) action=--play ;;
    "")
        if [[ -f .identityv/game.txt ]]; then
            action=--play
        else
            echo "No saved game launcher. Choose the installed launcher in the app."
            echo "For a new installation, choose Install game > Identity V standalone."
            open "$PWD/IdentityV.app"
            exit 0
        fi ;;
    *) echo "Expected --check, --install-standalone, --play, --check-loadingbay, --loadingbay or --client."; exit 2 ;;
esac
"$launcher" "$action" "$runtime" 2>&1 | tee -a "$log"
