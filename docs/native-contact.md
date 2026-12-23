# Native SUPER phase 3 on M3 Pro

## Try SSAO

Quit the previous game, helper and launcher before opening **SSAO Identity V.command** in Finder. This command now selects `.build/ssao-distance-trial`. It leaves the first SSAO profile intact. Keep the panel open and choose **Play Identity V**. The new profile was cloned from the idle flow trial. It starts at SUPER 100% full frame with SSAO off. Sign in yourself if requested. Hold a view with a nearby character and distant grass or trees. Toggle only **SSAO** in the launcher or **IDV** menu. Split also compares the SUPER color filter, so use full frame to isolate SSAO. Inspect moving edges, text, particles and transparent objects. Disable SSAO if shadows flicker or drift.

**Active** means DXMT scheduled the contact pass. **No matching depth** means no eligible pass ran on the last reported frame. Menus, a resize or a different rendering path can cause this. Reports expire after three seconds. OFF, ON and zero strength bypass contact shadows. The checkmark stores the request across mode changes. Split excludes the left half of the input to MetalFX. Keep split off for ordinary play.

```sh
./SSAO\ Identity\ V.command --render super --strength 100 --full --ssao
./SSAO\ Identity\ V.command --status
./SSAO\ Identity\ V.command --render super --no-ssao
```

For rollback, quit the game, helper and launcher. Open **SUPER Identity V.command** for the previous color path. The nightly remains separate. Both the flow and SSAO prefixes contain private data. Their account and settings changes are independent after cloning.

### Runtime implementation and limits

