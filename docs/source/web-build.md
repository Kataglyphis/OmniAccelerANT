# The web build

How the browser app is built and served. What it can do: [Browser port](browser-port.md).

## Serving the web build

Every server sends these:

| Header or type | Why |
| --- | --- |
| `.wasm` as `application/wasm` | `WebAssembly.compileStreaming()` refuses anything else |
| `Cross-Origin-Opener-Policy: same-origin` and `Cross-Origin-Embedder-Policy: require-corp` | The Rust core's shared memory needs an isolated page in Firefox and Safari |

They must be real HTTP headers: browsers ignore them in a `<meta>` tag. Never use `credentialless`, which Safari lacks.
Without isolation the app still starts and streams, only the About page's Rust demo is missing. That is how
`serve.sh --http` serves a page on the local network without a certificate warning.

| Where | Server |
| --- | --- |
| The ObservANT demo on a board | nginx, configured by `scripts/linux/observant/serve.sh` |
| The hosted app, `/app/` on the docs site | Apache, with the hub's [`flutter-web-isolated.htaccess`](../../third_party/ANTfrastructure/docs/docs-sites.md#an-isolated-apps-htaccess) |

- The repository carries no `.htaccess`. The docs workflow copies the hub's template into `app/`.
- **Caching:** only the versioned `ort/` and `models/` paths may be `immutable`. `main.dart.js`, `main.dart.wasm` and
  `flutter_bootstrap.js` keep their names across builds, so a cached copy would hide the next release.
- The hosted build names no STUN server: `build-docs-site.sh` empties `stunServers` for that build and fails if one is left.

## The web lane's CanvasKit source

The lane builds with `--no-web-resources-cdn`. Without it the app loads CanvasKit from `gstatic.com`, and a Raspberry Pi
on a network without internet shows a blank page with no error.

```bash
grep -o '"useLocalCanvasKit":[a-z]*' build/web/flutter_bootstrap.js   # => "useLocalCanvasKit":true
```

The key exists only when it is true. Do not search for `gstatic` instead: the address stays in both loader files as the
branch that is not taken.

**Nothing goes to Google.** Emoji and symbol fonts need their own setting: `fontFallbackBaseUrl` in
`web/flutter_bootstrap.js` points at `fallback-fonts/`, which the lane fills from the image with the hub's
[font fetcher](../../third_party/ANTfrastructure/linux/webserver/README.md#fallback-fonts-from-the-site).

## The browser check

`bash scripts/linux/check-web-browser.sh [build-dir]` opens every page of the build in Chrome with the hub's
[live site check](../../third_party/ANTfrastructure/docs/ftp-deploys.md#the-live-site-check). A console error, a missing
file or a request to a foreign host fails it.

- The pages come from `lib/app_pages.dart`. One whose `runsOn` leaves out the web is not opened. Neither is Profiling,
  because a release build does not have it.
- The blog's old addresses must end on *About me* (`scripts/linux/tests/web-old-addresses.js`).
- A fixture plays an idle ObservANT: the real handshake with empty camera lists, so no camera is needed. It covers
  HTTP, not media. The ObservANT package tests cover media.
- The page ObservANT serves itself is the board target. It leaves out the Assistant and Photo, which need ORT Web and HTTPS.
- The public site's build is the hosted target ([what differs](browser-port.md#hosting)).
- `bash scripts/linux/tests/test-check-web-browser.sh` plants a console error, a Google request and a missing file, and
  proves each is caught.

## The nightly Rust toolchain

`flutter_rust_bridge_codegen build-web` compiles the standard library itself, so it needs the nightly toolchain with
`rust-src`. Without it the build stops with `library/Cargo.lock does not exist, unable to build with the standard library`.

The image has one dated nightly. The lane reads its name, `RUST_NIGHTLY_TOOLCHAIN`, from the hub's `versions.env` and
passes it as `--wasm-pack-rustup-toolchain`. Never name plain `nightly`: rustup then downloads a fresh one on every run
and fails on the read-only image with `Invalid cross-device link`. The lane installs the toolchain only on a host that
lacks it.
