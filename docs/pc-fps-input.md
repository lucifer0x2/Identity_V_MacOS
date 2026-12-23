# PC frame rate and stick input

Checked the international Loading Bay client on the M3 Pro on 2026-12-22. The original sessions were read only. A separate DXMT diagnostic build measured the unmodified client in training.

## Frame rate

The built-in display reported a maximum of 120 Hz through NSScreen. The PC graphics settings had both `high_fps` and `high_fps_out_battle` on. The saved graphics options showed no separate 120 FPS selector. A battle summary reported 26,604 frames in 443.47 seconds with an average of 59.99 FPS. Two other summaries reported 56.47 and 58.15 FPS. These are game-reported averages across different sessions.

The latest client log gave a median of 60.0 FPS through [Frames.swift](../Sources/Frames.swift). Some HUD records contain repeated interval pairs, so the interval count is unsuitable as a total frame count. A separate check used the change in HUD frame counter over elapsed time. Across overlapping windows of ten reporting intervals lasting 4.9 to 5.5 seconds, the median was 59.99 and the maximum 60.54 FPS. The session included scene and graphics changes. No sustained 120 FPS interval was observed.

The packaged DXMT source defaults to zero for `d3d11.preferredMaxFrameRate`. The launcher sets no fixed 60 FPS limit. Presentation can still depend on the game's sync interval and the refresh rate reported to Windows. The observations do not isolate the limiter. No supported native 120 FPS switch was found. One [reported 120 FPS result](https://www.reddit.com/r/IdentityV/comments/1rlce53/quite_the_optimisation_since_new_engine/) used [NVIDIA Smooth Motion](https://www.nvidia.com/en-eu/software/nvidia-app/release-highlights/), which interpolates frames. This does not establish native 120 FPS support or describe the in-game Smooth Mode.

## Runtime measurements

The [D3D11 probe](../Tests/PresentationGuest.cpp) runs a small 640 × 360 clear and present loop in a disposable Wine prefix. The packaged D3D11 DLL matched the installed copy byte for byte. Both Core Graphics and Windows EnumDisplaySettings reported 120 Hz. Wine reported 1512 × 982 for the desktop. With this display mode Wine's fallback for an unspecified refresh rate does not apply. DXMT reads the Windows refresh rate and uses the [DXGI sync interval](https://learn.microsoft.com/en-us/windows/win32/api/dxgi/nf-dxgi-idxgiswapchain-present) to request a minimum presentation duration.

Each phase lasted five seconds with the first second excluded. The clock measured time between completed Present calls. The Metal HUD also showed 8.33 ms and 16.67 ms intervals during the synchronized phases.

| Sync interval | Calls/s | Median ms | p99 ms |
| --- | ---: | ---: | ---: |
| 1 | 119.73 | 8.33 | 9.50 |
| 2 | 59.87 | 16.69 | 17.72 |
| 0 | 320.29 | 1.00 | 15.64 |
| 1 again | 119.79 | 8.33 | 9.46 |

The unsynchronized result measures submissions. It cannot establish how many frames reached the display. This runtime can present a simple synchronized scene at 120 Hz.

## Native game submissions in training

The timing build (`FineWine/scripts/identityv/render/timing.patch`) adds a clock and aggregate counters (`FineWine/scripts/identityv/render/Timing.hpp`) to the isolated DXMT swap chain. It preserves the graphics path and synchronization policy. The diagnostic probe reached 119.73 and 119.97 calls/s at interval 1, 59.75 at interval 2 and 328.46 at interval 0. The trace correctly reported 8.333, 16.667 and 0.000 ms minimum duration respectively. Both the game executable and engine DLL in the independent trial matched the installed profile byte for byte.

The player entered training. The game log recorded WorldBattleTrain. Both high frame rate switches were on. All 73 complete blocks from launch through exit used **SyncInterval 0, 120 Hz and a DXMT minimum duration of 0 ms**. Each block contains 120 successive intervals between completed Present calls. The table excludes loading through block 16 and blocks 47–48 around the change to SUPER. Both samples used 1334 × 750 game buffers and 2668 × 1500 spatial output.

| Effects | Blocks | Intervals | Seconds | Calls/s | Mean time outside Present | Mean time in Present |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| OFF | 17–46 | 3,600 | 60.08 | 59.92 | 16.643 ms | 0.048 ms |
| SUPER, Detail, NNAO | 49–73 | 3,000 | 50.50 | 59.40 | 16.790 ms | 0.044 ms |

Elapsed time is reconstructed from the logged block rates rounded to two decimals. Across all 57 post-load blocks including the switch, the median block rate was 60.00 and the highest was 60.11. A 49.00 calls/s block in SUPER included a 210 ms p99 interval. These were consecutive observations during interactive play, with different actions and no matched scene benchmark. A short separate launch with Metal HUD enabled showed 60.0 median FPS and the same sync interval. No frames were generated.

