#!/usr/bin/env python3
# Copyright (c) 2026 Kataglyphis
# SPDX-License-Identifier: MIT
"""Generate or check the shipped third-party license inventory; native file coverage is check-native-coverage.py's job."""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import tomllib
from collections.abc import Mapping
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parents[2]
HERE = Path(__file__).resolve().parent
HUB_PACKAGING = ROOT / "third_party/ANTfrastructure/linux/scripts/06-packaging"
sys.path.insert(0, str(HUB_PACKAGING))
from third_party_notices_catalogue import (
    Catalogue,
    is_catalogue_row,
    names_version,
    packaged_name,
    shipped_source,
)
from third_party_notices_core import SOURCE_LICENSE, NoticeError
from third_party_notices_tree import crate_source

NATIVE = HERE / "native-components.json"
POLICY = HERE / "cargo-policy.json"
ASSET_DIR = ROOT / "assets" / "licenses"
INDEX = ASSET_DIR / "third-party-licenses.json"
TEXT_PREFIX = "third-party-license-texts-"
DOC = ROOT / "docs" / "source" / "third-party-components.md"
STAGER = HUB_PACKAGING / "stage-cargo-licenses.py"
CHUNK_BYTES = 400_000
DESKTOP = [
    "x86_64-unknown-linux-gnu",
    "aarch64-unknown-linux-gnu",
    "x86_64-pc-windows-msvc",
    "aarch64-pc-windows-msvc",
]
WASM = "wasm32-unknown-unknown"
WORKSPACES: list[dict[str, Any]] = [
    {
        "path": "third_party/OxidANT",
        "roots": ["oxidant", "kataglyphis_observant", "kataglyphis_vision_core_web", "kataglyphis_text_web", "kataglyphis_esp32_proto_web"],
        "targets": [
            *DESKTOP,
            "riscv64gc-unknown-linux-gnu",
            "aarch64-linux-android",
            WASM,
        ],
        # The browser's vision, tokenizer and ESP32 modules ship only as wasm; a desktop closure would list crates no package carries.
        "root_targets": {"kataglyphis_vision_core_web": [WASM], "kataglyphis_text_web": [WASM], "kataglyphis_esp32_proto_web": [WASM]},
        "license": None,
        # OxidANT's packages ship most of these crates too, so its reviewed entries and texts are the base of ours.
        "policy": "packaging/cargo-license-policy.json",
    },
    {
        # GenAI v0.19.0 links llguidance 94fa3912's parser with these features; the lock is upstream's, pruned to GenAI's workspace, with the hub's security bumps.
        "path": "scripts/licenses/vendor/llguidance",
        "roots": ["llguidance"],
        "targets": DESKTOP,
        "features": ["rayon"],
        "license": None,
    },
]
INPUTS = [
    "pubspec.lock",
    "third_party/OxidANT/Cargo.lock",
    "scripts/licenses/vendor/llguidance/Cargo.lock",
    "scripts/licenses/vendor/llguidance/Cargo.toml",
    "scripts/licenses/vendor/llguidance/parser/Cargo.toml",
    "scripts/licenses/vendor/llguidance/toktrie/Cargo.toml",
    "scripts/licenses/native-components.json",
    "scripts/licenses/cargo-policy.json",
    "third_party/OxidANT/packaging/cargo-license-policy.json",
]


def normalized(data: bytes) -> bytes:
    return data.replace(b"\r\n", b"\n")


def digest(data: bytes) -> str:
    return hashlib.sha256(normalized(data)).hexdigest()


def decode(data: bytes) -> str:
    try:
        return normalized(data).decode("utf-8")
    except UnicodeDecodeError:
        return normalized(data).decode("latin-1")


def load_json(path: Path) -> Any:
    return json.loads(path.read_text(encoding="utf-8"))


def input_digests() -> dict[str, str]:
    return {name: digest((ROOT / name).read_bytes()) for name in INPUTS}


def own_component(row: dict[str, Any]) -> dict[str, Any]:
    """The entry of a row with its own answers, and its pinned texts as (name, bytes, provenance)."""
    texts = []
    for text in row["texts"]:
        data = (ROOT / text["path"]).read_bytes()
        if digest(data) != text["sha256"]:
            raise ValueError(f"{text['path']} does not match its pinned sha256")
        texts.append((Path(text["path"]).name, data, text["provenance"]))
    answers = ("name", "license", "source", "files", "note")
    return {key: row[key] for key in answers if key in row} | {"texts": texts}


