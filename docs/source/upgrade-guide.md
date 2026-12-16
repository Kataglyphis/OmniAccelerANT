# Upgrade Guide

## Flutter/Rust Bridge Regeneration

Regenerate the bindings when the `flutter_rust_bridge` version moves, or when a Rust function, struct, enum or module
that Dart sees changes. Run it in the `:latest` image, which has the right generator:

```bash
git add third_party/OxidANT      # after a pin move: the wrapper compares the checkout with the index
bash scripts/linux/generate-frb-bindings.sh
```

On a bare host install the generator first, at the version `third_party/OxidANT/Cargo.toml` pins and never at latest:
`cargo install --locked --version 2.13.0 flutter_rust_bridge_codegen`.

The wrapper needs a clean OxidANT checkout and does not overwrite changed generated files. It writes two sides:
`lib/src/rust/` here and `third_party/OxidANT/src/frb_generated.rs`. Commit and push OxidANT first, then move the gitlink
(AGENTS.md § 3) and commit the Dart side with it.

Two gates keep the pair fresh. OxidANT's lane regenerates its Rust side and fails on a difference. Here the
`frb-bindings` job compares the loader name, generator version and content hash of both files. It does not regenerate.

### flutter_rust_bridge Version Mismatch

```text
oxidant's codegen version (2.11.1) should be the same as runtime version (2.12.0)
```

The generated bindings and the `flutter_rust_bridge` package in `pubspec.lock` have different versions. Regenerate as
above, then rebuild, on Windows in the build container (AGENTS.md § 5). If the error stays, the container kept an old
snapshot: start a new one with `Build-Windows-Container.ps1 -FreshContainer`.

The version moves in three places together: OxidANT's `Cargo.toml`, the hub's `FLUTTER_RUST_BRIDGE_VERSION` and this
app's `pubspec.lock`.

## Dependency Upgrades

Flutter, Rust and the bridge's generator come from the build image. Their versions are the hub's, in
`third_party/ANTfrastructure/linux/scripts/01-core/versions.env`. A new version means a new image, then the hub pin here.

**Submodules and packages go through Renovate, never by hand.** A run only reports. Use `-Apply` when the owner asked
for it.

```powershell
.\scripts\windows\Invoke-Renovate.ps1                      # what is behind
.\scripts\windows\Invoke-Renovate.ps1 -Apply -DryRun       # the plan
.\scripts\windows\Invoke-Renovate.ps1 -Apply               # apply the plan
.\scripts\windows\Invoke-Renovate.ps1 -Recurse             # the submodules' own dependencies, in place
```

On Linux call `scripts/linux/renovate-local.sh`. How it finds and writes updates:
[the hub's page](../../third_party/ANTfrastructure/docs/dependency-updates.md).

- One submodule: `-SubmodulePath third_party/OxidANT -Managers git-submodules`. It does not combine with `-Recurse`.
- `-Managers` narrows a run. Without it every manager runs whose files exist here.
- `-Apply` moves a submodule to the tip of its default branch, whatever `.gitmodules` says. It fetches a missing hub
  checkout; a report does not.
- `-Recurse` writes into the submodules' working trees. Commit and push each one, then move its gitlink here.
- Sign `gh` in first: without a GitHub token a scan stops.

Upgrade one ecosystem at a time: Dart, then Rust, then the platform tools. Run the checks after each.

## Validation Checklist

- [ ] `flutter analyze` passes
- [ ] The relevant tests pass
- [ ] `bash scripts/linux/generate-docs.sh` succeeds
- [ ] Streaming still runs on at least one target device