A further training run with the controller and HUD enabled confirmed the timing independently. The Metal frame counter advanced from 1,015 to 2,993 in 33.044 seconds (59.86 FPS). In the overlapping 16 complete blocks, DXMT recorded 1,920 intervals at 59.88 calls/s. Mean time inside Present was 0.044 ms and mean time outside was 16.657 ms. The two clocks cover slightly different windows.

Most elapsed time lies between Present calls. This includes engine work, scheduling, any client pacing and other graphics calls. The frame queue boundary averaged less than 0.001 ms in the two samples. Present synchronization cannot explain a 16.67 ms interval here. With sync 0, setting `d3d11.preferredMaxFrameRate` to 120 would raise the minimum duration from zero to 8.33 ms. It cannot make the client submit earlier. A fixed internal engine cap is plausible but its implementation is unverified. [NetEase's desktop update](https://www.identityvgame.com/en/news/announcement/20260205/35288_1285646.html) describes improved combat frame rates without specifying 120 FPS. No supported switch for native 120 FPS was identified.

### Repeat the timing trial

Use an idle Detail trial as the clone source. The timing build is separate from the installed app. Use the new Runtime path printed by the build for `timing`. Prepare only once. Subsequent tests need only the last command. Enable Metal HUD & logging before Play for a second measurement. Only the player handles sign-in and gameplay.

```sh
bash ../FineWine/scripts/identityv/render/build.sh "$base" --timing
bash Tests/presentation-guest.sh "$base" --timing "$timing"
"./Native Identity V.command" --timing --prepare "$timing"
"./Native Identity V.command" --timing --ui
```

Read the client launcher log under `.build/timing-trial/.identityv/loadingbay/logs`. Filter for `IDV Timing` and `IDV Comparison`. Each timing row includes the swap chain size, requested interval, refresh rate, requested minimum duration, completed calls/s, median and p99 interval and mean times inside and outside Present. The boundary time is a subset of the time in Present. The timer resets on occlusion, test calls and mode changes. Short runs can end with unreported partial blocks. Keep raw logs private.

## Interpolated frames

The M3 Pro reports MetalFX frame interpolation support. The [offline test](../Tests/Interpolation.swift) renders a moving stripe pattern with constant depth and exact motion vectors. It measures GPU command-buffer time for the interpolation pass alone, excluding texture preparation, rendering, presentation and readback. Six warmups precede 30 measured frames per resolution.

| Texture size | Median GPU ms | Maximum GPU ms | Midpoint mean absolute error |
| --- | ---: | ---: | ---: |
| 1512 × 949 | 2.53 | 2.78 | 0.00 |
| 3024 × 1898 | 9.70 | 10.18 | 0.00 |

The test compares a center scanline against the expected four-pixel midpoint of an eight-pixel movement. The original frames differed from the output by about 21.75 levels on an 8-bit scale. This checks a single controlled motion. It gives no quality guarantee for disocclusion, changing lighting or HUD text.

One extra frame per real 60 FPS frame means one interpolation per 16.67 ms, with display deadlines 8.33 ms apart. At 2× the isolated pass already consumes about 58% of that 16.67 ms budget. A lower-resolution prototype would leave more headroom, but needs two scaled outputs, frame pacing, camera cut detection and latency testing. [Apple's input requirements](https://developer.apple.com/videos/play/wwdc2025/211/?time=437) include current and previous color, motion and depth. The current spatial path (`FineWine/scripts/identityv/render/Live.hpp`) has no verified per-pixel game motion vectors. The depth matcher (`FineWine/scripts/identityv/render/SsaoMatch.hpp`) can also skip frames. Do not activate interpolation with fabricated motion data. Generated frames do not increase the rate at which the game processes controller input.

## Left stick

The [helper](../Gamepad/main_windows.go) reads XInput. The [mapper](../Gamepad/mapping.go#L75) selects W, A, S, D or a pair. A synthetic sweep of 360 integer angles at radius 32,000 produced eight combinations, each covering 45 angles, at dead zones of 10%, 23% and 40%. At 15 degrees clockwise from forward it issued W. At 30 degrees it issued W+D. The right stick sends relative mouse movement.

The engine imports DirectInput8Create and XINPUT1_4 ordinals 2 and 3. The bundled Wine DLL exports XInputGetState and XInputSetState at those ordinals. [XInput](https://learn.microsoft.com/en-us/windows/win32/api/xinput/ns-xinput-xinput_gamepad) can supply both stick axes. An import alone cannot show that the game binds those axes to character movement. The PC key settings contain keyboard assignments. No analog movement switch was found. The [December 17 patch notes](https://www.identityvgame.com/en/news/announcement/20261217/35288_1323143.html) discuss joystick run and walk selection in Cryptic Notes and a separate PC run key. They do not confirm native gamepad movement in standard matches.

The installed game process loaded both dinput8.dll and xinput1_4.dll. The PC settings map W, S, A and D to movement actions 1 through 4. Wine's XInput implementation reads the HID X and Y axes separately and scales each to the signed 16-bit range. The helper is a separate XInput consumer. It forwards keystrokes and mouse events without hiding the controller. Pausing it isolates the game's own response to the controller.

### Controller observation in training

The standalone XInput reader found one controller. A quiet run saw no samples above threshold. During a second 45-second run while the game was open, it counted 1,290 samples above radius 16,000. Of those, 693 were more than 8° away from any WASD heading. The samples occupied 41 distinct 5° bins. Repeated polls can include the same stick position. This demonstrates intermediate angles reaching a Wine guest even with the launcher running.

The player reported eight directions during the requested pause test. The launcher snapshots showed Active and Ready at other instants. No snapshot confirmed Paused during the exact movement interval. The result is consistent with eight-way movement in the PC client, but the test cannot assign the quantization to the game alone.

### Independent left-stick test

The [launcher](../Sources/GamepadPanel.swift) saves the left-stick choice separately from the original 14 settings bytes. The private pipe adds one mode byte. The [helper](../Gamepad/main_windows.go) clears held keys on each settings change and waits for neutral before rearming. With Game only selected, the [mapper](../Gamepad/mapping.go) skips its left-stick key generation. Camera, buttons, triggers and pause continue to work. The helper sends status G while focused, ready and in this mode. No virtual controller or camera steering is involved.

In the launcher, enable the controller and choose **Left stick → Game only**. Return to training, center both sticks and release all buttons. Compare straight travel and intermediate angles without moving the camera. Check the right stick separately. Select **WASD** again if the game does not move the character. The selection persists. Restore defaults in Bindings resets it.

For a diagnostic launch, start the installed launcher UI and enable the helper. With the game closed, run `IDV_TRACE_XINPUT=1 /Applications/IdentityV.app/Contents/MacOS/IdentityV --client`. Only the client launch gets Wine's XInput trace. The helper runs separately without that channel. In the private client log, count calls to `trace:xinput:XInputGetState` separately from `trace:xinput:DllMain`. The latter confirms DLL loading only. A positive control using the XInput reader with the same Wine channels detected one controller and logged 19,916 state calls across all slots during 45 seconds. The trace does not cover every possible input API. Keep diagnostic files private.

The installed client reached WorldBattleTrain. The launcher showed **Active · No left-stick keys** with Game only selected. The player reported no character movement while the right stick still rotated the camera. The client trace through this test contained one XInput DLL attachment and zero state calls. The controller was visible to the helper. Direct character movement was unavailable in this configuration. WASD was restored live, and the helper returned to Active. The additional test below can isolate other controller features if needed.

### Optional full-helper isolation check

1. Connect the controller before launch. Choose Gamepad → Stop in the launcher. Confirm the button reads Enable for the whole comparison. This exits the helper and leaves the controller connected. Unlike the in-game Menu shortcut, the button state remains observable after switching focus.
2. In open terrain, hold the camera still and compare steady left-stick travel at 0°, 15°, 30° and 45°. Compare displacement over several seconds. A smooth turning animation alone is inconclusive.
3. If distinct intermediate headings work, leave the helper off or test an optional mapper that omits the left stick and keeps other bindings. If there is no response, resume the helper and center the sticks. If movement still snaps to eight headings with the helper off, the direct path also quantizes movement.

WASD alone cannot send arbitrary angles at a fixed camera orientation. Camera steering changes the view and conflicts with independent looking. Alternating key combinations can approximate average travel but adds jitter and automated input. Neither approach provides native analog movement.

## Reproduction

Use the verified workspace bundle and set `base` to the locked Task 003 build directory. Run graphics probes while the client is idle. The stick-only mode polls XInput in a separate prefix for 45 seconds, without sending controls. Rotate only the left stick beyond half travel. The report counts samples above radius 16,000, samples more than 8° from the nearest WASD direction and occupied 5° bins. It records no button history. A positive result shows analog data reaching the probe. Character movement must be checked separately.

```sh
bash Tests/presentation-guest.sh "$base"
bash Tests/presentation-guest.sh "$base" --stick
swiftc -warnings-as-errors -swift-version 5 -parse-as-library -O Tests/Interpolation.swift -o .build/interpolation
.build/interpolation
```
