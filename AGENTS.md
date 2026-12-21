# IdentityV working rules

Codex and Claude Code share these instructions. Reply to the user in Vietnamese.
Write project files, handoffs and technical notes in English.

## Working rules

- Read the open entries in `docs/agents/LOG.md` at session start. Read `PLAN.md` before implementation.
- Create the tasks directory only for the first handoff. Check existing handoffs before defining new work. Include the goal, scope, workspace or branch, acceptance criteria, verification steps, outputs and authority.
- In a single session, apply the task scope and acceptance criteria directly. When delegation is requested, use a fresh session per task. Workers do not delegate further or change model or effort. The coordinator reviews the completed handoff.
- Search text with `rg`, excluding generated files and dependencies. Use the client's patch tool for edits. Keep raw output for evidence.
- Preserve existing files and other contributors' changes. Leave the installer untouched unless the user requests work involving it.
- Check `docs/REJECTED-APPROACHES.md` before adding a dependency or making a major design decision. Get user approval before reviving a rejected approach.
- Verify the affected area and record the commands and observed results. Report any checks you could not run.
- Keep secrets, personal data and machine-specific paths out of shared files.

## Implementation conventions

- Before adding code, inspect the project structure, identify module boundaries and list the files to create or edit.
- Give each module a focused responsibility and a small, explicit public API. Preserve behavior and public interfaces during refactors. Update imports and tests and avoid cycles.
- Aim for 100–200 lines per handwritten code file. Review for splitting above 250 and avoid exceeding 350. Explain exceptions when splitting would hurt readability. Generated files and configuration are exempt.
- Check changed file lengths and report files above the recommended limits. Run relevant tests, lint and type checks when available. Use synthetic fixtures and temporary data directories.

## Log and memory

- Keep this file within 120 lines and 10 KB. Run `wc -l -c AGENTS.md` before ending a session.
- Replace the current status when it changes. Keep it to about ten lines or fewer.
- Append dated entries to `docs/agents/LOG.md` at assignment, result, blocker and stopping points. Use a level-three heading with the task name and ISO date. Link longer reports.
- Around 300 log lines, move rejected decisions to `docs/REJECTED-APPROACHES.md` and prune closed entries. Keep external memory limited to pointers and durable facts.

## Current status — 2026-12-21

- [Phase 4 Detail](docs/native-graphics.md#compare-detail-in-play) adds Detail Identity V.command. Toggle Detail in SUPER to compare texture contrast at Direct or 2×. Keep the panel open. The original Graphics profile remains separate. Validate motion, HUD and timing in play.
- Graphics Identity V.command retains Anime4K 3D, AA and NNAO. Use View → MetalFX Upscaling for 2×. Depth alignment needs review. Graphics Preview.command and the [small local CNN](docs/native-neural.md) remain offline.
- [Task 004 phase 3](docs/native-contact.md) now opens the distance-aware trial with SSAO Identity V.command. Toggle SSAO in SUPER through the launcher or IDV menu. Three-depth D3D11 checks passed. Game alignment, fade stability, HUD separation and timing remain open. Keep [SUPER Identity V.command](docs/native-super.md) for regular play.
- [Native SDR trial](docs/native-render.md) uses a separate DXMT build derived from [Task 003](tasks/003-locked-finewine-handoff.md). Open Native Identity V.command for the trial. Both architectures, D3D11, live mode changes and relaunch to login passed. Keep the nightly active pending in-game checks. Import upstream changes only on explicit request.
- [Task 002](tasks/002-loadingbay-handoff.md) reached training on the APFS working copy. The user reports working gameplay. Keep both the clone and the original 444 verified files.
- The user approved A + C without Rosetta. Use native ARM64 Wine and FEX only. Preserve the supplied installer.
- Build with `./build.sh` and verify with `./test.sh`. The local Git repository excludes the app, runtime, game, installers and logs. Keep IdentityV.app beside .identityv.
- Use Finder or logged-in Terminal for real runs. The unchanged Task 003 package is separate from the Native SDR trial and still needs live verification. The development shell logged nodrv_CreateWindow on UI startup.
- The verified 1.5.26.11 payload under .identityv/loadingbay uses KosmicKrisp. LoadingBayService reached RUNNING in Wine. See the log for setup and warnings.
- Select Loading Bay → Play Identity V or use `./Run\ Identity\ V.command --client` for the working copy. Open Loading Bay or --loadingbay uses the launcher, which still stalls at AriaDownloader. Keep launcher status intact.
- The outdated standalone client is retired. Keep its inactive prefix and desktop link under .identityv/retired-standalone-20261221 and preserve both installers. See docs/agents/LOG.md.

## References

| Path | Use |
| --- | --- |
| `PLAN.md` | Requirements, acceptance criteria and open decisions |
| `docs/agents/LOG.md` | Session history and verification results |
| `docs/REJECTED-APPROACHES.md` | Prior decisions and their rationale |