The opt-in build adds `nativeSSAO=v1` to the flow manifest. A new launcher uses `IDV_NATIVE_RENDER=v3` and a separate 16-byte `idv-render-v3.bin` with the [v2 layout](native-super.md#data-and-compatibility). Byte 3 is 3. Byte 2 retains the split bit and uses bit 1 for the SSAO request. Report byte 10 uses bit 1 for an encoded pass and bit 2 for a bypassed request. Older launchers can still use the original protocols. Detailed flow logging stays disabled for v3.

The matcher (`FineWine/scripts/identityv/render/SsaoMatch.hpp`) accepts the first direct backbuffer draw after recognizing the swapchain on a preceding present. It requires one full-viewport, single-sample D24S8 scene pair with a clear to 1, forward writes, compatible aspect ratio and both inputs declared in that draw. It skips uncertain matches, deferred lists observed before the draw, missing data, reverse depth and the first frame after a reset. The DXMT patch (`FineWine/scripts/identityv/render/ssao.patch`) ends the composite pass and inserts a fenced render pass (`FineWine/scripts/identityv/render/SsaoPass.hpp`) before subsequent draws. DXMT resolves and retains the current backing allocations on the encoding thread. No game pixel readback occurs.

The first SSAO trial reported active during gameplay with SUPER 100% and MetalFX spatial at 3024 × 1898. The user reported overly prominent distant outlines. The original fixed sampling radii and relative depth test could darken similar edges equally at different distances. No matched pair isolates the source of every outline.

The revised shader (`FineWine/scripts/identityv/render/SSAO.metal`) estimates proximity by dividing forward disparity (1 − Z) by the second largest valid disparity among nine lower-view samples. This ignores one close outlier. Insufficient reference data bypasses shading. The four-pixel ring fades out first, reaching zero at a ratio of 0.50. The remaining one-pixel ring fades to zero at 0.18. Both have full weight from 0.85. The pass rejects large jumps and blends a multiplier into RGB only, with a 22% limit at full strength.

This is a relative estimate without camera matrices, normals or temporal filtering. A scene without foreground objects can give distant geometry too much weight. Moving the camera can change the reference abruptly. Normalized coordinates assume matching views. The shader cannot identify UI already present in the composite. The offline timings below do not measure this integrated pass.

The [x64 D3D11 test](../Tests/SsaoGuest.hpp) checks the same relative depth step in three bands. Backbuffer readings before presentation agreed across direct and fixed 2× MetalFX paths. The following values are blue channel losses from 255, measured on the background next to the same edge.

| Sampling position | Near | Middle | Far |
| --- | ---: | ---: | ---: |
| First pixel | 41 | 10 | 0 |
| Fourth pixel | 21 | 0 | 0 |

Both runs changed 314 background pixels in full view and 157 on the right in split view. The foreground, alpha and overlapping HUD stripe stayed unchanged. Reverse depth, zero, ON, the first resized frame and toggling off all produced zero changed pixels. Live visual quality and sustained performance of the revised shader remain unverified.

To reproduce on a fresh profile, follow the build recipe below with `--ssao` instead of `--flow`, using an idle prepared flow profile as the clone source. The fixture starts and ends at SUPER 100% full frame with SSAO off. Repeat with `IDV_TEST_SPATIAL=1` for the spatial path.

## Earlier flow trial

Keep [SUPER](native-super.md) for play. The new **flow trial** uses the same color shader, strength, menu and split controls. Its launcher and CLI say **Color only · Depth unverified**. Depth tracing runs even in OFF. The trace adds CPU work and log traffic. This profile is for diagnosis. It never retains a scene texture, samples game depth, issues an extra GPU pass or captures game pixels.

Use the prepared trial from a logged-in Terminal with the other game closed. The first command opens the launcher with the **IDV** menu. Keep it open. Choose **Play Identity V**, sign in yourself and enter practice. Move a character against a wall, move the camera, open a menu and return to the same view. Record when these transitions occur. Check active scale and mode in a second Terminal. After play, quit the game normally, stop the helper if enabled and quit the launcher.

```sh
./Native\ Identity\ V.command --flow
./Native\ Identity\ V.command --flow --status
python3 -B Tools/Render/flow.py .build/flow-trial/.identityv/loadingbay/logs/*client*.log
```

Open **SUPER Identity V.command** for phase 2 or **IdentityV.app** for the nightly. The flow profile has a fresh Wine prefix, its own preferences and an APFS copy of the working client. Logs, trial data and any credentials are private. No change to the game installation or other trial settings is required.

## What the trace can establish

[Phase 1](native-depth.md) found offscreen D24S8 writes and no direct depth in 322 samples. The new DXMT hooks (`FineWine/scripts/identityv/render/flow.patch`) and trace (`FineWine/scripts/identityv/render/DepthTrace.hpp`) associate texture serials with pixel shader slots marked by reflection, texture copy requests, resolves and render target clears. The first live build recorded up to 16 texture inputs per draw and 512 groups per sampled present. Some earlier frames overflowed this limit. The revised build covers all 128 slots and 1,024 groups. It passed the guest checks on a separate prefix and was installed in the idle flow trial after both client runs. A real game run on that revision is pending. A leading zero in the input list denotes an empty set before any serials are appended. Sampling still covers the first eight frames, every 120th frame and presentation changes.

The [analyzer](../Tools/Render/flow.py) follows possible color dependencies from a cleared depth view and paired target to backbuffer slot zero within one device and present. It rejects incomplete groups and deferred lists, resets paths on clears, and treats copies as replacements even for partial regions. **later** counts subsequent draws to the backbuffer after the last observed link. A shader can skip a declared input. A later draw can cover earlier pixels. The trace omits compute, other shader stages, exact subresources, camera matrices, scissor coverage and blending. Both false positives and missed paths are possible. A metadata path cannot establish pixel alignment, the HUD boundary or allocation lifetime.

## Synthetic contact experiment

The [D3D11 fixture](../Tests/DepthGuest.cpp) draws to an intermediate color target paired with D24S8. It samples depth through R24_UNORM_X8_TYPELESS, copies the intermediate color and draws the HUD strip last. The first fixture sampled color in slot 7. The [revised shader](../Tests/DepthShaders.hpp) reads depth at slot 0 and the same copied image in slots 111–127. The trace recorded all 18 inputs. The fixture alone uses CPU readbacks. In each run 42,048 color and depth pairs matched known geometry before the HUD. This passed with tracing disabled, direct output and fixed 2× spatial scaling. Four scene frames yielded the expected copy and sample path with one later draw. The menu frame had no path. Forward and reverse depth, motion, resize and live mode changes passed. Readbacks precede scaling.

The [Metal experiment](../Tests/Contact.metal) is test-only. It estimates screen-space ambient occlusion from 16 taps at two radii with a depth bias, distance falloff and a 15% attenuation limit. The two front-facing planes use a known orthographic projection. The [test harness](../Tests/Contact.swift) checks the last 160 × 90 D3D11 pair against every expected pixel before applying the shader offline. Only 436 background pixels within three pixels of the rectangle changed. Foreground and alpha were preserved. Additional synthetic inputs checked the split, OFF replay, one-pixel motion, reversed depth, a position jump and resizing. Missing, stale, ambiguous, post-HUD and scaled inputs were simulated by the harness and bypassed. A mismatched depth texture also bypassed in the shader.

On the M3 Pro, separate 1920 × 1080 synthetic runs measured GPU command buffer times with five warmup pairs followed by 21 pairs in alternating order. The median paired increase ranged from 0.312 to 0.444 ms across five runs. This excludes any cost of finding, preserving, converting and synchronizing real game depth. It cannot predict gameplay FPS.

## Real client

The first run reached the Login window at 1334 × 750 direct and exited 0. All 50 samples lacked an eligible depth path. Live SUPER → OFF → ON → SUPER → OFF → SUPER switching reached the same process. Relaunch retained SUPER at 100% full frame.

During the user-operated session the game switched from 1334 × 750 to 1512 × 949, then MetalFX spatial to 3024 × 1898. The launcher showed the IDV menu, strength, split and effective mode. DXMT reported OFF and SUPER at the larger size. The game exited 0. Of 215 samples, 81 had a metadata route, 81 had no eligible route and 53 were incomplete. No account actions by the agent.

The 20 samples from frames 17040–19320 contained 304–345 draws each. None had drops or deferred lists. IDs below apply only to this interval.

1. A single-sample D24S8 view on texture 2781 cleared to 1. Each frame had 113–129 LESS_EQUAL depth-writing draws paired with color 2087 at 1663 × 1043.
2. A single draw to backbuffer 183 at 1512 × 949 declared both 2087 and 2781 as pixel shader inputs in every sample. The shader also declared other inputs. The analyzer shows one shortest observed route per origin. **depth-input=1** means the depth serial also appeared on its final draw.
3. Another 134–160 backbuffer draws followed. Nineteen samples yielded metadata-only paths. In frame 17520 group 164 immediately followed the joint binding. It read 2781 and enabled ALWAYS writes to depth 184. Later draws used LESS_EQUAL without writing. That frame lost its route under the conservative ordering check. Do not assume all later draws are HUD.

The joint binding is a candidate for a synchronized diagnostic view **before scaling**. Validate matching pixel edges, occlusion, camera transforms, depth decoding and the first HUD draw across motion, camera cuts, transitions and resizing. Verify backing storage lifetime on the encoder thread before any real effect. Until then keep the color fallback. Depth of field, fog and reflections remain deferred. The game had Metal HUD logging disabled. No game cap, median FPS, p99, stalls or sustained runs were measured.

## Rebuild in a fresh destination

Use the locked [Task 003 tree](native-render.md#rebuild-from-task-003). Keep the working client closed during preparation. Existing trial directories are refused. Run the fixture only on a fresh test profile. It ends at OFF, 100%, full frame.

```sh
./build.sh
./test.sh
set -- ../FineWine/build/idv.????????/compile-resume.log
test "$#" = 1 || exit 1
base="$(dirname "$1")"
../FineWine/scripts/identityv/render/build.sh "$base" --flow
# Set runtime to the printed Native runtime path.
./Native\ Identity\ V.command --flow --prepare "${runtime:?Set the flow runtime path}"
bash Tests/depth-guest.sh "$base" --flow
```
