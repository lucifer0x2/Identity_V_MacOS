#!/bin/bash
# Keep the launcher and IDV menu available during play.
set -euo pipefail
cd -P "$(dirname "$0")"
exec "./Native Identity V.command" --graphics "$@"
