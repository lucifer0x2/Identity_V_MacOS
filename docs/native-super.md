# Native SUPER phase 2 on M3 Pro

## Play and compare

Open **IdentityV.app** in Finder and choose **Play Identity V**. The **SUPER Identity V.command** shortcut opens the same window. Switch to the launcher with Command-Tab. Pick OFF, ON or SUPER and adjust **Strength**. **Split · OFF left** keeps the left side original and applies the selected effect on the right side of the same frame. Uncheck it for normal play. The midpoint can be obvious, especially on textured backgrounds. No line is drawn. Both halves sample the same image, with the same MetalFX state and coordinates.

Keep the launcher window open. During play, move the pointer to the top edge of the screen and open **IDV** on the right side of the macOS menu bar. Select **OFF**, **ON** or **SUPER** without switching apps. The checkmark follows the requested mode. Mode changes preserve strength and the split setting. The menu can also toggle **Split · OFF left**. Use the launcher slider for strength.

**Active** reports the last mode encoded by DXMT, output size, direct or MetalFX spatial path and any bypass reason. Queued frames may lag. A paused or idle presenter stops refreshing the report. Use the command below to query again after a switch.

```sh
./SUPER\ Identity\ V.command --status
./SUPER\ Identity\ V.command --render super --strength 100 --split
./SUPER\ Identity\ V.command --render super --strength 100 --full
./SUPER\ Identity\ V.command --render on --strength 60
./SUPER\ Identity\ V.command --render off
```

The main game saves these settings in its Loading Bay working copy’s C: drive. New settings start at SUPER 100% full frame. Omitted parameters keep their previous values. Both OFF and zero strength bypass the filter. Quit the game normally, stop the helper and quit the launcher before changing trials. **Native Identity V.command** opens the original SDR trial. Add `--depth` for the phase 1 training profile or `--super` for the archived phase 2 trial. Avoid concurrent game sessions.

## Data and compatibility

The main app uses `~/Library/Application Support/com.netease.idv.finewine/loadingbay/prefix` and its own `Contents/Resources/Runtime`. Game, controller, Loading Bay and generated Wine program links share the embedded runtime. Diagnostic trials retain their isolated prefixes. The workspace `.identityv/loadingbay` is a backup. The installed app has no runtime or data dependency on that folder.

The build input `.identityv/FineWine.app` has bundle ID `io.github.lucifer0x2.FineWine`, channel `local` and a Task 003 GUI built as `1469f5b-local`. The runtime ID is `finewine-12.0-rc1-idv-9548c1c9b04b-super-v2`. Its only differences from the locked Task 003 runtime are the SUPER manifest and ARM64X D3D11 DLL. The launcher checks the embedded fork identifier, channel, source lock field, runtime ID and graphics mode. Wine startup also checks the app, loader and server signatures.

To reproduce the build input, stage a private copy of the verified Task 003 app. In its `Contents/Resources/Runtime`, copy `runtime.json` and `lib/dxmt/aarch64-windows/d3d11.dll` from the verified phase 2 runtime. Compare the entire resulting runtime with the phase 2 tree, ad hoc sign the staged app again and run the fork's locked verification. Use `./build.sh` to package the runtime and licenses in IdentityV.app. See [first launch](../README.md#first-launch-on-another-mac).

The old nightly, separate Runtime-SUPER and three replaced link targets are retained under `.identityv/rollback-20261221`. Returning to the previous layout also requires the launcher from before the fork switch. Keep the archive private. Verify the installed build with the following commands and **Tools → Run checks**.

```sh
codesign --verify --deep --strict /Applications/IdentityV.app
/Applications/IdentityV.app/Contents/MacOS/IdentityV --doctor
./SUPER\ Identity\ V.command --status
```

The archived phase 2 trial uses a separate bundle identifier, runtime and Wine prefix under the ignored `.build/super-trial`. [Preparation](../Tools/Render/clone-prefix.py) locks the idle training client directory and checks for open files before cloning the prefix with APFS. It includes registry files, the Windows user profile and the working game. Wine regenerates local app wrappers because their links point into the old runtime. C: resolves inside the new prefix. Z: still maps to the host root. The clone contains private account data. Keep it local and avoid sharing the logs.

