# Resume Identity V on Apple Silicon

## Goal and authority

Continue in the existing IdentityV workspace on the same Mac. This directory is outside Git, so there is no branch to switch. The user chose A + C and authorized local runtime setup. Use the ARM64 Swift launcher, ARM64 Wine, FEX for Windows x86/x64 and DXMT. Never install or invoke Rosetta, including for setup. Reply in Vietnamese and write project notes in English.

First determine whether macOS can verify the staged runtime in the new session. Then run the actual compatibility tests. Keep work local. Preserve the installer, game files and security settings. Leave account credentials, agreements and system consent prompts to the user.

## Starting point on 2026-12-20

- The target is an M3 Pro with 18 GB and macOS 26.7.3. Read `AGENTS.md`, `PLAN.md`, `README.md`, `docs/agents/LOG.md` and `docs/REJECTED-APPROACHES.md`.
- `IdentityV.app` is already built. `.identityv/FineWine.app` contains standalone FineWine 12.0-rc1, commit 79610e8. The archive matched the pinned SHA-256 in `Sources/Download.swift`. No new download is needed.
- `./build.sh`, `./test.sh` and `--doctor` passed. The tests used a native process double. The prefix was empty. Neither Wine nor the game started. No FPS measurements exist.
- The wrapper's own preflight in `Sources/Runtime.swift` stopped `--check` before Wine launched. FineWine reported an invalid signature. Even Apple's `/usr/bin/true` returned `CSSMERR_TP_NOT_TRUSTED`. The cause is unresolved. No Gatekeeper launch refusal was observed.

## Run from the project root

Run this read-only block first. Preserve each result even if an earlier command fails.

```sh
launcher="$PWD/IdentityV.app/Contents/MacOS/IdentityV"
app="$PWD/.identityv/FineWine.app"
runtime="$app/Contents/Resources/Runtime"
sw_vers
uname -m
"$launcher" --doctor "$app"
for target in /usr/bin/true "$app" "$runtime/bin/wine" "$runtime/bin/wineserver"; do
  printf '\nChecking %s\n' "$target"
  /usr/bin/codesign --verify --strict --verbose=2 "$target"
  printf 'Exit code %s\n' "$?"
done
```

- If the Apple control fails, compare the same block in a normal logged-in Terminal session on this Mac. A failure in both contexts leaves system trust unresolved. Do not attribute the issue to FineWine or Codex without evidence.
- If only FineWine fails, identify the exact failing component. Compare `shasum -a 256 .build/FineWine.zip` with `Release.archiveDigest`. A matching ZIP alone does not establish code signature validity. Keep the files intact and investigate the signed release. Do not re-sign third-party binaries, remove quarantine, disable system protections or skip verification.
- If the checks pass, run the following in the same shell. This initializes the dedicated prefix and executes the bundled Windows probes.

```sh
"$launcher" --check "$app"
```

## Acceptance and next steps

1. Record the four signature results and the doctor output. For execution, require successful x86 and x64 probes and a D3D11 device for each. Inspect the latest check log in `.identityv/logs/` if present. Signature failures happen before the log opens. See `Sources/Runner.swift` and `Probes/main.go` for expected exit codes.
2. After successful checks, follow `README.md` for the official installer and launcher. Confirm the source of `Identity_V_setup.exe` before running it. The original file hash is pinned, but Authenticode trust is unverified. Stop if the client rejects the environment.
3. Verify the actual renderer, login, input, audio, a practice match and a relaunch before benchmarking per `PLAN.md`. A D3D11 probe does not prove DXMT was active in the game.
4. If code changes are needed, run `./build.sh` and `./test.sh` and repeat the affected real checks. Update `docs/agents/LOG.md` and the status in `AGENTS.md`. Report the last successful step, the first remaining blocker and reproducible evidence. Keep raw logs local and redact private details.
