#!/bin/bash
set -euo pipefail
umask 077
cd "$(dirname "$0")"
python=/opt/homebrew/bin/python3
if [[ ! -x "$python" ]]; then
    python="$(command -v python3)" || { echo "Native ARM64 Python 3 is required."; exit 1; }
fi
exec /usr/bin/arch -arm64 "$python" -B -u Tools/StageGame.py "$@"
