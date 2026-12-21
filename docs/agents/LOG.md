# IdentityV work log

[Initial launcher work and runtime verification](launcher-history-2026-12-20.md) covers the first ARM64 package and Terminal checks.

[Standalone client and installer investigation](standalone-history-2026-12-20.md) covers the retired client and the decision to test the verified Loading Bay payload.

### Resume task 002 on this Mac — 2026-12-20

Continue to gameplay using the official launcher in an independent prefix. Preserve the original 19 GiB game and selection. The initial digest, doctor and five strict signature checks passed here. Plan to add Tools/loadingbay.py and Tests/test_loadingbay.py for the pinned Inno 6.4.3 archive, edit Sources/Local.swift and Command.swift for profile selection, Run Identity V.command for preflight and Tests/Core.swift and test.sh for coverage. Runner and Runtime already use Local for prefix and logs. Update Launcher.swift if the route works, README.md, AGENTS.md and this log.

### Verify the archive and diagnose initial startup — 2026-12-20

`./build.sh`, shell syntax and `./Run\ Identity\ V.command --check-loadingbay` passed. Wine logged initialization errors but returned 37/37 and 38/38. A trial extraction and `python3 -B Tools/loadingbay.py` verified all 1,035 records, including 1,036 destinations and four AMD64 headers. Deployed 963 application files only. `--loadingbay` exited 0 but reported "loadingbayinstall.exe path not found". The pinned package's registry table identifies the actual versioned directory and channel. Add Tools/Configure.swift to populate just those original entries through Wine in the isolated prefix. No independent vendor repair guide found.

### Resolve the launch path and test graphics — 2026-12-20

The five HKCU product settings alone reproduced the path error. Adding the real InstallLocation per Inno Setup's Setup.Install.pas resolved it. Launching via the development shell logged nodrv_CreateWindow. Cua Driver launched the signed app with --loadingbay in the desktop session. The UI stopped at the splash and Wine logged a Vulkan vkCreateBuffer exception. Stopped only that test process. Test the second bundled Vulkan driver in Sources/Runtime.swift for LoadingBay. No service is registered yet.

### Open Loading Bay and target Identity V — 2026-12-20

KosmicKrisp passed the four probes and opened the Identity V page. Three LoadingBayWeb processes ran. The update response listed 1.5.26.11 as latest. The 16.39 GB installation defaulted to Z:. Configured a new C: folder through the package's game 40 InstallPath in the new prefix. The user authorized visible control of LoadingBay. A subsequent launch opened Store. Test the original game shortcut URI via Sources/Runner.swift and add a reversible profile picker in Sources/Launcher.swift.

### Verify the new profile and pause for user login — 2026-12-20

The launcher accepted the supplied game's URI via IPC. A cold launch with it reached My Game and requested login. The versioned launcher and web components ran without registering a service. Login, the displayed C: destination after configuration, official game download, service requirements, update, gameplay and relaunch remain unverified. Left Loading Bay open for the user. No account action taken.

Compared Loading Bay's 444 file records to the standalone tree using Python hashlib without writing to it. 130 matched, 288 were absent at those relative paths, 25 had different sizes and one differed in content. Both dwrg.exe and neox_engine.dll differed in size. The standalone digest comparison with NeoX2 covered another manifest. These results do not establish the cause of the warning.

`./build.sh`, `./test.sh`, `bash -n 'Run Identity V.command'`, `--doctor` and `--check-loadingbay` passed. Tests cover isolated launch arguments and environment, default rollback, mappings, invalid payloads and exit handling. Cua Driver confirmed Open Loading Bay and Play were enabled in their respective profiles after switching and restoring the original selection. The new C: drive remains separate. Raw deployment evidence, launcher logs, fixture results and screenshots remain private. Documented the commands in README.md.

### Diagnose the missing browser handoff — 2026-12-20

The user completed browser login but Loading Bay continued waiting. NSWorkspace listed zero applications for the loadingbay scheme. The original installer associates the scheme with LoadingBayLauncher.exe. The public store login page opens the mygame route for client login. Add a narrow, user-confirmed handoff in Resources/Info.plist, Sources/Launcher.swift, Sources/LoginLink.swift and Sources/LoginPrompt.swift with synthetic tests in Tests/Core.swift and test.sh. No browser data, manual ticket handling, custom authentication service or change to system defaults. A post-launch SHA-256 check confirmed all 963 deployed files.

### Verify the native URL handler — 2026-12-20

Added the native URL declaration and confirmation with the pinned launcher, strict runtime checks and isolated logs. Rebuilt, typechecked, passed Swift and Python fixture tests, bash syntax and doctor. NSWorkspace now reports only IdentityV.app for this scheme. Cua Driver confirmed a deliberately unrelated URL was rejected without a Wine launch. The user must initiate a fresh official sign-in from the waiting launcher. Keep all link values private.

### Confirm launcher sign-in and investigate the downloader — 2026-12-20

