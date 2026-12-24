#!/bin/bash
# build-test-app.sh RUNTIME PROFILE RULES HELPERS OUTPUT.app [NOTE]
# Builds "Identity V Test.app": this launcher with another runtime, for a copy of the game that stands apart from the installed app.
#   RUNTIME  the runtime to try. PROFILE  folder with prefix/, the copy of the game. RULES  sandbox-exec rules that protect the
#   installed profile. HELPERS  a built IdentityV.app, for its probes, gamepad helper, notices and icon.
# Starts nothing. An existing OUTPUT.app is replaced only if it is a test app and does not run.
set -euo pipefail
[[ $# -eq 5 || $# -eq 6 ]] || { sed -n 2,7p "$0"; exit 2; }
for path in "${@:1:5}"; do [[ $path == /* ]] || { echo "Not an absolute path: $path" >&2; exit 2; }; done
runtime=$1 profile=$2 rules=$3 helpers=$4/Contents/Resources output=$5 note=${6:-Test build}
cd "$(dirname "$0")"
id=local.identityv.launcher.test
[[ $output == *.app && -f $runtime/runtime.json && -f $rules && -f $profile/prefix/drive_c/IDV-Check/dwrg.exe ]] || { echo "Something is missing." >&2; exit 1; }
lower() { tr '[:upper:]' '[:lower:]' <<< "$1/"; } # The launcher checks the same once more.
place=$(lower "$(cd -P "$profile" && pwd)"); installed="$HOME/Library/Application Support/com.netease.idv.finewine"
[[ ! -d $installed ]] || installed=$(cd -P "$installed" && pwd)
installed=$(lower "$installed")
[[ $place != "$installed"* && $installed != "$place"* ]] || { echo "PROFILE is the installed profile." >&2; exit 1; }
grep -q '^(deny file-read\* file-write\*' "$rules" && grep -q 'com.netease.idv.finewine' "$rules" || { echo "RULES do not protect the installed profile." >&2; exit 1; }
# Otherwise Wine would update the copy's Windows folder at the first start.
for file in xtajit.dll xtajit64.dll ntdll.dll; do cmp "$runtime/lib/wine/aarch64-windows/$file" "$profile/prefix/drive_c/windows/system32/$file"; done
[[ $(tr -dc 0-9 < "$profile/prefix/.update-timestamp") == $(stat -f %m "$runtime/share/wine/wine.inf") ]] || { echo "The copy belongs to another runtime." >&2; exit 1; }
replaceable() { # Whether OUTPUT is free, or a test app that does not run.
    local running
    [[ -e $output || -L $output ]] || return 0
    [[ ! -L $output && $(plutil -extract CFBundleIdentifier raw "$output/Contents/Info.plist") == "$id" ]] || { echo "Not a test app: $output" >&2; return 1; }
    running=$(ps -axo command=) && [[ -n $running ]] || { echo "Cannot tell what runs." >&2; return 1; }
    [[ $running != *"$output/Contents/"* ]] || { echo "The test app runs. Close it first." >&2; return 1; }
}
replaceable
mkdir -p .build/clang "$profile"/{home,tmp,cache,logs}
export CLANG_MODULE_CACHE_PATH="$PWD/.build/clang"
# Beside OUTPUT, so that both moves at the end are renames on one volume. Whatever ends the script, the old app comes back.
stage=$(mktemp -d "$(dirname "$output")/.test-app.XXXXXXXX")
finish() { [[ ! -e $stage/previous.app || -e $output ]] || mv "$stage/previous.app" "$output"; rm -rf "${stage:?}"; }
trap finish EXIT; trap 'exit 130' INT TERM HUP
app=$stage/Test.app; resources=$app/Contents/Resources
mkdir -p "$app/Contents/MacOS" "$resources"
info=$app/Contents/Info.plist; cp Resources/Info.plist "$info"
plutil -replace CFBundleIdentifier -string "$id" "$info"
plutil -replace CFBundleName -string "Identity V Test" "$info"
plutil -remove CFBundleURLTypes "$info" # The browser login belongs to the installed app.
plutil -insert CFBundleIconFile -string IdentityV.icns "$info"
plutil -insert IdentityVTestProfile -string "$profile" "$info"
plutil -insert IdentityVTestNote -string "$note" "$info"
mkdir "$resources/Runtime" # With /. a second try after a clone that failed halfway fills the same folder.
cp -cpR "$runtime/." "$resources/Runtime" 2>/dev/null || cp -pR "$runtime/." "$resources/Runtime"
cp -pR "$helpers/Licenses" "$helpers"/{check-386,check-amd64,gamepad}.exe "$resources/"
cp "$rules" "$resources/test-profile.sb"
chmod -R a+rX "$resources"
swiftc -O -swift-version 5 -target arm64-apple-macosx26.0 -parse-as-library Sources/*.swift -o "$app/Contents/MacOS/IdentityV" &
main=$!
swiftc -swift-version 5 -target arm64-apple-macosx26.0 Tools/BadgeIcon.swift -o .build/badge-icon
.build/badge-icon "$helpers/IdentityV.icns" "$stage/icon.iconset"
iconutil -c icns "$stage/icon.iconset" -o "$resources/IdentityV.icns"
wait $main
codesign --force --sign - "$app"
codesign --verify --strict --deep "$app"
"$app/Contents/MacOS/IdentityV" --doctor
replaceable
[[ ! -e $output ]] || mv "$output" "$stage/previous.app"
mv "$app" "$output"
echo "$output"