def platform_source(row: dict[str, Any], platform: str, catalogue: Catalogue) -> str:
    """The catalogue's address, or the row's own while our images hold another version or other patches than the recipe."""
    proofs = catalogue.evidence(row["id"], [platform])
    named = proofs[0]["version"] if proofs else ""
    version = row.get("version", named)
    if version == named and version not in row.get("shipped_sources", {}):
        return catalogue.source(row["id"], platform)
    return shipped_source(row, version, named, platform)


def component_source(row: dict[str, Any], platforms: list[str], catalogue: Catalogue) -> str:
    """Where the source lies; for a GNU or Mozilla license that of the shipped version, per platform where they differ."""
    own = {"version", "version_var", "shipped_sources"} & set(row)
    if own and not {"version", "version_var"} <= own:
        raise ValueError(f"{row['id']}: version needs version_var, the image's variable that the lane compares it with")
    known = catalogue.component(row["id"])
    if not SOURCE_LICENSE.search(known["spdx"]):
        return known.get("source", known["url"])
    found: dict[str, list[str]] = {}
    for platform in sorted(platforms):
        found.setdefault(platform_source(row, platform, catalogue), []).append(platform)
    if len(found) == 1:
        return next(iter(found))
    return "; ".join(f"{', '.join(names)}: {url}" for url, names in found.items())


def shared_component(row: dict[str, Any], catalogue: Catalogue) -> dict[str, Any]:
    """The entry of a row that gives only an id; the hub's licence catalogue has the answers and the texts."""
    catalogue.check_row(row)
    known = catalogue.component(row["id"])
    linked = row.get("linked", [])
    texts = []
    for path, sources in catalogue.texts(row["id"], [*row["files"], *linked]).items():
        read_from = dict.fromkeys(
            f"{source['url']} {source.get('member', '')}".strip() + f" ({source['version']})"
            for source in sources
        )
        texts.append((packaged_name(path), catalogue.read(path), "; ".join(read_from)))
    entry = {
        "name": known["name"],
        "license": known["spdx"],
        "source": component_source(row, [*row["files"], *linked], catalogue),
        "files": row["files"],
        "texts": texts,
    }
    if known.get("copyright"):
        entry["copyright"] = known["copyright"]
    if linked:
        entry["linked"] = linked
    note = " ".join(filter(None, (catalogue.notice(row["id"]), row.get("note"))))
    return entry | ({"note": note} if note else {})


def native_components(texts: dict[str, str]) -> list[dict[str, Any]]:
    catalogue = Catalogue()
    result = []
    for row in load_json(NATIVE)["components"]:
        shared = is_catalogue_row(row)
        entry = shared_component(row, catalogue) if shared else own_component(row)
        if not entry["texts"] and not entry.get("note"):
            raise ValueError(
                f"native component {row['id']} has neither texts nor a note"
            )
        refs = []
        for name, data, provenance in entry["texts"]:
            sha = digest(data)
            texts[sha] = decode(data)
            refs.append({"name": name, "sha256": sha, "provenance": provenance})
        result.append({"ecosystem": "native", **entry, "texts": refs})
    return result


def dart_packages() -> list[dict[str, Any]]:
    packages: list[dict[str, Any]] = []
    current: dict[str, Any] | None = None
    section = None
    for line in (ROOT / "pubspec.lock").read_text(encoding="utf-8").splitlines():
        if not line.startswith(" "):
            section = line.rstrip(":")
            continue
        if section != "packages":
            continue
        if line.startswith("  ") and not line.startswith("   "):
            current = {"name": line.strip().rstrip(":")}
            packages.append(current)
        elif (
            current is not None
            and line.startswith("    ")
            and not line.startswith("     ")
        ):
            key, _, value = line.strip().partition(":")
            current[key] = value.strip().strip('"')
        elif current is not None and line.startswith("      url:"):
            current["url"] = line.split(":", 1)[1].strip().strip('"')
    result = []
    for package in packages:
        if package.get("dependency") == "direct dev":
            continue
        source = package.get("source", "")
        origin = package.get("url", source) if source in ("hosted", "git") else source
        result.append(
            {
                "ecosystem": "dart",
                "name": package["name"],
                "version": package.get("version", ""),
                "source": origin,
                "texts": [],
                "note": "Text in Flutter's NOTICES; dev-only transitive packages are included.",
            }
        )
    return sorted(result, key=lambda item: item["name"])


