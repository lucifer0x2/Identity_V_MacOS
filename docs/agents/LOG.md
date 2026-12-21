# IdentityV work log

[Initial launcher work and runtime verification](launcher-history-2026-12-20.md) covers the first ARM64 package and Terminal checks.

[Standalone client and installer investigation](standalone-history-2026-12-20.md) covers the retired client and the decision to test the verified Loading Bay payload.

[Loading Bay history](loadingbay-history-2026-12-21.md) covers Task 002 through the first resolution check.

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

### Investigate DLSS 5 feasibility — 2026-12-21

Created `research/dlss5-feasibility` from `feature/gamepad-mapping` at 1160033. Compare NVIDIA's neural rendering path and community implementations against the M3 Pro, the updated client and DXMT. Record evidence, constraints and a testable recommendation in `docs/dlss5-feasibility.md` and this log. Keep Task 003 pending and preserve the live setup.

### Verify DLSS and MetalFX paths — 2026-12-21

`rg --files`, `objdump -p`, `rg -a` and Python checked 723 working files, two PE import tables, engine strings, nightly exports and both runtime bundles. Five NeoX logs recorded failed NGX initialization. The engine contains D3D11 Super Resolution names. No DLSS 5 NR path was established. The nightly includes the MetalFX bridge. Task 003 excludes it. See [DLSS 5 feasibility](../dlss5-feasibility.md) for the source comparison and test sequence.

Native Swift MetalFX support checks passed. Running `swift -module-cache-path "$PWD/.build/clang" .build/dlss5.*/temporal.swift` on synthetic color, depth and motion completed six temporal dispatches at 720p to 1080p. All six RGB readbacks passed. Kept the one-off probe and raw output private under `.build`. `./test.sh` passed Go tests and vet, Swift checks, seven Python tests and ARM64 bundle verification. Local links resolved. Source and documentation checks with curl returned HTTP 200. The community experiment was read via web.

### Stop after the DLSS 5 assessment — 2026-12-21

No model input was present in the checked packages. No community executable, Wine, game or capture session was started. NR inference, temporal SR in the game, latency and sustained performance remain unverified. The active profile, installers and Task 003 trial remain unchanged.

### Integrate native presentation controls — 2026-12-21

Review and pull the fork's terrain changes, test live graphics switching and adapt the supported effects to the Identity V client in an isolated trial. Keep Task 003, the nightly and game installations intact. Plan to add a DXMT patch and build helper under Tools, a Swift render control and panel under Sources, a trial command and tests. Update Launcher, Runner, Command, test.sh, README, AGENTS and this log. Verify Metal output, D3D11 presentation, switching and rollback separately from gameplay.

### Verify Native SDR integration and stop before login — 2026-12-21

Reviewed the fork diff, fetched origin/research/dlss5-terrain and fast-forwarded 7138f2d to 414fbec. Both policy suites passed (5 and 15 tests). The viewer's smoke and drag runs passed. Native replay passed on both test runs. The full suite stopped twice on MetalFX Temporal frame 55 seek. See [Native rendering](../native-render.md) for measurements and exclusions.

Tools/Render/build.sh rebuilt ARM64X DXMT offline from the retained Task 003 tree after redirecting the Metal module cache. The sandbox denied external xcrun cache writes. Verification passed on 45 native binaries. diff -qr showed only runtime.json and the ARM64X d3d11.dll changed. ./build.sh, --doctor and Native Identity V.command --prepare passed, including four guest probes. Wine logged nodrv_CreateWindow during shell initialization. The trial launcher opened through LaunchServices and reached the login window twice. Both runs exited 0. The UI and --render each switched modes on the first live process. SUPER persisted on relaunch and the final mode is OFF.

./test.sh passed Go tests and vet, Swift checks, live mapped-byte and Metal pixel tests, seven Python tests and ARM64 bundle verification. bash -n, git diff --check and shasum -a 256 -c passed. The live runtime manifest, selection and client executable matched. Raw build, probe and measurement logs stay private in .build/render and .build/native-trial. Removed login captures. No account interaction or promotion. Retain the nightly pending gameplay, video, audio, input and frame pacing verification.

