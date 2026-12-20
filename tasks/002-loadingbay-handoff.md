# Test the supplied LoadingBay launcher on Apple Silicon

## Goal and authority

Resume in the existing IdentityV workspace on the same Mac. This folder is outside Git. Read [AGENTS.md](../AGENTS.md), [PLAN.md](../PLAN.md), [README.md](../README.md), [the latest log entries](../docs/agents/LOG.md) and [rejected approaches](../docs/REJECTED-APPROACHES.md). Task 001 is historical. Reply in Vietnamese and write project files in English.

The user chose a local experiment with the supplied installer, ARM64 FineWine, FEX and DXMT. First determine whether the unmodified LoadingBay launcher can open and update in its own prefix. If successful, use its official flow to install and launch the current international Identity V client and integrate that route into IdentityV.app.

No Windows machine, Rosetta, purchases, system changes or contact with NetEase. Leave account actions, terms and system prompts to the user. Preserve signatures, security settings, the installer and the existing client. Do not patch binaries, spoof versions, bypass integrity checks or substitute unofficial login or update services. Stop this candidate if the launcher or game rejects the environment.

## Verified starting point on 2026-12-20

- The M3 Pro runs macOS 26.7.3. FineWine 12.0-rc1 is staged in `.identityv/FineWine.app`. The logged-in Terminal passed strict signature checks, x86 and x64 execution and both D3D11 probes. The development shell failed even the Apple control. Use a working logged-in Terminal for real runs if that recurs.
- `Identity_V_setup.exe` is the original LoadingBay 1.5.26.11 installer. Its Inno Setup 6.4.3 metadata specifies `x64` in both architecture fields. [Inno Setup](https://jrsoftware.org/inno-setup/documentation/topic_archidentifiers.htm) requires an x64 OS for this setting. Changing the reported Windows version alone leaves the ARM64 architecture unchanged.
- Read-only inspection found 1,035 file records. The PE headers of `LoadingBayLauncher.exe` and the versioned service, web and update executables were AMD64 (0x8664). See local `.identityv/logs/*-loadingbay-inventory.log` and `*-loadingbay-pe.log`. No payload was deployed. Service registration and launcher compatibility remain unknown.
- The separate standalone installation under `.identityv/prefix/drive_c/IdentityV2` occupies about 19 GiB. Its 15 GB update completed. D3D11 and DXMT worked, but login displayed a version warning. All 156 checked program and support files matched the NeoX2 manifest. The cause remains unresolved. Leave this installation and `.identityv/game.txt` intact.

## First checks

Run from the project root. The following commands are read-only.

```sh
shasum -a 256 Identity_V_setup.exe
df -h .
du -sh .identityv/prefix/drive_c/IdentityV2
cat .identityv/game.txt
IdentityV.app/Contents/MacOS/IdentityV --doctor "$PWD/.identityv/FineWine.app"
```

Expect SHA-256 `508c96dd4320a40da830d3f75fca5c95eacf60e05e74794738c0f57c23bd368a` and the saved selection `IdentityV2/dwrg.exe`. Investigate any mismatch before proceeding. The digest matches the official download. Windows Authenticode trust has not been established.

## Implementation sequence

1. **Validate the payload.** Use a trusted ARM64-compatible reader with explicit support for Inno 6.4.3. The previously checked [innoextract README](https://github.com/dscharrer/innoextract) advertised support only through 6.3.3. Check compatibility before adding any dependency. Extract to a fresh private staging directory under `.identityv/`. Preserve relative paths, reject path escapes and collisions, and verify the restored files against the archive's per-file SHA-256 values before execution. Confirm the four PE types. Stop on incomplete extraction or mismatched hashes.
2. **Separate the installations.** Inspect `Sources/Local.swift`, `Runtime.swift`, `Runner.swift`, `Command.swift`, `Launcher.swift` and `Run Identity V.command` before editing. List intended changes. The current wrapper sets WINEPREFIX itself. An exported shell variable alone will not isolate a run. Give LoadingBay its own prefix, saved launcher path and logs, for example under `.identityv/loadingbay/`. Keep the current default until the new path works. A prefix does not sandbox Mac files.
3. **Test the launcher first.** Repeat strict signature checks for the Apple control, wrapper, FineWine, wine and wineserver. Run all four probes in the new prefix. Expect x86 exits 37/37 and x64 exits 38/38. Run the verified `LoadingBayLauncher.exe` from its directory with the versioned subfolder intact. Check the actual window, web component, updater and any required service. If setup actions are missing, identify the first failing dependency and check for a documented vendor setup or repair path. Do not infer success from a process exit.
4. **Test the game.** Once LoadingBay works, let the user complete the normal login. Use the official international release and a new install directory. Reuse old resources only through a supported import or discovery feature that leaves the original intact. Check available space before any new download. Report if another full download is needed. Confirm update completion, game version, login and actual renderer independently of the launcher.
5. **Integrate and verify.** Enable one-click launch through the working LoadingBay route with a reversible profile selection. Test profile separation, invalid payloads, exit handling and rollback using synthetic fixtures. Run `./build.sh`, `./test.sh`, `bash -n 'Run Identity V.command'` and the affected real checks. Verify audio, input, a practice match and relaunch before reporting gameplay compatibility. Follow PLAN.md before making FPS claims.

## Acceptance and outputs

Success requires a verified launcher, an official game update and login, a playable session and a repeatable launch from IdentityV.app. The old prefix and its saved selection must remain usable for rollback. If blocked, report the last successful step, first reproducible failure and what remains unverified. Keep raw logs private. Record commands and observed results in [LOG.md](../docs/agents/LOG.md), update AGENTS.md and document any new launch command in README.md.
