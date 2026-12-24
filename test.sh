#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
runtime=IdentityV.app/Contents/Resources/Runtime
test -x "$runtime/bin/wine" && test -x "$runtime/bin/wineserver"
test ! -e IdentityV.app/Contents/Resources/loadingbay
test ! -e IdentityV.app/Contents/Resources/FineWine.app
. Tools/graphics-runtime.sh
test ! -L "$runtime"
cmp "$runtime/runtime.json" "$graphics/runtime.json"
cmp "$runtime/lib/dxmt/aarch64-windows/d3d11.dll" "$graphics/lib/dxmt/aarch64-windows/d3d11.dll"
cmp IdentityV.app/Contents/Resources/Licenses/Anime4K.txt "$graphics/share/finewine/Anime4K.txt"
IdentityV.app/Contents/MacOS/IdentityV --doctor
icon=".identityv/loadingbay/prefix/.finewine-apps/program/dwrg.app/Contents/Resources/AppIcon.icns"
if [[ -f "$icon" ]]; then
  test "$(plutil -extract CFBundleIconFile raw IdentityV.app/Contents/Info.plist)" = IdentityV.icns
  cmp "$icon" IdentityV.app/Contents/Resources/IdentityV.icns
  echo "Original dwrg application icon matches the bundled icon."
fi
mkdir -p .build/clang
export CLANG_MODULE_CACHE_PATH="$PWD/.build/clang"
export GOCACHE="$PWD/.build/go" GOTOOLCHAIN=local
go test Gamepad/mapping.go Gamepad/mapping_test.go
GOOS=windows GOARCH=amd64 CGO_ENABLED=0 go vet Gamepad/{main_windows,input_windows,mapping}.go
test -x IdentityV.app/Contents/Resources/gamepad.exe
swiftc -swift-version 5 -warnings-as-errors -target arm64-apple-macosx26.0 -typecheck Sources/*.swift
swiftc -swift-version 5 -warnings-as-errors -target arm64-apple-macosx26.0 \
  Sources/{Frames,GameImport,Local,LoginLink,NativeMenu,NativeRender,NativeSettings,Runner,Runtime,SceneEffects,TestProfile}.swift \
  Tests/{Core,LauncherProfileTests,NativeMenuTests,NativeRenderTests,TestProfileTests}.swift -o .build/core-tests
.build/core-tests
swiftc -swift-version 5 -warnings-as-errors -target arm64-apple-macosx26.0 -parse-as-library \
  Sources/{Local,TestProfile,GameDistribution,GameDownload}.swift Tests/GameDownloadTests.swift -o .build/download-tests
.build/download-tests
swiftc -swift-version 5 -warnings-as-errors -target arm64-apple-macosx26.0 -parse-as-library \
  Tests/{NativeMetal,DetailTests,DetailPreview}.swift Tools/Neural/{Frames,ComparisonView}.swift -o .build/native-metal-tests
.build/native-metal-tests
swiftc -swift-version 5 -warnings-as-errors -target arm64-apple-macosx26.0 -parse-as-library \
  Tests/Contact.swift -o .build/contact-tests
.build/contact-tests
./Neural\ Preview.command --test
if [[ -f ../FineWine/build/identityv-graphics/nnao_extras.zip ]]; then
  ./Graphics\ Preview.command --test
else
  swiftc -warnings-as-errors -swift-version 5 -target arm64-apple-macosx26.0 -parse-as-library \
    -typecheck Tools/Neural/{ComparisonView,Frames}.swift Tools/Graphics/*.swift
  echo "SKIP pretrained GPU checks. Prepare the graphics models explicitly to run them."
fi
swiftc -swift-version 5 -warnings-as-errors -target arm64-apple-macosx26.0 \
  -typecheck Sources/{Local,Runtime,TestProfile}.swift Tools/Configure.swift
swiftc -swift-version 5 -warnings-as-errors -target arm64-apple-macosx26.0 \
  -typecheck Sources/{Local,Runtime,TestProfile}.swift Tools/Service.swift
python3 -B -m unittest discover -s Tests -p 'test_*.py'
python3 -I -B ../FineWine/tests/check-identityv-render.py
plutil -lint IdentityV.app/Contents/Info.plist
codesign --verify --strict IdentityV.app
test "$(lipo -archs IdentityV.app/Contents/MacOS/IdentityV)" = arm64
if LC_ALL=C grep -aEq -- '--download|api\.github\.com/repos/' IdentityV.app/Contents/MacOS/IdentityV; then
  echo "Unexpected runtime download interface in the app" >&2
  exit 1
fi
echo "ARM64 signature and bundle checks passed"
