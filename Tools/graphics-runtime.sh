# Sourced from the project root by build.sh and test.sh.
graphics="${IDV_GRAPHICS_RUNTIME:-$PWD/../FineWine/build/identityv-graphics/Runtime}"
if [[ "$graphics" != /* ]]; then
    echo "IDV_GRAPHICS_RUNTIME must be an absolute path." >&2
    exit 1
fi
if [[ ! -f "$graphics/runtime.json" || ! -s "$graphics/share/finewine/Anime4K.txt" ]]; then
    echo "Prepare the FineWine graphics runtime with its Anime4K notice first. See README.md." >&2
    exit 1
fi
# Resolve a staged symlink before copying so the bundle stays self-contained.
graphics="$(cd -P "$graphics" && pwd)"
if [[ "$(plutil -extract id raw "$graphics/runtime.json")" != finewine-12.0-rc1-idv-9548c1c9b04b-graphics-detail-v2 ||
      "$(plutil -extract graphics.dxmt.shadowSelection raw "$graphics/runtime.json")" != v1 ]]; then
    echo "Expected the locked FineWine graphics-detail-v2 runtime with shadow selection." >&2
    exit 1
fi