def ensure_workspace_mit_license(manifest: Path) -> None:
    content = manifest.read_text(encoding="utf-8")
    package = tomllib.loads(content).get("package")
    if not isinstance(package, dict):
        raise TypeError(f"{manifest}: missing package table")
    declared = package.get("license")
    if "license-file" in package or declared not in (None, "MIT"):
        raise ValueError(f"{manifest}: expected MIT package license, got {declared!r}")
    if declared is None:
        header = re.search(r"(?m)^\[\s*package\s*\][ \t]*(?:#.*)?$", content)
        if header is None:
            raise ValueError(f"{manifest}: cannot locate package table")
        content = (
            content[: header.end()] + '\nlicense = "MIT"' + content[header.end() :]
        )
        manifest.write_text(content, encoding="utf-8")


def merged_policy(workspace: Path, relative: str | None) -> dict[str, Any]:
    """Our cargo policy on top of the workspace's own one, so a crate both ship is reviewed in one place."""
    ours = load_json(POLICY)
    if relative is None:
        return ours
    base = load_json(workspace / relative)
    if base["version"] != ours["version"]:
        raise ValueError(
            f"{relative} has policy version {base['version']}, ours has {ours['version']}"
        )
    return ours | {"packages": base["packages"] | ours["packages"]}


def cargo_environment(
    workspace: str, cargo_homes: dict[str, Path] | None, offline: bool
) -> dict[str, str]:
    env = os.environ.copy()
    if cargo_homes and workspace in cargo_homes:
        env["CARGO_HOME"] = str(cargo_homes[workspace])
    if offline:
        env["CARGO_NET_OFFLINE"] = "true"
    return env


def merge_staged_package(
    package: dict[str, Any],
    out: Path,
    root: str,
    target: str,
    crates: dict[str, dict[str, Any]],
    texts: dict[str, str],
) -> None:
    """Add one staged crate's root, target and license texts to its inventory entry."""
    key = f"{package['name']}@{package['version']}"
    source = package.get("repository") or package.get("source") or "path"
    if SOURCE_LICENSE.search(package.get("license") or ""):
        source = crate_source(package)
    entry = crates.setdefault(
        key,
        {
            "ecosystem": "cargo",
            "name": package["name"],
            "version": package["version"],
            "license": package.get("license") or "",
            "source": source,
            "texts": [],
            "used_by": set(),
            "targets": set(),
            "wasm_roots": set(),
        },
    )
    entry["used_by"].add(root)
    entry["targets"].add(target)
    # The web inventory lists each wasm module's crates, so it needs the root per wasm closure.
    if target == WASM:
        entry["wasm_roots"].add(root)
    names = {text["name"] for text in entry["texts"]}
    for copied in package["files"]:
        data = (out / copied["path"]).read_bytes()
        name = copied["path"].split("/", 1)[1]
        if name in names:
            continue
        sha = digest(data)
        texts[sha] = decode(data)
        entry["texts"].append(
            {
                "name": name,
                "sha256": sha,
                "provenance": copied.get("provenance") or f"crates.io {key}",
            }
        )


