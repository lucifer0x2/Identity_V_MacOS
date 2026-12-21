# IdentityV work log

[Initial launcher work and runtime verification](launcher-history-2026-12-20.md) covers the first ARM64 package and Terminal checks.

[Standalone client and installer investigation](standalone-history-2026-12-20.md) covers the retired client and the decision to test the verified Loading Bay payload.

[Loading Bay history](loadingbay-history-2026-12-21.md) covers Task 002 through the first resolution check.

[FineWine audit and Task 003 history](runtime-history-2026-12-21.md) covers source review, local-only updates and the locked runtime build.

### Investigate DLSS 5 feasibility — 2026-12-21

Created `research/dlss5-feasibility` from `feature/gamepad-mapping` at 1160033. Compare NVIDIA's neural rendering path and community implementations against the M3 Pro, the updated client and DXMT. Record evidence, constraints and a testable recommendation in `docs/dlss5-feasibility.md` and this log. Keep Task 003 pending and preserve the live setup.

### Verify DLSS and MetalFX paths — 2026-12-21

`rg --files`, `objdump -p`, `rg -a` and Python checked 723 working files, two PE import tables, engine strings, nightly exports and both runtime bundles. Five NeoX logs recorded failed NGX initialization. The engine contains D3D11 Super Resolution names. No DLSS 5 NR path was established. The nightly includes the MetalFX bridge. Task 003 excludes it. See [DLSS 5 feasibility](../dlss5-feasibility.md) for the source comparison and test sequence.

Native Swift MetalFX support checks passed. Running `swift -module-cache-path "$PWD/.build/clang" .build/dlss5.*/temporal.swift` on synthetic color, depth and motion completed six temporal dispatches at 720p to 1080p. All six RGB readbacks passed. Kept the one-off probe and raw output private under `.build`. `./test.sh` passed Go tests and vet, Swift checks, seven Python tests and ARM64 bundle verification. Local links resolved. Source and documentation checks with curl returned HTTP 200. The community experiment was read via web.

### Stop after the DLSS 5 assessment — 2026-12-21

No model input was present in the checked packages. No community executable, Wine, game or capture session was started. NR inference, temporal SR in the game, latency and sustained performance remain unverified. The active profile, installers and Task 003 trial remain unchanged.

### Integrate native presentation controls — 2026-12-21

Review and pull the fork's terrain changes, test live graphics switching and adapt the supported effects to the Identity V client in an isolated trial. Keep Task 003, the nightly and game installations intact. Plan to add a DXMT patch and build helper under Tools, a Swift render control and panel under Sources, a trial command and tests. Update Launcher, Runner, Command, test.sh, README, AGENTS and this log. Verify Metal output, D3D11 presentation, switching and rollback separately from gameplay.

### Verify Native SDR integration and stop before login — 2026-12-21

Reviewed the fork diff, fetched origin/research/dlss5-terrain and fast-forwarded 7138f2d to 414fbec. Both policy suites passed (5 and 15 tests). The viewer's smoke and drag runs passed. Native replay passed on both test runs. The full suite stopped twice on MetalFX Temporal frame 55 seek. See [Native rendering](../native-render.md) for measurements and exclusions.

Tools/Render/build.sh rebuilt ARM64X DXMT offline from the retained Task 003 tree after redirecting the Metal module cache. The sandbox denied external xcrun cache writes. Verification passed on 45 native binaries. diff -qr showed only runtime.json and the ARM64X d3d11.dll changed. ./build.sh, --doctor and Native Identity V.command --prepare passed, including four guest probes. Wine logged nodrv_CreateWindow during shell initialization. The trial launcher opened through LaunchServices and reached the login window twice. Both runs exited 0. The UI and --render each switched modes on the first live process. SUPER persisted on relaunch and the final mode is OFF.

./test.sh passed Go tests and vet, Swift checks, live mapped-byte and Metal pixel tests, seven Python tests and ARM64 bundle verification. bash -n, git diff --check and shasum -a 256 -c passed. The live runtime manifest, selection and client executable matched. Raw build, probe and measurement logs stay private in .build/render and .build/native-trial. Removed login captures. No account interaction or promotion. Retain the nightly pending gameplay, video, audio, input and frame pacing verification.

### Check perceived SUPER strength — 2026-12-21

Investigate the user's report of little visible difference without changing the selected mode. Reviewed the three latest trial client logs with rg, checked the mode byte and compared the shader and previous sidebar measurements. Two sessions logged SUPER at both 1334 × 750 and 1512 × 949. The latest logged ON and the saved byte is 1. One earlier SUPER log also reported MetalFX spatial scaling to 3024 × 1898. Do not assume a fixed scale across sessions. The sidebar measurement covers only the login screen. No in-match comparison, configuration change or relaunch.

### Publish the Native SDR trial — 2026-12-21

The user requested commit and push followed by recommendations for improving SUPER. Verify source and tests on research/dlss5-feasibility. Keep private trial data, generated artifacts, installers and logs out of Git. Leave the current rendering settings unchanged.

### Verify Native SDR publication contents — 2026-12-21

