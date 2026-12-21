#!/bin/bash
set -euo pipefail
cd -P "$(dirname "$0")"
exec "./Native Identity V.command" --detail "$@"