def stage_workspace(
    spec: dict[str, Any],
    scratch: Path,
    texts: dict[str, str],
    crates: dict[str, dict[str, Any]],
    cargo_homes: dict[str, Path] | None = None,
    offline: bool = False,
) -> None:
    source = ROOT / spec["path"]
    copy = scratch / Path(spec["path"]).name
    shutil.copytree(source, copy, ignore=shutil.ignore_patterns(".git", "target"))
    # Policy digests are of LF text, whatever core.autocrlf checked out.
    if (copy / "LICENSE").is_file():
        (copy / "LICENSE").write_bytes(normalized((copy / "LICENSE").read_bytes()))
    if spec["license"]:
        ensure_workspace_mit_license(copy / "Cargo.toml")
        (copy / "LICENSE").write_bytes(
            normalized((ROOT / spec["license"]).read_bytes())
        )
    policy = scratch / f"policy-{copy.name}.json"
    policy.write_text(dump(merged_policy(copy, spec.get("policy"))), encoding="utf-8")
    env = cargo_environment(spec["path"], cargo_homes, offline)
    subprocess.run(["cargo", "fetch", "--locked"], cwd=copy, check=True, env=env)
    for root in spec["roots"]:
        for target in spec.get("root_targets", {}).get(root, spec["targets"]):
            out = scratch / f"out-{root}-{target}"
            subprocess.run(
                [
                    sys.executable,
                    str(STAGER),
                    "--workspace",
                    str(copy),
                    "--root-package",
                    root,
                    "--target",
                    target,
                    "--policy",
                    str(policy),
                    "--output-dir",
                    str(out),
                    *(f"--features={value}" for value in spec.get("features", [])),
                ],
                check=True,
                env=env,
            )
            for package in load_json(out / "manifest.json")["packages"]:
                merge_staged_package(package, out, root, target, crates, texts)


def cargo_crates(
    texts: dict[str, str],
    cargo_homes: dict[str, Path] | None = None,
    offline: bool = False,
) -> list[dict[str, Any]]:
    crates: dict[str, dict[str, Any]] = {}
    with tempfile.TemporaryDirectory(prefix="omni-cargo-licenses-") as scratch:
        for spec in WORKSPACES:
            stage_workspace(spec, Path(scratch), texts, crates, cargo_homes, offline)
    for entry in crates.values():
        entry["used_by"] = sorted(entry["used_by"])
        entry["targets"] = sorted(entry["targets"])
        entry["wasm_roots"] = sorted(entry["wasm_roots"])
        if not entry["wasm_roots"]:
            del entry["wasm_roots"]
        entry["texts"].sort(key=lambda text: text["name"])
    return [crates[key] for key in sorted(crates)]


def chunk_texts(texts: dict[str, str]) -> list[dict[str, str]]:
    chunks: list[dict[str, str]] = [{}]
    size = 0
    for sha in sorted(texts):
        cost = len(json.dumps({sha: texts[sha]}, ensure_ascii=False).encode("utf-8"))
        if chunks[-1] and size + cost > CHUNK_BYTES:
            chunks.append({})
            size = 0
        chunks[-1][sha] = texts[sha]
        size += cost
    return chunks


def dump(value: Any) -> str:
    return json.dumps(value, indent=1, ensure_ascii=False, sort_keys=True) + "\n"


def cell(value: str) -> str:
    return value.replace("|", "\\|").replace("\n", " ")


def shipped_files(component: dict[str, Any]) -> str:
    """The table's cell for a native component: its files per platform, and where the app links it in."""
    cells = {
        platform: ", ".join(f"`{pattern}`" for pattern in patterns)
        for platform, patterns in component["files"].items()
    }
    cells |= dict.fromkeys(component.get("linked", []), "linked statically")
    return "; ".join(f"{platform}: {cells[platform]}" for platform in sorted(cells))


def render_doc(index: dict[str, Any]) -> str:
    groups = {
        name: [c for c in index["components"] if c["ecosystem"] == name]
        for name in ("native", "cargo", "dart")
    }
    lines = [
        "<!-- Generated by scripts/licenses/generate-third-party-licenses.py --write; do not edit. -->",
        "# Third-party components",
        "",
        "Every open-source component that OmniAccelerANT and ObservANT packages ship, generated from the",
        "lockfiles, `scripts/licenses/native-components.json` and ANTfrastructure's licence catalogue. The texts",
        "ship in every package as `assets/licenses/third-party-licenses.json` and its text files, and the app's",
        "licenses page lists them; Dart package texts are in Flutter's `NOTICES`. Maintenance and limits:",
        "[licences.md](licences.md#the-third-party-inventory).",
        "",
        f"## Native code and data ({len(groups['native'])})",
        "",
        "| Component | License | Source | Shipped files |",
        "| --- | --- | --- | --- |",
    ]
    for c in groups["native"]:
        files = shipped_files(c) or c.get("note", "")
        lines.append(
            f"| {cell(c['name'])} | {cell(c['license'])} | {c['source']} | {cell(files)} |"
        )
    lines += [
        "",
        f"## Rust crates ({len(groups['cargo'])})",
        "",
        "| Crate | Version | License | Used by |",
        "| --- | --- | --- | --- |",
    ]
    for c in groups["cargo"]:
        lines.append(
            f"| {cell(c['name'])} | {c['version']} | {cell(c['license'])} | {', '.join(c['used_by'])} |"
        )
    lines += [
        "",
        f"## Dart packages ({len(groups['dart'])})",
        "",
        "| Package | Version | Source |",
        "| --- | --- | --- |",
    ]
    for c in groups["dart"]:
        lines.append(f"| {cell(c['name'])} | {c['version']} | {cell(c['source'])} |")
    return "\n".join(lines) + "\n"


