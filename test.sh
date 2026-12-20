#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p .build/clang
export CLANG_MODULE_CACHE_PATH="$PWD/.build/clang"
swiftc -swift-version 5 -warnings-as-errors -target arm64-apple-macosx26.0 -typecheck Sources/*.swift
swiftc -swift-version 5 -warnings-as-errors -target arm64-apple-macosx26.0 \
  Sources/{Download,Frames,Local,LoginLink,Runner,Runtime}.swift Tests/Core.swift -o .build/core-tests
.build/core-tests
swiftc -swift-version 5 -warnings-as-errors -target arm64-apple-macosx26.0 \
  -typecheck Sources/{Local,Runtime}.swift Tools/Configure.swift
swiftc -swift-version 5 -warnings-as-errors -target arm64-apple-macosx26.0 \
  -typecheck Sources/{Local,Runtime}.swift Tools/Service.swift
python3 -B -m unittest discover -s Tests -p 'test_*.py'
plutil -lint IdentityV.app/Contents/Info.plist
codesign --verify --strict IdentityV.app
test "$(lipo -archs IdentityV.app/Contents/MacOS/IdentityV)" = arm64
echo "ARM64 signature and bundle checks passed"
