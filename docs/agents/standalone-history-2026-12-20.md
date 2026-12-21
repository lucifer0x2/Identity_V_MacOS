# Standalone client and installer investigation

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