def asset_paths(index: dict[str, Any]) -> list[Path]:
    return [INDEX, *(ASSET_DIR / name for name in index["text_files"])]


def write(cargo_homes: dict[str, Path] | None = None, offline: bool = False) -> None:
    texts: dict[str, str] = {}
    components = (
        native_components(texts)
        + cargo_crates(texts, cargo_homes, offline)
        + dart_packages()
    )
    chunks = chunk_texts(texts)
    names = [f"{TEXT_PREFIX}{number}.json" for number in range(1, len(chunks) + 1)]
    for stale in ASSET_DIR.glob(f"{TEXT_PREFIX}*.json"):
        stale.unlink()
    for name, chunk in zip(names, chunks):
        (ASSET_DIR / name).write_text(dump(chunk), encoding="utf-8", newline="\n")
    index = {
        "schema": 1,
        "inputs": input_digests(),
        "text_files": names,
        "components": components,
    }
    INDEX.write_text(dump(index), encoding="utf-8", newline="\n")
    DOC.write_text(render_doc(index), encoding="utf-8", newline="\n")


def check_sources(index: dict[str, Any]) -> list[str]:
    errors: list[str] = []
    if index.get("inputs") != input_digests():
        errors.append(
            "an input changed since the inventory was generated (lockfile, native table or cargo policy)"
        )
    if native_components({}) != [
        c for c in index["components"] if c["ecosystem"] == "native"
    ]:
        errors.append(
            "native components differ from scripts/licenses/native-components.json or the hub's licence catalogue"
        )
    if dart_packages() != [c for c in index["components"] if c["ecosystem"] == "dart"]:
        errors.append("Dart packages differ from pubspec.lock")
    return errors


def check_crate_source(crate: dict[str, Any]) -> list[str]:
    """A crate under a GNU or Mozilla license names the source of its own version, or of the commit it was built from."""
    source = crate["source"]
    if not SOURCE_LICENSE.search(crate["license"]) or (
        "https://" in source
        and (
            names_version(source, [{"version": crate["version"]}])
            or re.search(r"#[0-9a-f]{40}$", source)
        )
    ):
        return []
    return [
        f"{crate['name']}@{crate['version']} ({crate['license']}): no source of this version: {source}"
    ]


def check_store(index: dict[str, Any]) -> list[str]:
    errors: list[str] = []
    store: dict[str, str] = {}
    for name in index["text_files"]:
        store.update(load_json(ASSET_DIR / name))
    errors += [
        f"text {sha} does not match its digest"
        for sha, text in store.items()
        if sha
        not in (digest(text.encode("utf-8")), digest(text.encode("latin-1", "replace")))
    ]
    for component in index["components"]:
        errors += [
            f"{component['name']}: missing text {text['name']}"
            for text in component["texts"]
            if text["sha256"] not in store
        ]
        if component["ecosystem"] == "cargo":
            errors += check_crate_source(component)
        if component["ecosystem"] == "cargo" and not component["texts"]:
            errors.append(
                f"{component['name']}@{component['version']}: no license text"
            )
    expected = {INDEX.name, *index["text_files"]}
    actual = {path.name for path in ASSET_DIR.glob("third-party-licen*.json")}
    if actual != expected:
        errors.append(f"asset files differ from the index: {sorted(actual ^ expected)}")
    return errors


def check() -> list[str]:
    index = load_json(INDEX)
    errors = check_sources(index) + check_store(index)
    if not DOC.is_file() or normalized(DOC.read_bytes()).decode("utf-8") != render_doc(
        index
    ):
        errors.append(
            f"{DOC.relative_to(ROOT).as_posix()} is not the rendering of the index"
        )
    return errors