### Check perceived SUPER strength — 2026-12-21

Investigate the user's report of little visible difference without changing the selected mode. Reviewed the three latest trial client logs with rg, checked the mode byte and compared the shader and previous sidebar measurements. Two sessions logged SUPER at both 1334 × 750 and 1512 × 949. The latest logged ON and the saved byte is 1. One earlier SUPER log also reported MetalFX spatial scaling to 3024 × 1898. Do not assume a fixed scale across sessions. The sidebar measurement covers only the login screen. No in-match comparison, configuration change or relaunch.

### Publish the Native SDR trial — 2026-12-21

The user requested commit and push followed by recommendations for improving SUPER. Verify source and tests on research/dlss5-feasibility. Keep private trial data, generated artifacts, installers and logs out of Git. Leave the current rendering settings unchanged.

### Verify Native SDR publication contents — 2026-12-21

./test.sh passed on M3 Pro, including Metal readbacks. bash -n passed for both new scripts and both top-level build and test scripts. The fork's two policy suites passed 5 and 15 tests. git diff --cached --check passed against HEAD and origin/feature/gamepad-mapping. Reviewed the 19 trial files and the preceding feasibility notes for publication. All changed code files are below 200 lines. DXMT's swap chain code confirms that automatic spatial scaling can change after startup. Updated the trial notes accordingly. Publish only the research branch.

### Plan Task 004 for the next session — 2026-12-21

The user requested a written plan for another session. Record the rendering roadmap, depth feasibility criteria and verification steps in PLAN.md and a new handoff. The published IdentityV baseline is 6e43b2e on research/dlss5-feasibility. The local FineWine fork is at 414fbec.

### Hand off Task 004 — 2026-12-21

Updated [PLAN.md](../../PLAN.md) and added [Task 004](../../tasks/004-native-super-handoff.md). The next session starts with scene depth validation and can continue with a same-frame comparison and adjustable color effects independently. git diff --check, a Python local link and anchor check, bash -n on the command block and wc -l -c AGENTS.md passed. Documentation only. No build, guest execution, runtime switch or publication.

### Start Task 004 phase 1 — 2026-12-21

Investigate scene depth only. Preserve the planning edits, nightly, existing trials and client data. Add Tools/Render/DepthTrace.hpp, depth.patch and a trace analysis tool, Tests/DepthGuest.cpp and trace checks. Extend Tools/Render/build.sh and Native Identity V.command for an isolated opt-in candidate. Record the decision in docs/native-depth.md, update AGENTS.md and this log. The launcher and gamepad helper are open in the original trial. All five logged game processes exited 0 and no dwrg process was found. Fork policy suites passed 5 and 15 tests before work.

### Verify Task 004 phase 1 — 2026-12-21

Tools/Render/build.sh with --depth passed the offline build and 45 native checks. The sandbox denied external xcrun cache writes. diff -qr found only the manifest and ARM64X d3d11.dll changed versus Task 003. cmp confirmed the installed DLL. ./build.sh, --doctor and Native Identity V.command --depth --prepare passed both guest architectures and both D3D11 probes despite Wine window errors at initialization. LaunchServices rejected a script-only fixture. A signed ARM64 launcher resolved it. bash Tests/depth-guest.sh passed three runs, including fixed 2× MetalFX. Replayed the final analyzer assertions on all three retained logs.

The first game run reached login, resized twice, switched OFF → ON → SUPER → OFF and exited 0. The user handled login on relaunch and confirmed training. python3 -B Tools/Render/depth.py and a bounded frame review found intermediate D24S8 with no depth writes to the presented buffer. See [depth evidence and limits](../native-depth.md). Keep color only. No measured gameplay FPS, depth sampling cost or pixel alignment in game.

### Enable gamepad and stop Task 004 phase 1 — 2026-12-21