./test.sh passed on M3 Pro, including Metal readbacks. bash -n passed for both new scripts and both top-level build and test scripts. The fork's two policy suites passed 5 and 15 tests. git diff --cached --check passed against HEAD and origin/feature/gamepad-mapping. Reviewed the 19 trial files and the preceding feasibility notes for publication. All changed code files are below 200 lines. DXMT's swap chain code confirms that automatic spatial scaling can change after startup. Updated the trial notes accordingly. Publish only the research branch.

### Plan Task 004 for the next session — 2026-12-21

The user requested a written plan for another session. Record the rendering roadmap, depth feasibility criteria and verification steps in PLAN.md and a new handoff. The published IdentityV baseline is 6e43b2e on research/dlss5-feasibility. The local FineWine fork is at 414fbec.

### Hand off Task 004 — 2026-12-21

Updated [PLAN.md](../../PLAN.md) and added [Task 004](../../tasks/004-native-super-handoff.md). The next session starts with scene depth validation and can continue with a same-frame comparison and adjustable color effects independently. git diff --check, a Python local link and anchor check, bash -n on the command block and wc -l -c AGENTS.md passed. Documentation only. No build, guest execution, runtime switch or publication.

### Start Task 004 phase 1 — 2026-12-21

Investigate scene depth only. Preserve the planning edits, nightly, existing trials and client data. Add Tools/Render/DepthTrace.hpp, depth.patch and a trace analysis tool, Tests/DepthGuest.cpp and trace checks. Extend Tools/Render/build.sh and Native Identity V.command for an isolated opt-in candidate. Record the decision in docs/native-depth.md, update AGENTS.md and this log. The launcher and gamepad helper are open in the original trial. All five logged game processes exited 0 and no dwrg process was found. Fork policy suites passed 5 and 15 tests before work.

### Verify Task 004 phase 1 — 2026-12-21

Tools/Render/build.sh with --depth passed the offline build and 45 native checks. The sandbox denied external xcrun cache writes. diff -qr found only the manifest and ARM64X d3d11.dll changed versus Task 003. cmp confirmed the installed DLL. ./build.sh, --doctor and Native Identity V.command --depth --prepare passed both guest architectures and both D3D11 probes despite Wine window errors at initialization. LaunchServices rejected a script-only fixture. A signed ARM64 launcher resolved it. bash Tests/depth-guest.sh passed three runs, including fixed 2× MetalFX. Replayed the final analyzer assertions on all three retained logs.

The first game run reached login, resized twice, switched OFF → ON → SUPER → OFF and exited 0. The user handled login on relaunch and confirmed training. python3 -B Tools/Render/depth.py and a bounded frame review found intermediate D24S8 with no depth writes to the presented buffer. See [depth evidence and limits](../native-depth.md). Keep color only. No measured gameplay FPS, depth sampling cost or pixel alignment in game.

### Enable gamepad and stop Task 004 phase 1 — 2026-12-21

At the user's request opened the depth launcher's UI alongside its running CLI and enabled Gamepad. Verified the helper in the depth prefix and Active status. Leave the game and launcher open for the user. The original trial remains separate. ./test.sh passed Go tests and vet, Swift checks, Metal readbacks, 13 Python tests and ARM64 bundle checks. Both fork suites passed again. bash -n, git diff --check in both repositories, git apply --check on the retained source and shasum -a 256 -c for the nightly manifest, live selection and working executable passed. Raw evidence remains in .build/depth and .build/depth-trial. No runtime promotion or publication.

### Start Task 004 phase 2 — 2026-12-21

Build an isolated color comparison using a private APFS clone of the idle phase 1 prefix to retain local login state. All three depth client runs exited 0. No client or Wine server found. Preserve the source, nightly, Task 003 and original trial. Avoid account actions. The fork policy suites passed 5 and 15 checks.

Plan to add Tools/Render/Comparison.hpp, Comparison.metal, comparison.patch and a prefix clone helper. Extend Tools/Render/build.sh, Native Identity V.command, Sources/{NativeRender,NativePanel,Runtime,Runner,Command}.swift and Tests/{NativeRenderTests,NativeMetal}.swift. Add comparison fixtures and test wiring, docs/native-super.md and update AGENTS.md and this log. Check v1 compatibility, live state, same-frame pixels, guest execution and rollback.

### Verify Task 004 phase 2 — 2026-12-21

See [Native SUPER](../native-super.md) for the comparison and procedures. Tools/Render/build.sh with --super compiled offline. The sandbox denied external xcrun cache writes and the upstream build emitted warnings. All 45 native checks passed. diff -qr against Task 003 found changes only in runtime.json and the ARM64X d3d11.dll. cmp matched the deployed DLL and staged comparison sources. ./build.sh and --doctor passed. Preparation verified 2,584 independent files and drive mappings before the new prefix ran. All four guest probes passed despite Wine shell window errors.

bash Tests/depth-guest.sh with --super passed legacy, direct, live switches, resize, zero strength and fixed spatial scaling. Disposable CLI tests passed both old/new combinations, malformed arguments and persistence. A repeated prepare reached mkdir before failing because Bash 3.2 ignored a failed compound test under set -e. Added explicit exits and verified rejection before creation. Added SUPER Identity V.command for Finder. ./test.sh passed Go tests and vet, Swift type checks, mapped controls, Metal pixel and motion assertions, 13 Python tests and ARM64 bundle checks. Both fork suites passed again. Shell syntax checks, git diff --check in both trees and local link checks passed. All changed handwritten code is below 200 lines.

