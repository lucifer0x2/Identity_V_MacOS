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

The target is an M3 Pro MacBook Pro with 11 CPU cores, 14 GPU cores, 18 GB of unified memory and macOS 26.7.3. The supplied installer is PE32 x86. The standalone x64 client used D3D11 through DXMT and finished updating, but a version warning blocked login. [Training measurements](docs/pc-fps-input.md#native-game-submissions-in-training) show about 60 game submissions per second on a 120 Hz display.

### LoadingBay

[Task 002](tasks/002-loadingbay-handoff.md) reached Loading Bay login in a separate prefix with KosmicKrisp. The user removed both pre-update distributions after verifying the updated client. Loading Bay still shows Install and stalls at AriaDownloader. The official manifest's startup executable completed the update on an APFS clone. The user reported working gameplay and the logs show training activity. Verify a fresh launch from the packaged app, a full match, input, audio and sustained performance separately. The obsolete standalone client was removed and its prefix archived. Preserve both installers, the archive and both updated IDV-Check copies.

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

## Next work — independent gamepad movement

The player wants continuous left-stick headings with an independent right-stick camera. In the [Game only test](docs/pc-fps-input.md#independent-left-stick-test), the player stood still while the camera worked. Wine received intermediate angles, but the game made zero XInput state calls. The engine imports DirectInput and Raw Input. Their use for movement remains unknown.

1. In a separate Wine trial, verify a known controller reader first. Then check whether the client enumerates a joystick and reads its X/Y axes through DirectInput or registers a gamepad or joystick through Raw Input. Separate controller activity from keyboard, mouse and helper traffic. Keep only aggregate findings in shared notes.
2. If the client consumes analog movement, prototype a Wine-side bridge for the observed interface. Keep the client unchanged. Preserve the right stick, buttons, pause, neutral rearming and live WASD fallback. If only keyboard movement is available, retain WASD and document the limit. Avoid camera steering and automated key alternation.
3. In training, hold the camera still and compare repeated paths at 0°, 15°, 30° and 45° over equal time. Require distinct intermediate travel directions, then check independent camera movement, focus loss, reconnect and switching back to WASD. Record results in the [input report](docs/pc-fps-input.md).

## Deferred trial — 60 to 120 FPS interpolation

The player deferred implementation to a later session. The [offline MetalFX test](docs/pc-fps-input.md#interpolated-frames) used known motion and depth. Its median GPU cost was 2.53 ms at 1512 × 949 and 9.70 ms at 3024 × 1898. Neither measurement includes gameplay. Live motion vectors and reliable matching depth remain unverified.

1. Start with a disposable DXMT build at direct resolution. Test motion estimation on consecutive frames against known intermediate images. Check moving edges, stationary HUD, occlusions and camera cuts. Use MetalFX only with valid inputs.
2. If quality and timing permit, present a midpoint followed by the real frame, targeting 8.33 ms spacing. Keep generation optional. Invalidate history on scene cuts, resize or mode changes and fall back to original presentation on missing inputs or missed deadlines.
3. Measure game submissions, distinct displayed frames, pacing, GPU cost and input latency separately in training. Compare OFF and ON at the same resolution. Check fast camera pans, text and character edges before testing 2×. Preserve Task 004 toggles and the installed build during the trial.

## Task 004, Native SUPER

Start with the [Task 004 handoff](tasks/004-native-super-handoff.md) and the [Native SDR baseline](docs/native-render.md). The user saw little difference between ON and SUPER. Both modes reached DXMT. The measured difference of 4.55 levels on a 0–255 scale covers one login sidebar only. The goal is a visible improvement to character and environment detail in motion, with readable UI and stable frame delivery on the M3 Pro.

### Implementation order

1. **Investigate scene depth first.** Trace D3D11 depth attachments through DXMT in an isolated build. Verify the scene depth matches the color frame, camera and viewport across motion, resizing and MetalFX changes. Determine where HUD composition occurs. Record whether depth can be sampled safely and at what cost.
2. **Improve the color path independently.** Add live strength from 0–100% and an OFF/effect split view using the same frame. Test adaptive sharpening, local contrast and color grading first. Evaluate FXAA and restrained bloom separately. Keep only changes that improve the matched comparison without halos, flicker, lost shadow detail or blurred text.
3. **Use verified depth incrementally.** Start with a small screen-space contact shadow experiment using SSAO or GTAO. Evaluate depth of field and depth-based fog later. Assess reflections only if reliable view reconstruction, normals and surface selection are available. If depth is missing or ambiguous, keep SUPER on the color path and report why.
4. **Evaluate neural detail.** The [isolated graphics trial](docs/native-graphics.md) makes Anime4K 3D, AA and estimated NNAO selectable during play. Verify alignment, motion and timing before any default change. [Phase 4 offline testing](docs/native-neural.md) compares an original model trained on synthetic inputs across Core ML and Metal, including a Neural Engine configuration. Keep that model offline pending convincing quality gains on matched motion and evidence for frame cost. See [DLSS 5 feasibility](docs/dlss5-feasibility.md).

### Target behavior and acceptance

| Mode | Intended behavior |
| --- | --- |
| OFF | Original DXMT pixels, including after switching back. |
| ON | Conservative color and detail enhancement with anti-aliasing if validated. |
| SUPER | Stronger adjustable detail and contrast, with depth effects only when validated. |

Preserve live switching through both launcher and CLI. Show the effective mode, scaling and fallback reason during comparison. Test dark and bright scenes, moving foliage, character edges and HUD text in training. Use the verification protocol above, targeting sustained 60 FPS when supported. Report any performance gap and pending user checks. Keep the nightly and the current trial available for rollback.

## Task 005, FineWine renderer

The [renderer migration](tasks/005-finewine-render-handoff.md) keeps the DXMT implementation and offline graphics build in the local FineWine fork. The [launcher build](README.md#build-and-checks) consumes its verified runtime with the same v4 file and manifest. Keep native controls, game setup and isolated guest checks in IdentityV. Validate a new runtime against both shadow methods at direct and 2× scaling before replacing a packaged build.

## Open decisions

- Select the game profile from real frame intervals after compatibility is established.
