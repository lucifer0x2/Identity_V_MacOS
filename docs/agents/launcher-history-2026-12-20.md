# Initial launcher work and runtime verification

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
