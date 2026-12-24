# IdentityV work log

[Initial launcher work and runtime verification](launcher-history-2026-12-20.md) covers the first ARM64 package and Terminal checks.

[Standalone client and installer investigation](standalone-history-2026-12-20.md) covers the retired client and the decision to test the verified Loading Bay payload.

[Loading Bay history](loadingbay-history-2026-12-21.md) covers Task 002 through the first resolution check.

[FineWine audit and Task 003 history](runtime-history-2026-12-21.md) covers source review, local-only updates and the locked runtime build.

[Initial graphics research and SDR trial](native-sdr-history-2026-12-21.md) covers feasibility, the first native controls and publication before Task 004.

[Task 004 graphics history](graphics-history-2026-12-21.md) covers depth, SUPER, SSAO and Detail through the phase 4 build.

### Package the Finder app with the original game icon — 2026-12-21

The user wants a .app with the original Identity V icon. Reuse the installed dwrg.app icon locally. Give the regular launcher a SUPER profile backed by the existing isolated SUPER runtime and prefix. Keep the original profile selections, launcher resources, installers and other trials available. Plan build.sh, Resources/Info.plist, Sources/{Local,Launcher,LauncherProfile,GamepadPanel,GamepadSession}.swift, Tests/{Core,LauncherProfileTests}.swift, test.sh, README, AGENTS and this log. Verify signatures, icon contents, profile routing and the Finder window.

### Merge SUPER and Loading Bay in IdentityV.app — 2026-12-21

The Finder icon and launcher header matched the original icon after a bundle timestamp refresh and explicit AppKit icon load. The initial app passed the four GUI probes. A fixture URL comparison needed normalized paths. The user found separate profiles confusing. Keep the main Loading Bay working copy, prefix and logs for all play modes. Install only the verified phase 2 runtime under the private state folder, preserve the old trial and nightly, and use one game action. Keep Loading Bay available for maintenance. Revise the Finder changes above plus Sources/{Command,NativeRender,NativePanel,Runtime}.swift, Run Identity V.command, SUPER Identity V.command and docs/native-super.md. Check the unified CLI, shared controls, rollback files, launch and gamepad routing.

### Verify the shared app and isolate a test blocker — 2026-12-21

Installed the verified phase 2 Runtime with cp -cR and compared it using diff -qr. The nightly and archived trials remain in place. Only the runtime was copied. The main game and maintenance launcher retain the existing Loading Bay prefix. Backed up registry files and the update timestamp before running checks. Both regular shortcuts now open the same app. The old trial remains available through Native Identity V.command --super.

./build.sh and --doctor for both runtimes passed. Finder showed the game icon, one Play Identity V button and the three Graphics modes. Tools offered Open Loading Bay and Run checks. The first Wine startup showed a Mono installation prompt that closed before a cancel action could be confirmed. No install was requested by the agent. Wine reported menu builder, Bluetooth and USB setup warnings. All four x86/x64 execution and D3D11 probes passed at feature level 11_0. The app binary and SUPER shortcut agreed after --render off, on at 75% split and super at 100% full frame. shasum -a 256 -c confirmed six unchanged baseline files.

./test.sh passed icon, Go, Swift, menu, control, unified runtime, prefix and saved preference tests twice before MTLCompilerService error 141 blocked the GPU suite. No shader changes. Separate swiftc checks for Configure and Service, 23 Python tests, bash -n, plutil, codesign, arm64, git diff --check and wc -l -c AGENTS.md passed. Changed code is at most 200 lines per file. Updated idle and check text after the first desktop run. No live client or match test. Raw evidence remains local in .build/unified and the private logs.

### Deliver the unified Finder app and stop — 2026-12-21

Rebuilt da915f8 with ./build.sh. Strict deep signature verification, plutil, cmp of the original icon, --doctor for the installed runtime, both --status paths and six baseline hashes passed. Reopened IdentityV.app in the desktop session. Confirmed one Play button, the original icon, SUPER at 100% with split off and Open Loading Bay under Tools. Run checks passed all four probes again without waiting for a setup prompt. Left the launcher open. The separate Metal test limitation above remains.

### Switch the installed FineWine bundle to the local fork — 2026-12-21

