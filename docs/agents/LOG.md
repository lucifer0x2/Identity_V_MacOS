# IdentityV work log

### Initialize shared agent instructions — 2026-12-20

Created shared rules from the bundled `init-project` template and applied the user's language and file size conventions. Added the Claude Code import, plan and decision notes. Left the installer untouched.

`wc -l -c AGENTS.md` reported 43 lines and 3,182 bytes. `cmp` confirmed that the Claude import resolves to the shared rules. Python checks passed for the import structure, file references, log entry count, installer size and absence of a task directory.

### Propose local wrapper architectures — 2026-12-20

The user requested performance options for this Mac before implementation. `system_profiler SPHardwareDataType SPDisplaysDataType` identified an M3 Pro with 18 GB and a 14-core GPU. `sw_vers` reported macOS 26.7.3. `file Identity_V_setup.exe` identified a PE32 x86 installer.

`arch -x86_64 /usr/bin/true` and `arch -x86_64 /usr/bin/uname -m` both failed with "Bad CPU type in executable" in this session. Rosetta availability needs verification before option A. Recorded candidates and benchmark criteria in `PLAN.md`. Awaiting selection. No game execution or performance testing occurred.

### Build the ARM64 launcher — 2026-12-20

The user selected A + C with no Rosetta. Build an ARM64-only app and test x86 and x64 guest execution independently. No installed runtime was found. Both GitHub and its API failed DNS resolution with curl in this session.

Built and locally signed IdentityV.app with `./build.sh`. The bundle contains an ARM64 launcher plus Windows 386 and amd64 probes. `./test.sh` passed with synthetic fixtures and a native process double. Tests cover runtime rejection, path validation, download selection, frame parsing, exit handling and bundle checks.

The app's `--doctor` confirmed the original installer digest and probe types, then reported a missing runtime. `--download` failed to resolve the GitHub API hostname. The Cua Driver daemon was unreachable for background UI verification. No Rosetta, game or runtime was installed. Resume with real standalone FineWine and verify guest execution, D3D11, renderer, login and gameplay before measuring performance.

### Integrate the standalone runtime — 2026-12-20

Network access enabled. Use the exact immutable release, inspect its manifest, update Sources/Runtime.swift and Tests/Core.swift for the bundled DXMT paths, verify the download in Sources/Download.swift and document the results in README.md and AGENTS.md.

Used dig and curl --resolve over HTTPS without system DNS changes. The release archive passed `shasum -a 256 -c`. Extracted FineWine under .identityv. Checked the Wine 12.0-rc1 manifest, ARM64 binaries, FEX modules and both DXMT layouts. Added signature checks before starting Wine, pinned the archive digest and set WINEDLLPATH from the manifest.

`./build.sh`, `./test.sh` and the bundled `--doctor` passed. `--check` stopped at codesign verification before starting Wine. The same environment reported CSSMERR_TP_NOT_TRUSTED for /usr/bin/true and a code signing subsystem error from spctl. No signatures or OS settings were modified on the downloaded app. GUI and game tests remain pending.

### Prepare the next session — 2026-12-20

The user requested a handoff for a fresh session. Created [the runtime handoff](../../tasks/001-finewine-handoff.md) with read-only diagnostics, separate execution steps, acceptance criteria and failure paths. The staged runtime and empty prefix are unchanged.

### Resume FineWine verification — 2026-12-20

Continue [task 001](../../tasks/001-finewine-handoff.md) through game launch on this Mac. Compare trust checks, validate the installer source and run the guest and graphics tests when the prerequisites pass. Preserve the original files and macOS settings.

### Compare Terminal and development checks — 2026-12-20

The handoff's `--doctor` passed in both sessions. In the development shell, `codesign --verify --strict --verbose=2` returned 1 for /usr/bin/true (CSSMERR_TP_NOT_TRUSTED), FineWine.app, wine and wineserver (invalid signature). LaunchServices returned -10827 for both Terminal and IdentityV. The Cua Driver daemon did not respond. In the user's Terminal all four signatures passed with exit 0. No security changes were needed. `shasum -a 256 .build/FineWine.zip` matched the pinned digest.

The user ran `IdentityV.app/Contents/MacOS/IdentityV --check .identityv/FineWine.app` from Terminal. The new prefix initialized. The local check log recorded execution and D3D11 exits 37/37 for x86 and 38/38 for x64. Both reported feature level 11_0. Wine logged OLE and device setup errors during initialization but all four checks completed. The game renderer is still unknown.