### Stop Task 004 phase 2 — 2026-12-21

The UI selected SUPER, split and 65%, confirmed by --status. Launched the real client with SUPER 100% split. The user noticed the midpoint. Switched to full via CLI and verified the change on the same process. The game reached login success and battle initialization, scaled to 3024 × 1898 with MetalFX and exited 0. Left the launcher and gamepad helper running. No account actions by the agent. shasum -a 256 -c matched all 15 baseline files across the nightly and two earlier trials. No promotion or publication. Retain private evidence under .build/super, .build/depth and .build/super-trial. Game relaunch, matched training quality and sustained FPS remain open.

### Add menu bar switching to the SUPER trial — 2026-12-21

Expose OFF, ON and SUPER from the macOS menu bar through the same control used by the launcher. Add Sources/NativeMenu.swift and Tests/NativeMenuTests.swift, connect Sources/NativePanel.swift, test.sh and update docs/native-super.md and this log. Refresh only the prepared trial launcher, retaining the existing runtime, login profile and gamepad configuration. The game has exited.

### Verify menu bar switching and stop — 2026-12-21

./build.sh passed. Staged a signed SUPER launcher and retained the previous app privately. diff -qr found only the launcher executable changed. Restarted the launcher and restored the gamepad helper to Ready. The accessibility tree showed IDV, all three modes and the split toggle. The UI driver routed the extra menu through the application menu and could not click it. Tested AppKit menu dispatch on a disposable profile instead. The test initially lacked an NSApplication instance. With it initialized, ./test.sh passed including OFF, ON, SUPER, split, externally updated strength and mode checkmarks. No game relaunch or fullscreen click test.

codesign --verify --strict, bash -n test.sh, git diff --check and shasum -a 256 -c passed for the selected checks. The SUPER manifest, executable and control match the pre-update copies. The current request remains SUPER 100% full. All changed code is under 200 lines. Local evidence stays under .build/super/menu.

### Publish Task 004 phases 1 and 2 — 2026-12-21

The user requested a new branch, commit and push before phase 3. Created feature/task-004-native-super from 6e43b2e. Include the planning, depth trace, SUPER comparison, menu and related tests and notes. Keep trial data, binaries and raw evidence private.

### Verify publication and start Task 004 phase 3 — 2026-12-21

git ls-remote matched a611008 on the new branch. git diff --cached --check, bash -n, ./test.sh (including Metal and 13 Python tests) and both fork policy suites (5 and 15 tests) passed. Replaying the three phase 1 logs with Tools/Render/depth.py found no direct depth in 29, 199 and 94 samples. Both SUPER clients exited 0. No game or Wine server was running.

Trace intermediate color dependencies in a separate --flow trial. Keep gameplay color-only until depth and HUD alignment are proven. Plan edits to Tools/Render/{DepthTrace.hpp,depth.py,build.sh}, Native Identity V.command, Tests/{DepthGuest.cpp,depth-guest.sh}, test.sh, AGENTS.md and this log. Add Tools/Render/{flow.patch,flow.py}, Tests/{test_flow.py,Contact.metal,Contact.swift} and docs/native-contact.md. Check D24S8, copies, resource bindings, resize, scaling and a synthetic contact shadow with Metal timings. Preserve all existing trials.

### Check Task 004 phase 3 in the client — 2026-12-21

The isolated client reached the Login window and exited 0 via Quit dwrg. All 50 samples lacked a depth route. Training needs the user to log in. Add a color-only notice to Sources/{NativeRender,NativePanel,Command}.swift and Tests/NativeRenderTests.swift for the flow profile. Link the report in README.md. Refresh only the new trial launcher after rebuilding. Also correct a test import that passed discovery but failed direct module invocation.

### Investigate Task 004 phase 3 input overflow — 2026-12-21

Reopened the game for the user. The direct client command omitted the controls, so opened the matching UI as a separate process and verified the IDV menu and active mode. Some early draws exceeded 16 texture inputs. Reject incomplete presents and build a separate 128-slot variant with 1,024 groups. Keep the running trial intact. Move fixture shader code to Tests/DepthShaders.hpp and exercise high slots with repeated color inputs and depth bound together.

### Verify Task 004 phase 3 and stop — 2026-12-21

See [Native contact](../native-contact.md) for measurements and the fallback decision. Both real client sessions exited 0. Tools/Render/flow.py and a bounded Python replay confirmed 20 complete samples with joint color and depth inputs, 19 metadata paths and one subsequent ALWAYS write. No synchronized in-game depth image, proven HUD boundary, matched visual review or sustained game timings. Keep SUPER color-only. The isolated Metal probe passed with synthetic inputs and verified guest readback.

