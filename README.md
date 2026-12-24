# Identity V on Apple Silicon

Experimental ARM64 launcher for the international Windows client. It uses a dedicated FineWine prefix, FEX for both Windows architectures and DXMT. No Rosetta is required.

## Current status

On the M3 Pro, the five signature checks and the x86 and x64 execution and D3D11 probes passed. Both architectures created D3D11 devices at feature level 11_0. Run from Finder or a logged-in Terminal. A development shell may pass the checks and still fail to create windows.

The supplied LoadingBay 1.5.26.11 installer matches the [official PC download](https://www.identityvgame.com/). Its Inno Setup header specifies `x64` for both architecture settings. [Inno Setup distinguishes x64 Windows from x64-compatible ARM64 systems](https://jrsoftware.org/inno-setup/documentation/topic_archidentifiers.htm). The installer opened and rejected ARM64 Windows before copying files.

The standalone x64 game completed its official update but displayed a client version warning. The game reported DirectX 11 on Apple M3 Pro. The live dwrg.exe process opened DXMT's Metal cache and the Play log recorded D3D11 level 11_1 and MetalFX spatial upscaling. This verifies the initial standalone renderer. Login, gameplay and performance need separate verification.

## Loading Bay on this Mac

Open **IdentityV.app** and click **Play Identity V**. The client handles game updates and sign-in directly. Loading Bay is optional. With no installed game, use [Download Identity V](#first-launch-on-another-mac) in the app.

Keep the launcher window open for the **IDV** menu. OFF, ON and SUPER share one game and profile. SUPER starts at 100% full frame on a new profile. The first launch after upgrading preserves the previous mode, strength and split. **Detail**, **Anime4K 3D**, **Anime4K 3D AA**, **SSAO** and **NNAO** are available in the main app and start off. Select one shadow method at a time. Click a checked menu option to turn it off. The [graphics notes](docs/native-graphics.md) explain how to compare each effect. Anime4K requires **View → MetalFX Upscaling** at 2×. The shadow passes skip frames without matching depth.

The installed `/Applications/IdentityV.app` includes the [SUPER runtime](docs/native-super.md#data-and-compatibility), original game icon, probes and gamepad helper. The active game, Wine prefix, controls and logs live under `~/Library/Application Support/com.netease.idv.finewine/loadingbay`. Keep the original workspace `.identityv/loadingbay` as a private backup. The installed app runs without the workspace or FineWine GUI.

Double-clicking **SUPER Identity V.command** or **Run Identity V.command** opens the same installed app. For direct play from Terminal, run

```sh
./Run\ Identity\ V.command --client
```

The verified Loading Bay manifest specifies `dwrg.exe` as the startup file. The client runs with no additional arguments in `C:\IDV-Check`, an independent APFS clone of the verified distribution. The workspace retains the updated IDV-Check backup. Both redundant pre-update copies were removed. The wrapper checks the working executable's architecture and SHA-256 before launch. If an update replaces the executable, verify the new file against official release data before updating its pin.

The updated client (2.151.128695.3181587) reached training on the M3 Pro with DirectX 11 and DXMT. The user reported working gameplay. The session recovered from one connection timeout and ended with a Dock quit and exit status 0. Logs also showed high latency and failures loading some effects and audio resources. Full-match stability and sustained FPS remain unverified.

Choose **Tools → Run checks** for diagnostics or **Tools → Open Loading Bay…** for launcher maintenance. The user confirmed Loading Bay login. Loading Bay still shows **Install** after restart and stalls at AriaDownloader. To run these actions from Terminal, use the corresponding command from the project directory.

```sh
./Run\ Identity\ V.command --check-loadingbay
./Run\ Identity\ V.command --loadingbay
```

The second command uses the original game 40 shortcut. Loading Bay 1.5.26.11 opened My Game and requested login. Complete login and review agreements yourself. Check that installation points to `C:\Loading Bay Games\Identity V` in this profile. Do not install on Z: or select the old game. The launcher advertised 16.39 GiB for a separate copy. Check free space again before installing. Wine can access Mac files.

The profile requests FineWine's bundled KosmicKrisp Vulkan driver. The first desktop run with MoltenVK stalled at the logo with a vkCreateBuffer exception. DXMT remains selected for D3D11. A successful launcher process exit can occur before any window opens.

### Offline neural preview

Open **Graphics Preview.command** for [pretrained Anime4K 3D and NNAO](docs/native-graphics.md). Use **Courtyard** to compare shadows. Select **Open PNG…** to compare scaling on a screenshot. On a fresh checkout, run `./Graphics\ Preview.command --prepare` once for the pinned input files. Normal launches stay offline.

Open **Neural Preview.command** to build a small local model and compare the two sides of a test image. Choose **Open PNG…** for a screenshot. The slider reveals the original on the left and Metal processing on the right. This separate experiment has no game connection, capture or downloads. See [Task 004 phase 4](docs/native-neural.md) for benchmark commands and limitations.

### Native SDR trial

Open **Detail Identity V.command** for the [phase 4 texture comparison](docs/native-graphics.md#compare-detail-in-play). Choose **Play Identity V** and keep the panel open. With **SUPER** selected, toggle **Detail** in the launcher or **IDV** menu while looking at the same fabric or scenery. The new profile starts with Detail at 100% and the two neural options off. It works at direct resolution and with spatial upscaling.

Open **Graphics Identity V.command** for the [live Anime4K and NNAO trial](docs/native-graphics.md). Keep the panel open and select **Play Identity V**. Use **SUPER** and the **Anime4K 3D**, **AA** and **NNAO** controls in the panel or **IDV** menu. If the status says **Direct**, enable **View → MetalFX Upscaling** in the game with Control-Command-U. Anime4K needs a 2× output. NNAO needs matching scene depth.

For the [Task 004 color comparison](docs/native-super.md), open **IdentityV.app**. Use **Strength** for 0–100% and leave **Split · OFF left** unchecked for a full picture. The launcher reports the latest mode, scaling and fallback. Quit the game before switching to a trial.

Open **SSAO Identity V.command** to [try experimental contact shadows](docs/native-contact.md). Keep the launcher open, choose **Play Identity V** and use **SUPER** with nonzero strength. Toggle **SSAO** in the launcher or the **IDV** menu. The separate flow trial remains available for tracing.

With the regular game closed, open **Native Identity V.command** in Finder and choose **Play Identity V**. Switch back to the launcher with Command-Tab to change **Native · SDR** during play. OFF passes through the original DXMT presentation. ON blends a filmic curve into the image. SUPER increases that blend and adds local sharpening. The setting survives restart. Switch to OFF for the original colors. Quit the trial and open **IdentityV.app** to return to regular play.

The same live control is available in Terminal. Each command targets the prepared trial only.

```sh
./Native\ Identity\ V.command --render on
./Native\ Identity\ V.command --render super
./Native\ Identity\ V.command --render off
```

Native here means that the DXMT presentation input and output dimensions match. It does not force a game resolution. Automatic MetalFX scaling starts off and can change independently during a session. The effect covers the full SDR image, including the game HUD. The terrain demo's 3D lighting, material and depth effects require additional scene data. See [Native rendering](docs/native-render.md) for build instructions, supported surfaces and verification.

### Gamepad mapping (experimental)

Open **IdentityV.app**. Choose **Play Identity V** and use **Enable** in the Gamepad section. The control also works with an already running working copy. Keep the launcher open. Finish login yourself, focus the IdentityV game window and center the sticks with all buttons released. Try the controls in Single Training first.

| Controller | Default PC input |
| --- | --- |
| Left stick | WASD, eight directions by default. Game only disables left-stick key output. |
| Right stick | Relative mouse movement |
| A / B / X / Y | Space / Left Control / Q / E |
| LB / RB | Left Shift / F |
| LT / RT | Right click / Left click |
| D-pad up / down / left / right | 1 / 2 / 3 / 4 |
| Menu | Pause or resume while the game has focus |

**Bindings…** lets you change the twelve button assignments, camera speed and stick dead zone. These settings persist locally. Mapping starts off each time the app opens. Use **Stop** to end it. Pause before typing in game chat or using in-game menus, which share the gameplay window. Center the controls again after a focus change, reconnection or settings change.

**Left stick → Game only** leaves the physical controller visible to the game and stops the helper from translating stick motion into WASD. Right-stick camera and button bindings stay active. The selection persists independently of the original bindings. When the game has focus, **Active · No left-stick keys** confirms the helper received this setting. If the game ignores the stick, choose **WASD** and center both sticks to resume. This switch cannot add native analog input to a client that lacks it. See the [training check](docs/pc-fps-input.md#independent-left-stick-test).

The launcher runs a separate Windows helper in the Loading Bay prefix. It reads one XInput controller and translates individual actions to keyboard and mouse events only for the foreground working copy. It does not modify the game or provide macros. Game-driven vibration is unavailable through this mapping. NetEase support for this setup is unconfirmed.

### Legacy Loading Bay maintenance download

For normal setup, use **Download Identity V** in the app. The following developer commands target the old Loading Bay install tree and are unnecessary on this Mac.

Quit Loading Bay entirely and double-click **Download Identity V.command** in the project folder. Keep the command beside Tools. Alternatively run the first command in Terminal. It uses native ARM64 Python 3 and macOS curl. Allow about 23 GiB of free space for the 16.39 GiB download and a 6 GiB reserve.

```sh
./Download\ Identity\ V.command
./Download\ Identity\ V.command --download-only
./Download\ Identity\ V.command --publish
```

The default command checks the pinned public Loading Bay manifest, downloads to `~/Library/Application Support/com.netease.idv.finewine/loadingbay/stage-40-1278` and verifies each file's size and MD5. Progress includes partial files. Press Ctrl+C to pause and rerun to resume. A changed manifest stops the transfer for review.

At the prompt, type **y** to move the verified tree into the empty `C:\Loading Bay Games\Identity V` folder prepared by Loading Bay. Press Enter to leave it staged. The second command skips the prompt and always keeps the files staged. The third command only verifies and moves an already completed download. The script refuses to replace existing game files. Loading Bay did not detect the published files on this Mac. These commands do not create the separate working copy used by **Play Identity V**.

### Browser sign-in

Open the rebuilt IdentityV.app once in Finder before signing in. Its Info.plist declares the Loading Bay URL scheme. The [store web client](https://store.loadingbay.com/assets/login-51a7a3b6.js) returns client login through this scheme. While the Windows launcher waits, complete the browser flow. Allow the browser to open IdentityV and choose **Continue** only for a login you just initiated. If the browser was already waiting before the app was built, cancel the old request in Loading Bay and start **Login** again.

The wrapper accepts only the mygame login route, requires confirmation and passes the link directly to the pinned launcher in the private prefix. It does not print the link or store it in preferences. The link may be visible in process arguments and Loading Bay's own logs. Never share those logs or paste a sign-in link into a terminal or chat. A successful handoff still requires confirmation in the Windows client.

### Historical developer deployment

These commands document the earlier developer layout. They require the pre-migration launcher and a disposable checkout. Do not run them on the workspace backup.

```sh
./Run\ Identity\ V.command --check-loadingbay
python3 -B Tools/loadingbay.py > .identityv/loadingbay/logs/deploy.log
swiftc -swift-version 5 -target arm64-apple-macosx26.0 Sources/{Local,Runtime,TestProfile}.swift Tools/Configure.swift -o .build/configure-loadingbay
.build/configure-loadingbay
swiftc -swift-version 5 -target arm64-apple-macosx26.0 Sources/{Local,Runtime,TestProfile}.swift Tools/Service.swift -o .build/loadingbay-service
.build/loadingbay-service
./Run\ Identity\ V.command --loadingbay
```

Run each step only after the previous one succeeds. The ARM64 Python 3.10+ reader checks the original SHA-256, Inno 6.4.3 block CRCs, path safety, every restored SHA-256 and four AMD64 headers before publishing the application folder. The one-time configuration uses Wine's reg.exe in the new prefix for the actual installation path, versioned folder, channel and game destination. Avoid repeating it on an updated profile. Keep all logs under the private profile. They can contain account information.

## Historical standalone installation

The standalone launcher was retired. The following notes apply to its archived build only. Keep its installer and prefix private.

The [NetEase international x86 installer](https://h55na.gdl.easebar.com/identityv_setup_neox2_oversea_release_240912.exe) is listed in [WinGet 2.0.0.1](https://github.com/microsoft/winget-pkgs/blob/master/manifests/n/NetEase/IdentityV/2.0.0.1/NetEase.IdentityV.installer.yaml). Keep it at `.identityv/installers/identityv_setup_neox2_oversea_release_240912.exe`. The launcher checks the PE type and pinned SHA-256. Windows Authenticode trust remains unverified. This September 2024 package needs the official updater. [NetEase requires an engine update](https://www.identityvgame.com/en/news/announcement/20260205/35288_1285646.html).

From the project root in a logged-in Terminal, run one operation at a time.

```sh
./Run\ Identity\ V.command --check
./Run\ Identity\ V.command --install-standalone
```

The installer is interactive. Choose a new folder under C: and review any agreements yourself. After setup, select the official installed launcher in IdentityV.app. On systems without the Loading Bay working copy, double-clicking `Run Identity V.command` opens the app if no launcher is saved or starts the saved launcher after verification. Stop if the game rejects the environment. Keep logs private.

## First launch on another Mac

1. Copy `IdentityV.app` to Applications on a compatible Apple Silicon Mac running macOS 26 or newer. This local ad hoc build has no notarization. Keep macOS security protections enabled.
2. Choose **Download Identity V** for the pinned international game. Allow at least 23 GiB free for the 16.39 GiB package and a reserve. **Pause** keeps completed chunks. **Resume download** checks local data and fetches missing ranges. The app checks the public Loading Bay manifest, file sizes and MD5 values, then the architecture and SHA-256 of `dwrg.exe`. It stops if the release changes. A separate Loading Bay installation, Python and a terminal are unnecessary.
3. Alternatively, **Choose game folder…** copies a trusted, complete Windows game folder containing the supported `dwrg.exe` and no symbolic links. Both setup paths prepare a private Wine prefix and run the four compatibility checks. The download uses `loadingbay/direct-40-1278` under the per-user directory. Successful setup publishes one game in `loadingbay/prefix/drive_c/IDV-Check`. Existing installations are preserved.
4. Choose **Play Identity V**. Allow space for any subsequent updates from the official client. Complete sign-in yourself. **Tools → Run checks** tests execution and D3D11 device creation. **Tools → Show logs** opens the private logs.

Avoid sharing the original prefix, saved credentials, game logs or personal game data. Wine can access Mac files. The launcher verifies local signatures for the app, loader and server before launching Wine.

## Test app

`build-test-app.sh` packages this launcher with another runtime as **Identity V Test.app**, beside the installed app. It has its own identifier, copy of the game, names and caches, and starts Wine inside sandbox rules that keep it out of the installed profile. It refuses the installed profile, does not start while another copy of the game runs, and leaves the `loadingbay` link to the installed app. **Scene effects** (character shadows, reflections, lamp light, light shafts, late camera) appears only with a runtime whose manifest has `graphics.dxmt.sceneEffects` set to `v1`. FineWine sets it nowhere at present: the effects have frozen a Mac and are locked there. Run the script without arguments for its usage.

## Build and checks

Use macOS 26 on Apple Silicon with Swift and native Go. Keep the verified local fork at `.identityv/FineWine.app` for provenance and notices. The sibling FineWine checkout owns the Task 004 DXMT patches, Metal kernels, model importer and offline build in `scripts/identityv/render/`. IdentityV supplies the launcher, v4 controls, trial setup and integration tests. The packaged app embeds the entire runtime and works without the checkout or a separate FineWine installation.

Prepare the [pinned inputs](docs/native-graphics.md#fixed-inputs-and-provenance) in `../FineWine/build/identityv-graphics/`. Set `base` to the completed locked Task 003 build directory. From IdentityV, build a fresh candidate and set `runtime` to the absolute Runtime path printed at the end. For the first build, stage a private copy once.

```sh
bash ../FineWine/scripts/identityv/render/build.sh "$base" --graphics
# Set runtime to the printed path before continuing.
staged=../FineWine/build/identityv-graphics/Runtime
test ! -e "$staged" && test ! -L "$staged" && cp -cR "${runtime:?Set the printed Runtime path}" "$staged"
```

For subsequent candidates, run `export IDV_GRAPHICS_RUNTIME="$runtime"` before both build and test. Use `unset IDV_GRAPHICS_RUNTIME` to return to the staged version. Preserve previous builds for rollback. Only the locked graphics-detail-v2 profile with shadow selection and the verified Anime4K notice is eligible. Keep weights and bundles private.

The build verifies the local runtime, packages it with license notices, signs locally and runs `--doctor`. Copy the verified bundle to Applications with the old launcher, game and helper closed.

```sh
./build.sh
./test.sh
IdentityV.app/Contents/MacOS/IdentityV --doctor
```

The test suite uses temporary data and a native test double. To check the official manifest and resume a small download of the startup executable in temporary storage, run `.build/download-tests --network`. To run the packaged D3D11 tests in a disposable prefix, run `bash Tests/graphics-guest.sh "$base"`. The read-only `--doctor` reports the embedded runtime and per-user data paths. `--check` runs guest probes. `--analyze <log-file>` reads a timing log. Diagnostic trial launchers retain separate prefixes and explicit runtime paths.

## Performance

Use the protocol in PLAN.md. Begin with the game's supported graphics settings at 1080p. Compare MSync on and off after restarting the environment. The toggle requests the setting through WINEMSYNC. Verify the runtime honors it before comparing results.

Enable **Metal HUD & logging** before Play. Export only the game surface's per-frame metal-HUD records from Console for the same timed scene. Select **Analyze log…** to calculate median FPS from the median present interval, nearest-rank p99 and the count of intervals over 33.3 ms. The input must use milliseconds and the [Apple per-frame format](https://developer.apple.com/documentation/xcode/monitoring-your-metal-apps-graphics-performance/). The parser cannot distinguish launcher frames, generated frames or mixed processes in the same file. Treat logs as private because Windows applications may print account or path data.