At the user's request opened the depth launcher's UI alongside its running CLI and enabled Gamepad. Verified the helper in the depth prefix and Active status. Leave the game and launcher open for the user. The original trial remains separate. ./test.sh passed Go tests and vet, Swift checks, Metal readbacks, 13 Python tests and ARM64 bundle checks. Both fork suites passed again. bash -n, git diff --check in both repositories, git apply --check on the retained source and shasum -a 256 -c for the nightly manifest, live selection and working executable passed. Raw evidence remains in .build/depth and .build/depth-trial. No runtime promotion or publication.

### Start Task 004 phase 2 — 2026-12-21

Build an isolated color comparison using a private APFS clone of the idle phase 1 prefix to retain local login state. All three depth client runs exited 0. No client or Wine server found. Preserve the source, nightly, Task 003 and original trial. Avoid account actions. The fork policy suites passed 5 and 15 checks.

Plan to add Tools/Render/Comparison.hpp, Comparison.metal, comparison.patch and a prefix clone helper. Extend Tools/Render/build.sh, Native Identity V.command, Sources/{NativeRender,NativePanel,Runtime,Runner,Command}.swift and Tests/{NativeRenderTests,NativeMetal}.swift. Add comparison fixtures and test wiring, docs/native-super.md and update AGENTS.md and this log. Check v1 compatibility, live state, same-frame pixels, guest execution and rollback.

### Verify Task 004 phase 2 — 2026-12-21

See [Native SUPER](../native-super.md) for the comparison and procedures. Tools/Render/build.sh with --super compiled offline. The sandbox denied external xcrun cache writes and the upstream build emitted warnings. All 45 native checks passed. diff -qr against Task 003 found changes only in runtime.json and the ARM64X d3d11.dll. cmp matched the deployed DLL and staged comparison sources. ./build.sh and --doctor passed. Preparation verified 2,584 independent files and drive mappings before the new prefix ran. All four guest probes passed despite Wine shell window errors.

bash Tests/depth-guest.sh with --super passed legacy, direct, live switches, resize, zero strength and fixed spatial scaling. Disposable CLI tests passed both old/new combinations, malformed arguments and persistence. A repeated prepare reached mkdir before failing because Bash 3.2 ignored a failed compound test under set -e. Added explicit exits and verified rejection before creation. Added SUPER Identity V.command for Finder. ./test.sh passed Go tests and vet, Swift type checks, mapped controls, Metal pixel and motion assertions, 13 Python tests and ARM64 bundle checks. Both fork suites passed again. Shell syntax checks, git diff --check in both trees and local link checks passed. All changed handwritten code is below 200 lines.

### Stop Task 004 phase 2 — 2026-12-21

The UI selected SUPER, split and 65%, confirmed by --status. Launched the real client with SUPER 100% split. The user noticed the midpoint. Switched to full via CLI and verified the change on the same process. The game reached login success and battle initialization, scaled to 3024 × 1898 with MetalFX and exited 0. Left the launcher and gamepad helper running. No account actions by the agent. shasum -a 256 -c matched all 15 baseline files across the nightly and two earlier trials. No promotion or publication. Retain private evidence under .build/super, .build/depth and .build/super-trial. Game relaunch, matched training quality and sustained FPS remain open.

### Add menu bar switching to the SUPER trial — 2026-12-21

Expose OFF, ON and SUPER from the macOS menu bar through the same control used by the launcher. Add Sources/NativeMenu.swift and Tests/NativeMenuTests.swift, connect Sources/NativePanel.swift, test.sh and update docs/native-super.md and this log. Refresh only the prepared trial launcher, retaining the existing runtime, login profile and gamepad configuration. The game has exited.

### Verify menu bar switching and stop — 2026-12-21

./build.sh passed. Staged a signed SUPER launcher and retained the previous app privately. diff -qr found only the launcher executable changed. Restarted the launcher and restored the gamepad helper to Ready. The accessibility tree showed IDV, all three modes and the split toggle. The UI driver routed the extra menu through the application menu and could not click it. Tested AppKit menu dispatch on a disposable profile instead. The test initially lacked an NSApplication instance. With it initialized, ./test.sh passed including OFF, ON, SUPER, split, externally updated strength and mode checkmarks. No game relaunch or fullscreen click test.

