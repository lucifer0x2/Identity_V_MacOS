# Native SDR for Identity V

## Scope

The local FineWine fork advanced from 7138f2d to [414fbec](https://github.com/lucifer0x2/FineWine/commit/414fbec4328c424991924f6f7abcedb10bbc69ee) on `research/dlss5-terrain`. The two commits changed only `tests/terrain`. Its Metal viewer owns the geometry, materials, shadow map, camera, depth and motion. Its Windows guest has a simpler D3D11 path. Pulling the fork alone leaves the game renderer unchanged.

The trial adapts the final filmic fit from `tests/terrain/Terrain.metal` in a copy of the locked DXMT source at 0060b56, after the fork's existing patches. It changes the ARM64X D3D11 DLL in a separate runtime. The Swift launcher never handles game frames. No client files, shaders or executables are patched. No neural model runs.

| Choice | Effect in DXMT |
| --- | --- |
| OFF | Keep the existing presentation shader output. Default for a new trial. |
| ON | Use the terrain ON toe and gain, normalize black and white, blend 18% in linear light. |
| SUPER | Use the SUPER toe and gain, blend 30% and apply a four-neighbor detail filter with a local contrast limit. |

The demo applies a full curve to scene lighting. The game has already mapped its picture for display. The smaller blend weights and bounded sharpening are trial choices to limit changes to text, highlights and shadows. UI drawn into the game surface receives the same treatment. A separate login window is outside this path. Inspect character detail, menus and dark scenes before choosing a default.

The DXMT presenter sees the final color texture. It lacks reliable per-object materials, light transforms and matching scene depth. The demo's leaf translucency, wet reflections, dew, shadowed fog, contact occlusion and 48/80-sample depth-aware lens remain confined to the viewer. Neither mode requests scaling, frame generation or DLSS. The game may independently render at another internal resolution.

## Switching

The launcher recognizes `graphics.dxmt.nativeControl = v1` in the trial manifest. Only direct client launches opt in through `IDV_NATIVE_RENDER=v1`. The presenter maps a one-byte file read-only on the private C: drive. The launcher writes ASCII 0, 1 or 2 in place. The presenter reads that byte while encoding the next frame and passes the mode as a shader uniform. No per-frame IPC calls, disk reads, pipeline rebuilds or game restart are needed. Already queued frames can still display the previous mode.

`FINEWINE_METALFX_AUTO=0` starts spatial scaling in the off state. The Metal bridge can change scaling while the program runs. A matching presentation texture may already have been upscaled. Compare modes at a fixed game resolution and check for `MetalFX spatial upscaling` in the same log.

Matching single-sample 8-bit BGRA or RGBA SDR surfaces are eligible. HDR, multisampling, other formats or size mismatches bypass the filter. An unavailable control maps to OFF. The selector shows the requested level. Check the actual mode and dimensions in the private client log with

```sh
rg -a 'IDV Native|dwrg.exe exit' .build/native-trial/.identityv/loadingbay/logs/*client*.log
```

A runtime already running without this patch requires one restart into the trial. For normal use see [the launcher instructions](../README.md#native-sdr-trial).

## Rebuild from Task 003

Use the completed locked FineWine build directory containing `compile-resume.log`, the patched DXMT source, the private toolchain and the verified runtime. This recipe assumes a single completed directory. Specify it explicitly if the glob is ambiguous. The script checks the host, locks, DXMT revision and runtime layout. It trusts the retained build inputs. Use the same reviewed Task 003 tree. Compilation runs offline with a private cache and no writes to the retained tree.

```sh
./build.sh
./test.sh
set -- ../FineWine/build/idv.????????/compile-resume.log
test "$#" = 1 && ../FineWine/scripts/identityv/render/build.sh "$(dirname "$1")"
```

Set `runtime` to the printed runtime directory. Run preparation once from a logged-in Terminal with the game closed. It refuses to overwrite an existing trial. Preserve any prior trial before rebuilding. The trial bundle has its own identifier and omits the Loading Bay URL handler. It runs four probes, then clones the working client with APFS into its new prefix. It does not include the Loading Bay launcher. Wine can still access host paths via Z:.

```sh
./Native\ Identity\ V.command --prepare "$runtime"
./Native\ Identity\ V.command
```

## Results on M3 Pro, 2026-12-21

* The 1080p Metal viewer passed native OFF/ON/SUPER replay and the five-mode window smoke test. A short synthetic drag presented 180 frames at 60 FPS for both native settings. Both had a 25 ms p99. ON had zero gaps over 25 ms and SUPER had three. The separate temporal seek comparison at frame 55 failed twice. The native path has no temporal history.
* The separate runtime passed layout and load-command checks for 45 native binaries, both guest architectures and both D3D11 device probes. The shell logged Wine window creation errors during prefix initialization. LaunchServices opened the client twice with D3D11, reaching the login screen at 1334 × 750. Both exits returned 0.
* The first game process logged ON → SUPER → OFF twice, first using the launcher then the command line. In a fixed 170 × 530 region of the notice sidebar, all 90,100 sampled channel values matched on each return to the same mode. Mean absolute changes were 8.62 levels from OFF to ON and 4.55 from ON to SUPER on a 0–255 scale. These changes confirm visible output differences. They do not measure perceived quality. Login captures were discarded.
* The second launch picked up SUPER and switched to OFF. No login, account action or match was attempted. Video, sound, input, training, in-match switching and sustained game FPS still require the checks in [PLAN.md](../PLAN.md). Keep the nightly selected in the regular app.
