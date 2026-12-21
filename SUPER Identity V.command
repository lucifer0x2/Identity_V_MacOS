#!/bin/bash
# Finder entry point for the independent phase 2 profile.
set -euo pipefail
cd -P "$(dirname "$0")"
exec "./Native Identity V.command" --super "$@"
