# Task 006 — Find the 3–4 s stall when sending a chat emote

State on 2026-12-23: cause found for typed messages, fix built, waiting for the player's own test. Read [AGENTS.md](../AGENTS.md) first.

> **Result of 2026-12-23.** Before a typed message is sent the game checks it with compiled patterns, code that it generates at run time. FEX translated each pattern's whole function with a check for every instruction, which overfilled its 128 MB of translations, so every message paid again. In a private room with nobody else in it: 3.3 to 3.9 s for the first message and 3.1 s for later ones before, 1.5 s for the first and no stall later with `patches/fex/0024` and `0025` on FineWine's branch `feat/idv-occlusion-package` and `FEX_GENERATEDMAXINST=0`. Stickers in that room did not stall even before. The player's case, emotes in the ordinary chat, was not tested because other people read along. The prefix keeps its own copy of the emulator in `system32`, a new runtime alone changes nothing. The player has a trial build with a script that installs it and takes it out again. The text below is the state before.

## Goal and scope

The player reports that the game freezes for 3–4 s each time they use an emote in chat. Find the cause, then propose or make a fix in the launcher or in the sibling FineWine fork (branch research/faster-nnao, commit 87c24d8, pushed). It was found in the workspace IdentityV.app, which carries the faster NNAO build. See "Package the faster NNAO for a player test" in [the log](../docs/agents/LOG.md).

Done means: the cause is shown by a capture taken during a confirmed emote stall, and a fix is confirmed by the player sending the same emotes with no multi-second stall in the HUD log.

## Evidence so far

Final test, 18:35–18:47 on 2026-12-22, no sampling, SUPER, NNAO and Detail off. Log: 1797939324-client-6F5BBC.log in the per-user loadingbay/logs folder.

| Logged | Stall | GPU time |
| --- | --- | --- |
| 18:46:57 | 3433 ms | 19.3 ms |
| 18:47:18 | 3978 ms | 6.4 ms |
| 18:47:38 | 3517 ms | 13.7 ms |
| 18:47:52 | 3167 ms | 12.8 ms |

- The player had been asked to send one emote three times and then another. Four stalls fit that, so repeats seem to stall too. This match comes from count and spacing. Nobody logged the key presses.
- The stall happens with the effects off, so active SUPER, NNAO or Detail passes are not needed for it. The GPU is nearly idle.
- Whether the old build stalls on emotes is unknown. Its logs contain multi-second stalls, but those may be loading. An earlier statement that it stalls the same way was too strong.
- An earlier session was sampled at 1 ms. In windows assumed to be emote stalls, the main thread (nx:MainThread) was busy on the CPU, mostly in code that sample cannot name. Two windows had more file work than normal (read 94–128 samples and fstatat 38–98, against 8 and 0). The first also had _sigtramp 140 and __mprotect 44.
- Address regions 0x6ff8bc8, 0x6ff8bc9, 0x6ff8be3 and 0x6ff8be4 were hot there and nearly absent in normal play. Their module is unknown.
- The game's own log shows font creation lines (Microsoft YaHei) near some stalls. user_data.json, setting_data.json, pc_key_setting_data.json and a chat_message_log file were written at 18:47:51.

Untested ideas: font creation or fallback, a slow file search through Wine, FEX retranslating code after protection changes. A FEX disk cache alone looks unlikely to help if repeats really stall, since the code would already be translated in that process.

## What did not work

- Static PE bases: the builtin DLLs checked all have base 0x180000000 and are relocated at run time.
- ident.py, which matches sampled return addresses to DLLs: only 77 addresses, matches of 2–3 each, contradictory results. Discard its module names.
- The 1 ms sampling loop cut the game to about 49 fps and the player complained. Do not repeat it.
- watch.py waited 15 minutes, but the game was not opened. It has never captured a stall.

## Next steps

1. Ask the player to send one emote in /Applications/IdentityV.app, the old build. This tells whether the new runtime introduced the stall.
2. When the player is ready, start the watcher before the game. Metal HUD & logging must be on, because the watcher treats 1.5 s without log output as a stall.

   ```sh
   cd .build/emote-stall-1222
   python3 -I -B watch.py stall "$HOME/Library/Application Support/com.netease.idv.finewine/loadingbay/logs"
   ```

   It waits up to 30 minutes for the game and watches for up to an hour. At each stall it takes a 1 s sample at 5 ms and an lsof list, then a vmmap after the sample. Loading screens trigger it too, up to 40 captures. The vmmap may pause the game briefly, so warn the player.
3. Have the player send an emote 3–4 times about 15 s apart, note the times, then quit.
4. Use vmmap.txt to name the hot regions in the captures from those times. Use the lsof lists for open files. If file work dominates, the player can run `sudo fs_usage -w -f filesys <pid>` in Terminal.
5. Decide on the fix from that result. `python3 -I -B stalls2.py <client log>` lists stalls over 250 ms. Each stall can appear twice because HUD lines overlap.

## Private files

.build/emote-stall-1222 holds the watcher, the analysis scripts, sample-test.txt and 25 sampled windows (samples). Game logs may hold account data, so keep them local.

## Limits set by the user

- The new build must not lose the gamepad mapping or the old build's game data. Copies of the preferences, registry files and game.txt are in rollback-nnao.sZdSdPjd in the per-user com.netease.idv.finewine folder. drive_c was not copied.
- Commit and push only when asked. The FineWine repository is public, so the NNAO weights never go into it.

## Offered, not answered

- Installing the test build into /Applications, with the old app kept for rollback.
- Deleting the benchmark runs in FineWine build/idvbench/run.* (19 folders, about 21 GB when checked).
