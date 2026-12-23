# Anime4K 3D and NNAO on Metal

## Installed launcher

The main app includes the live filters described below. Use **IDV** or the launcher panel. **Shadows** selects Off, SSAO or NNAO. The two methods share the same matching checks and draw location. The classic path uses the distance-aware SSAO pass. The neural path uses the geometry and occlusion passes. Direct presentation supports Detail and either shadow method. Only 2× spatial presentation supports the Anime4K models.

The `shadowSelection=v1` capability enables bit 7 of v4 request byte 2 alongside the shadow bit for SSAO. NNAO retains the original shadow bit alone. The renderer echoes the method in report byte 10 for active and unmatched frames. Older trial builds retain their original controls. The CLI accepts one of `--ssao`, `--no-ssao`, `--nnao` or `--no-nnao` per command. Disabling the inactive method preserves the selected one.

```sh
./SUPER\ Identity\ V.command --render super --detail --ssao
./SUPER\ Identity\ V.command --render super --anime-aa --nnao
./SUPER\ Identity\ V.command --render super --no-anime --no-nnao --no-detail
```

## Compare Detail in play

Open **Detail Identity V.command** with the other clients closed. Select **Play Identity V** and keep this launcher open. Its **Detail** checkbox identifies the new profile. Start at SUPER 100%, full frame, with Anime4K and NNAO off. The game can remain in Direct. Check the **Active** line for **Detail**.

1. Hold the camera still near patterned clothing or wood grain. Switch **Detail** off and on in the panel or the IDV menu to compare ordinary SUPER with the new filter. Keep the scaler and light fixed.
2. For a comparison with the unprocessed presentation, enable **Split · OFF left** and move the subject through the center. Turn split off for full frame. OFF or strength zero bypasses all effects. The strength slider scales the whole SUPER treatment.
3. Check hair, grass and bright text in motion. Reduce strength if fine detail shimmers. Turn Detail off to return to the previous SUPER. The earlier Graphics profile and its saved controls remain separate.

The Metal filter (`FineWine/scripts/identityv/render/Comparison.metal`) keeps SUPER's tone curve and replaces its sharpening stage. It estimates local brightness with cross samples at radii 1, 3 and 8 pixels in Direct and 1, 6 and 16 with spatial scaling. A soft limit bounds the brightness correction. A separate mask reduces the broad contribution near contrasting edges. It also raises color separation on less saturated surfaces. The filter operates on the completed SDR picture, including the HUD. It adds no history, new weights or extra render pass. It can amplify noise and cannot recover missing geometry.

New `--graphics` builds advertise `graphics.dxmt.nativeDetail=v1`. The optional control uses bit 6 of request byte 2 and report byte 10 in the private v4 file. Older builds omit the control. Effective Detail requires SUPER, eligible output and nonzero strength. Enabling the checkbox selects SUPER and restores strength from zero. The switch persists independently of the scaler and NNAO.

The [Metal tests](../Tests/DetailTests.swift) measured peak-to-peak grayscale contrast on a 24-level input wave. Values are 8-bit levels for SUPER → SUPER with Detail. The 2× test doubles the wavelength and changes the filter radii on the same kernel. It does not measure an upscaler.

| Wave midpoint | Direct | 2× spacing |
| --- | ---: | ---: |
| 38 | 27 → 39 | 27 → 39 |
| 115 | 29 → 41 | 29 → 40 |
| 205 | 17 → 29 | 17 → 28 |

The [desktop preview](../Tests/DetailPreview.swift) ran the Metal assertions before showing the two versions of the same pattern. Split alignment, alpha, black and white strokes, interpolation, integer pan, zero bypass and SUPER replay passed. Run `.build/native-metal-tests --preview` from the project root after compiling the tests in a logged-in Terminal.

The client reported Detail active at 1334 × 750 Direct, disabled, 70% split, zero bypass and full strength again. At 2668 × 1500 it reported Detail with MetalFX and both Anime4K models. The login screen had no depth match during the combined test. No account interaction. The synthetic contrast gain does not establish match quality, HUD readability, stability or sustained FPS.