codesign --verify --strict, bash -n test.sh, git diff --check and shasum -a 256 -c passed for the selected checks. The SUPER manifest, executable and control match the pre-update copies. The current request remains SUPER 100% full. All changed code is under 200 lines. Local evidence stays under .build/super/menu.

### Publish Task 004 phases 1 and 2 — 2026-12-21

The user requested a new branch, commit and push before phase 3. Created feature/task-004-native-super from 6e43b2e. Include the planning, depth trace, SUPER comparison, menu and related tests and notes. Keep trial data, binaries and raw evidence private.

### Verify publication and start Task 004 phase 3 — 2026-12-21

git ls-remote matched a611008 on the new branch. git diff --cached --check, bash -n, ./test.sh (including Metal and 13 Python tests) and both fork policy suites (5 and 15 tests) passed. Replaying the three phase 1 logs with Tools/Render/depth.py found no direct depth in 29, 199 and 94 samples. Both SUPER clients exited 0. No game or Wine server was running.

Trace intermediate color dependencies in a separate --flow trial. Keep gameplay color-only until depth and HUD alignment are proven. Plan edits to Tools/Render/{DepthTrace.hpp,depth.py,build.sh}, Native Identity V.command, Tests/{DepthGuest.cpp,depth-guest.sh}, test.sh, AGENTS.md and this log. Add Tools/Render/{flow.patch,flow.py}, Tests/{test_flow.py,Contact.metal,Contact.swift} and docs/native-contact.md. Check D24S8, copies, resource bindings, resize, scaling and a synthetic contact shadow with Metal timings. Preserve all existing trials.

### Check Task 004 phase 3 in the client — 2026-12-21

The isolated client reached the Login window and exited 0 via Quit dwrg. All 50 samples lacked a depth route. Training needs the user to log in. Add a color-only notice to Sources/{NativeRender,NativePanel,Command}.swift and Tests/NativeRenderTests.swift for the flow profile. Link the report in README.md. Refresh only the new trial launcher after rebuilding. Also correct a test import that passed discovery but failed direct module invocation.

### Investigate Task 004 phase 3 input overflow — 2026-12-21

Reopened the game for the user. The direct client command omitted the controls, so opened the matching UI as a separate process and verified the IDV menu and active mode. Some early draws exceeded 16 texture inputs. Reject incomplete presents and build a separate 128-slot variant with 1,024 groups. Keep the running trial intact. Move fixture shader code to Tests/DepthShaders.hpp and exercise high slots with repeated color inputs and depth bound together.

### Verify Task 004 phase 3 and stop — 2026-12-21

See [Native contact](../native-contact.md) for measurements and the fallback decision. Both real client sessions exited 0. Tools/Render/flow.py and a bounded Python replay confirmed 20 complete samples with joint color and depth inputs, 19 metadata paths and one subsequent ALWAYS write. No synchronized in-game depth image, proven HUD boundary, matched visual review or sustained game timings. Keep SUPER color-only. The isolated Metal probe passed with synthetic inputs and verified guest readback.

Tools/Render/build.sh --flow completed twice offline with upstream warnings and denied external cache writes. ./build.sh, --doctor, --flow --prepare, both guest architectures and both D3D11 probes passed despite Wine shell window warnings. bash Tests/depth-guest.sh with --flow passed on the initial build and on a disposable prefix for the expanded build including the 18-input test. Verified live switching and persistence. ./test.sh passed Go tests and vet, Swift type checks, AppKit, Metal, 19 Python tests and ARM64 checks. The fork policy suites passed 5 and 15 tests.

After the user quit, ps and lsof confirmed the flow trial was idle. Preserved its original runtime and updated only its ARM64X D3D11 DLL. The manifests differed in serialization and matched as JSON. With lock_load in Bash, verify.py passed 45 native checks. cmp, codesign --verify --strict, bash -n, git diff --check in both trees, local link checks and shasum -a 256 -c passed for the selected files. The flow client and settings and 15 baseline files matched. Signed launcher copies matched after removing signatures on disposable copies. No game relaunch on the expanded DLL. All changed code files are within 200 lines. Raw evidence stays in .build/phase3. Phase 3 remains local on feature/task-004-native-super.

