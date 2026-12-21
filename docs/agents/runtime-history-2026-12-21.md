# FineWine audit and Task 003 history

### Assess FineWine provenance — 2026-12-21

Review the installed standalone nightly without launching it. GitHub API queries via curl confirmed the immutable 79610e8 release, marked untested, and a successful Notarize step in [run 95](https://github.com/stoicswe/FineWine/actions/runs/50476232048). The release text also describes ad hoc signing. `shasum -a 256 .build/FineWine.zip` matched GitHub and the pin. Python zipfile compared all 5,573 installed files and symlinks with zero differences or extras. `readlink` confirmed Wine Z: maps to the host root.

`codesign --verify --strict` reported invalid signatures and also failed the system control /usr/bin/true with CSSMERR_TP_NOT_TRUSTED. Previous Terminal checks passed. spctl and stapler errored and syspolicy_check stalled and was stopped. Local Gatekeeper validation remains inconclusive. No source audit, runtime or security settings changes.

### Reconstruct the FineWine decision — 2026-12-21

Review the original choice and exposure after execution. Recovered assistant messages, `git show b9943a4:PLAN.md` and task 001 identify macOS 26, ARM64 Wine, FEX x86/x64 and DXMT without Rosetta as the selection criteria. The earlier launcher security review concerned a different project. No documented independent FineWine security assessment before execution was found.

`rg` on preserved logs confirmed a failed development check at 18:20 and valid on-disk signatures in Terminal at 18:21 before guest tests on December 20. Python checked nine current user and system LaunchAgent and LaunchDaemon plists. None referenced the selected names or showed changes from 18:00 to 00:30 local time. `log show` could not connect to logd. These limited checks cannot establish whether data left the host. No runtime or game started during review.

### Review FineWine source and external inputs — 2026-12-21

Audit fork 1469f5b and the earlier installed nightly source 79610e8 for suspicious behavior and external references. Keep the fork read-only. See the [report](finewine-audit-2026-12-21.md) and [source inventory](finewine-sources-2026-12-21.csv).

Git, rg, Python and nm checks found a clean fork 39 commits ahead, upstream update feeds, optional Patcher telemetry, prebuilt dependencies and host integration. No clear theft or unauthorized upload was identified in the reviewed code. No dynamic testing or binary equivalence proof. Python verified the inventory structure, all 62 fork lock settings, 148 license entries and both revision IDs. The generated CSV has 266 lines. No app, build or workflow was run.

### Separate the fork and remove upstream updates — 2026-12-21

Remove remote app and runtime updates, upstream integrations and IdentityV's original release downloader. Keep game updates and local data intact. Import upstream changes only on explicit request. Record the third-party approval rule globally for Codex and Claude Code.

### Verify local-only application updates — 2026-12-21

Removed IdentityV's acquisition code and rebuilt the launcher. The existing local runtime and game were preserved. The fork now has distinct identifiers, default app data and shortcut locations, no original release feed, no Patcher reporting or remote payload fallback, and manual release triggers. The existing license catalog was reconciled locally after verifying the four lock additions reuse the same compiler archive. Both global instruction files were read back with the approval rule. No commit or publication.

`./build.sh`, `./test.sh`, shell syntax checks, `git diff --check` in both trees and `plutil -lint` on 14 localization files passed. The fork's `python3 -I tests/check-local-fork.py` passed five tests. Isolated `swift build` runs produced both ARM64 debug executables with compiler warnings. A SwiftUI focused value key replaced an unavailable macro. `diff -qr` matched staged to local sources. A temporary Swift harness passed ten assertions for launch URLs, paths, Steam handoff and metadata. The three binaries had no matches for the reviewed updater, reporting and upstream strings.

Both selected `swift test` runs stopped at missing XCTest in Command Line Tools. No runtime rebuild, deployment, launch or network behavior test. The previous audit describes the original snapshots. The fork still uses external build inputs. No new dependency was installed.

Length review of inherited code above 200 lines follows. Keeping the edits local avoids unrelated restructuring of UI, runtime, CI and test modules. The new policy check and build metadata file are under 100 lines.

- Over 350 lines — AppModel, PatcherEngine, MainWindow, SteamPlay, SteamPlayTests, collect-licenses, AutomatedSetupView, AutomatedSetup, AboutSettings, ContentView, AppAlias, FineWineApp, RuntimeTests, MenuBarView, announce-discord-release and AutomatedSetupTests.
- 251–350 lines — ShellViews, both build-app scripts, PrefixDrives and post-bluesky-thread. 201–250 lines — RuntimeRegenerator and SteamToolChoiceTests.

### Build a local FineWine replacement — 2026-12-21

Build the local fork for IdentityV, verify the selected runtime and retain the installed bundle for rollback before switching. Keep installers, game files and prefixes intact. Confirm approval for unverified build inputs before use.

### Verify the offline FineWine app and identify the runtime blocker — 2026-12-21

Built the local 1469f5b working tree in private staging under .build with SwiftPM release mode and the fork's build-app.sh (BUNDLE_RUNTIME=0, SKIP_TESTS=1, no XCTest in Command Line Tools). Only the staged packaging commands used SwiftPM's --disable-sandbox for the nested sandbox restriction. diff -qr and cmp verified source and package parity. Swift emitted concurrency warnings. The five check-local-fork.py tests passed. codesign --verify --strict, lipo -archs and plutil confirmed ad hoc signing, ARM64 only and the fork identifier. Eight selected updater and reporting strings were absent from the executable. Logs retained locally.

xcode-select -p and xcodebuild -version showed only Command Line Tools. xcrun could not locate metal or metallib for DXMT. MoltenVK needs full Xcode. Other missing tools include CMake, Ninja, Meson, LLD, llvm-config and osslsigncode. df -h showed 39 GiB free. Awaiting third-party input approval. The app-only build cannot replace IdentityV's Wine runtime. No downloads, Wine execution, game launch or changes to the active 79610e8 installation.

### Retire the outdated standalone Identity V client — 2026-12-21

The user requested removal of the client that displayed the version warning. Check the old selection, Wine registry, desktop link and separate Loading Bay paths. Preserve the standalone prefix offline, both installers, historical logs, runtime, original distribution and playable copy.

### Verify standalone removal — 2026-12-21

The IdentityV2 game directory and selection were already absent. strings and rg identified the orphaned desktop link and Wine entries for IdentityV2. lsof found no open files in the old prefix. After checking independent C: mappings, moved the desktop link and renamed the standalone prefix into the ignored .identityv/retired-standalone-20261221 directory (1.0 GiB). The previous active paths are absent. The prefix retains its inode and the shortcut retains its SHA-256.

shasum -a 256 -c matched the Loading Bay selection, launcher, both dwrg.exe files, runtime manifest and both installers. find counted 444 files in the original distribution. No runtime or game process was started. The launcher still supports a fresh standalone installation.

### Assess the locked runtime sources — 2026-12-21

Review the fork's lock and build scripts, public release metadata and advisories before deciding whether to trust the build inputs.

### Verify selected FineWine pins and note remaining risks — 2026-12-21

Parsed 62 settings. GitHub release links matched the FEX, MoltenVK, mtld3d and llvm-mingw commit IDs. Published SHA-256 values matched the locked [llvm-mingw](https://github.com/mstorsjo/llvm-mingw/releases/expanded_assets/20261202) and [SDL2](https://github.com/libsdl-org/SDL/releases/expanded_assets/release-2.32.10) archives. These were metadata comparisons only. Direct curl requests to the GitHub API failed DNS resolution. Other pins and actual artifact contents remain unverified in this check.

rg found prebuilt inputs, lock overrides, version-only pip installs and GLib subprojects referenced by tag or branch. strings on the installed nightly identified libgstogg 1.24.4 and GnuTLS 3.8.3. Check vendor backports against [GStreamer SA-2024-0026](https://gstreamer.freedesktop.org/security/sa-2024-0026.html) and [GnuTLS advisories](https://www.gnutls.org/security-new.html) before trusting these versions. No proof of exposure or compromise. No dependency download, installation, execution or approval.

### Prepare the minimal locked FineWine build — 2026-12-21

Add a dedicated ARM64 Identity V build in the fork. Pin source revisions, tools, archives and Python wheels. Separate acquisition from compilation, omit unused components, and verify the policy offline before attempting an approved build. Preserve the active runtime and both Loading Bay trees.

### Verify pins and stop before compilation — 2026-12-21

The user approved the listed sources and Apple toolchain for this build. Automatic review initially rejected the direct GNU mirror. After explicit approval for FreeType 2.15.0 on download-mirror.savannah.gnu.org and mirror.accum.se, the staged archive matched. The requested [Xcode 26.6](https://developer.apple.com/documentation/xcode-release-notes/xcode-26_6-release-notes) build 17F113 uses SDK 26.5 build 25F70. Metal tools are resolved through that Xcode installation.

In the fork, see scripts/identityv/README.md. Fixed source IDs, exact Homebrew versions and bottle hashes, four wheel hashes and seven archive hashes. The minimal path drops the optional graphics stacks, Steam bridge, Mono and GStreamer. GnuTLS 3.8.14 needs separate libtasn1, now pinned to 4.21.0. objdump -p on the client engine identified Media Foundation, D3D9 and OpenGL imports. Check actual media playback before deployment.

dig and curl --resolve with TLS verification worked around resolver failures without changing system DNS. Compared all eight commit IDs with public API metadata. Verified 18 cached bottles, staged and rehashed seven archives and four wheels. A sandbox smoke test blocked a sibling file read and loopback connection, compiled an empty ARM64 program, and installed the wheels in a temporary venv. pip check passed. bash -n and git diff --check passed. python3 -I -B tests/check-local-fork.py passed 5 tests and tests/check-identityv-build.py passed 12. Private outputs are in the ignored build trees.

scripts/build-finewine.sh identityv build stopped at preflight. Apple requires an authenticated download. No full Xcode, metal or metallib was found. Homebrew install --dry-run failed resolving the logged-in user in this shell. Eight cached tools remain uninstalled. No full source checkout, runtime compile, deployment or game execution. Resume after the Xcode download and supported Homebrew installation in the login session. Keep the current nightly unchanged.

All new handwritten modules are under 200 lines. Inherited scripts retained their existing structure to keep changes focused. build-dxmt and build-mtld3d exceed 250 lines. build-finewine-deps, build-finewine-runtime, build-kosmickrisp and build-steam-bridge exceed 350 lines.

### Resume the locked runtime after Xcode installation — 2026-12-21

Verify Xcode and Metal, prepare the approved locked tools and source trees, and build and test as far as the host permits. Preserve the existing runtime until the candidate passes verification.

### Verify Metal and start offline compilation — 2026-12-21

The development shell could not reach Apple's asset service, resolve the Homebrew account or open Terminal. The user ran the local preparation command in Terminal. The Metal download and eight keg installs succeeded. The final xcrun shim still reported a missing compiler. The fork now checks the mounted system component 17F109 and both compiler and linker version 32023.883. A shader compiled and linked through the private xcrun adapter inside the sandbox. The Identity V host check passed for Xcode 17F113, SDK 25F70 and 18 kegs and bottles.

The user approved seven specific submodules. Git fetch with HTTPS resolution overrides, git fsck --strict and the cache-git recheck passed for all eight parent revisions and seven gitlinks. No recursive pulls. The offline stage imported fresh packs and checked the tree contents. A disposable patch test applied 178 Wine, 23 FEX, 21 DXMT and 54 Mesa patches, with a whitespace warning in Wine. Retained the logs and removed only the test copies. Swift test passed 7 selected tests per app under Xcode, with compiler warnings. The two Python suites passed 5 and 14 tests. Started the isolated build and its independent DXMT LLVM stage in parallel.

### Isolate pkg-config and restart Wine — 2026-12-21

The initial Wine configure probe discovered installed FFmpeg 9.1 through the default pkg-config search. Stopped make before packaging and isolated the object tree. Set PKG_CONFIG_LIBDIR, --without-ffmpeg and --without-gstreamer and reject host media flags before compiling. The new source configuration in a fresh object directory showed empty host FFmpeg and GStreamer flags, HAVE_FFMPEG undefined and no Homebrew paths in config.log. Windows FFmpeg sources remain part of the pinned Wine tree. Added a final load command check for host paths and media libraries.

GMP, Nettle, libtasn1, GnuTLS, FreeType, SDL2 and LLVM 15 built offline. ./test.sh passed with the new Xcode. SwiftPM release and app-only packaging passed with the fork identifier, ARM64 and strict ad hoc signature verification. No live switch.

### Pause the locked build and prepare Task 003 — 2026-12-21

At the user's request, stop work and leave [Task 003](../../tasks/003-locked-finewine-handoff.md) for another session. Wine built cleanly, 43 native files passed compatibility checks, cmp matched both FEX outputs and both DXMT builds finished. SPIRV-LLVM-Translator configuration failed on a missing shared target after the static install. The local pkg-config check found 2026.4.1 only with the private dependency path. No build process remains active. No candidate launch, runtime replacement or prefix change. Verified handoff shell syntax with bash -n.

### Resume Task 003 — 2026-12-21

Reuse Wine, FEX and DXMT. Resolve static SPIRV-Tools discovery, finish KosmicKrisp, package and verify the candidate on disposable data. Keep the nightly active pending live checks. Both fork policy suites passed before edits (5 and 15 tests).

### Build the static translator for Task 003 — 2026-12-21

Scoped PKG_CONFIG_LIBDIR to the private dependency prefix and cleared PKG_CONFIG_PATH for the translator call. The handoff's isolated resume command passed host checks. CMakeCache.txt showed SPIRV_TOOLS_FOUND=1, version 2026.4.1 and three private .a paths. Ninja installed libLLVMSPIRVLib.a. No dylib remained in the SPIR-V lib folder. All four pinned wheels installed locally and 54 Mesa patches applied. The sandbox denied xcrun cache writes outside the build tree.

Both Python suites passed again. bash -n, both git diff --check runs, ./test.sh and seven selected FineWine Swift tests passed. diff -qr and cmp matched staged sources, tests, packaging scripts, resources, Package.swift and the disposable launcher. Archived the closed standalone investigation above.

### Package Task 003 and defer live testing — 2026-12-21

The user locked the screen and will test later. Meson and Ninja completed all 592 steps. The full KosmicKrisp load test created a Vulkan 1.4.370 device on Apple M3 Pro. The sandboxed checks and independent runs of check-runtime-compat.sh and verify.py passed for 44 Mach-O files plus the driver. No unexpected host libraries, media links, components or external symlinks were found. cmp matched both FEX and six DXMT DLLs to their build outputs.

Packaged FineWine.app with build-app.sh under Xcode 26.6, BUNDLE_RUNTIME=required, local channel, 1469f5b-local, ad hoc signing and no notarization. Ran selected XCTest cases separately with SKIP_TESTS=1 for packaging. Preserved the GUI-only bundle. diff -qr and cmp confirmed the packaged runtime and three lock files. codesign --verify --strict and lipo passed for all 45 ARM64 runtime binaries. Both launchers and the candidate app passed strict verification. The real --doctor passed with the explicit candidate path and both installer hashes.

cp -cR created a separate APFS working copy. All 723 files had matching paths and sizes and distinct inodes. Before and after inventories matched for the live launcher, working copy and 444 originals. shasum -a 256 -c matched the live selection, runtime manifest and both selected executables. The ignored .build/Test-003.command passed bash -n, --doctor and synthetic routing checks after correcting the fixture's expected single-dash UI argument. The inherited build-kosmickrisp.sh is 583 lines. Kept the two-line fix next to its static dependency removal to avoid unrelated restructuring.

Stop before guest execution per user request. No Wine prefix was created for the candidate. The nightly remains active. See [Task 003](../../tasks/003-locked-finewine-handoff.md) for test commands. Both guest architectures, D3D11, login, video, audio, input, training, relaunch and performance remain unverified on this build.

### Publish Task 003 source changes — 2026-12-21

The user requested commit and push after the build. Record the local fork and the IdentityV launcher changes on feature branches. Keep bundles, private build paths, test data, installers, runtime and raw logs local.

### Verify Task 003 source publication — 2026-12-21

Pushed FineWine 6ddd8fe to feature/identityv-locked-runtime and IdentityV 2318d74 to feature/gamepad-mapping. git ls-remote matched both source commits. Both staged diff checks, bash -n, the fork's Python suites (5 and 15 tests) and ./test.sh passed. The final documentation commit records the source inventory, audit, archived history and handoff. No main branch update, release or live switch. Continue with user testing after unlock.
