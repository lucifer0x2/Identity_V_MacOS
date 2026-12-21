#!/bin/bash
set -euo pipefail
umask 077
cd "$(dirname "$0")"
app="$PWD/IdentityV.app"
launcher="$app/Contents/MacOS/IdentityV"
runtime="$app/Contents/Resources/Runtime"
state="$HOME/Library/Application Support/com.netease.idv.finewine"
profile="$state"
if [[ $# == 0 ]]; then exec open "$app"; fi
case "${1:-}" in
    --check|--check-loadingbay|--loadingbay|--client) profile="$profile/loadingbay" ;;
esac
logs="$profile/logs"
[[ ! -L "$state" && ! -L "$profile" && ! -L "$logs" ]] || exit 1
mkdir -p "$logs"
log="$(mktemp "$logs/terminal-$(date +%s)-XXXXXX")"
echo "Terminal log: $log"

verify_session() {
    local failed=0
    sw_vers
    uname -m
    for target in /usr/bin/true "$app" "$runtime/bin/wine" "$runtime/bin/wineserver"; do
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
    *) echo "Expected --check, --install-standalone, --play, --check-loadingbay, --loadingbay or --client."; exit 2 ;;
esac
"$launcher" "$action" "$runtime" 2>&1 | tee -a "$log"