The user requests the local fork. The active FineWine GUI is nightly 79610e8. The main launcher already uses the phase 2 fork binaries, but generated dwrg, Loading Bay and gamepad links still point at the nightly bundle. No guest or Wine server was active. Stage the verified Task 003 local app with the phase 2 runtime, verify signatures and provenance, then preserve the original in private rollback storage. Align Sources/{Local,Runtime,Launcher,Command,Runner}.swift, Run Identity V.command and Tests/LauncherProfileTests.swift. Update README, native-super notes, AGENTS and this log. Verify the active GUI, helper paths, both architectures, D3D11, saved settings and client hashes. No upstream imports or account actions.

### Verify the installed local FineWine fork and stop — 2026-12-21

Staged the verified Task 003 local app, copied the phase 2 manifest and ARM64X d3d11.dll, compared the complete runtime with diff -qr and signed the staged app ad hoc. The fork verifier checked 45 native files. In this command session codesign reported an invalid signature for the original nightly and also failed the /usr/bin/true system trust control. The old signature result remains inconclusive. Preserved the nightly, detached runtime and three old links under .identityv/rollback-20261221. No original code imports, downloads, game modifications or system installations.

The original app's hidden windows did not accept Quit. After confirming no Wine guests or server, sent TERM only to the idle project nightly and confirmed it exited. Moved the local fork into .identityv/FineWine.app. Verified all 18 program links with realpath before and after desktop checks. Rebuilt with ./build.sh and reopened both apps. ps and lsof matched the installed fork. plutil confirmed the local bundle identifier. Strict deep codesign passed on both installed apps. --doctor and the GUI log identified the locked SUPER v2 fork. Tools → Run checks passed both architectures and D3D11 at 11_0, with menu builder and Bluetooth warnings. --status showed SUPER 100% full frame. cmp matched the prefix D3D11 DLL and shasum -a 256 -c matched the client, launcher, trial and archived nightly files.

./test.sh passed the icon, Go tests and vet, Swift type checks, AppKit, fork selection, metadata rejection and control tests before the separate Metal compiler service error 141. No shaders changed. Both fork suites passed twice (5 and 15). Separate Configure and Service type checks, 23 Python tests, bash -n, git diff --check and wc -l -c AGENTS.md passed. Changed code is at most 200 lines per file. Private evidence stays in .build/fork-active and the launcher logs. No account or gameplay testing. Both apps remain open.

### Embed the runtime and copy game data to Application Support — 2026-12-21

The user requests the fork runtime inside IdentityV.app and a full copy of the game under ~/Library/Application Support/com.netease.idv.finewine. Preserve the source on its original volume as a backup. Use the existing client and launcher, personal settings and game data only in the private profile. Stage the complete loadingbay directory, verify contents before switching, and keep the app free of personal data. Plan build.sh, Resources/Info.plist, Sources/{Local,Runtime,Command,Launcher,LoginLink,LoginPrompt}.swift, setup and profile tests, regular command shortcuts, documentation and this log. Preserve trial isolation. Verify the installed app and the source backup separately.

### Verify the installed bundle and independent game copy and stop — 2026-12-21

Copied the full loadingbay directory into private staging under Application Support with cp -pRP and a locked game folder. Compared 7,374 separate regular files (42,785,454,448 bytes) byte for byte, checked links, inventory and drive mapping, then published under com.netease.idv.finewine. Rebased 18 generated Wine links and seven registry references in the copy only. The final inventory of 8,396 original entries matched their original types, sizes, timestamps and link destinations. No changed game or installer files in the source.

./build.sh staged the embedded fork runtime and notices. Installed an independent copy at /Applications/IdentityV.app without replacing an existing app. Diff, strict deep signatures, plutil, --doctor, icon, original hashes and internal runtime symlinks passed. Opened the installed app and ran Tools → Run checks. All four execution and D3D11 probes passed at feature level 11_0. The new log was in Application Support and retained the menu builder and Bluetooth warnings. --status showed SUPER 100% full frame outside the workspace sandbox, which blocks opening that control for writing. Original backup remained unchanged. No game, login or second Mac test.

Added GameSetup and GameImport for first run with an existing trusted client folder. The regular shortcut and Tools/StageGame.py use the live profile. ./test.sh passed Go, Swift, menu, controls, synthetic relocation and import protection tests before the usual MTLCompilerService error 141. Separate Configure and Service checks, 23 Python tests, bash -n, git diff --check and wc -l -c AGENTS.md passed. Changed code stays within 200 lines per file. Evidence and one-time copy utilities are private in .build/portable. The local ad hoc build has no notarization.

