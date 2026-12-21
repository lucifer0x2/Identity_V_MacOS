#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
test "$(uname -m)" = arm64 || { echo 'Build on Apple Silicon.' >&2; exit 1; }
export CLANG_MODULE_CACHE_PATH="$PWD/.build/clang"
export GOCACHE="$PWD/.build/go"
export GOTOOLCHAIN=local
app="$PWD/IdentityV.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "$CLANG_MODULE_CACHE_PATH"
cp Resources/Info.plist "$app/Contents/Info.plist"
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
/usr/bin/codesign --verify --strict "$app"
/usr/bin/file "$app/Contents/MacOS/IdentityV" "$app"/Contents/Resources/*.exe