def check_image(environment: Mapping[str, str]) -> list[str]:
    """The versions whose source the list names, against those that the image of this lane states."""
    rows = [row for row in load_json(NATIVE)["components"] if "version_var" in row]
    if not rows:
        return [f"{NATIVE.name} states no version, so there is nothing to compare with the image"]
    errors = []
    for row in rows:
        holds = environment.get(row["version_var"])
        if not holds:
            errors.append(
                f"{row['id']}: {row['version_var']} is not set, so this is no image that builds our packages; run the check in one"
            )
        elif holds != row["version"]:
            errors.append(
                f"{row['id']}: this image holds {holds}, but the list names the source of {row['version']}; set the row's "
                f"version to {holds} in scripts/licenses/native-components.json and run "
                "scripts/licenses/generate-third-party-licenses.py --write"
            )
    if errors:
        # A patch has no version that the image could state, but this is another image than the one the address was read for.
        errors += [
            f"{row['id']}: still {row['version']}, but its patches may be other ones; compare the address in the row's shipped_sources"
            for row in rows
            if environment.get(row["version_var"]) == row["version"] and row["version"] in row.get("shipped_sources", {})
        ]
    return errors


def parse_cargo_homes(values: list[str]) -> dict[str, Path]:
    """Map known workspace paths to existing absolute Cargo home directories."""
    allowed = {spec["path"] for spec in WORKSPACES}
    result: dict[str, Path] = {}
    for value in values:
        workspace, separator, directory = value.partition("=")
        if (
            not separator
            or workspace not in allowed
            or workspace in result
            or not directory
        ):
            raise ValueError(
                "--cargo-home must name each known workspace at most once as WORKSPACE=PATH"
            )
        path = Path(directory)
        if not path.is_absolute() or not path.is_dir():
            raise ValueError(
                f"Cargo home for {workspace} must be an existing absolute directory"
            )
        result[workspace] = path.resolve(strict=True)
    return result


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument(
        "--write",
        action="store_true",
        help="regenerate; needs cargo and the crate sources",
    )
    mode.add_argument("--check", action="store_true", help="offline drift check")
    mode.add_argument(
        "--check-image",
        action="store_true",
        help="inside the image that builds a package: does the list name the versions it holds?",
    )
    mode.add_argument(
        "--list-assets",
        action="store_true",
        help="print the shipped asset paths, repo-relative",
    )
    parser.add_argument(
        "--offline", action="store_true", help="regenerate without Cargo network access"
    )
    parser.add_argument(
        "--cargo-home",
        action="append",
        default=[],
        metavar="WORKSPACE=PATH",
        help="use an existing Cargo home for a workspace; may be repeated",
    )
    args = parser.parse_args()
    try:
        if (args.offline or args.cargo_home) and not args.write:
            raise ValueError("--offline and --cargo-home require --write")
        cargo_homes = parse_cargo_homes(args.cargo_home)
        if args.write:
            write(cargo_homes, args.offline)
            errors = check()
        elif args.list_assets:
            names = (
                path.relative_to(ROOT).as_posix()
                for path in asset_paths(load_json(INDEX))
            )
            # Bytes, so a Windows interpreter does not hand Bash a carriage return.
            sys.stdout.buffer.write(
                "".join(f"{name}\n" for name in names).encode("utf-8")
            )
            return 0
        elif args.check_image:
            errors = check_image(os.environ)
        else:
            errors = check()
    except (
        OSError,
        ValueError,
        KeyError,
        TypeError,
        json.JSONDecodeError,
        subprocess.CalledProcessError,
        NoticeError,
    ) as error:
        print(f"FAIL: {error}", file=sys.stderr)
        return 1
    for error in errors:
        print(f"FAIL: {error}", file=sys.stderr)
    if args.check_image:
        if not errors:
            pins = [f"{row['version_var']}={row['version']}" for row in load_json(NATIVE)["components"] if "version_var" in row]
            print(f"PASS: the license list names the versions that this image holds ({', '.join(dict.fromkeys(pins))})")
        return int(bool(errors))
    if errors:
        print(
            "Regenerate with: python3 scripts/licenses/generate-third-party-licenses.py --write",
            file=sys.stderr,
        )
        return 1
    print(
        f"PASS: third-party license inventory matches its inputs ({INDEX.relative_to(ROOT).as_posix()})"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