The manifest retains `nativeControl=v1` and adds `nativeComparison=v2`. Old launchers use the original one-byte file and original shader. New launchers require the v2 marker for extended controls. Only direct client launches opt in. The v2 file is 16 bytes in little-endian order. Bytes 0–3 hold mode, percentage, split and version 2. The presenter updates Unix seconds at 4–7 and a packed report at 8–15 on change or every 16 frames. The report holds effective mode, strength, split, reason with the high bit for spatial scaling, then 16-bit width and height. The launcher expires reports after three seconds. The timestamp gives freshness only. Missing mappings default to OFF and produce a client log warning. Other fallback reasons include invalid requests, HDR, multisampling, unmatched dimensions and unsupported output formats.

## Matched observations on 2026-12-21

The [Metal fixture](../Tests/NativeMetal.swift) uses a 65 × 32 synthetic image with dark, midtone and bright texture plus one-pixel black and white strokes. Values below are mean absolute RGB differences from OFF in 8-bit levels, sampled before the DXMT gamma stage. The two area measurements use the top 24 and bottom eight rows respectively.

| Isolated filter or mode | Texture | Strokes |
| --- | ---: | ---: |
| Adaptive detail | 1.003 | 0.000 |
| Local contrast | 0.368 | 0.000 |
| Grade | 11.165 | 0.000 |
| FXAA probe | 4.791 | 7.018 |
| Bloom probe | 3.918 | 1.379 |
| ON at 100% | 4.352 | 0.000 |
| Previous SUPER | 7.094 | 0.000 |
| New SUPER at 100% | 11.875 | 0.000 |

The ON to SUPER gap rose from 2.850 to 7.523 on the same texture. Most of the change comes from the grade. ON retains the [original curve](native-render.md). SUPER blends 48% normalized filmic color at full strength. Cross samples at radii one and three contribute adaptive sharpening and local contrast. The shader attenuates changes at high-contrast edges and bounds the detail adjustment to the local range before grading. The final blend varies from 0 to 100%. The [FXAA and bloom probes](../Tests/ComparisonProbe.metal) altered the thin strokes and stay outside the runtime. [Depth](native-depth.md) remains unverified at presentation. No history, depth read, synchronous readback or extra render pass is used in the game.

OFF replay, zero, invalid inputs, alpha, borders, ramp monotonicity, 50% interpolation, exact split pixels and a one-pixel pan passed on Metal. The x64 D3D11 fixture exercised the old protocol, resize from 128 × 72 to 160 × 90, live ON 50%, SUPER 0%, SUPER 85% split and relaunch at fixed 2× MetalFX. The presenter reported OFF during a size mismatch. Old launcher with v2 runtime and new launcher with v1 runtime both wrote the v1 control on disposable profiles.

## Game evidence and limits

The trial ran client 2.151.128695.3181587 on macOS 26.7.3, ARM64 Wine 12.0-rc1, FEX and DXMT 0060b56 with MSync requested. D3D11 selected 11.1. The user observed the split on the launch screen. The same process logged SUPER 100% split and full at 1334 × 750, then full at 1512 × 949 and spatial scaling to 3024 × 1898. The client reported a logged-in state and completed battle initialization. No account interaction by the agent. Future server session validity and automatic login on relaunch remain unverified.

The measurements establish a stronger color change on synthetic input. Matched bright and dark training scenes, skin, hair, cloth, moving foliage, text legibility, shimmer, halos, shadow detail and clipping still need visual review. Composited HUD pixels receive the grade. Keep the same camera, light, settings and scale and separate shader warmup. The running game had Metal HUD logging disabled. No measured cap, median FPS, p99 or stalls. Run the [three five-minute comparisons and 30-minute check](../PLAN.md#proposed-verification) with game-surface timing before considering promotion.

## Rebuild only in a fresh destination

Close the training game, helper and launcher first. Preparation refuses an existing trial. Preserve existing data. The fixture switches controls and finishes at OFF 100% full, so run it only on the prepared test profile before gameplay.

```sh
./build.sh
./test.sh
set -- ../FineWine/build/idv.????????/compile-resume.log
test "$#" = 1 || exit 1
base="$(dirname "$1")"
Tools/Render/build.sh "$base" --super
# Use the printed Native runtime path for runtime.
./SUPER\ Identity\ V.command --prepare "${runtime:?Set the new runtime path}"
bash Tests/depth-guest.sh "$base" --super
```