Tools/Render/build.sh --flow completed twice offline with upstream warnings and denied external cache writes. ./build.sh, --doctor, --flow --prepare, both guest architectures and both D3D11 probes passed despite Wine shell window warnings. bash Tests/depth-guest.sh with --flow passed on the initial build and on a disposable prefix for the expanded build including the 18-input test. Verified live switching and persistence. ./test.sh passed Go tests and vet, Swift type checks, AppKit, Metal, 19 Python tests and ARM64 checks. The fork policy suites passed 5 and 15 tests.

After the user quit, ps and lsof confirmed the flow trial was idle. Preserved its original runtime and updated only its ARM64X D3D11 DLL. The manifests differed in serialization and matched as JSON. With lock_load in Bash, verify.py passed 45 native checks. cmp, codesign --verify --strict, bash -n, git diff --check in both trees, local link checks and shasum -a 256 -c passed for the selected files. The flow client and settings and 15 baseline files matched. Signed launcher copies matched after removing signatures on disposable copies. No game relaunch on the expanded DLL. All changed code files are within 200 lines. Raw evidence stays in .build/phase3. Phase 3 remains local on feature/task-004-native-super.

### Add an experimental SSAO switch — 2026-12-21

The user requested a working toggle for testing. Build a separate opt-in trial with a clone of the idle flow prefix. Insert one Metal pass after the joint color and depth draw and before later draws. Check same-frame evidence, split, live switching, missing depth and rollback. Both fork suites passed before work.

Plan Tools/Render/{SSAO.metal,SsaoMatch.hpp,SsaoPass.hpp,ssao.patch,DepthTrace.hpp,Comparison.hpp,build.sh,clone-prefix.py}, Sources/{Runtime,Runner,Command,NativeRender,NativeMenu,NativePanel}.swift, Tests/{NativeRenderTests.swift,NativeMenuTests.swift,DepthGuest.cpp,depth-guest.sh,SsaoGuest.hpp}, the Native and SSAO commands, README, docs/native-contact.md, AGENTS.md and this log.

### SSAO switch verification and stopping point — 2026-12-21

