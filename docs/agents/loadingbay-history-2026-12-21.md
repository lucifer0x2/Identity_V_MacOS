# Loading Bay history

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