To reproduce, build the updated launcher and graphics runtime as below. Use the idle original Graphics profile as the clone source and a fresh destination. Run these commands in a logged-in Terminal. Run the guest only with the new profile idle.

```sh
./Detail\ Identity\ V.command --prepare "$runtime"
bash Tests/depth-guest.sh "$base" --detail
IDV_TEST_SPATIAL=1 bash Tests/depth-guest.sh "$base" --detail
./Detail\ Identity\ V.command --render super --strength 100 --full --no-anime --no-nnao --detail
./Detail\ Identity\ V.command --status
./Detail\ Identity\ V.command --render super --no-detail
```

## Try the isolated game build

Quit other game instances and helpers. Open **Graphics Identity V.command**, keep the launcher open and select **Play Identity V**. Handle sign-in in the game. The new profile starts at SUPER 100% full frame with both effects off. Use Command-Tab or the **IDV** menu during play. The switches persist. Selecting the checked Anime4K model again in the menu disables it.

- **Anime4K 3D** replaces the spatial scaler on 2× SDR output. **AA** selects the model for aliased input. If **Direct** appears, use the game window's **View → MetalFX Upscaling** (Control-Command-U). The switch starts off and affects only that process. With ordinary Retina scaling, 1334 × 750 can become 2668 × 1500. On other ratios or unsupported textures the original path continues and the panel reports **Anime4K skipped**.
- **NNAO** uses the [phase 3 depth checks](native-contact.md). **Active** means that DXMT encoded a pass. **No matching depth** means it skipped the frame. Menus and transitions can have no depth. Look at contact with nearby walls and compare distant grass while moving. Alignment, cut stability, HUD separation and visual quality in play remain unverified.
- Enabling an effect in the UI selects SUPER and restores 100% if strength was zero. OFF, ON and zero strength bypass both effects while remembering the switches. Strength controls grading and shadow attenuation. Anime4K is a discrete scaler. Split leaves the original scaler on the left and compares the entire SUPER pipeline on the right. Use full frame and change one switch at a time to isolate it.
- To return to ordinary SUPER, turn off the extra effects. Quit the game, helper and launcher before opening a separate trial. **SUPER Identity V.command** and **IdentityV.app** share one working copy.

```sh
./Graphics\ Identity\ V.command --render super --full --strength 100 --anime --nnao
./Graphics\ Identity\ V.command --render super --anime-aa --no-nnao
./Graphics\ Identity\ V.command --status
./Graphics\ Identity\ V.command --render super --no-anime --no-nnao
```

### Implementation and evidence

