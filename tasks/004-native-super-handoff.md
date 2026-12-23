# Task 004 — Improve Native SUPER on M3 Pro

## Goal and starting point

The user finds SUPER hard to distinguish from ON. Determine whether DXMT can supply correct scene depth, then deliver a visibly distinct, adjustable SUPER mode with a same-frame comparison. Preserve live OFF, ON and SUPER switching. This task is planned for a fresh session. No new renderer has been built for it.

- IdentityV baseline is `research/dlss5-feasibility` at `6e43b2e`. Keep the current planning files and any newer work. The local sibling `../FineWine` is on `research/dlss5-terrain` at `414fbec`. Its Metal viewer owns the scene. Its DXMT guest uses a simpler renderer.
- Read [AGENTS.md](../AGENTS.md), [PLAN.md](../PLAN.md), [recent log entries](../docs/agents/LOG.md), [rejected approaches](../docs/REJECTED-APPROACHES.md), [Native SDR](../docs/native-render.md) and [Task 003](003-locked-finewine-handoff.md). Read the fork's AGENTS.md and scripts/identityv/README.md before touching the build.
- The original trial blends 18% filmic correction in ON and 30% plus bounded sharpening in SUPER. Later logs show SUPER at 1334 × 750 and 1512 × 949. One session also logged spatial upscaling to 3024 × 1898. The game resolution, presentation input and display size can differ. MetalFX Temporal frame 55 replay failed twice in the separate terrain test.

## Scope and authority

Work locally on the wrapper, tests and isolated DXMT build. Use ARM64 Wine and FEX only. Keep Swift out of the render loop. Preserve both installers, game copies, live prefixes, nightly, Task 003 build and existing Native trial. Leave login, account actions, terms and system consent to the user. Stop the candidate if the game rejects its environment. Do not modify the game or bypass integrity checks.

Use the locked inputs already approved for Task 003. No upstream import, new model, system changes, publication or nightly replacement is part of this handoff. Reply in Vietnamese and write technical notes in English.

## Work sequence

1. **Establish the baseline.** Review the existing trial logs for mode, dimensions and MetalFX changes. Use the same game settings, lighting, camera and scaling for each comparison. Separate startup shader compilation from steady state. Check that the trial is idle before preparing a new candidate.
2. **Investigate depth.** Trace the D3D11 depth-stencil bindings, clears, draws and presentation in the staged DXMT source. Start with opt-in counters and synthetic D3D11 fixtures. Record frame identity, dimensions, viewport, format, sample count, clear value, depth direction and lifetime. Distinguish main-camera depth from shadow maps, UI and secondary views. Check whether scene color is available before HUD composition.
3. **Decide whether depth is usable.** Verify near/far ordering, alignment at object boundaries and occlusion in motion. Repeat after a camera cut, resize, menu transition and scaler change. Invalidate stale resources. If sampling would be unsafe or alignment is uncertain, report the missing evidence and continue with color-only SUPER. Avoid synchronous GPU readbacks in the normal frame path.
4. **Build the live comparison.** Keep the existing one-byte v1 protocol working. Version any extended controls and test old launcher/runtime combinations. Add intensity, split view, and requested versus effective mode with fallback information. Compare both halves from the same frame with scaling held constant. Keep OFF exact and give zero intensity the same output as OFF.
5. **Tune effects individually.** Compare adaptive sharpening, local contrast and color grading on skin, hair, costume textures, foliage and dark corners. Evaluate FXAA and bloom separately against thin lines and HUD text. If depth passes, prototype one contact shadow pass and measure its incremental cost. Leave further effects in the [roadmap](../PLAN.md).
6. **Preserve rollback.** The current `Native Identity V.command --prepare` refuses an existing `.build/native-trial`. Add a separate candidate destination and isolate its app preferences, prefix and APFS working copy before testing. Keep the original command's default destination intact. Document how to open and quit each candidate.

## Code and verification

Inspect the DXMT patch (`FineWine/scripts/identityv/render/presenter.patch`), Metal helper (`FineWine/scripts/identityv/render/Native.metal`), mapped control (`FineWine/scripts/identityv/render/Native.hpp`), build script (`FineWine/scripts/identityv/render/build.sh`), Sources/NativeRender.swift, NativePanel.swift, Runner.swift, Runtime.swift and Command.swift. List intended edits before implementation. Use the [build recipe](../docs/native-render.md#rebuild-from-task-003) with the new trial destination. Keep patches reproducible from the retained tree.

Run from IdentityV and retain raw output privately. Run the fork checks before and after any changes to its build profile.

```sh
git status --short --branch
git -C ../FineWine status --short --branch
rg -a 'IDV Native|MetalFX spatial upscaling|dwrg.exe exit' .build/native-trial/.identityv/loadingbay/logs/*client*.log
(cd ../FineWine && python3 -I -B tests/check-local-fork.py && python3 -I -B tests/check-identityv-build.py)
bash -n ../FineWine/scripts/identityv/render/build.sh
bash -n 'Native Identity V.command'
./build.sh
./test.sh
git diff --check
git -C ../FineWine diff --check
wc -l -c AGENTS.md
```

## Acceptance and outputs

- Record a depth decision with evidence and conditions for fallback. Missing game access leaves in-game validation pending. Continue synthetic and color-path work when possible.
- Extend [control tests](../Tests/NativeRenderTests.swift) and [Metal tests](../Tests/NativeMetal.swift) for switching, invalid controls, intensity endpoints, split-frame alignment, alpha, borders, OFF replay and missing or stale depth. Check both guest architectures and D3D11 in the isolated candidate.
- Verify repeated UI and CLI switching without restart, persistence, resize, relaunch and rollback. Compare bright and dark training scenes with camera movement. Check for halos, ghosting, shimmer, clipping, soft text and HUD contamination. Report what the user can see separately from numerical differences.
- Follow [PLAN.md](../PLAN.md#proposed-verification) for three five-minute runs per candidate and a 30-minute sustained check. Target 60 FPS when supported. Report actual resolution, scaler, cap, median FPS, p99 interval and stalls. Record missing timing data explicitly. Viewer FPS cannot establish gameplay performance.
- Deliver the isolated build, source patches, tests, launch and rollback instructions, and an English comparison report linked from the log. Keep raw logs, captures and account information private. State which effects passed, which were deferred and which checks still need the user.
