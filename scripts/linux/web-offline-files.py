#!/usr/bin/env python3
"""web-offline-files.py --app DIR: writes the build's id and the SHA-256 of each file it may keep into DIR/offline_worker.js."""

from __future__ import annotations

import argparse
import hashlib
import json
import re
import sys
from pathlib import Path

WORKER = "offline_worker.js"
LINE = re.compile(r"^const BUILD = \{.*\};$", re.MULTILINE)
# Never asked for by a page, or kept by the inference worker itself.
LEFT_OUT = re.compile(r"\.(?:map|symbols)$|(?:^|/)\.|^models/[0-9a-f]{64}/|^offline_worker\.js$|^flutter_service_worker\.js$")


def app_files(app: Path) -> dict[str, str]:
    files = {}
    for path in sorted(app.rglob("*")):
        rel = path.relative_to(app).as_posix()
        if path.is_file() and not LEFT_OUT.search(rel):
            files[rel] = hashlib.sha256(path.read_bytes()).hexdigest()
    return files


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--app", type=Path, required=True)
    app = parser.parse_args().app
    worker = app / WORKER
    files = app_files(app)
    if "index.html" not in files:
        print(f"web-offline-files: {app} holds no index.html", file=sys.stderr)
        return 1
    listed = json.dumps(files, sort_keys=True, separators=(",", ":"))
    build = json.dumps({"id": hashlib.sha256(listed.encode()).hexdigest()[:16], "files": files}, separators=(",", ":"))
    text, count = LINE.subn(lambda _: f"const BUILD = {build};", worker.read_text(encoding="utf-8"))
    if count != 1:
        print(f"web-offline-files: {worker} has {count} BUILD lines, expected one", file=sys.stderr)
        return 1
    worker.write_text(text, encoding="utf-8")
    print(f"web-offline-files: {len(files)} files in {worker}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