Checked the installer with `xattr`, `curl --resolve` over HTTPS and `shasum -a 256`. The [official PC Launcher link](https://www.identityvgame.com/) points to [the overseas download](https://adl.easebar.com/d/g/idv/c/overseas?type=pc). Its [LoadingBay endpoint](https://api.loadingbay.com/app/v1/download_client/windows/mkt-h55-official/url) redirected to the same file as the installer origin metadata. A streamed download matched the original SHA-256 in Sources/Local.swift. No Windows Authenticode chain check was performed.

### Diagnose LoadingBay setup — 2026-12-20

The user launched the Swift app and tried Install game. The setup process ran twice and reported "This program does not support the version of Windows your computer is running." No LoadingBay installation appeared under drive_c. The prefix registry showed Windows 10 Pro build 19045 and ARM64. Read-only inspection of the Inno Setup 6.4.3 metadata using Python zlib and lzma found two x64 settings at decoded header offsets 746 and 756. The [store package](https://api.loadingbay.com/app/v1/download_client/windows) has the same settings. Both report LoadingBay 1.5.26.11. See [architecture identifiers](https://jrsoftware.org/inno-setup/documentation/topic_archidentifiers.htm). No files were patched or Windows checks overridden.

### Prepare the standalone client — 2026-12-20

Try the independently distributed international NetEase x86 installer in [WinGet](https://github.com/microsoft/winget-pkgs/blob/master/manifests/n/NetEase/IdentityV/2.0.0.1/NetEase.IdentityV.installer.yaml) with the same runtime and official updater. Preserve LoadingBay. Added separate installer pins, interactive setup, Terminal entry points, exit logging and per-launch DXMT log directories. The launcher requires all four guest checks for installation and play.

Staged the build while the old app was open. Sharing the Swift module cache through a symlink failed with duplicate module definitions. Rebuilt with a separate cache. `./build.sh`, `./test.sh`, `bash -n 'Run Identity V.command'` and `--doctor` passed. The native double tested modified installer rejection and separate renderer logs. `./Run\ Identity\ V.command --check` correctly exited 1 in the development shell before starting Wine.

### Verify the standalone installer — 2026-12-20

Downloaded the official installer through HTTPS byte ranges, resuming slow transfers. Checked the complete 3,951,463,560 bytes with hashlib SHA-256 against the WinGet manifest before moving the partial file into place. `file` reported PE32 Intel 80386 Nullsoft. The rebuilt app's `--doctor` independently confirmed both installer hashes, the probe types and the runtime layout. Requested a logged-in Terminal run of `./Run\ Identity\ V.command --install-standalone`.

### Install the international game — 2026-12-20

The user's Terminal verified all five signatures and both hashes. The new wrapper passed all four probes and the NetEase installer exited 0. `du -sh` reported 4.2 GiB installed. `file` identified dwrg.exe as PE32+ GUI x86-64. The Start menu shortcut confirmed the executable and working directory. Used Local.saveGame and Local.game in Swift to save and verify the relative path `IdentityV2/dwrg.exe` without overwriting an existing selection.

### Launch and observe the official update — 2026-12-20

The user ran `./Run\ Identity\ V.command --play` from the logged-in Terminal and confirmed the update screen. All probes passed. The game's log reported DirectX 11 on Apple M3 Pro. After dwrg.exe started, the Play log recorded feature level 11_1 and MetalFX spatial upscaling from 1334 x 750 to 2668 x 1500. `lsof -nPl -p <game-pid>` showed the process using the DXMT Metal shader cache and its own DXMT logs. Raw evidence stays in the ignored logs folder.

The official updater completed its first script patch, advancing the current version from 2.0.1863932 to 2.0.2614959. The next resource download started with a reported final size of 15,626.9369 MB. `df -h .` reported 61 GiB free. No account action was taken.

### Pause during the resource update — 2026-12-20

The user requested a pause until they report back. At 18:50:52 local time the official updater logged engine file move errors under engine_filelist.txt, then patcher_failed and state 8 (download_failed). At 18:51:09 a retry reached state 10 (verify). The cause is undetermined. Preserved a private snapshot under `.identityv/logs/*-game-update.log`. Left the game open.

On resume, check the current window with the user and run `rg 'state_des:|patcher_failed|engine file move error' .identityv/prefix/drive_c/IdentityV2/log.txt | tail -15` before starting another instance. Update completion, login, input, audio, a practice match, relaunch and FPS remain unverified.

### Diagnose the client version warning — 2026-12-20

The user asked about the "current client version is too old" dialog. Checked the game's current and rotated logs with `rg`. The engine updater reported success after retries and the full patch reached state 4 (finish) at 20:05:01. `du -sh` showed 19 GiB installed, including 14 GiB in Documents. The 20:08 relaunch reported Cur Version 2.0.2614959, App Version 2.0.1863932 and Skip Diff. A connection succeeded before a reconnect failed. These logs do not identify the exact version requirement or prove that the version fields must match. Login remains blocked. Preserve the data while checking for a newer official PC distribution.

### Check official update options — 2026-12-20

Identify the next supported step for the version warning. Check the international PC distribution and compare the update evidence. Preserve the installed client and resources.

### Compare installed files with the official updater — 2026-12-20

Fetched the [NeoX2 updater manifest](https://h55na.update.easebar.com/pl/winuni_patch_oversea_release_force_update_neox2.plist) with curl over HTTPS. Python ElementTree and hashlib confirmed all 156 selected program and support files matched the listed MD5 values, including dwrg.exe, dwrg_version, dwrg_repair.exe and neox_engine.dll. Excluded resource archives, maps and package directories. The display version matches the manifest. A stale executable is unproven. Both recent game logs show UIConfirmForce shortly after CONNECTED.

The global download still redirects to the original x64-only LoadingBay installer. The [official PC guide](https://www.identityvgame.com/pc/gw/20261015184127/img/home/pc_guide_en_9c0f8507.jpg) allows a different installation directory to retain the old client. No supported ARM64 installer was identified. Saved an [unsent support draft](identityv-support.txt). No game files or settings changed. Await a supported client or a test with the official launcher on Windows x64.

### Recheck the original Windows compatibility error — 2026-12-20

The user asked why the original installer error was left unresolved. Check which Windows version and architecture settings are available in the staged runtime and verify the installer's architecture requirements without changing the installation.

### Confirm the LoadingBay architecture requirement — 2026-12-20

`shasum -a 256 Identity_V_setup.exe` still matched the original pin. A read-only Python check mapped all 33 header strings using the [Inno Setup 6.4.3 structure](https://github.com/jrsoftware/issrc/blob/is-6_4_3/Projects/Src/Shared.Struct.pas#L89-L101). LoadingBay 1.5.26.11 specifies x64 in both architecture fields. The [installer source](https://github.com/jrsoftware/issrc/blob/is-6_4_3/Projects/Src/Setup.MainFunc.pas#L3158-L3175) checks architecture before Windows version and uses the same message for both. The installed prefix reports Windows 10 build 19045 and ARM64. The [Wine server initialization](https://github.com/wine-mirror/wine/blob/42c95e676ec8d00245af5839d39ba330dc6576d0/dlls/ntdll/unix/server.c#L1798-L1810) selects the native machine independently of the prefix bitness setting. No supported native x64 mode was identified for this ARM64 build. No new installer run or prefix change was made.

### Assess a Mac-only LoadingBay option — 2026-12-20

The user has no Windows machine and wants a local recommendation without a support request. Check the package contents and extraction tool compatibility before recommending an isolated launcher test.

### Verify the LoadingBay payload architecture — 2026-12-20

Read the supplied Inno 6.4.3 archive in memory using Python struct, zlib and lzma. The unencrypted file table contained 1,035 records. The four PE headers for LoadingBayLauncher.exe, LoadingBayService.exe, LoadingBayWeb.exe and LoadingBayUpdate.exe all reported 0x8664 (AMD64). Raw inventory and header results are in ignored local logs. No application files were deployed or executed. The presence of a service means a file-only launch may depend on setup actions.

Recommend testing verified, unmodified launcher files in a separate FineWine prefix before downloading any game resources. Retain the normal agreements, official updater and login. Stop on a client refusal. The [upstream innoextract README](https://github.com/dscharrer/innoextract) lists support through 6.3.3, so verify 6.4.3 support and per-file SHA-256 before any execution. No tools were installed.

### Save the LoadingBay plan for a fresh session — 2026-12-20

The user requested a handoff only. Keep task 001 as historical evidence, document the Mac-only experiment in task 002 and link it from PLAN.md and AGENTS.md. Leave implementation to the next session.

### Hand off the isolated LoadingBay test — 2026-12-20

Created [task 002](../../tasks/002-loadingbay-handoff.md) and linked it from AGENTS.md and PLAN.md. Python checks verified local links, the original installer SHA-256 against both pins, the saved game selection and the existing executable. No LoadingBay prefix was created. `wc -l -c AGENTS.md` returned 46 lines and 4,037 bytes. Documentation only. No build, runtime test or game launch was needed. Stop here until the next session.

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