### Add an experimental SSAO switch — 2026-12-21

The user requested a working toggle for testing. Build a separate opt-in trial with a clone of the idle flow prefix. Insert one Metal pass after the joint color and depth draw and before later draws. Check same-frame evidence, split, live switching, missing depth and rollback. Both fork suites passed before work.

Plan Tools/Render/{SSAO.metal,SsaoMatch.hpp,SsaoPass.hpp,ssao.patch,DepthTrace.hpp,Comparison.hpp,build.sh,clone-prefix.py}, Sources/{Runtime,Runner,Command,NativeRender,NativeMenu,NativePanel}.swift, Tests/{NativeRenderTests.swift,NativeMenuTests.swift,DepthGuest.cpp,depth-guest.sh,SsaoGuest.hpp}, the Native and SSAO commands, README, docs/native-contact.md, AGENTS.md and this log.

### SSAO switch verification and stopping point — 2026-12-21

The [SSAO trial](../native-contact.md#try-ssao) has a separate launcher, runtime and private clone of the idle flow prefix. The build resumed after replacing an unsupported Metal dot call. The native checks passed for 45 files. Only the manifest and d3d11.dll differ from the locked runtime. ./build.sh, --doctor, --ssao --prepare, both D3D11 probes and codesign --verify --strict passed. The compiler reported external cache write denials. Raw build and test evidence stays in .build/ssao and .build/depth.

The x64 guest uses Tests/DepthShaders.hpp for fixture shaders. bash Tests/depth-guest.sh with --ssao passed with direct output and IDV_TEST_SPATIAL=1. Full view changed 624 pixels and split changed 312 on the right. Bypass checks and switching off restored the reference. ./test.sh passed twice, including Swift, AppKit, Go tests and vet, Metal, 19 Python tests and ARM64 checks. Both fork suites passed again. The selected baseline and flow file digests matched.

Opened SSAO Identity V.command and verified the launcher checkbox on and off with --status. Left the launcher open at SUPER 100% full frame with SSAO off for the user. No game session started in this profile during verification. In-game alignment, HUD separation and sustained performance remain open. Changes remain local on feature/task-004-native-super.

### Fade distant SSAO in Task 004 — 2026-12-21

The user reported strong distant edges in a practice screenshot. The active session reported SUPER 100%, spatial 3024 × 1898 and SSAO active, then off. Keep the running session intact. Plan Tools/Render/SSAO.metal, Tests/{DepthShaders.hpp,DepthGuest.cpp,SsaoGuest.hpp}, the trial selection in the Native command, clone helper and guest script if needed, docs/native-contact.md, AGENTS.md and this log. Test identical relative contacts at three depths in a fresh profile. Both fork suites passed before work.

### Verify the distance fade and stop — 2026-12-21

See [the revised shader and measurements](../native-contact.md#runtime-implementation-and-limits). Tools/Render/build.sh with --ssao passed the 45 native checks despite upstream compiler warnings and denied external cache writes. Only the ARM64X D3D11 DLL and JSON serialization differed from the original SSAO runtime. ./build.sh, ./test.sh, --doctor, --prepare and --check passed. The separate flow clone verified 2,579 files and mappings. Both fork suites passed again. All 20 selected baseline digests matched.

The first guest ran before the probe server exited and failed with a WINEMSYNC mismatch. A retry after shutdown passed. Matched the SSAO guest to the probe setting and repeated bash Tests/depth-guest.sh with --ssao immediately after --check, then with IDV_TEST_SPATIAL=1. Both passed. First-pixel blue losses were 41, 10 and 0 from near to far. The fourth pixel changed only near the camera. Raw evidence stays in .build/ssao-distance and .build/depth.

SSAO Identity V.command selects the new distance profile at SUPER 100% full frame with SSAO off. The existing game and launcher remained on the original profile. No in-game test of the new shader, matched frames or sustained timings yet. All changed code files are below 200 lines. Changes remain local.