The [SSAO trial](../native-contact.md#try-ssao) has a separate launcher, runtime and private clone of the idle flow prefix. The build resumed after replacing an unsupported Metal dot call. The native checks passed for 45 files. Only the manifest and d3d11.dll differ from the locked runtime. ./build.sh, --doctor, --ssao --prepare, both D3D11 probes and codesign --verify --strict passed. The compiler reported external cache write denials. Raw build and test evidence stays in .build/ssao and .build/depth.

The x64 guest uses Tests/DepthShaders.hpp for fixture shaders. bash Tests/depth-guest.sh with --ssao passed with direct output and IDV_TEST_SPATIAL=1. Full view changed 624 pixels and split changed 312 on the right. Bypass checks and switching off restored the reference. ./test.sh passed twice, including Swift, AppKit, Go tests and vet, Metal, 19 Python tests and ARM64 checks. Both fork suites passed again. The selected baseline and flow file digests matched.

Opened SSAO Identity V.command and verified the launcher checkbox on and off with --status. Left the launcher open at SUPER 100% full frame with SSAO off for the user. No game session started in this profile during verification. In-game alignment, HUD separation and sustained performance remain open. Changes remain local on feature/task-004-native-super.

### Fade distant SSAO in Task 004 — 2026-12-21

The user reported strong distant edges in a practice screenshot. The active session reported SUPER 100%, spatial 3024 × 1898 and SSAO active, then off. Keep the running session intact. Plan Tools/Render/SSAO.metal, Tests/{DepthShaders.hpp,DepthGuest.cpp,SsaoGuest.hpp}, the trial selection in the Native command, clone helper and guest script if needed, docs/native-contact.md, AGENTS.md and this log. Test identical relative contacts at three depths in a fresh profile. Both fork suites passed before work.

### Verify the distance fade and stop — 2026-12-21

See [the revised shader and measurements](../native-contact.md#runtime-implementation-and-limits). Tools/Render/build.sh with --ssao passed the 45 native checks despite upstream compiler warnings and denied external cache writes. Only the ARM64X D3D11 DLL and JSON serialization differed from the original SSAO runtime. ./build.sh, ./test.sh, --doctor, --prepare and --check passed. The separate flow clone verified 2,579 files and mappings. Both fork suites passed again. All 20 selected baseline digests matched.

The first guest ran before the probe server exited and failed with a WINEMSYNC mismatch. A retry after shutdown passed. Matched the SSAO guest to the probe setting and repeated bash Tests/depth-guest.sh with --ssao immediately after --check, then with IDV_TEST_SPATIAL=1. Both passed. First-pixel blue losses were 41, 10 and 0 from near to far. The fourth pixel changed only near the camera. Raw evidence stays in .build/ssao-distance and .build/depth.

SSAO Identity V.command selects the new distance profile at SUPER 100% full frame with SSAO off. The existing game and launcher remained on the original profile. No in-game test of the new shader, matched frames or sustained timings yet. All changed code files are below 200 lines. Changes remain local.

### Start Task 004 phase 4 — 2026-12-21

Committed phase 3 as 96af308 and verified the remote feature/task-004-native-super ref after push. The user requested phase 4 next. Evaluate a small original residual CNN trained only on generated patches. Use an offline synthetic pan with a sharp reference, optional local PNG input, identical weights in Core ML and Metal, per-device compute plans, warmed timings and a standalone comparison. No external weights, live capture or launcher changes.

Plan Tools/Neural/{train.py,model.py,Detail.metal,MetalDetail.swift,Frames.swift,Benchmark.swift,Preview.swift,Experiment.swift}, Neural Preview.command, test.sh, docs/native-neural.md, README.md, PLAN.md, AGENTS.md and this log.

### Verify Task 004 phase 4 and stop — 2026-12-21

See [offline neural detail](../native-neural.md). The first 3 × 3 model trailed the unsharp baseline. The final 5 × 5 model trained on 32,000 synthetic examples gained 0.294 dB over that control on the texture pan and lost 0.010 dB on rings. Repeated training matched byte for byte. Metal and Core ML agreed within one output level. MLComputePlan preferred ANE for both convolutions with CPU+ANE and All.

Neural Preview.command --benchmark passed twice with the private PNG. Full Metal medians were 3.14 and 3.13 ms at 1512 × 949, and 2.75 and 2.20 ms on the supplied image. /usr/bin/time -l reported a 260 MiB peak footprint. Raw logs stay in .build/neural. Verified the AppKit divider at 70% and 50% and left the viewer open. Invalid input and unknown options failed as expected.

./test.sh passed twice, including the offline model checks, Swift, Metal, AppKit, Go tests and vet, 19 Python tests and signature checks. bash -n, local links, git diff --check in both trees and all 20 selected baseline digests passed. Changed code stays below 200 lines. No live neural integration, gameplay clip or sustained FPS measurement. Phase 4 remains local after the phase 3 push.

### Implement pretrained Anime4K 3D and NNAO — 2026-12-21

Defer Real-ESRGAN and MLX-DLSS per user request. No audit or fork for those projects now. Implement both published Anime4K 3D variants and NNAO in a separate phase 4 Metal trial, with optional pinned data preparation, a matched 3D fixture, screenshot comparison and timings. No unattended downloads. Plan Graphics Preview.command, Tools/Graphics/{prepare.py,Anime.metal,Occlusion.metal,Scene.metal,Renderer.swift,Pipeline.swift,Preview.swift,Checks.swift,Main.swift}, tests, docs/native-graphics.md, README.md, AGENTS.md and this log. Reuse the frame decoder. Preserve the existing controls and game.

Share the existing wipe view by extracting Tools/Neural/ComparisonView.swift from Tools/Neural/Preview.swift. Keep the original neural preview runnable.

The initial four rotations produced visible bands. Test sixteen rotations, bilateral filtering, matched motion and flat surfaces. Add Tools/Graphics/Geometry.swift for paired, calibrated input, Tests/test_graphics.py for import checks, and archive closed Task 003 entries in docs/agents/runtime-history-2026-12-21.md.

### Verify Anime4K 3D and NNAO and stop — 2026-12-21

[Graphics preview](../native-graphics.md) records provenance, offline preparation, model differences, quality and timing. The first pan assertion shifted the fixed HUD. Corrected the reference to compare stationary HUD and moving geometry separately. Both scalar and pan checks passed. The initial development shell read a stale command offset when its script changed while open. The rebuilt viewer closed with status 0 and reopened with the private PNG and Courtyard available. Verified the two scalers, NNAO toggle, plain PNG bypass and divider in AppKit.

Graphics Preview.command --prepare, --test and --benchmark passed. ./test.sh passed including Swift, AppKit, Metal, Core ML, Go tests and vet, 23 Python tests and bundle checks. All 20 selected digest checks passed. Raw logs stay in .build/graphics. No live renderer changes or model redistribution. NNAO still needs paired calibrated data for use outside the fixture. No gameplay timing or compatibility claim.

### Enable Anime4K and NNAO in a separate game trial — 2026-12-21

User requested in-game switches after the offline review. Keep the verified SSAO, SUPER and ordinary profiles intact. Use a new v4 control and private prefix. Substitute Anime4K only on eligible 2× spatial passes. Estimate normals and relative view depth from the verified forward depth candidate before later draws. Report skipped passes. Both local fork policy suites passed before work.

Plan Tools/Render/{Live*.hpp,Live*.metal,live.patch,embed.py,build.sh,Comparison.hpp,DepthTrace.hpp,clone-prefix.py}, Tools/Graphics/{Anime,Occlusion}.metal, Sources/{NativeRender,NativeMenu,NativePanel,Runner,Runtime,Command}.swift, Native and Graphics game commands, Tests/{NativeMenuTests.swift,NativeRenderTests.swift,depth-guest.sh,SsaoGuest.hpp,DepthGuest.cpp}, test helpers, docs/native-graphics.md, README.md, PLAN.md, AGENTS.md and this log.

### Verify live Anime4K and NNAO switches — 2026-12-21

[Graphics trial report](../native-graphics.md) covers the v4 controls, separate profile, scope and rollback. Tools/Render/build.sh with --graphics passed local model checks, compilation and verification of 45 native files. The sandbox rejected external xcrun cache writes as before. ./build.sh, Graphics Identity V.command --prepare and --doctor passed. The clone verified 2,583 independent entries. Both guest architectures and D3D11 passed. Tests/depth-guest.sh --graphics passed direct and IDV_TEST_SPATIAL=1 runs including split, AA, resize, invalid depth and OFF. Added the closer test surface in Tests/DepthShaders.hpp. The 205-line fixture script keeps the temporary app and its synchronous host driver together. All other changed code is under 200 lines.

The first ./test.sh run hit the stale synthetic status timestamp after the additional AppKit actions. Generating a fresh timestamp at each report fixed it. The full rerun passed Swift, AppKit, Metal, Core ML, Go, 23 Python tests and bundle checks. Both fork suites passed again (5 and 15 tests). All 20 selected SHA-256 baselines, both git diff --check commands, patch forward and reverse checks, bash -n, CLI rejection checks and wc -l -c AGENTS.md passed. Raw evidence is private under .build/live, .build/depth and the new profile.

Verified both switches and AA through the launcher. Opened the copied client from Play Identity V. Confirmed direct bypass, enabled the process-local spatial switch and verified both scalers and return to MetalFX at 2668 × 1500. Left the game and panel running for the user. Later reports showed AA and NNAO active at 3024 × 1898 with intermittent depth misses. No account actions. Matched in-game quality, motion, memory and sustained timing remain open.

### Improve visible detail in Task 004 phase 4 — 2026-12-21

The user saw little difference. The graphics log ended with both options off and exit 0 after earlier AA and NNAO activity at 3024 × 1898. Add a switchable multiscale luminance filter in a new profile using the locked graphics build. Compare with the existing SUPER branch, including direct presentation. Keep all older profiles intact. Both fork checks passed.

Plan Tools/Render/{Comparison.hpp,Comparison.metal,build.sh,clone-prefix.py}, Sources/{NativeRender,Runtime,NativePanel,NativeMenu,Command}.swift, Tests/{NativeMetal,NativeRenderTests,NativeMenuTests,DetailTests}.swift, Tests/depth-guest.sh, test.sh, the Native and Detail game commands, README, docs/native-graphics.md, AGENTS.md and this log.

### Check phase 4 Detail in the desktop session — 2026-12-21

The command session could not reach the Metal compiler service or Wine Mach port. The launcher passed all four probes through Run checks. The command-line open of the synthetic D3D11 app failed with OSStatus -10827. Add Tests/DetailPreview.swift for a visual comparison on the desktop with the same synthetic Metal checks and a draggable divider. Preserve the CLI test path.

### Verify phase 4 Detail and stop — 2026-12-21

[Trial instructions and results](../native-graphics.md#compare-detail-in-play) cover direct and spatial scaling. Tools/Render/build.sh with --graphics verified the new runtime and 45 native files. ./build.sh and the root launcher --doctor passed. Detail Identity V.command --prepare cloned 2,586 independent entries before the shell probe failed. Completed the checks in the launcher and set SUPER 100% full frame with Detail on via --render. The client passed all four probes again. --status and the renderer log showed Detail at 1334 × 750, return to old SUPER, 70% split, zero bypass, then full strength. The View menu enabled 2668 × 1500. Both Anime4K models worked with Detail. NNAO reported no match at login. Reopened the control panel after its window disappeared and confirmed the menu and panel both showed active Detail with MetalFX. Left the client and comparison available with Anime4K and NNAO off. No account input, match, sustained timing or game quality verdict.

./test.sh passed Go tests and vet, Swift checks, AppKit and controls before MTLCompilerService error 141 on both attempts. The same Metal checks passed in the signed desktop preview, including all six contrast comparisons. The separate contact, Core ML and pretrained GPU suites did not run to completion. Tests/depth-guest.sh --detail compiled the guest but LaunchServices refused the shell launch, so neither synthetic guest run is verified. The 220-line driver retains both sides of the temporary app handshake. Other changed code in this step stays under 200 lines.

Separate swiftc type checks, 23 Python tests, both fork suites (5 and 15), CLI rejection checks, bash -n, local links, both git diff --check commands, codesign, 31 baseline hashes and wc -l -c AGENTS.md passed. Raw evidence stays in .build/detail, the private trial logs and .build/depth. Changes remain local.

### Investigate perceived Anime4K softness and stop — 2026-12-21

The user reports a softer image when enabling Anime4K. Detail Identity V.command --status and rg on the current client log showed MetalFX → Anime4K AA → standard at 1512 × 949 to 3024 × 1898 with Detail active, SUPER 100% and NNAO off. Live.hpp substitutes the scaler. Anime.metal adds a learned brightness residual over bilinear RGB, which can leave fine edges softer. No matched gameplay pixel comparison or setting changes.

### Finalize Task 004 phase 4 locally — 2026-12-21

The user requested a commit followed by a final build. Include the phase 4 preview tools, graphics and Detail trials, controls, tests and documentation. Preserve the selected runtime, saved settings, installers and private model data. Check the staged diff, build the ARM64 launcher and offline graphics runtime from the committed source, then verify the outputs. No publication or further image tuning.

### Verify the final phase 4 build and stop — 2026-12-21

The user is satisfied with SUPER and remains unconvinced by the AI effects. Keep SUPER Identity V.command for regular play at the existing 100% full frame setting. Leave Anime4K and NNAO optional in the separate trials. No runtime, profile or settings replacement.

Committed phase 4 as ac823eb. ./build.sh and Tools/Render/build.sh --graphics completed after the commit. The graphics build verified 45 native files. Both --doctor checks, strict signatures, shasum -a 256 -c and git diff --check passed. Compared with the prepared Detail trial, the launcher matched after removing signatures from temporary copies, the probes and gamepad matched byte for byte and the runtime differed only in JSON serialization and two build timestamps in d3d11.dll. No client relaunch. Local evidence and build hashes are in .build/phase4-final.

./test.sh passed Go tests and vet, Swift compilation, AppKit and controls before the same Metal service error 141. The earlier desktop Metal checks cover the same code. Separate type checks, 23 Python tests and both fork suites (5 and 15) passed. No fresh full GPU suite or gameplay timings. Tests/depth-guest.sh is 220 lines to keep the fixture and host handshake together. All other changed code is within 200 lines.

### Package the Finder app with the original game icon — 2026-12-21

The user wants a .app with the original Identity V icon. Reuse the installed dwrg.app icon locally. Give the regular launcher a SUPER profile backed by the existing isolated SUPER runtime and prefix. Keep the original profile selections, launcher resources, installers and other trials available. Plan build.sh, Resources/Info.plist, Sources/{Local,Launcher,LauncherProfile,GamepadPanel,GamepadSession}.swift, Tests/{Core,LauncherProfileTests}.swift, test.sh, README, AGENTS and this log. Verify signatures, icon contents, profile routing and the Finder window.

### Merge SUPER and Loading Bay in IdentityV.app — 2026-12-21

The Finder icon and launcher header matched the original icon after a bundle timestamp refresh and explicit AppKit icon load. The initial app passed the four GUI probes. A fixture URL comparison needed normalized paths. The user found separate profiles confusing. Keep the main Loading Bay working copy, prefix and logs for all play modes. Install only the verified phase 2 runtime under the private state folder, preserve the old trial and nightly, and use one game action. Keep Loading Bay available for maintenance. Revise the Finder changes above plus Sources/{Command,NativeRender,NativePanel,Runtime}.swift, Run Identity V.command, SUPER Identity V.command and docs/native-super.md. Check the unified CLI, shared controls, rollback files, launch and gamepad routing.

### Verify the shared app and isolate a test blocker — 2026-12-21

Installed the verified phase 2 Runtime with cp -cR and compared it using diff -qr. The nightly and archived trials remain in place. Only the runtime was copied. The main game and maintenance launcher retain the existing Loading Bay prefix. Backed up registry files and the update timestamp before running checks. Both regular shortcuts now open the same app. The old trial remains available through Native Identity V.command --super.

./build.sh and --doctor for both runtimes passed. Finder showed the game icon, one Play Identity V button and the three Graphics modes. Tools offered Open Loading Bay and Run checks. The first Wine startup showed a Mono installation prompt that closed before a cancel action could be confirmed. No install was requested by the agent. Wine reported menu builder, Bluetooth and USB setup warnings. All four x86/x64 execution and D3D11 probes passed at feature level 11_0. The app binary and SUPER shortcut agreed after --render off, on at 75% split and super at 100% full frame. shasum -a 256 -c confirmed six unchanged baseline files.

./test.sh passed icon, Go, Swift, menu, control, unified runtime, prefix and saved preference tests twice before MTLCompilerService error 141 blocked the GPU suite. No shader changes. Separate swiftc checks for Configure and Service, 23 Python tests, bash -n, plutil, codesign, arm64, git diff --check and wc -l -c AGENTS.md passed. Changed code is at most 200 lines per file. Updated idle and check text after the first desktop run. No live client or match test. Raw evidence remains local in .build/unified and the private logs.

### Deliver the unified Finder app and stop — 2026-12-21

Rebuilt da915f8 with ./build.sh. Strict deep signature verification, plutil, cmp of the original icon, --doctor for the installed runtime, both --status paths and six baseline hashes passed. Reopened IdentityV.app in the desktop session. Confirmed one Play button, the original icon, SUPER at 100% with split off and Open Loading Bay under Tools. Run checks passed all four probes again without waiting for a setup prompt. Left the launcher open. The separate Metal test limitation above remains.

### Switch the installed FineWine bundle to the local fork — 2026-12-21

The user requests the local fork. The active FineWine GUI is nightly 79610e8. The main launcher already uses the phase 2 fork binaries, but generated dwrg, Loading Bay and gamepad links still point at the nightly bundle. No guest or Wine server was active. Stage the verified Task 003 local app with the phase 2 runtime, verify signatures and provenance, then preserve the original in private rollback storage. Align Sources/{Local,Runtime,Launcher,Command,Runner}.swift, Run Identity V.command and Tests/LauncherProfileTests.swift. Update README, native-super notes, AGENTS and this log. Verify the active GUI, helper paths, both architectures, D3D11, saved settings and client hashes. No upstream imports or account actions.

### Verify the installed local FineWine fork and stop — 2026-12-21

Staged the verified Task 003 local app, copied the phase 2 manifest and ARM64X d3d11.dll, compared the complete runtime with diff -qr and signed the staged app ad hoc. The fork verifier checked 45 native files. In this command session codesign reported an invalid signature for the original nightly and also failed the /usr/bin/true system trust control. The old signature result remains inconclusive. Preserved the nightly, detached runtime and three old links under .identityv/rollback-20261221. No original code imports, downloads, game modifications or system installations.

The original app's hidden windows did not accept Quit. After confirming no Wine guests or server, sent TERM only to the idle project nightly and confirmed it exited. Moved the local fork into .identityv/FineWine.app. Verified all 18 program links with realpath before and after desktop checks. Rebuilt with ./build.sh and reopened both apps. ps and lsof matched the installed fork. plutil confirmed the local bundle identifier. Strict deep codesign passed on both installed apps. --doctor and the GUI log identified the locked SUPER v2 fork. Tools → Run checks passed both architectures and D3D11 at 11_0, with menu builder and Bluetooth warnings. --status showed SUPER 100% full frame. cmp matched the prefix D3D11 DLL and shasum -a 256 -c matched the client, launcher, trial and archived nightly files.

./test.sh passed the icon, Go tests and vet, Swift type checks, AppKit, fork selection, metadata rejection and control tests before the separate Metal compiler service error 141. No shaders changed. Both fork suites passed twice (5 and 15). Separate Configure and Service type checks, 23 Python tests, bash -n, git diff --check and wc -l -c AGENTS.md passed. Changed code is at most 200 lines per file. Private evidence stays in .build/fork-active and the launcher logs. No account or gameplay testing. Both apps remain open.

### Embed the runtime and copy game data to Application Support — 2026-12-21

The user requests the fork runtime inside IdentityV.app and a full copy of the game under ~/Library/Application Support/com.netease.idv.finewine. Preserve the source on its original volume as a backup. Use the existing client and launcher, personal settings and game data only in the private profile. Stage the complete loadingbay directory, verify contents before switching, and keep the app free of personal data. Plan build.sh, Resources/Info.plist, Sources/{Local,Runtime,Command,Launcher,LoginLink,LoginPrompt}.swift, setup and profile tests, regular command shortcuts, documentation and this log. Preserve trial isolation. Verify the installed app and the source backup separately.

### Verify the installed bundle and independent game copy and stop — 2026-12-21

Copied the full loadingbay directory into private staging under Application Support with cp -pRP and a locked game folder. Compared 7,374 separate regular files (42,785,454,448 bytes) byte for byte, checked links, inventory and drive mapping, then published under com.netease.idv.finewine. Rebased 18 generated Wine links and seven registry references in the copy only. The final inventory of 8,396 original entries matched their original types, sizes, timestamps and link destinations. No changed game or installer files in the source.

./build.sh staged the embedded fork runtime and notices. Installed an independent copy at /Applications/IdentityV.app without replacing an existing app. Diff, strict deep signatures, plutil, --doctor, icon, original hashes and internal runtime symlinks passed. Opened the installed app and ran Tools → Run checks. All four execution and D3D11 probes passed at feature level 11_0. The new log was in Application Support and retained the menu builder and Bluetooth warnings. --status showed SUPER 100% full frame outside the workspace sandbox, which blocks opening that control for writing. Original backup remained unchanged. No game, login or second Mac test.

Added GameSetup and GameImport for first run with an existing trusted client folder. The regular shortcut and Tools/StageGame.py use the live profile. ./test.sh passed Go, Swift, menu, controls, synthetic relocation and import protection tests before the usual MTLCompilerService error 141. Separate Configure and Service checks, 23 Python tests, bash -n, git diff --check and wc -l -c AGENTS.md passed. Changed code stays within 200 lines per file. Evidence and one-time copy utilities are private in .build/portable. The local ad hoc build has no notarization.

### Remove the extra pre-update distribution — 2026-12-21

The user explicitly requests removal of the 16.39 GiB pre-update copy in Application Support. Compare the 444 files against the original workspace backup first. Keep IDV-Check, Loading Bay itself, settings, installers and the backup intact. Verify disk usage and the active client after removal.

### Verify duplicate removal and stop — 2026-12-21

The first size guard stopped before deletion due to a mistyped expected byte count. Measured both directories independently. They each contained 444 files and 17,602,266,736 bytes. The local cleanup script compared all files byte for byte and checked for open files with lsof before removing only the pre-update directory in Application Support. The backup inventory, active client inventory and pinned dwrg.exe SHA-256 matched after removal. du -sk for the active profile dropped from 41,795,016 to 24,605,244 KiB. df -k showed 50,358,508 KiB available. Raw evidence remains in .build/portable/remove-duplicate.log. No launcher changes or game launch.

### Prepare the current branch for publication — 2026-12-21

The user requested a commit and push of feature/task-004-native-super. Reviewed the six unpublished commits and the remaining documentation changes. git diff --check passed against the upstream branch. The outgoing file list excludes the app, runtime, game, installers and private logs. No code changes since the installed bundle checks. Push only the current branch to origin and compare the remote head with the local commit.
