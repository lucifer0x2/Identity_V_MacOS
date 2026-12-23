# Native SUPER phase 1 — scene depth on M3 Pro

## Decision on 2026-12-21

Keep SUPER on the existing [Native SDR](native-render.md) color path. The client renders the likely scene depth together with an intermediate color target. No sampled backbuffer draw wrote depth. The presenter receives a composite that can be scaled again. Binding the last depth view or matching by size alone risks applying occlusion to UI and unrelated objects. No new visual effect is enabled.

## What the game submitted

The trial uses the locked Task 003 runtime with ARM64X DXMT 0060b56, the existing Native patch and diagnostic hooks (`FineWine/scripts/identityv/render/depth.patch`). Only the D3D11 DLL and runtime manifest differ from Task 003. The game selected feature level 11.1. Frame numbers below are local to each process and device.

| Sample | Depth and viewport | Backbuffer → presenter input | Observation |
| --- | --- | --- | --- |
| First launch, 29 samples | 1334 × 750 or 1248 × 702 | Same size | Login resize and restore replaced the backbuffer. Draws had depth disabled despite clears. ON, SUPER and OFF reached the same process. Exit 0. |
| Second launch, 4080–4920 | 1467 × 825 | 1334 × 750 → 1334 × 750 | Eight samples had a separate color target with depth writes. An independent 1024 × 1024 D16 depth-only pass looks like a shadow map. |
| 4924 | 1663 × 1043 | 1512 × 949 → 1512 × 949 | New backbuffer, new scene target and new depth IDs. |
| 5133 | 1663 × 1043 | 1512 × 949 → 3024 × 1898 | MetalFX spatial upscaling became active. Two depth textures exchanged roles compared with 4924. |
| 5400–5880 | No scene writes | 1512 × 949 → 3024 × 1898 | Five samples only cleared the backbuffer depth and drew with testing disabled. Discard previous scene data. |
| 6000 and 6720 | Multiple views | 1512 × 949 → 3024 × 1898 | Secondary 1334 × 1334 and 543 × 543 targets also used depth. |

Through frame 10080 of the second launch, all 94 sampled presents had a final backbuffer group with depth disabled. Forty had a 1663 × 1043 intermediate pass with a clear to 1 and LESS_EQUAL writes. Five depth texture IDs and two color IDs occurred in those passes. No sample in that interval overflowed or used deferred lists. These counts describe sampled submissions, not every displayed frame.

## User-confirmed training

In the 20 samples from 13680 through 15960, each present had 293–313 recorded draws. All 20 had the same sequence of interest.

1. D24_UNORM_S8_UINT (DXGI 45) view on texture 2700 cleared to 1. All 117 write-enabled draws paired with color target 2084 used LESS_EQUAL, one sample, a full 1663 × 1043 viewport and depth range 0–1. This suggests forward depth. Shader-resource binding was permitted. A second 1663 × 1043 depth target, 2691, had one ALWAYS write with no color target. Selecting by dimensions alone would confuse them.
2. Two further targets, 2697 and 2696, used that viewport without depth. The last group drew 123–134 times to backbuffer 1810 at 1512 × 949 with depth disabled. This is consistent with final composition and HUD drawing. The exact first HUD draw and color source remain unknown.
3. MetalFX spatial scaling produced a 3024 × 1898 presenter input. No depth followed it. These IDs apply to this interval only.

## Where validation stops

The trace (`FineWine/scripts/identityv/render/DepthTrace.hpp`) observes accepted output-merger binds, depth clears, successful PreDraw calls and Present1 before submission. It records the actual DSV, RT slot zero, viewport zero, view key, texture serial, format, sample count, comparison and write permission. A draw can still produce zero fragments. DXMT can omit undersized depth views and rename storage on a full clear. Texture serials identify objects, not stable GPU allocations. The trace stores no resources, pointers, account data or pixels.

Groups are consecutive draws with the same recorded state. They do not track scissor changes, material, camera, shader inputs or all render targets. Each present, occlusion or resize discards the groups. Sampling covers the first eight submitted frames, every 120th frame and changes of backbuffer, spatial flag or output dimensions. More than 96 groups, a deferred list or missing rows make a sample incomplete. The [analyzer](../Tools/Render/depth.py) never authorizes sampling.

The intermediate color attachment is a place to investigate before the apparent HUD pass. Confirm its connection through later passes by tracing shader-resource bindings and copies. Check a synchronized diagnostic view of color and depth at object edges, through motion, occlusion, camera cuts, menus, resize and scaling. Reject stale, missing, ambiguous, read-only or incompatible resources. Verify allocation lifetime on the encoding thread before attempting an effect. No game depth readback, extra GPU pass or synchronization was introduced. CPU tracing overhead and the GPU cost of a future depth pass are unmeasured. These logs cannot establish FPS, frame pacing or visual quality.

## Synthetic validation

The [x64 D3D11 fixture](../Tests/DepthGuest.cpp) draws a moving foreground rectangle followed by a farther surface. It unbinds the depth target, samples R32 through an SRV and checks color and depth at every pixel before drawing a HUD strip. Four scenes cover motion, a position jump with reversed depth and a resize. A fifth, menu-only frame has no depth. All 42,048 pixel pairs per run matched with tracing disabled, tracing enabled and fixed 2× MetalFX. The readbacks are confined to the guest before scaling. They validate the fixture's geometry and sampling path. They cannot establish the game's D24S8 mapping or post-scale alignment.

## Run and roll back

With the other game closed, use a logged-in Terminal from the project root. The existing prepared trial needs only the first command. Switch modes with the second command if desired. The third reads the private logs without accessing the game.

```sh
./Native\ Identity\ V.command --depth
./Native\ Identity\ V.command --depth --render off
python3 -B Tools/Render/depth.py .build/depth-trial/.identityv/loadingbay/logs/*client*.log
```

Choose **Play Identity V** in the trial launcher. OFF still collects metadata. Quit the game through its application menu and quit the launcher. Open **Native Identity V.command** without arguments for the original Native trial, or **IdentityV.app** for the nightly. Each retains its own preferences, prefix and game copy. Keep logs private.

For a fresh build only, use a single retained Task 003 tree. Preparation refuses an existing destination. Run the fixture with the game closed.

```sh
./build.sh
set -- ../FineWine/build/idv.????????/compile-resume.log
test "$#" = 1 || exit 1
base="$(dirname "$1")"
../FineWine/scripts/identityv/render/build.sh "$base" --depth
# Set runtime to the printed Native runtime path.
./Native\ Identity\ V.command --depth --prepare "${runtime:?Set the depth runtime path}"
bash Tests/depth-guest.sh "$base"
./test.sh
```