### Remove the extra pre-update distribution — 2026-12-21

The user explicitly requests removal of the 16.39 GiB pre-update copy in Application Support. Compare the 444 files against the original workspace backup first. Keep IDV-Check, Loading Bay itself, settings, installers and the backup intact. Verify disk usage and the active client after removal.

### Verify duplicate removal and stop — 2026-12-21

The first size guard stopped before deletion due to a mistyped expected byte count. Measured both directories independently. They each contained 444 files and 17,602,266,736 bytes. The local cleanup script compared all files byte for byte and checked for open files with lsof before removing only the pre-update directory in Application Support. The backup inventory, active client inventory and pinned dwrg.exe SHA-256 matched after removal. du -sk for the active profile dropped from 41,795,016 to 24,605,244 KiB. df -k showed 50,358,508 KiB available. Raw evidence remains in .build/portable/remove-duplicate.log. No launcher changes or game launch.

### Prepare the current branch for publication — 2026-12-21

The user requested a commit and push of feature/task-004-native-super. Reviewed the six unpublished commits and the remaining documentation changes. git diff --check passed against the upstream branch. The outgoing file list excludes the app, runtime, game, installers and private logs. No code changes since the installed bundle checks. Push only the current branch to origin and compare the remote head with the local commit.

### Restore Task 004 and direct game setup — 2026-12-21

On main, restore all live graphics choices in the installed app and add a resumable first-run download from the pinned Loading Bay distribution. Keep one IDV-Check client, the official updater, login, old trials, backup and installers. No distribution or account actions. Both fork suites passed before changes. The public manifest still matches Tools/StageGame.py and both startup executable hashes match.

Plan Tools/Render/{Comparison.hpp,SsaoMatch.hpp,SsaoPass.hpp,live.patch,build.sh}, Sources/{Runtime,Runner,Command,NativeRender,NativeSettings,NativeMenu,NativePanel,GameSetup,GameDistribution,GameDownload,GameTransfer}.swift, Tests/{Core,NativeMenuTests,NativeRenderTests,GameDownloadTests}.swift, build.sh, test.sh, README, AGENTS and this log. Verify runtime, toggles, download safety and resume with temporary fixtures, package, verify installed app and keep rollback.

### Verify the restored launcher and stop — 2026-12-21

