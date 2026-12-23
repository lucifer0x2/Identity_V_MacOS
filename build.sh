#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
test "$(uname -m)" = arm64 || { echo 'Build on Apple Silicon.' >&2; exit 1; }
export CLANG_MODULE_CACHE_PATH="$PWD/.build/clang"
export GOCACHE="$PWD/.build/go"
export GOTOOLCHAIN=local
mkdir -p "$PWD/.build"
stage="$(mktemp -d "$PWD/.build/package.XXXXXXXX")"
app="$stage/IdentityV.app"
fork="$PWD/.identityv/FineWine.app"
source="$fork/Contents/Resources"
test "$(plutil -extract CFBundleIdentifier raw "$fork/Contents/Info.plist")" = io.github.lucifer0x2.FineWine
test "$(plutil -extract FineWineChannel raw "$fork/Contents/Info.plist")" = local
codesign --verify --strict "$fork"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "$CLANG_MODULE_CACHE_PATH"
cp Resources/Info.plist "$app/Contents/Info.plist"
# Package the verified runtime and license notices only. The profile stays private.
. Tools/graphics-runtime.sh
(
    REPO="$(cd -P ../FineWine && pwd)"
    . "$REPO/scripts/lib/sources-lock.sh"
    lock_load
    lock_check sourceLockSHA256 "$(plutil -extract sourceLockSHA256 raw "$graphics/runtime.json")" "$LOCK_SHA256"
    cmp "$REPO/finewine-sources.lock" "$graphics/share/finewine/finewine-sources.lock"
    python3 -I -B "$REPO/scripts/identityv/verify.py" "$graphics"
)
cp -cpR "$graphics" "$app/Contents/Resources/Runtime"
cp -cpR "$source/Licenses" "$app/Contents/Resources/"
install -m 644 "$graphics/share/finewine/Anime4K.txt" "$app/Contents/Resources/Licenses/Anime4K.txt"
chmod -R a+rX "$app/Contents/Resources"
# Reuse the game's macOS icon from the installed client. Keep the artwork
# local and allow a clean checkout to build before the game is installed.
icon=".identityv/loadingbay/prefix/.finewine-apps/program/dwrg.app/Contents/Resources/AppIcon.icns"
if [[ -f "$icon" ]]; then
    test "$(shasum -a 256 "$icon" | cut -d' ' -f1)" = b10864cefe6aba0c9c3cb0a0987a45b3e0842865a38e7e82d79e03f87569b539
    install -m 644 "$icon" "$app/Contents/Resources/IdentityV.icns"
    plutil -insert CFBundleIconFile -string IdentityV.icns "$app/Contents/Info.plist"
fi
for cpu in 386 amd64; do
  GOOS=windows GOARCH="$cpu" CGO_ENABLED=0 go build -trimpath -ldflags="-s -w -H=windowsgui" \
    -o "$app/Contents/Resources/check-$cpu.exe" Probes/main.go
done
GOOS=windows GOARCH=amd64 CGO_ENABLED=0 go build -trimpath -ldflags="-s -w -H=windowsgui" \
  -o "$app/Contents/Resources/gamepad.exe" Gamepad/{main_windows,input_windows,mapping}.go
swiftc -O -swift-version 5 -target arm64-apple-macosx26.0 -parse-as-library \
  Sources/*.swift -o "$app/Contents/MacOS/IdentityV"
/usr/bin/codesign --force --sign - "$app"
touch "$app"
/usr/bin/codesign --verify --strict --deep "$app"
"$app/Contents/MacOS/IdentityV" --doctor
/usr/bin/file "$app/Contents/MacOS/IdentityV" "$app"/Contents/Resources/*.exe
if [[ -e IdentityV.app ]]; then mv IdentityV.app "$stage/IdentityV.previous"; fi
if ! mv "$app" IdentityV.app; then
    if [[ -d "$stage/IdentityV.previous" ]]; then mv "$stage/IdentityV.previous" IdentityV.app; fi
    exit 1
fi
