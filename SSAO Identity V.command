#!/bin/bash
# Launch the trial panel and menu together so controls stay available in play.
set -euo pipefail
cd -P "$(dirname "$0")"
exec "./Native Identity V.command" --ssao "$@"
