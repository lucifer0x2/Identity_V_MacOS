# Task 005 — Move Task 004 rendering to FineWine

Keep the embedded ARM64 runtime and v4 live controls while moving DXMT compilation and live rendering to the sibling FineWine fork. Work locally on IdentityV main and FineWine research/dlss5-terrain. Preserve all existing edits, trials, private data and the installed application. No pushes, upstream imports, new inputs, downloads or installation. Workers use separate sessions without delegation or model changes.

1. Runtime worker prepares the FineWine build script under scripts/identityv/render, with all variants and the existing checks. Use the pinned private inputs in build/identityv-graphics. Include the Anime4K notice with the graphics runtime.
2. Packaging worker updates IdentityV build.sh and test.sh to consume the validated FineWine runtime and notice. Keep the current bundle layout and signature checks.
3. Preview worker updates the offline preview and renderer tests to read the migrated sources and private cache. Keep the viewer, control and guest tests working.

The coordinator transfers the current patches, headers, Metal shaders, model preparation and embedding scripts, reviews all changes and removes the old implementation after byte checks. Keep launcher controls, trial prefix preparation, log analysis and offline fixtures in IdentityV. Update build instructions and references in both workspaces.

Verify both fork suites, a fresh graphics build, packaging, the IdentityV suite, synthetic guest checks when available, local references and git diffs. Record evidence privately and summarize results in the log. Deliver local source changes and a workspace build only.

## Authority update

The user subsequently requested a commit and push for FineWine only. Use its current research/dlss5-terrain branch on the local fork's origin. Keep all IdentityV edits uncommitted and local. Exclude private inputs and build outputs.
