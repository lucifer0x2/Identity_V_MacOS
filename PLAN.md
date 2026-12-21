# IdentityV project plan

## Known requirements

- Give Codex and Claude Code one shared set of working rules.
- Limit initialization to instructions and supporting notes. Preserve the existing installer.

## Acceptance criteria for initialization

- `AGENTS.md` contains the shared rules and fits within 120 lines and 10 KB.
- `CLAUDE.md` imports those rules once without an import cycle.
- All referenced project files exist. The log records initialization once.
- The workspace still contains the original installer. No application scaffolding or task directory has been added.

## Local Identity V wrapper — approved A + C

The user chose A + C and ruled out Rosetta entirely. Retain A's Swift launcher, dedicated Wine prefix and DXMT. Use C's ARM64 Wine and FEX for both x86 and x64. Target the Windows client and the supplied LoadingBay installer. No purchases or system changes.

The target is an M3 Pro MacBook Pro with 11 CPU cores, 14 GPU cores, 18 GB of unified memory and macOS 26.7.3. The supplied installer is PE32 x86. The standalone x64 client used D3D11 through DXMT and finished updating, but a version warning blocked login. Supported frame rates and active display refresh rate remain unknown.

### LoadingBay

[Task 002](tasks/002-loadingbay-handoff.md) reached Loading Bay login in a separate prefix with KosmicKrisp. All 444 verified files are in the expected C: directory. Loading Bay still shows Install and stalls at AriaDownloader. The official manifest's startup executable completed the update on an APFS clone. The user reported working gameplay and the logs show training activity. Verify a fresh launch from the packaged app, a full match, input, audio and sustained performance separately. The obsolete standalone client was removed and its prefix archived. Preserve both installers, the archive and both Loading Bay copies.

### Implementation

- Use a trusted local ARM64 Wine runtime with FEX and DXMT. Keep runtime acquisition outside the launcher. Only consider updates from the original project when the user explicitly requests them.
- Build the separate Identity V profile in the local FineWine fork with locked inputs and KosmicKrisp. Check both FEX paths, game video, audio, controller input, training and relaunch before replacing the nightly. Keep rollback available.
- Create Swift modules under Sources for local configuration, validation, launching, performance analysis and UI. Build the app with build.sh and include two Go Windows probes. Keep tests under Tests and local setup instructions in README.md.

Keep the launcher outside the render loop. Use the official installer, updater and login flow. Do not modify the client or bypass integrity checks. Keep a separate runtime configuration per candidate and retain the last verified settings for rollback.

### Proposed verification

1. Confirm the selected runtime executes on this Mac. Verify installer provenance before launch. Identify the game executable and active rendering API independently of the installer.
2. Verify update, official login, audio, mouse capture, keyboard input, a full practice match and relaunch. Stop a candidate if the client rejects its environment.
3. Separate first-run shader compilation from steady-state measurements. Start at 1080p on AC power. Use the same scene, graphics settings and supported frame cap for three five-minute runs per candidate.
4. Compare median FPS, 99th percentile frame interval and visible stalls using game-surface Metal timing when available. Check sustained performance over 30 minutes. If the metrics are unavailable, report the gap. Do not count generated frames.
5. Prefer consistent frame delivery at the highest sustainable supported cap. Record the game, OS, runtime and renderer versions with the selected settings. Retest after updates.

### Evidence

- [NetEase desktop engine update](https://www.identityvgame.com/en/news/announcement/20260205/35288_1285646.html)
- [Community launcher for Identity V](https://github.com/FengYinYH/IdentityV-Launcher) and [Wine and DXMT implementation](https://github.com/novak037/yanyun-on-mac)
- [CrossOver compatibility reports](https://www.codeweavers.com/compatibility/crossover/identity-v) and [ARM64 preview limitations](https://www.codeweavers.com/blog/mjohnson/2026/7/31/crossover-preview-the-right-to-bear-arm64-on-mac)
- [Apple Metal performance measurements](https://developer.apple.com/documentation/xcode/monitoring-your-metal-apps-graphics-performance/)

## Open decisions

- Select the game profile from real frame intervals after compatibility is established.
