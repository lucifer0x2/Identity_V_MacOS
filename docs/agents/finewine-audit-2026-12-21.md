# FineWine source and external dependency review

21 December 2026 · Static review for the Identity V launcher

## Decision

No clear credential theft, covert upload, unauthorized persistence or Identity V targeting surfaced in the reviewed changes. Assurance is limited. Keep the local game paused during review. A fork alone leaves the original update service, external build inputs and host integration in place. There is no evidence here of an actual password read or data transmission from yesterday's session.

## What was examined

| Snapshot | Tracked entries | Text files | Selected text inputs | Patch and diff files |
| --- | ---: | ---: | ---: | ---: |
| Installed nightly source `79610e8804d4e29feabb5f0e8041687a3e146a32` | 1,238 | 1,072 | 611 | 356 |
| Fork main `1469f5b8928bc810aeebe1a38e380f85259ec60e` | 1,300 | 1,134 | 656 | 380 |

The older snapshot is an ancestor. The fork adds 39 commits affecting 129 files. All tracked working files matched the fork commit. The runtime manifest names 79610e8. The four commit identifiers and six version entries it discloses agree with that lock file. The metadata does not cover every build input or prove binary equivalence.

[Source inventory](finewine-sources-2026-12-21.csv) includes selected network destinations and build sources, 62 lock settings, 12 action/tag pairs and all 148 catalog entries, including FineWine itself. Catalog homepages identify projects. They do not establish network activity. Paths below refer to the fork unless marked IdentityV.

## Priorities for the fork

### 1. Separate the release channel before distributing the GUI

