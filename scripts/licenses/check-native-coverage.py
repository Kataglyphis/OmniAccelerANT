#!/usr/bin/env python3
# Copyright (c) 2026 Kataglyphis
# SPDX-License-Identifier: MIT
"""Fail when a shipped native binary has no entry in native-components.json, or the list lacks the source of its C library.

It does not check static or header-only code.
"""

from __future__ import annotations

import argparse
import fnmatch
import json
import re
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "third_party/ANTfrastructure/linux/scripts/06-packaging"))
from third_party_notices_catalogue import names_version

TABLE = Path(__file__).resolve().parent / "native-components.json"
INDEX = ROOT / "assets" / "licenses" / "third-party-licenses.json"
GLIBC = "libc.so.6"
# What the library says of itself; no variable of the image holds Ubuntu's version.
GLIBC_SAYS = re.compile(rb"GNU C Library \(Ubuntu GLIBC ([^)\s]+)\)")
ELF = b"\x7fELF"


def is_native(name: str, head: bytes, platform: str) -> bool:
    lower = name.lower()
    if platform == "windows":
        return lower.endswith((".dll", ".exe", ".lib", ".pyd"))
    if platform == "android":
        return lower.endswith(".so")
    return head.startswith(ELF) or lower.endswith(".so") or ".so." in lower


def payload(path: Path, platform: str) -> list[str]:
    found: list[str] = []
    if path.is_dir():
        for item in sorted(path.rglob("*")):
            if item.is_file() and not item.is_symlink():
                with item.open("rb") as handle:
                    head = handle.read(4)
                if is_native(item.name, head, platform):
                    found.append(item.relative_to(path).as_posix())
        return found
    with zipfile.ZipFile(path) as archive:
        for info in archive.infolist():
            if info.is_dir():
                continue
            name = info.filename
            if platform == "android" and not name.startswith("lib/"):
                continue
            with archive.open(info) as handle:
                head = handle.read(4)
            if is_native(Path(name).name, head, platform):
                found.append(name)
    return found


def uncovered(files: list[str], platform: str, table: dict) -> list[str]:
    patterns = [
        p for c in table["components"] for p in c.get("files", {}).get(platform, [])
    ]
    fold = platform == "windows"
    missing = []
    for name in files:
        base = Path(name).name
        base = base.lower() if fold else base
        if not any(
            fnmatch.fnmatchcase(base, p.lower() if fold else p) for p in patterns
        ):
            missing.append(name)
    return missing


def unnamed_glibc(root: Path, files: list[str], index: dict) -> list[str]:
    """Each C library of a folder whose exact source, under the LGPL, has no address in the shipped list."""
    entries = [c for c in index["components"] if GLIBC in c.get("files", {}).get("linux", [])]
    addresses = [url for c in entries for url in re.findall(r"https://\S+", f"{c['source']} {c.get('note', '')}")]
    errors = []
    for name in files:
        if Path(name).name != GLIBC:
            continue
        says = GLIBC_SAYS.search((root / name).read_bytes())
        if not says:
            errors.append(f"{name} states no version of Ubuntu's glibc, so its source cannot be named")
        elif not any(names_version(url, [{"version": says[1].decode()}]) for url in addresses):
            errors.append(
                f"{name} is glibc {says[1].decode()}, and the list has no address of that source; name it in the note of glibc "
                f"in {TABLE.name} and run scripts/licenses/generate-third-party-licenses.py --write"
            )
    return errors


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--platform", required=True, choices=["linux", "windows", "android"]
    )
    parser.add_argument("--table", type=Path, default=TABLE)
    parser.add_argument(
        "payload", type=Path, help="bundle directory, or a ZIP, APK or MSIX"
    )
    args = parser.parse_args()
    try:
        table = json.loads(args.table.read_text(encoding="utf-8"))
        files = payload(args.payload, args.platform)
        errors = []
        if args.platform == "linux":
            errors = unnamed_glibc(args.payload, files, json.loads(INDEX.read_text(encoding="utf-8")))
    except (OSError, ValueError, zipfile.BadZipFile) as error:
        print(f"FAIL: {error}", file=sys.stderr)
        return 1
    if not files:
        print(
            f"FAIL: no native binaries found in {args.payload}; wrong path or platform",
            file=sys.stderr,
        )
        return 1
    for error in errors:
        print(f"FAIL: {error}", file=sys.stderr)
    missing = uncovered(files, args.platform, table)
    for name in missing:
        print(
            f"FAIL: {name} has no component in {args.table.name}; add it with its license text",
            file=sys.stderr,
        )
    if missing or errors:
        return 1
    print(
        f"PASS: {len(files)} native files in {args.payload} have a license inventory entry"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
