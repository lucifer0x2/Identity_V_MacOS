#!/bin/bash
# Build a separate ARM64X D3D11 variant from a completed Task 003 tree.
set -euo pipefail
umask 077
cd -P "$(dirname "$0")/../.."
test "$(uname -m)" = arm64
[[ $# = 1 || ( $# = 2 && ( "$2" = --depth || "$2" = --super || "$2" = --flow || "$2" = --ssao || "$2" = --graphics ) ) ]] || {
  echo "Pass one completed Task 003 build directory and optionally --depth, --super, --flow, --ssao or --graphics." >&2; exit 2
}
variant="${2:-}"
if [[ "$variant" = --ssao || "${2:-}" = --graphics ]]; then variant=--flow; fi
REPO="$(cd -P ../FineWine && pwd)"
base="$(cd -P "${1:?Pass the completed FineWine build directory}" && pwd)"
[[ "$base" = "$REPO"/build/idv.* && -f "$base/compile-resume.log" ]] || exit 1
. "$REPO/scripts/lib/sources-lock.sh"
lock_load
test "$LOCK_SHA256" = 9548c1c9b04bf1df363496ee1145bc27d6f57be870905da3eae80a24ce8f0713
test "$(git -C "$base/dxmt-src" rev-parse HEAD)" = "$DXMT_COMMIT"
cmp "$REPO/finewine-sources.lock" "$base/finewine-runtime/share/finewine/finewine-sources.lock"
(cd "$REPO" && /bin/bash scripts/build-finewine.sh identityv check)
python3 -I -B "$REPO/scripts/identityv/verify.py" "$base/finewine-runtime"
for metal in /private/var/run/com.apple.security.cryptexd/mnt/com.apple.MobileAsset.MetalToolchain-v"$IDV_METAL_ASSET".*/Metal.xctoolchain/usr/bin; do
  test -x "$metal/metal"
done
mkdir -p .build
work="$(mktemp -d "$PWD/.build/native.XXXXXXXX")"
echo "Build directory: $work"
mkdir "$work"/{home,tmp,cache}
cp -cR "$base/dxmt-src" "$work/src"
git -C "$work/src" apply "$PWD/Tools/Render/presenter.patch"
cp Tools/Render/Native.{metal,hpp} "$work/src/src/dxmt/"
if [[ "$variant" = --depth || "$variant" = --flow ]]; then
  git -C "$work/src" apply "$PWD/Tools/Render/depth.patch"
  cp Tools/Render/DepthTrace.hpp "$work/src/src/d3d11/"
fi
if [[ "$variant" = --flow ]]; then
  git -C "$work/src" apply "$PWD/Tools/Render/flow.patch"
fi
if [[ "$variant" = --super || "$variant" = --flow ]]; then
  git -C "$work/src" apply "$PWD/Tools/Render/comparison.patch"
  cp Tools/Render/Comparison.{metal,hpp} "$work/src/src/dxmt/"
fi
if [[ "${2:-}" = --ssao || "${2:-}" = --graphics ]]; then
  git -C "$work/src" apply "$PWD/Tools/Render/ssao.patch"
  cp Tools/Render/SsaoMatch.hpp "$work/src/src/d3d11/"
  cp Tools/Render/{SSAO.metal,SsaoPass.hpp} "$work/src/src/dxmt/"
fi
if [[ "${2:-}" = --graphics ]]; then
  target="$work/src/src/dxmt"
  cp Tools/Render/Live.{metal,hpp} Tools/Graphics/{Anime,Occlusion}.metal "$target/"
  python3 -I -B Tools/Graphics/prepare.py .build/graphics "$target"
  python3 -I -B Tools/Render/embed.py "$target"
  git -C "$work/src" apply "$PWD/Tools/Render/live.patch"
fi
tools="$base/tools"
cd "$work"
/usr/bin/env -i PATH="$base/llvm-mingw/bin:$tools/bin:/usr/bin:/bin:/usr/sbin:/sbin" \
  HOME="$work/home" TMPDIR="$work/tmp/" LC_ALL=C PYTHONNOUSERSITE=1 PYTHONDONTWRITEBYTECODE=1 \
  MACOSX_DEPLOYMENT_TARGET=26.0 DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
  IDV_METAL_BIN="$metal" CLANG_MODULE_CACHE_PATH="$work/cache" PKG_CONFIG_LIBDIR="$tools/lib/pkgconfig" \
  GIT_ALLOW_PROTOCOL=none REPO="$REPO" BASE="$base" \
  /usr/bin/sandbox-exec -D "WORK=$work" -D "REPO=$REPO" -f "$REPO/scripts/identityv/build.sb" \
  /bin/bash -eu -o pipefail <<'BUILD'
meson setup --wrap-mode=nodownload --cross-file "$REPO/patches/dxmt/build-arm64ec-finewine.txt" \
  -Dnative_llvm_path="$BASE/dxmt-llvm" -Dwine_build_path="$BASE/finewine-runtime-build" \
  -Denable_nvapi=false -Denable_nvngx=false obj src --buildtype release --prefix "$PWD/stage" --strip
meson compile -C obj -j 8
meson install -C obj
BUILD
cp -cR "$base/finewine-runtime" Runtime
dll=Runtime/lib/dxmt/aarch64-windows/d3d11.dll
cp stage/aarch64-windows/d3d11.dll "$dll"
cmp "$dll" stage/aarch64-windows/d3d11.dll
LC_ALL=C grep -aq 'IDV_NATIVE_RENDER' "$dll"
plutil -insert graphics.dxmt.nativeControl -string v1 Runtime/runtime.json
plutil -replace id -string finewine-12.0-rc1-idv-9548c1c9b04b-native-v1 Runtime/runtime.json
if [[ "${2:-}" = --depth ]]; then
  LC_ALL=C grep -aq 'DXMT_IDV_DEPTH' "$dll"
  plutil -insert environment -json '{"DXMT_IDV_DEPTH":"v1"}' Runtime/runtime.json
  plutil -replace id -string finewine-12.0-rc1-idv-9548c1c9b04b-depth-v1 Runtime/runtime.json
elif [[ "$variant" = --super || "$variant" = --flow ]]; then
  LC_ALL=C grep -aq 'IDV Comparison' "$dll"
  plutil -insert graphics.dxmt.nativeComparison -string v2 Runtime/runtime.json
  plutil -replace id -string finewine-12.0-rc1-idv-9548c1c9b04b-super-v2 Runtime/runtime.json
  if [[ "$variant" = --flow ]]; then
    LC_ALL=C grep -aq 'DXMT_IDV_DEPTH' "$dll"
    plutil -insert environment -json '{"DXMT_IDV_DEPTH":"flow"}' Runtime/runtime.json
    plutil -replace id -string finewine-12.0-rc1-idv-9548c1c9b04b-flow-v1 Runtime/runtime.json
  fi
  if [[ "$2" = --ssao || "${2:-}" = --graphics ]]; then
    LC_ALL=C grep -aq 'idv_ssao' "$dll"
    plutil -insert graphics.dxmt.nativeSSAO -string v1 Runtime/runtime.json
    plutil -replace id -string finewine-12.0-rc1-idv-9548c1c9b04b-ssao-v1 Runtime/runtime.json
  fi
  if [[ "$2" = --graphics ]]; then
    LC_ALL=C grep -aq 'idv_nnao' "$dll"
    LC_ALL=C grep -aq 'idv_anime' "$dll"
    plutil -insert graphics.dxmt.nativeGraphics -string v1 Runtime/runtime.json
    plutil -insert graphics.dxmt.nativeDetail -string v1 Runtime/runtime.json
    plutil -replace id -string finewine-12.0-rc1-idv-9548c1c9b04b-graphics-detail-v1 Runtime/runtime.json
  fi
fi
plutil -convert json Runtime/runtime.json
python3 -I -B "$REPO/scripts/identityv/verify.py" Runtime
echo "Native runtime: $work/Runtime"