The user confirmed sign-in after the browser handoff. The official Identity V page appeared, with 45 GiB free. Install created the expected empty directories in C:\Loading Bay Games\Identity V. The log reached AriaDownloader but no file transfer was visible. Recheck progress before reproducing the original installer service step in Tools/Service.swift, limited to Wine's isolated service manager. Keep the service and game paths inside the new prefix.

### Investigate zero-byte installs — 2026-12-20

Wine sc query initially reported 1060. The original service passed SHA-256 and sc create, start and query returned 0 and RUNNING. The service restarted with the prefix and the user stayed signed in. Install stalled at the same AriaDownloader log entry. The public Loading Bay game 40 manifest exactly matched main_content from the official launcher response. A direct HTTPS CDN test matched dwrg.exe's byte count and MD5. Add Tools/StageGame.py to stage that unencrypted distribution privately and verify all files before using the official discovery flow. Never merge with the old client or mark an install complete manually.

### Stage the official game distribution — 2026-12-20

`python3 -B Tools/StageGame.py` started the 17,602,266,736-byte download. After testing HTTPS range requests, resumed through an Akamai edge returned by public DNS for the same official host. No host settings changed. Add publication checks in Tools/StageGame.py and synthetic tests in Tests/test_loadingbay.py. Require the same live manifest, exact inventory and file digests, an independent C: drive and an empty destination. Leave new files in staging if any check fails.

### Stop the transfer and remove the old installation — 2026-12-20

The user requested a stop, removal of the standalone game and manual installation in the UI. Stopped the staging process and its 16 curl children. Checked the saved target, separate drives, open files and links before removing the standalone IdentityV2 directory and its selection at 21:08. The verified installers, prefixes and Loading Bay remained. The original package SHA-256 still matched. No staged package was published. The earlier publication test moved a synthetic fixture only.

### Preserve remaining files and clear the download cache — 2026-12-20

The user then requested keeping the old game for fallback and deleting this download's cache. The previous deletion had completed. No game copy was found in the workspace. The remaining dwrg.exe in FineWine presence is a Mach-O helper. diskutil apfs listSnapshots and tmutil listlocalsnapshots found no snapshot on the volume. tmutil listbackups could not enumerate backups. No fresh installation or transfer started.

Checked against the pinned manifest, removed 16 partial files totaling 2,310,164,884 bytes, the empty staging tree and the temporary manifest. Python verified cache absence. df reported 63 GiB available. Left the user's Loading Bay session alone. Keep the original standalone installer for possible reinstallation. Stop here for manual installation.

### Diagnose the user's Install clicks — 2026-12-20

Read-only investigation of the manual installation. Filtered the launcher's private log with rg and Python. From 21:10:32 to 21:10:38 five starts reached AriaDownloader and received status 200 with 444 files and 17,602,266,736 bytes. ps showed the service and launcher, with no active downloadIPC or aria2c process at inspection. Both executables were present. The target contained zero files and df reported 61 GiB available. The stall predates the cache cleanup. The logs do not establish why the transfer never started. No new launch, click or download.

### Prepare a user-run download script — 2026-12-20

Add Download Identity V.command and Tools/GameTransfer.py, update Tools/StageGame.py, Tests/test_loadingbay.py, README.md and AGENTS.md. Provide visible progress, interruption and resume, and optional publication with explicit confirmation. Test against local fixtures only. A read-only manifest check matched the pinned 444 files and 17,602,266,736 bytes. The user will start the transfer.

### Hand off the manual downloader — 2026-12-20

`bash -n 'Download Identity V.command'` and its `--help` command passed. Read-only Python checks confirmed the isolated C: mapping, an empty destination, a working directory lock and the active launcher guard. `df -h .` reported 61 GiB free. `./test.sh` passed Swift checks, seven Python tests and ARM64 signature and bundle checks. Tests interrupted a synthetic transfer, resumed a partial with local curl and checked publication and refusal to replace existing data. A separate Python SIGINT probe stopped the synthetic pool with partial files intact. No live staging folder was created. The user controls download and publication. Full transfer, discovery and gameplay remain unverified.

### Verify and publish the user's download — 2026-12-20

The user completed the transfer and requested closing Loading Bay, moving the files and reopening it for verification. Python compared the live pinned manifest against the staging tree. All 444 files and 18 directories matched, including each file length and MD5. No partial or rejected files remained. The destination was empty. Quit Loading Bay through its application menu and started `./Download\ Identity\ V.command --publish`.

### Confirm discovery remains blocked — 2026-12-20

Publication exited 0. Python found all 17,602,266,736 bytes under the isolated C:\Loading Bay Games\Identity V folder and the preserved empty directory tree in staging. Cua Driver launched IdentityV.app with --loadingbay. All four execution and D3D11 probes passed. The page still offered Install. One click at 22:15:10 reached prepareDownloadPackageInfo40 and AriaDownloader. No downloadIPC, aria2c or dwrg process was visible in subsequent ps checks. The observed menus offered no import action. Store navigation did not visibly change the page. A fresh Python comparison against the pinned manifest found all 444 files intact after the click. The cause of the stall is unconfirmed. Left Loading Bay open for the user. No manual install status, game login or gameplay verification.

