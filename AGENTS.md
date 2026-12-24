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

## Current status — 2026-12-25

- [Gamepad plan](PLAN.md#next-work--independent-gamepad-movement) checks DirectInput and Raw Input next. The installed app retains Game only. WASD is restored after the player reported no direct movement. Camera stays independent.
- [Frame interpolation](PLAN.md#deferred-trial--60-to-120-fps-interpolation) is deferred. Training showed about 60 game frames per second on the 120 Hz display. Only the offline MetalFX test has generated intermediate frames.

- [Task 004 graphics](docs/native-graphics.md) are available in the main launcher and IDV menu. Keep the panel open. Use SUPER with Detail, Anime4K 3D or AA, and one of SSAO or NNAO. Anime4K needs View → MetalFX Upscaling at 2×. Motion, depth alignment, HUD and gameplay timings remain open.
- [Direct setup](README.md#first-launch-on-another-mac) downloads the pinned 444-file distribution or imports a trusted folder into IDV-Check. Play runs the official client for updates and sign-in. Tools → Open Loading Bay is optional on existing installations. AriaDownloader still stalls there.
- The app uses one private profile under Application Support. Preserve the updated IDV-Check backup in .identityv/loadingbay. The user removed the 16.39 GiB base package from both profiles.
- [Task 005](tasks/005-finewine-render-handoff.md) moved the renderer to the sibling FineWine fork under scripts/identityv/render. [Package](README.md#build-and-checks) its build/identityv-graphics/Runtime with notices from .identityv/FineWine.app. Keep weights and bundles private. Preserve the installed app and rollback.
- [Test app](README.md#test-app): `build-test-app.sh` packages another runtime as a second app with its own copy of the game. Its panel for scene effects stays hidden until FineWine unlocks them.
- Play from /Applications/IdentityV.app. The first v4 request inherits valid v2 settings. New profiles default to SUPER 100% full frame with optional effects off. [Task 002](tasks/002-loadingbay-handoff.md) reached training before this upgrade.
- Preserve the separate Native, SSAO, Graphics and Detail trials, nightly and offline previews. Use native ARM64 Wine and FEX only. Import upstream changes only on explicit request.
- [Task 006](tasks/006-emote-stall-handoff.md): the stall on typed chat messages comes from FEX and is fixed in a trial build. The player still has to try an emote in the ordinary chat.
- The outdated standalone client is retired. Keep its inactive prefix and desktop link under .identityv/retired-standalone-20261221 and preserve both installers. See docs/agents/LOG.md.

## References

| Path | Use |
| --- | --- |
| `PLAN.md` | Requirements, acceptance criteria and open decisions |
| `docs/agents/LOG.md` | Session history and verification results |
| `docs/REJECTED-APPROACHES.md` | Prior decisions and their rationale |
