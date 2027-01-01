# Licences in the packages

Every package carries the project's licence and the texts of what it ships. A package check fails when one is missing.
The list itself: [Third-party components](third-party-components.md).

## What each package must carry

| Text | Where it ships | Checked by |
| --- | --- | --- |
| The project `LICENSE` | Flutter's `NOTICES` (`NOTICES.Z` in the APK) | Every package check, in the finished package |
| ONNX Runtime's licence and notices | Every desktop package | The match with the image's wheel, below |
| Native and Rust texts | `assets/licenses/third-party-licenses.json` and its text files | Byte comparison per package |
| Dart package texts | Flutter's `NOTICES`, shown on the app's licences page | Flutter |
| Qualcomm's terms and the QNN plugin's texts | `licenses/qairt/` and `licenses/onnxruntime-qnn/` in every Windows arm64 package | Comparison with the app folder |
| The Visual C++ runtime's terms | `licenses/msvc-runtime/` in every Windows package | Comparison with the app folder |

AppImages are checked on their own architecture. On Windows the app folder is checked against the repository first.
Then the ZIP, the MSI and the MSIX must carry every licence text of that folder, each at its own path.

**The ONNX Runtime match.** The packaged runtime must equal exactly one wheel of the image, directly or after the
target's `strip`. That wheel's licence and notices go into the package. No match, two matches or a changed text fail.

- Linux: `ORT_CHAIN_WHEEL_DIR` replaces `/opt/onnxruntime-wheels`, and `STRIP` names the target's strip tool.
- Windows: the MSI and MSIX are packed on the CI host, which has no wheels. `Invoke-RunnerOrtProof` therefore
  proves the match in the image and records hashes in `ort-chain-stamp.json`. On the host,
  `Resolve-RunnerOrtLicense` proves the stamp again. It guards against stale copies, not against forgery.

## The third-party inventory

`scripts/licenses/generate-third-party-licenses.py` writes it from the native table
(`scripts/licenses/native-components.json`), the hub's licence catalogue, the Rust crates of every shipped target and
`pubspec.lock`.

- **After a lockfile, submodule or native-table change** run it with `--write`. It needs `cargo` and the crate
  sources. `--check` is the offline gate of the Linux and Android lanes.
- **On Renovate's branches** `licences-follow-renovate.yml` does that and commits the result. Started by hand, it does
  the same on any branch but `develop` and `main`. A crate without a licence text turns it red and needs a person.
- GitHub holds the checks of that commit until someone selects *Approve workflows to run* on the pull request. Renovate
  then leaves the branch alone; after a conflict, tick its rebase box, and the list is made anew.
- **Offline:** `--offline`, plus `--cargo-home 'third_party/OxidANT=/path/to/cache'` for a workspace with its own cache.
- **Crates without a licence file** take the text that OxidANT pins by URL and SHA-256 in
  `third_party/OxidANT/packaging/cargo-license-policy.json`. Add a new one there.
  `scripts/licenses/cargo-policy.json` holds only the crates that OxidANT does not review, and wins over it.
- **Native libraries** take their name, licence, holders and texts from the hub's
  [licence catalogue](https://github.com/Kataglyphis/ANTfrastructure/blob/develop/docs/native-license-catalogue.md).
  Their row in the native table gives only the `id` and the file names. `linked` names a platform whose plugin holds the
  library, so it has no file of its own there.
- **A new library** needs a row before it ships, and first an entry in the catalogue if that lacks it.
  `scripts/licenses/check-native-coverage.py` fails packaging on a `.so`, ELF, `.dll`, `.exe` or `.lib` without a row.

**A model that the app downloads** is in no package, but the app offers it, so it gets a row too:

- Its row has no `files`, its LICENSE and NOTICE as pinned `texts` in `scripts/licenses/texts/<model>/`, and a `note` that says
  it is downloaded and what its publisher asks for. The same texts lie in the archive.
- Where the app offers it, the page names the publisher and the licence, and links the licences page and the publisher's rules.
- `embeddinggemma_2` is the first. The language models and the speech model have no row yet (`BACKLOG.md`, FILES-4).

**llguidance's crates** come from `scripts/licenses/vendor/llguidance/`, a copy of the manifests and lock that GenAI
builds with, including the hub's security bumps. After a GenAI pin or one of those bumps moves, copy the files again
and apply both bumps. The `lib.rs` files there are stubs.

**Source of GNU and Mozilla code:** the inventory, the app's licences page and the
[component list](third-party-components.md) name the source of exactly the shipped version: for a library the
catalogue's address, for a crate its archive on crates.io. `--write` and `--check` fail without it. It is an address,
so the packages carry no source archive. In the browser app a row of `web-components.json` for such code needs
`source_version`, the release that its `source` names.

**The version that ships** stands in the row: `version`, and in `version_var` the image's variable that holds it. While
the images hold an older version than the hub's recipe, or older patches, `shipped_sources` gives the address of that
version. Every lane that builds a package runs `--check-image` in its image, which fails on another version and says what to
change. An image that differs only in its patches passes: compare the patch addresses after every image rebuild.

Ubuntu's glibc has no such variable. `check-native-coverage.py` reads its version from the `libc.so.6` of each Linux
package, and the row's note names every version that ships.

**Not covered:** code linked statically or header-only is listed by hand. The Visual C++ runtime is listed with its terms' URL only. ObservANT's native files have no coverage gate
yet.

## The web build's inventory

The browser app ships its own list in `assets/web-licenses/`, and its licences page shows that one.
`scripts/licenses/web-license-inventory.py --write --app <dir>` derives it from the files in the directory and then
checks it. `omni_web_app_build` runs it, and `build-docs-site.sh` runs it again as its last step, so files staged into
the app go above that line.

| Source | Where the list comes from | Texts |
| --- | --- | --- |
| Dart packages | `dart2js.d` and `dart2wasm.d` of the build, mapped by `package_config.json` | The package's block in `assets/NOTICES` |
| Flutter web engine | `canvaskit/`, `flutter.js`, the compiled outputs | Every `NOTICES` block that names no Dart package |
| Rust in wasm | `oxidant_bg.wasm` and `kataglyphis_vision_core_web_bg.wasm` | The crates whose `wasm_roots` name the module |
| ORT Web | `manifest.json` in `ort/`, from the hub's `stage-ort-web.py` | Each build's licence and notices |
| Models | `manifest.json` in `models/`, from the hub's [`mirror-app-models.py`](https://github.com/Kataglyphis/ANTfrastructure/blob/develop/docs/docs-sites.md#mirroring-an-apps-models) | At least one licence per model |
| Everything else | `scripts/licenses/web-components.json` | The hub's catalogue, or a pinned text in `scripts/licenses/texts/web/` |

It fails on a shipped file without an entry, an entry without a file, bytes that differ from a manifest, a package
without a text and a changed pinned text. It then writes nothing. `.ht*` files are never served, so they are not listed.

The build does not say which libraries CanvasKit links, so the engine entry carries every engine notice. A crate's
wasm list is Cargo's resolution, not a link map.

## Launcher icons from one logo

`images/logo.svg` is the source, and `assets/icons/kataglyphis_app_icon.svg` stays a byte copy of it.
`flutter_launcher_icons` renders every platform's icons from the 1024 px PNG. `scripts/linux/check-brand-icons.py`
compares the web, Android, Windows and README rasters with that PNG, so a foreign or mirrored icon fails. Nothing
compares the step from SVG to PNG.
