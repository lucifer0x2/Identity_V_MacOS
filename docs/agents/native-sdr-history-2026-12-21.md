# Initial native graphics research and SDR trial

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