The private DXMT patch (`FineWine/scripts/identityv/render/live.patch`) adds `nativeGraphics=v1` on top of the flow and contact build. The launcher uses `IDV_NATIVE_RENDER=v4` and a separate 16-byte `idv-render-v4.bin` with the [comparison layout](native-super.md#data-and-compatibility). Request byte 3 is 4. Byte 2 holds split, NNAO, standard and AA in bits 0–3. The scaler bits are mutually exclusive. Report byte 10 keeps the split, active and missed depth bits and uses bits 3–5 for standard, AA and scaler fallback. Effective status follows encoded frames and expires after three seconds.

Live.metal (`FineWine/scripts/identityv/render/Live.metal`) reconstructs approximate view positions from forward depth and a scene-relative foreground reference. It assumes a centered projection with focal length 0.96 times the input height. Neighbor differences estimate normals. The pass runs after the matched scene composite and before later draws. Shadow reduction fades with distance and is capped at 22%. The scaler reads the completed backbuffer including text. No gameplay readback, network model access or training occurs. The verified weights are embedded in the private build. Keep that binary local.

Temporary textures (`FineWine/scripts/identityv/render/Live.hpp`) allocate on demand and remain cached per encoding context. Two RGBA16F feature maps take 16 bytes per input pixel. Normals with depth and the R16F map take another 10. Together at 1512 × 949 this is about 35.6 MiB before alignment, driver allocations, presentation and in-flight frames. Actual process memory remains unmeasured.

The x64 D3D11 fixture passed direct and fixed 2× presentation. At 128 × 72 NNAO changed 407 pixels, or 215 on the right alone with split enabled. Blue loss at the near, middle and far edges was 23, 0 and 0 levels. At 160 × 90 it was 30, 1 and 0. The overlay, alpha, reverse depth, stale frame and zero checks passed. These are pre-scaling samples. The live client reported direct fallback, both Anime4K modes at 2668 × 1500, return to MetalFX, and both active and skipped NNAO. After a resize to 1512 × 949 the same process reported Anime4K 3D AA and active NNAO at 3024 × 1898. Some frames had no match. Reports establish which passes ran. Matched gameplay comparisons and sustained FPS remain pending.

### Rebuild locally

For a standalone package, follow [build and checks](../README.md#build-and-checks). For the separate graphics trial, use an idle prepared [distance-aware SSAO profile](native-contact.md) and a completed locked Task 003 build. Set `base` to the completed directory. The FineWine builder prints the absolute path to the new runtime. Trial preparation refuses to replace an existing trial. Run fixtures only with the trial closed. They finish at SUPER full frame with both switches off.

```sh
../FineWine/scripts/identityv/render/build.sh "$base" --graphics
# Set runtime to the printed absolute path before continuing.
export IDV_GRAPHICS_RUNTIME="${runtime:?Set the new Runtime path}"
./build.sh
./Graphics\ Identity\ V.command --prepare "$runtime"
bash Tests/depth-guest.sh "$base" --graphics
IDV_TEST_SPATIAL=1 bash Tests/depth-guest.sh "$base" --graphics
./test.sh
```

## Run the offline comparison

Open **Graphics Preview.command**. The Courtyard sample is an original perspective scene. Its color, camera-space normals and linear depth share the same rays. Both sides are 2× the input dimensions. Select a scaler below each side. Move the slider or drag across the image. Close the window to exit.

- Compare scaling alone by turning off **NNAO · Right**. The two Anime4K 3D variants use different pretrained filters. AA refers to the model intended for aliased input.
- Compare contact shadows alone by choosing the same scaler twice and turning on **NNAO · Right**. Look under the spheres and around the columns. The shadow pass precedes upscaling.
- Choose **Open PNG…** or switch to **PNG** when an input was supplied at launch. A plain screenshot disables NNAO. Its color cannot supply reliable geometry. Use an opaque SDR image for MetalFX comparisons.
- This viewer leaves the client, launcher, SSAO profile and nightly unchanged. It does not capture frames or run the [self-trained model](native-neural.md). The DXMT trace has no verified per-frame camera calibration or paired normals.

The preview and FineWine share the private input directory `../FineWine/build/identityv-graphics/`. Existing verified inputs work offline. On a fresh checkout, review the sources and obtain approval before using the first command to fetch missing inputs. Apple Silicon, Xcode and Python 3 are required. No package installation is needed.

```sh
./Graphics\ Preview.command --prepare
./Graphics\ Preview.command
./Graphics\ Preview.command --preview "$image"
./Graphics\ Preview.command --test
./Graphics\ Preview.command --benchmark "$image"
```

### Fixed inputs and provenance

prepare.py (`FineWine/scripts/identityv/render/prepare.py`) checks the SHA-256 of each source before processing. It rejects a changed file even with --prepare. It parses numbers from the shader text and reads four fixed 32 × 32 BGRA8 filters in memory. No external shader, script or executable runs. The downloaded data stays under the ignored build directory. Only local Metal kernels compile. No automatic updates or training.

- The MIT [standard](https://github.com/bloc97/Anime4K/blob/7684e9586f8dcc738af08a1cdceb024cc184f426/glsl/Upscale/Anime4K_3DGraphics_Upscale_x2_US.glsl) and [AA](https://github.com/bloc97/Anime4K/blob/7684e9586f8dcc738af08a1cdceb024cc184f426/glsl/Upscale/Anime4K_3DGraphics_AA_Upscale_x2_US.glsl) shaders retain bloc97's notice in the local originals. Keep those notices with any redistributed copies. Anime.metal (`FineWine/scripts/identityv/render/Anime.metal`) uses three convolutions, half-precision intermediate textures, signed feature splitting and a 2× residual over bilinear RGB. It preserves sampled alpha.
- [Daniel Holden's NNAO publication and shader archive](https://theorangeduck.com/page/neural-network-ambient-occlusion) supply the pretrained filters and layer parameters. The extras archive has no explicit redistribution license. Its weights stay local. Occlusion.metal (`FineWine/scripts/identityv/render/Occlusion.metal`) adapts the 16-sample spiral to 16 fixed rotations, folds normalization into the first layer, removes the flat-surface response, tapers subpixel contributions and limits attenuation to 45%. A 5 × 5 bilateral filter reduces repeating patterns. An earlier four-rotation version cost less but produced visible bands. This adaptation can still show noise, halos or shimmer.
- Real-ESRGAN and MLX-DLSS are deferred. Neither was installed, audited for automatic updates or forked in this step.

### Optional paired data

Pass a geometry file immediately after the PNG to --preview or --benchmark. Choose **PNG** in the viewer. Only explicitly supplied pairs are used. The [reader](../Tools/Graphics/Geometry.swift) expects a centered pinhole camera, square pixels and the following little-endian layout.

| Offset | Field |
| --- | --- |
| 0 | Four ASCII bytes IDV1 |
| 4 | Two UInt32 values for width and height |
| 12 | Two Float32 values for focal length in pixels and occlusion radius in depth units |
| 20 | Raw 32-byte SHA-256 of the decoded flat RGBA8 premultiplied sRGB color array |
| 52 | One Float32 quartet per pixel in the same row order, with signed view normal XYZ and positive linear forward distance |

The camera looks down negative Z with positive Y up. Four zeros indicate no geometry. The digest catches accidental mismatches. It cannot prove registration or camera accuracy.

## Checks on M3 Pro

The [test](../Tools/Graphics/Checks.swift) verified both models against an independent scalar evaluation at the corners and four subpixel phases within one RGB level. Four integer pan positions preserved fixed HUD alignment and shifted the interior by two output pixels per input pixel. The mixed boundary was excluded. A flat surface stayed unchanged. Toggling off restored the exact prior image. Missing, invalid and mismatched geometry were rejected.

The 514 × 290 reference was reduced to 257 × 145 either by point sampling or by averaging each 2 × 2 block. Higher scene PSNR and lower synthetic HUD RMS are better. These patterns do not establish gameplay readability.

| Scaler | Point scene dB | Box scene dB | Point HUD RMS | Box HUD RMS |
| --- | ---: | ---: | ---: | ---: |
| Bilinear | 26.68 | 28.13 | 44.34 | 35.56 |
| MetalFX | 24.51 | 27.69 | 44.83 | 31.41 |
| Anime4K 3D | 25.50 | 28.76 | 46.82 | 26.40 |
| Anime4K 3D AA | 26.70 | 28.45 | 44.75 | 34.25 |

Measured GPU median / p95 milliseconds for 1512 × 949 → 3024 × 1898 on the synthetic scene. Each case used five warm-ups and 41 completed command buffers.

| Scaler | Alone | With NNAO |
| --- | ---: | ---: |
| Bilinear | 0.35 / 0.35 | 3.37 / 3.41 |
| MetalFX | 0.92 / 1.37 | 4.07 / 4.09 |
| Anime4K 3D | 1.50 / 1.51 | 4.65 / 4.68 |
| Anime4K 3D AA | 1.50 / 1.51 | 4.66 / 4.69 |

On a private 1114 × 1000 PNG, MetalFX took 0.74 ms and both Anime4K models about 1.15 ms median. These numbers exclude scene generation, decoding, readback, the viewer and presentation. No game FPS, anti-cheat compatibility or sustained timing was established.