- `finewine-app/Sources/FineWineCore/Updates/AppUpdate.swift:175–177` hardcodes `stoicswe/Endfield_FineWine`. The optional runtime catalog uses that same owner at `FineWineCore/Runtime/RuntimeReleases.swift:31`. Both snapshots have this behavior.
- `FineWine/App/FineWineApp.swift:315` starts the update model. `FineWine/Settings/Updates.swift:50–133,364–365` defaults to automatic checks at startup when due and at six-hour intervals. Installation is a separate button action.
- `AppUpdate.swift:321–330,348–375` accepts a missing checksum, checks bundle ID and macOS compatibility, runs strict signature verification, then attempts to remove the quarantine attribute. There is no explicit expected developer identity check here. The optional runtime downloader uses the same checksum function and then checks the manifest and layout in `RuntimeReleases.swift:76–110`.
- Keep network updates disabled in a private build until a controlled feed, mandatory integrity checks and publisher verification are ready. Preserve quarantine and assess downloaded code under macOS policy. [Apple code signing guidance](https://developer.apple.com/library/archive/technotes/tn2206/_index.html) distinguishes signature validity from trust policy.
- IdentityV's own `Sources/Download.swift:12–25,44–55` independently targets `stoicswe/FineWine` with a pinned release and SHA-256. Changing the fork remote changes neither downloader. IdentityV's `Sources/Runner.swift:11–13,92–95` calls the Wine loader directly after signature checks. This path does not start the GUI update model or Patcher. The separate download check does not rehash all installed code on each launch.

### 2. Treat the Wine process as capable of accessing host resources

- The existing Loading Bay prefix maps Z: to the host filesystem root, subject to macOS permissions. A separate prefix alone provides no reliable security boundary. Restrict host access at the OS level, for example with a separate standard account without development secrets or shared sensitive folders.
- `patches/runtime/0064-*.patch:39–144` adjusts existing host credential enumeration, including bounds checks and how missing or unreadable matches are handled. The [pinned Wine source](https://github.com/wine-mirror/wine/blob/42c95e676ec8d00245af5839d39ba330dc6576d0/dlls/mountmgr.sys/cred.c) already integrates with macOS Keychain. The installed mount manager imports ten SecKeychain symbols. Access depends on system controls. No local credentials were queried.
- `finewine-app/Resources/Entitlements/wine.entitlements:22–29` allows JIT, unsigned executable memory and DYLD environment variables and disables library validation for Wine. These affect the Wine process. They do not confer administrator or Full Disk Access privileges. [Apple entitlement description](https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.security.cs.disable-library-validation).
- Runtime patches 0057 and 0099 include game-specific or opt-in Windows trust behavior. The former targets Star Rail by default and the latter is disabled by default in `FineWineCore/Prefixes/PrefixSettings.swift:476`. No activation for Identity V was identified in the launcher. Review these exceptions before repurposing Wine for unrelated Windows applications.

### 3. Isolate the Patcher and harden build inputs

- `patcher-app/scripts/build-app.sh:43–69` can download prebuilt modules from the original project's release using GitHub CLI or a 1.2.0 fallback and extract them without a pinned checksum in that block. Require verified inputs or remove this fallback. `scripts/build-finewine.sh:79–174` builds standalone separately.
- `finewine-sources.lock` pins many sources by commit or SHA-256. Examples include Wine, FEX, DXMT, Mesa, MoltenVK, Valve sources, CodeWeavers archives and media libraries. Wine Mono, llvm-mingw and the Windows half of mtld3d are prebuilt downloads. Other inputs include submodules, Rust crates, Python packages, Homebrew and the Metal toolchain. There are no top-level Git submodules in this fork.
- `scripts/lib/sources-lock.sh:10–46` accepts environment overrides and has a warning-only mode. `scripts/build-finewine-runtime.sh:107–117` accepts a local Wine source override. Use a fresh controlled build environment and record the resolved inputs. Homebrew checks cover selected major versions. The pip command in `scripts/build-kosmickrisp.sh:203` specifies versions without artifact hashes.
- The fork adds four Steam VM compiler settings. All 58 existing lock values remain unchanged. The bundled license catalog still names f02c9c6. Its stored lock hash matches the nightly lock but differs from the fork lock. Regenerate it before distributing. This mismatch alone is not evidence of tampering.
- GitHub Actions in both trees use version tags. Pin reviewed actions to full commit IDs per [GitHub guidance](https://docs.github.com/en/actions/reference/security/secure-use). Keep publishing and signing secrets out of unreviewed workflows.

## Other data flows

| Feature | Destination and condition | Evidence |
| --- | --- | --- |
| Patcher reporting | User selects Send Statistics. Sends event and settings to `endfield-fine-wine.lovable.app/api/statistics`. Automated setup can include redacted log excerpts. | `UsageTelemetry.swift:8,79–146`, `PatchTelemetryPromptView.swift:82–92`, `ContentView.swift:64`, `AutomatedSetupView.swift:52` |
| Discord | Optional catalog fetch from discord.com and local Discord IPC for presence. Presence defaults off. | `AppModel.swift:657–683,714–775`, `DiscordApplications.swift:26,104`, `DiscordPresence.swift:167–177` |
| Steam | Three Steam mirrors for packages. Archive and extracted file hashes are checked. | `SteamPlay.swift:294–311,377–396` |
| Shader lists | Optional iCloud Drive folder sync, off by default. | `ShaderPreparation.swift:18–23,382–432`, `ShaderPreparationCard.swift:10` |
| Start at login | GUI setting controls main app registration with SMAppService. | `AppModel.swift:1579–1583`, `MainWindow.swift:866` |
| Release automation | Configured jobs can send commit summaries and change information to OpenRouter, generate wiki content, and publish to Discord or Bluesky. Review before enabling Actions on private material. | `.github/workflows/release.yml:340–363,497`, `nightly.yml:443–477`, `update-wiki.yml:55–107`, `.github/scripts/generate-release-notes.py:138–152` |

## Evidence and limits

- Used `git status --porcelain`, `git merge-base --is-ancestor 79610e8 HEAD`, `git rev-list --count 79610e8..HEAD`, `git diff --stat 79610e8 HEAD`, `git ls-tree -r`, `git cat-file --batch`, `rg` and Python standard library checks. No project code, build scripts, CI, installers, Wine or games were executed.
- Classified every tracked blob. Selected text screening excluded documentation, primary test trees, translations, license text and catalog data. Patch screening focused on additions. Reviewed selected matches and callers manually for network, credential, persistence, process execution, permission, update and download behavior. Two tracked Python bytecode files, four caches and image resources were classified separately. No independent bytecode audit was performed.
- Compared the shipped manifest with the old lock. Checked the two lock digests against the catalog, used `nm -u` on the shipped mount manager and read selected portions of the upstream Wine file over HTTPS. Checked 4,484 non-symlink binaries with selected executable headers in runtime bin, lib and share for literal ASCII and UTF-16LE strings covering the upstream owner, GitHub API, Lovable, Discord API, OpenRouter and Bluesky. None matched that set. The separate GUI binary contained GitHub and Discord strings. Computed, encoded and other endpoints remain possible.
- Static screening cannot prove an absence of malware. No full upstream dependency audit, controlled rebuild, binary equivalence proof, dynamic tracing, historical network reconstruction or incident clearance was performed.
