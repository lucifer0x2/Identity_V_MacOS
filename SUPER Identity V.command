#!/bin/bash
# Keep the shortcut on the same game, C: drive and controls as Finder.
set -euo pipefail
cd -P "$(dirname "$0")"
case "${1:---ui}" in
    --ui) exec open "$PWD/IdentityV.app" ;;
    --render|--status) exec "$PWD/IdentityV.app/Contents/MacOS/IdentityV" "$@" ;;
    --client) exec "./Run Identity V.command" --client ;;
    --check) exec "./Run Identity V.command" --check-loadingbay ;;
    --prepare) exec "./Native Identity V.command" --super "$@" ;;
    *) echo "Use --ui, --client, --check, --status or --render." >&2; exit 2 ;;
esac