The previous package selected only the phase 2 runtime. Tools/Render/build.sh with --graphics built the locked v4 variant with explicit shadow selection and verified 45 native files. External xcrun cache writes were denied as before. The first package check needed the fork lock environment. Fixed build.sh to load it. A test script edit interrupted a running shell. The fresh ./build.sh and ./test.sh passed ARM64 packaging, signatures, Go, Swift, AppKit, Metal, Core ML, pretrained filters and 23 Python tests. Both fork suites passed again (5 and 15). See [installed controls](../native-graphics.md#installed-launcher).

The first disposable Wine prefix offered Mono. Disabled optional Mono and Gecko for probes only, matching the fork's test configuration. A fresh bash Tests/graphics-guest.sh run passed x86 and x64 execution, D3D11 and all four shadow and scaling cases with split, resize, depth rejection, zero and Detail. The installed --doctor, --check, --status, codesign --verify --deep --strict, bundle diff, bash -n, local links, both git diff --check commands and wc -l -c AGENTS.md passed. Changed code stays within 200 lines per file.

The Swift network test (.build/download-tests --network) verified the live manifest and resumed dwrg.exe from byte 1024. A second private test used an independent temporary APFS clone with the same partial file. It fetched the missing bytes, verified all 444 files (17,602,266,736 bytes), published IDV-Check in the disposable profile and verified both executables. No full network redownload. See [first launch](../../README.md#first-launch-on-another-mac). The legacy launcher stall remains separate.

Replaced the installed app by atomic exchange and preserved the old bundle in a private rollback directory. Verified all five menu entries and SUPER 100% full frame with extras off. Reopened the launcher and enabled the previously running gamepad helper. Installer and active executable hashes matched. No gameplay, account actions, second Mac or sustained timings. Private evidence remains in .build/restore and the disposable guest directories.

### Remove the workspace base game package — 2026-12-21

The user requested deletion of only the 16.39 GiB workspace distribution and confirmation of the new app build. Check the exact manifest inventory, open files, both IDV-Check copies and installed bundle. Update the current references in AGENTS, PLAN and README.

### Verify workspace cleanup and stop — 2026-12-21

Python checked the pinned manifest, all 444 sizes and MD5 values, 18 directories and 17,602,266,736 logical bytes. lsof +D found no open files. Removed only the matched files and directories. The backup (723 files) and active client (727 files) retained identical inventories and pinned executable hashes before and after. df -k showed no material increase in available space. APFS clones can retain shared blocks. Evidence is in .build/restore/workspace-cleanup.log.

The installed app passed codesign --verify --deep --strict, diff -qr against the workspace build, --doctor and --status. It uses graphics-detail-v2 and SUPER 100% full frame. No rebuild or game launch.

### Investigate native 120 FPS and analog movement — 2026-12-22

Check the installed international PC client's settings, actual timing records, graphics path, gamepad helper and public guidance. Keep the investigation read-only for the game and app. Use temporary files for the directional test and record the results in docs/pc-fps-input.md.

### Verify PC frame rate and stick mapping and stop — 2026-12-22

[Findings and training check](../pc-fps-input.md). NSScreen reported 120 Hz maximum. The game recorded 59.99 FPS over 443.47 seconds with high FPS enabled. The installed launcher --analyze returned 60.0 median FPS. A separate HUD counter check found no sustained 120 FPS. go test -v on temporary mapper copies passed the existing suite and a 360-angle sweep at three dead zones, always eight outputs. llvm-readobj confirmed XInput imports and matching Wine exports. No live test with mapping disabled, client edits or settings changes. Private output is in .build/fps-input/evidence.log.

### Test the runtime presentation and controller paths — 2026-12-22

The user requested deeper investigation. Plan Tests/PresentationGuest.cpp, Tests/presentation-guest.sh, docs/pc-fps-input.md and this log. Measure synthetic D3D11 presentation under different sync intervals, Windows display reporting, MetalFX support and XInput availability without modifying the installed runtime, client or profile. Preserve unsaved work and handle physical input as a separate test.

### Check MetalFX interpolation independently — 2026-12-22

The host and guest both reported 120 Hz. Two sync-1 passes reached about 120 presents per second. The GPU supports frame interpolation. Add Tests/Interpolation.swift for an isolated moving-pattern test at the observed direct and spatial output sizes with known motion and depth. Keep the game and display settings unchanged.

### Verify runtime presentation and stick sampling and stop — 2026-12-22

The [report](../pc-fps-input.md#runtime-measurements) covers the measured refresh rates and limitations. bash Tests/presentation-guest.sh with the locked build returned 119.73 and 119.79 calls/s at interval 1 and 59.87 at interval 2. The 120 Hz host and guest agreed. Wine emitted the existing prefix setup and optional service warnings. swiftc -warnings-as-errors -swift-version 5 -parse-as-library -O Tests/Interpolation.swift and the resulting binary passed the midpoint test at both sizes. Median interpolation GPU times were 2.53 and 9.70 ms.

The --stick variant found one controller. The second run counted 693 off-axis samples in 1,290 active readings and 41 occupied bins. The user reported eight directions in the pause test. Mapping state at the exact moment of travel remains unconfirmed. The live log showed 60.0 median FPS. cmp verified the D3D11 copy. go test and Windows go vet on the mapper, bash -n, git diff --check and wc -l -c AGENTS.md passed. No production changes, forced frame rate, account actions or input injection. Private evidence is under .build/fps-input and .build/presentation.*. Archived the closed pre-Task 004 entries.

### Isolate native frame delivery — 2026-12-22

Research actual game submissions only. Plan an isolated DXMT timing build in Tools/Render/{build.sh,Timing.hpp,timing.patch}, an independent trial using Native Identity V.command and Tools/Render/clone-prefix.py, calibration in Tests/presentation-guest.sh and findings in docs/pc-fps-input.md. Compare the requested interval, effective minimum duration, time in Present and time between calls. Keep all game files, launcher installation, presentation policy and running sessions intact. Stop at login unless the player takes over.

### Show training FPS and check controller — 2026-12-22

The player entered training and requested a live FPS display and controller. The trial launcher reports an active helper. Metal HUD is selected for the next launch but unavailable in this process. Add Tools/Render/TimingHUD.swift to show the latest timing sample without restarting the game or taking focus.

### Verify native game timing and stop — 2026-12-22

See [native submissions](../pc-fps-input.md#native-game-submissions-in-training). Tools/Render/build.sh --timing passed 45 native checks despite the existing sandbox cache warnings. The first calibration lacked the lock environment. Loaded the pins in Tests/presentation-guest.sh and reran with --timing. Verified 119.73 and 119.97 calls/s at sync 1, 59.75 at 2 and 328.46 at 0. Replayed the final awk check against the real trace and a deliberately wrong minimum. The trial verified 2,588 independent entries, four guest probes and matching dwrg.exe and neox_engine.dll. Private evidence is in .build/fps-input, .build/presentation.* and .build/timing-trial.

The first client exited normally before the temporary overlay could attach. Removed the unused overlay source. The player relaunched with native Metal HUD enabled. Verified Hide Metal HUD, HUD log output and active gamepad. A further training run measured 59.86 FPS from the HUD counter and 59.88 calls/s at sync 0, 120 Hz and no minimum duration. Left the trial available with HUD and gamepad. No forced rate, installed bundle changes, automated gameplay or account input.

Verified bash -n, Python parsing, timing patch applicability, staged header and DLL, installed codesign --verify --deep --strict, local links, git diff --check and wc -l -c AGENTS.md. Archived the original Task 004 notes and verified the text. No full app suite, sustained benchmark or comparison between emulator modes. All changed files in this investigation are under 200 lines.

### Prioritize the gamepad over frame interpolation — 2026-12-22

The user deferred frame interpolation before any implementation. Investigate left-stick movement independently of the eight-way mapper. Preserve the default controls, right-stick camera, buttons, focus guard, pause and release behavior. Baseline mapper tests and Windows vet passed. Candidate files are Gamepad/{mapping.go,main_windows.go,mapping_test.go}, Sources/GamepadPanel.swift, README.md, docs/pc-fps-input.md and this log.

### Verify independent camera and game input — 2026-12-22

The player selected direct left-stick testing with an independent camera. Add an acknowledgement to Sources/GamepadSession.swift and opt-in Wine XInput diagnostics in Sources/Runner.swift for the client only. Verify the new launcher and helper together, keeping the old build for rollback.

### Verify direct left-stick input and stop — 2026-12-22

See [independent left-stick test](../pc-fps-input.md#independent-left-stick-test). Both ./build.sh and ./test.sh runs passed, including Go and Windows vet, Swift, GPU checks, 23 Python tests and packaging. go test -v passed seven tests including all 360 angles, independent camera, bindings and neutral rearming. gofmt, codesign --verify --strict --deep, installed diff, --doctor, game launch probes, documentation links, git diff --check and wc -l -c AGENTS.md passed. Changed files in this task stay below 200 lines. Exchanged only the idle installed app after staging and retained rollback. Raw evidence is in .build/pad and the private launcher log.

The known XInput reader counted 19,916 state calls. The diagnostic client reached training with one DLL attachment and no XInput state calls. The helper acknowledged Game only. The player reported no movement and a functioning right-stick camera. Restored WASD in the launcher, verified the saved setting and Active status after returning focus to the game. Left HUD and controller enabled. No native 360-degree movement, camera steering or interpolation changes.

### Assess a controller bridge and stop — 2026-12-22

The player asked whether a bridge could provide independent analog movement. The completed trace through exit 0 still showed one XInput attachment and no state reads. llvm-readobj --coff-imports on the engine also found DirectInput8Create, RegisterRawInputDevices and GetRawInputData. These APIs can serve keyboards and mice. No controller registration or analog movement binding has been confirmed. A Wine-side adapter would need an existing analog consumer. No injection, relaunch or settings changes.

### Plan the controller bridge and estimate interpolation — 2026-12-22

Record the independent camera requirement, controller test sequence, feasibility criteria and deferred frame interpolation trial in PLAN.md. Refresh the status pointers in AGENTS.md. Documentation only.

### Verify the plan and stop — 2026-12-22

Saved both trials with evidence, acceptance checks and fallback behavior. A Python check verified local paths and anchors in the plan, instructions and log. git diff --check and wc -l -c AGENTS.md passed. No runtime changes or gameplay tests in this update.

### Review Task 004 ownership — 2026-12-22

Assess whether the local FineWine fork can maintain and build the Task 004 renderer separately. Scope is source inspection only.

### Assess FineWine integration and stop — 2026-12-22

Reviewed Tools/Render/build.sh and build.sh. The wrapper patches DXMT and embeds the resulting runtime. An rg search confirmed the v4 control in Runner.swift and Comparison.hpp and found no v4 control in the fork's app, patches, scripts or tests. The fork's identityv profile could own the renderer while the launcher keeps live controls. Standalone use needs a settings provider. No build or gameplay test.

### Move Task 004 rendering to FineWine — 2026-12-22

Assigned the [migration](../../tasks/005-finewine-render-handoff.md) across runtime, packaging and preview work. The local fork passed its initial 5 policy and 15 build checks. Preserve the uncommitted renderer changes, all existing profiles and the installed app. No push.

### Verify migrated graphics and timing builds — 2026-12-22

Reviewed all three worker outputs. Compared 23 source files before removing the old copies. Only build.sh and prepare.py required adaptation. Moved importer tests into FineWine and added two notice tests. Updated launcher packaging, trial paths, viewer and documentation. Both offline render/build.sh runs (--graphics and --timing) verified 45 native files each. Existing DXMT compiler warnings remain. Parsed manifests match the installed graphics and isolated timing profiles. Both D3D11 binaries match those versions after excluding the two PE timestamps, verified using llvm-readobj and a byte comparison. The staged graphics copy stays in FineWine. No installation or profile changes.

### Record service and publication blockers — 2026-12-22

The user authorized publication only for FineWine. Reviewed the staged 25 files, checked the remote parent and committed 6340c12 on research/dlss5-terrain. Local DNS resolution failed. A per-command address from dig reached GitHub with TLS verification. The HTTPS push failed at Keychain lookup. SSH could not resolve the session user. Desktop launch services were unavailable. No credentials or system settings changed.

./build.sh passed. ./test.sh passed Go, vet, Swift, menu, v4 control, relocation and download checks through the first GPU test. Metal compiler service lookup returned 141 on repeated attempts. Tests/graphics-guest.sh stopped at wineserver Mach port registration before guest execution. No live gameplay or sustained timing checks. Private logs are in .build/task005.

### Review Task 005 and stop at GitHub authentication — 2026-12-22

FineWine check-local-fork.py, check-identityv-build.py and check-identityv-render.py passed 5, 15 and 6 tests. All seven patch sequences applied on fresh trees after adding the two required headers to the replay fixture. The offline metal and metallib tools built the viewer shaders. All three model buffers matched the old preview. Separate Swift type checks, 19 Python tests, candidate and rejection checks, strict deep signature, arm64, plutil, bash -n, documentation paths, git diff --check and wc -l -c AGENTS.md passed. The largest migrated file is 184 lines.

The authenticated desktop session is needed to publish the commit. The last git ls-remote check still showed 414fbec. The private Publish.command checks the fork and exact local revision before a normal push. IdentityV remains uncommitted.

### Publish Task 005 after GitHub CLI sign-in and stop — 2026-12-22

The user confirmed GitHub CLI sign-in. Retried the FineWine push with gh auth git-credential and a per-command DNS resolution for github.com. A normal push advanced origin/research/dlss5-terrain from 414fbec to [6340c12](https://github.com/lucifer0x2/FineWine/commit/6340c12b10091251764d0d0468e6be0508272a14). git ls-remote matched the full local commit and git status showed a clean, synchronized branch. IdentityV changes remain local and uncommitted.

### Identify the rendering path for a simulation and stop — 2026-12-22

Reviewed the local PC client and DXMT logs with rg, the v4 request with od and the [scene trace](../native-contact.md). The NeoX client selected DirectX 11 at feature level 11.1. Shader creation records include PBR, lightmaps, fog, outlines, SMAA, SSAO, bloom, tone mapping and depth of field. Loading a shader does not establish its use on a given frame. The last session used 2× spatial scaling, SUPER 100%, Detail and conditional NNAO. No settings changed or game launched.

### Record a training clip — 2026-12-22

The player requested a short gameplay recording in practice. Use the installed launcher and existing session, keep capture local, and check the saved movie for motion and playback. Limit tracked edits to this log.

### Verify the Magician training recording and stop — 2026-12-22

Launched the installed app with --client. macOS initially reported a locked screen. Continued after unlock. Selected Survivor, Magician, Single Training and Moon River Park. Verified AI Control Off in the K menu. Used the IDV menu to select OFF and clear Detail and NNAO. The launcher --status confirmed OFF, MetalFX spatial 3024×1898, Detail off, optional scaler off and shadows off. Hid the Metal HUD during capture. Quit the client and launcher at the player's request and confirmed both exited with ps.

Recorded only the game window with macOS Screenshot (Shift-Command-5, microphone off). The shell lacked desktop and decoder services. Used a local Swift AVFoundation helper in the desktop session for frame checks and a passthrough edit. swiftc, codesign and AVAssetImageGenerator succeeded. The 351.47 s original and 100.37 s cut each have one video track at 3024×1898 and no audio. Checked 52 frames across the cut, including the bridge illusion, fixed-camera direction changes, stationary Hunter and emotes. Private evidence stays under .build/idv-capture-1222. No launcher or client code changes.

### Package the faster NNAO for a player test — 2026-12-22

FineWine research/faster-nnao 87c24d8 moved the faster NNAO into scripts/identityv/render. Its graphics build is build/idv-render.g4WIlzd6 in the sibling fork, with the same graphics-detail-v2 id and only d3d11.dll changed. In the FineWine benchmark NNAO took 0.91 ms instead of 1.36 ms on the M3 Pro. `IDV_GRAPHICS_RUNTIME=<that Runtime> ./build.sh` and `./test.sh` passed. The workspace IdentityV.app now holds the candidate, and the previous workspace build is in .build/package.bYCvaeAh/IdentityV.previous. Compared with /Applications/IdentityV.app, gamepad.exe and the runtime manifest match and the launcher was built from unchanged Swift sources. The installed app, profile, bindings and game stayed untouched. The launcher preferences, the prefix registry files and game.txt were copied to rollback-nnao.sZdSdPjd under the per-user data folder. The player test in the game is open.

### Hand off the chat emote stall — 2026-12-22

The player reported a 3–4 s freeze on each chat emote in the faster NNAO test build. A run with SUPER, NNAO and Detail off logged four stalls of 3167–3978 ms with 6–19 ms of GPU time. The match to emotes is inferred from count and spacing. The cause is unknown and nothing is fixed. A stall-only watcher waited 15 minutes, but the game was not opened. The user stopped here. [Task 006](../../tasks/006-emote-stall-handoff.md) has the evidence, failed attempts and next steps. Private captures are in .build/emote-stall-1222. No launcher, runtime, profile or installed app changes.

### Find the chat stall in FEX — 2026-12-23

Taken up at the player's word. Typed messages stall the main thread because FEX translates generated pattern code again for each of them. FineWine has two FEX patches, `patches/fex/0024` and `0025`, and a test on its branch `feat/idv-occlusion-package`. See the result at the top of [Task 006](../../tasks/006-emote-stall-handoff.md). Tested on copies of the launcher and the prefix. The installed app and its profile are unchanged. Open: the player sends an emote in the ordinary chat with the new build.

### Package a test app beside the installed one — 2026-12-25

The player asked for test builds of the runtime with a launcher instead of scripts. `build-test-app.sh` packages this launcher as Identity V Test.app with its own identifier, copy of the game, names and caches. Wine runs inside sandbox rules that keep it out of the installed profile. The installed app takes the same paths as before.

A panel for FineWine's scene effects is included but hidden. The effects froze the whole Mac twice in the first test, so FineWine locks them and no runtime declares `sceneEffects`. The test app now carries the runtime without them.

A separate review found ten points, among them a test app that could be pointed at the installed profile, a fallback without the sandbox when its Info.plist is incomplete, and a replacement that could be interrupted. All are fixed and have tests or were tried by hand. The core and download tests, type checks and the four guest probes in the packaged app pass. The complete `test.sh` was not run, because it needs the regular app package beside the sibling FineWine checkout. Starting the game with Play from this app has worked in two sessions of the player.