### Check the official client startup path — 2026-12-20

Investigate the downloader and the next supported route without changing installation status or the 444 original files. The Wine service query returned RUNNING, aria2c --version printed 1.36.0 and downloadIPC --help started its process, which was stopped after six seconds. The pinned manifest specifies dwrg.exe as startup_path. Use a local .build/check-official-client.command and a separate APFS clone to check default startup with no arguments. Leave any login, terms and security prompts to the user.

### Integrate the verified working copy — 2026-12-20

The APFS clone passed 444 size and MD5 checks. The original client in the working copy opened without arguments on ARM64 FineWine and FEX. Its own updater requested 4,922.05 MiB. D3D11 feature level 11_1, Apple M3 Pro, MetalFX and the DXMT cache were observed. Add an optional client route in Sources/Local.swift, Runner.swift, Command.swift and Launcher.swift, Run Identity V.command, tests and docs. Keep both prior launch routes independent. Guard against duplicate starts and keep the original 16.39 GiB distribution untouched.

### Verify client launch controls — 2026-12-20

`./build.sh`, `./test.sh` and `bash -n 'Run Identity V.command'` passed. The new Swift tests reject a wrong profile, missing file, link, changed executable and duplicate launch. Seven Python tests and the bundle checks passed. Running `./Run\ Identity\ V.command --client` during the active game passed all signature checks and refused the duplicate as intended. Cua Driver confirmed both buttons in the selected Loading Bay profile. A new manifest comparison checked separate file identities and all 444 original MD5 values during the game patch. Progress reached 27.56%. The running session was started before the app rebuild. A fresh play session via the new button remains to be tested.

### Confirm the initial game update — 2026-12-20

The game wrote `[patch] finished, error_code: 0-no_error` at 23:21:53. Confirmed only the game restart prompt. The client restarted itself with the updated engine. Its log reports DirectX 11, Apple M3 Pro, current version 2.0.3181587, app version 2.0.2863424 and display version 2.151.128695.3181587. The working dwrg.exe SHA-256 still matches the pin. Closed the release notes and observed first-run shader compilation. No agreement, account or region interaction. Removed the temporary local launch script after verifying the permanent controls.

### Review the live session and package the launcher — 2026-12-20

The user reports that the game runs well and requests a log review, a rebuilt app and a commit. Both the game and launcher are active. Inspect private evidence read-only, stage and verify the bundle separately, then replace the local build without closing the session. The workspace has no Git history. Initialize a local repository for source and documentation only. Update README.md, AGENTS.md and this log.

### Verify the session and local package — 2026-12-20

`rg` and Python checked the game, updater and Wine logs. The post-update session started at 23:22:08. A timeout at 23:33:10 recovered at 23:33:12.854 (2.63 s). WorldBattleTrain appeared at 23:36:44. Eight high_delay_info entries and some failed resource, shader and audio loads warrant monitoring. No fatal exception, GPU device loss or crash dump was found. macOS `log show` recorded a quit event from the Dock and exit status 0 at 23:41:32. The working dwrg.exe matched the SHA-256 pin.

Ran `./build.sh` and `./test.sh` in a clean staging directory. Swift checks, seven Python tests and bundle validation passed. `diff -qr` confirmed the staged sources and rebuilt bundle matched the originals. Swapped the app directories atomically and retained the earlier build privately. `bash -n` passed for both command files and both shell scripts. `./Run\ Identity\ V.command --check-loadingbay` passed all five signatures, doctor checks and x86/x64 execution and D3D11 probes (37/37 and 38/38). No game relaunch, full match, input, audio or sustained FPS test was performed during packaging.

### Save the first local revision — 2026-12-20

Updated PLAN.md and the launch notes. `git init -b main` created the local repository. Reviewed 32 staged text files and checked ignore rules with `git check-ignore -v`. The app, installers, build products, runtime, game data and private evidence remain local. `wc -l -c AGENTS.md` reported 48 lines and 4,394 bytes. Launcher.swift (204 lines) and Tests/Core.swift (215 lines) are unchanged and below the 250-line review threshold. Stop after committing the verified sources and documentation locally.

### Publish the initial source revision — 2026-12-20

The user requested publication to [Identity_V_MacOS](https://github.com/lucifer0x2/Identity_V_MacOS). The public repository had no branch history. GitHub CLI authentication returned HTTP 401. The configured Git transport was SSH and `git push --dry-run origin main:main` succeeded.

`git push --set-upstream origin main:main` published b9943a4. `git ls-remote --symref origin HEAD refs/heads/main` confirmed both references matched the local commit. Keep the source repository separate from the local app and game data. No release assets were uploaded.

### Check the current resolution — 2026-12-21

Determine whether 1080p is a limit. PLAN.md uses it as a benchmark target. Python read the saved resolution of 1334×750 from setting_data.json. `rg` checked Set render mode and MetalFX spatial upscaling in game and client logs. The latest launch used 1334×750 → 2668×1500. Earlier logs reached 1512×982 → 3024×1964. The maximum supported render resolution remains unverified. No settings changed or game launched.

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
