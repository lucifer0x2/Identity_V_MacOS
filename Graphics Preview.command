#!/bin/bash
# A separate, offline viewer. Only --prepare may fetch the pinned data.
set -euo pipefail
umask 077
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
mode=--preview
case "${1:-}" in
    --prepare|--test|--benchmark|--preview) mode="$1"; shift ;;
    -*) echo "Use --prepare, --test, --benchmark [PNG [geometry]] or --preview [PNG [geometry]]" >&2; exit 2 ;;
esac
if [[ $# -gt 2 || ( $# -gt 0 && "$mode" != --benchmark && "$mode" != --preview ) || "$(uname -m)" != arm64 ]]; then
    echo "Use --prepare, --test, --benchmark [PNG [geometry]] or --preview [PNG [geometry]] on Apple Silicon." >&2
    exit 2
fi
for path in "$@"; do
    shift
    if [[ "$path" == /* ]]; then set -- "$@" "$path"; else set -- "$@" "$PWD/$path"; fi
done
cd -P "$(dirname "$0")"
renderer=../FineWine/scripts/identityv/render
inputs=../FineWine/build/identityv-graphics
if [[ ! -f "$renderer/prepare.py" ]]; then
    echo "The offline viewer requires the local FineWine renderer at $renderer." >&2
    exit 1
fi
mkdir -p .build/clang
export CLANG_MODULE_CACHE_PATH="$PWD/.build/clang"
work="$(mktemp -d "$PWD/.build/graphics.XXXXXXXX")"
trap 'rm -rf "$work"' EXIT
prepare=(python3 -I -B "$renderer/prepare.py" "$inputs" "$work")
if [[ "$mode" == --prepare ]]; then
    mkdir -p "$inputs"
    "${prepare[@]}" --prepare
    echo "Verified both Anime4K 3D variants and NNAO."
    exit
fi
"${prepare[@]}"
echo "Building the offline Metal comparison…"
swiftc -O -warnings-as-errors -swift-version 5 -target arm64-apple-macosx26.0 -parse-as-library \
    Tools/Neural/{Frames,ComparisonView}.swift Tools/Graphics/*.swift -o "$work/GraphicsPreview"
"$work/GraphicsPreview" "$work" "$mode" "$@"
