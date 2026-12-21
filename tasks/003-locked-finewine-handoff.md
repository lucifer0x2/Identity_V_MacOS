# Task 003 — Resume the offline FineWine build for Identity V

## Goal, workspace and authority

Resumed on 2026-12-21. The user requested a completed build and will test after unlocking the screen. Leave guest execution, game and launcher testing for that session. Replace the nightly only after PLAN.md checks pass. Reply in Vietnamese and write notes in English.

- IdentityV uses `feature/gamepad-mapping`. The sibling `../FineWine` uses `feature/identityv-locked-runtime` at [6ddd8fe](https://github.com/lucifer0x2/FineWine/commit/6ddd8fe762f9d4a4d23011c0b9ff2683e6820710). This records the source built as 1469f5b-local. Read both AGENTS.md files, PLAN.md, recent docs/agents/LOG.md entries, docs/REJECTED-APPROACHES.md and the fork's scripts/identityv/README.md. No original FineWine pulls, automatic updates, Rosetta or binary releases.
- The user approved locked WineHQ, FEX, DXMT, Mesa/Khronos, LLVM/MinGW, CodeWeavers, GNU, SDL2, TLS, Homebrew/PyPI and official Apple Xcode and Metal inputs. Only FreeType 2.15.0 on download-mirror.savannah.gnu.org and mirror.accum.se. Seven additional GitHub submodules authorized at exact FEX and DXMT gitlinks only, listed in scripts/identityv/inputs.py. No network needed. Ask before using any new uncertain source.
- Keep both installers, archived standalone prefix, original 444 files, playable APFS copy and live prefixes intact. Active `.identityv/FineWine.app` is still nightly 79610e8. No new Wine or game execution yet. Leave login, terms and system consent to the user.

## Current result and user test

The build is complete. Do not rebuild for testing. The local bundle is `.build/xc26.*/finewine-app/build/FineWine.app` under IdentityV. The isolated ARM64 runtime is `finewine-12.0-rc1-idv-9548c1c9b04b`. Strict signature checks, all 45 native file checks, manifest, links, lock copies, doctor and full Vulkan device creation on M3 Pro passed. See [the log](../docs/agents/LOG.md) for the remaining checks.

From IdentityV, after unlocking, quit any running game first. Use `./.build/Test-003.command` for the game or `./.build/Test-003.command --ui` for the controller panel and **Play Identity V**. Use `--check-loadingbay` alone to run just the probes. The private script checks signatures and supplies the explicit candidate path. On first game setup it runs the four probes, checks C: and moves only the disposable APFS clone into that prefix. The client route repeats the probes before launching. The normal launcher still uses the nightly. Keep this trial separate from the live app and do not change its saved runtime.

The private test folder is `.build/runtime-test.*`. Inspect its `.identityv/loadingbay/logs` and cloned client logs after testing. Wine's Z: can still access host files. The trial does not include the Loading Bay launcher or service. A separate test of their login flow remains pending. Leave credentials, consent and account interactions to the user.

## Resolved translator failure

Keep the completed `FineWine/build/idv.*` directory in place. The public identityv build target creates a fresh tree. Exclude dry-run folders when locating the completed build. The original setup failure is preserved under IdentityV/.build/idv-pins.*/resume. The reusable tree contains compile-clean.log and compile-resume.log.

1. LLVM 23.1.7 was found. SPIRV-Headers and SPIRV-Tools built. The translator's CMakeLists.txt lines 123–127 try pkg-config first, then CMake. The latter imports a shared target whose dylib scripts/build-kosmickrisp.sh deliberately removes for a static build.
2. The translator call in scripts/build-kosmickrisp.sh now uses `PKG_CONFIG_LIBDIR="$DEPS/lib/pkgconfig" PKG_CONFIG_PATH=`. CMakeCache.txt confirmed SPIRV-Tools 2026.4.1 and three static archives. The static-only checks passed. Meson found LLVMSPIRVLib 23.1.0.0 and SPIRV-Tools 2026.4.1.
3. Keep global pkg-config discovery off. The initial Wine configure selected Homebrew FFmpeg 9.1. Its object tree was discarded, with evidence retained in discarded-detection. The clean Wine build used --without-ffmpeg and --without-gstreamer, with empty host media flags and no Homebrew paths in config.log. Wine's Windows-side codec code is part of its locked commit. Wine warned about omitted gettext translations. The generic Vulkan warning needs live verification with the separately loaded KosmicKrisp driver.

## Retained results

- Xcode 26.6 (17F113), SDK 26.5 (25F70), Metal 17F109 (32023.883), 18 locked kegs and bottles passed. Ignore the old Prepare.command failure. The private xcrun adapter resolved the Metal shim issue and compiled real shaders. Do not change xcode-select. Cached under FineWine/build/identityv-inputs are 8 parent packs, 7 gitlink packs, 7 archives and 4 wheels. Strict Git and digest checks passed.
- GMP, Nettle, libtasn1, GnuTLS, FreeType, SDL2, LLVM 15, Wine 12.0-rc1, both FEX and both DXMT builds finished offline. cmp matched both FEX DLLs and all six DXMT DLLs to their build outputs. KosmicKrisp and manifest verification finished in the same build tree.
- The older GUI-only bundle is retained at IdentityV/.build/xc26.*/gui-only/FineWine.app. Evidence is in IdentityV/.build/idv-pins.*/resume. Fork tests passed 5 and 15 Python tests. IdentityV ./test.sh passed. Selected XCTest runs passed 7 tests per package with compiler warnings in the original build.

## Historical Bash recipe for rebuilding KosmicKrisp

Run the fork's two Python policy suites before edits and after. Check shell syntax and both git diffs. From IdentityV, the following recipe reconstructs the actual isolated environment and redoes only the KosmicKrisp stages plus final checks. It regenerates the private SPIR-V install. Use normal reviewed escalation for the sibling workspace and sandbox-exec. Never reapply Wine, DXMT or FEX patches to this tree.

```bash
set -eu -o pipefail
umask 077
cd ../FineWine
export REPO="$PWD"
. scripts/lib/sources-lock.sh
lock_load
test "$LOCK_SHA256" = "9548c1c9b04bf1df363496ee1145bc27d6f57be870905da3eae80a24ce8f0713"
/bin/bash scripts/build-finewine.sh identityv check
cd "${IDV_RESUME_DIR:?Set IDV_RESUME_DIR to the absolute path of the retained build directory}"
test -f finewine-runtime/lib/dxmt/i386-windows/d3d11.dll
test -f finewine-runtime/lib/wine/aarch64-windows/xtajit.dll
test -f kosmickrisp-deps/lib/pkgconfig/SPIRV-Tools.pc
work="$PWD"
tools="$work/tools"
for metal in /private/var/run/com.apple.security.cryptexd/mnt/com.apple.MobileAsset.MetalToolchain-v"$IDV_METAL_ASSET".*/Metal.xctoolchain/usr/bin; do test -x "$metal/metal" || exit 1; done
dev=/Applications/Xcode.app/Contents/Developer
/usr/bin/env -i PATH="$tools/bin:/usr/bin:/bin:/usr/sbin:/sbin" HOME="$work/home" TMPDIR="$work/tmp/" \
 LC_ALL=C BUILD_DIR="$work" IDV_PROFILE=minimal GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null GIT_TERMINAL_PROMPT=0 GIT_ALLOW_PROTOCOL=none \
 IDV_METAL_BIN="$metal" DEVELOPER_DIR="$dev" METAL_DEVELOPER_DIR="$dev" IDV_TOOLS="$tools" PYTHONNOUSERSITE=1 PIP_CONFIG_FILE=/dev/null PIP_NO_INDEX=1 \
 CLANG_MODULE_CACHE_PATH="$work/cache" SWIFTPM_MODULECACHE_OVERRIDE="$work/cache" RUNTIME_DIR="$work/finewine-runtime" RUNTIME_VERSION="idv-${LOCK_SHA256:0:12}" \
 STEAM_BRIDGE=0 KOSMICKRISP=0 PKG_CONFIG_LIBDIR="$tools/lib/pkgconfig" CMAKE_BUILD_PARALLEL_LEVEL=4 JOBS=8 REPO="$REPO" \
 /usr/bin/sandbox-exec -D "WORK=$work" -D "REPO=$REPO" -f "$REPO/scripts/identityv/build.sb" /bin/bash -eu -o pipefail <<'STEP'
. "$REPO/scripts/lib/sources-lock.sh"
lock_load
scripts="$REPO/scripts"
exec >> compile-resume.log 2>&1
for step in deps apply configure build install; do "$scripts/build-kosmickrisp.sh" "$step"; done
"$scripts/lib/runtime-components.sh" "$RUNTIME_DIR"
"$scripts/lib/check-runtime-compat.sh" "$RUNTIME_DIR" 26.0
python3 -I "$scripts/identityv/verify.py" "$RUNTIME_DIR"
cp "$REPO/finewine-sources.lock" "$scripts/identityv/host.lock" "$scripts/identityv/mesa-requirements.txt" "$RUNTIME_DIR/share/finewine/"
echo "Candidate verified at $RUNTIME_DIR"
STEP
```

## Acceptance and delivery

1. Inspect compile-resume.log, driver load-test result, manifest, native signatures and load paths. Record a light GPU test as limited. Verify the absence of host media libraries, unexpected components and external symlinks. Preserve both DXMT sets and the lock files.
2. Recheck staged Sources and Package.swift against the fork. Package in the private Xcode stage via finewine-app/scripts/build-app.sh with DEVELOPER_DIR pointing at Xcode 26.6, BUNDLE_RUNTIME=required and absolute RUNTIME_DIR for the verified candidate. Use local channel and 1469f5b-local provenance. Keep notarization off. Verify bundle, loader and server via codesign --verify --strict. Run IdentityV.app/Contents/MacOS/IdentityV --doctor with the explicit candidate path from the real project.
3. Use the disposable launcher with --check-loadingbay and explicit candidate app path to test x86, x64 and both D3D11 probes in a fresh prefix. The development shell has had GUI issues. Use logged-in Terminal if needed. No guest execution during policy tests. Verify login, video, audio, controller, training and restart on a separate working copy per PLAN.md before any replacement. Keep the previous runtime for rollback. Leave the live selection intact if checks fail or remain incomplete.
4. Record results and blockers in the log and run wc -l -c AGENTS.md. Keep raw evidence private.
