#!/bin/bash
# Offline only. No game process, capture permission, downloads or bundled model.
set -euo pipefail
umask 077
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
mode=--preview
case "${1:-}" in
    --test|--benchmark|--preview) mode="$1"; shift ;;
    -*) echo "Use --preview [PNG], --benchmark [PNG] or --test" >&2; exit 2 ;;
esac
if [[ $# -gt 1 || ( "$mode" == --test && $# != 0 ) || "$(uname -m)" != arm64 ]]; then
    echo "Use --preview [PNG], --benchmark [PNG] or --test on Apple Silicon." >&2
    exit 2
fi
if [[ $# == 1 && "$1" != /* ]]; then set -- "$PWD/$1"; fi
cd -P "$(dirname "$0")"
mkdir -p .build/clang
export CLANG_MODULE_CACHE_PATH="$PWD/.build/clang"
work="$(mktemp -d "$PWD/.build/neural.XXXXXXXX")"
trap 'rm -rf "$work"' EXIT
echo "Training the local detail model and building the offline preview…"
python3 -I -B Tools/Neural/train.py "$work/weights.json"
if [[ "$mode" != --preview ]]; then
    python3 -I -B Tools/Neural/model.py "$work" "$@"
fi
swiftc -O -warnings-as-errors -swift-version 5 -target arm64-apple-macosx26.0 -parse-as-library \
    Tools/Neural/*.swift -o "$work/NeuralPreview"
"$work/NeuralPreview" "$work" "$mode" "$@"
