#!/usr/bin/env python3
"""Exercise the measurement of a package and the check of its scratch space."""

import importlib.util
import io
import tarfile
import unittest
from pathlib import Path
from unittest import mock

SCRIPT = Path(__file__).resolve().parents[1] / "preflight-profile-packages.py"
SPEC = importlib.util.spec_from_file_location("profile_package_preflight", SCRIPT)
if SPEC is None or SPEC.loader is None:
    raise RuntimeError("cannot load profile package preflight")
MODULE = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(MODULE)


def archive(name, data=b"ok", link=None):
    stream = io.BytesIO()
    with tarfile.open(fileobj=stream, mode="w:gz") as output:
        member = tarfile.TarInfo(name)
        if link is None:
            member.size = len(data)
            output.addfile(member, io.BytesIO(data))
        else:
            member.type = tarfile.SYMTYPE
            member.linkname = link
            output.addfile(member)
    stream.seek(0)
    return stream


class ProfilePackagePreflightTests(unittest.TestCase):
    def test_minimum_floor_cannot_be_lowered(self):
        with (
            mock.patch.dict(MODULE.os.environ, {"PROFILE_DISK_FLOOR_BYTES": "1"}),
            self.assertRaisesRegex(ValueError, "at least 15.5"),
        ):
            MODULE.floor()

    def test_tar_measure_and_reject_path_and_link_escape(self):
        self.assertEqual(MODULE.tar_size(archive("bundle/data", b"hello")), 5)
        for stream in (
            archive("../escape"),
            archive("bundle/link", link="../../escape"),
        ):
            with self.subTest(stream=stream), self.assertRaises(ValueError):
                MODULE.tar_size(stream)
        self.assertEqual(MODULE.tar_size(archive("bundle/link", link="data")), 0)

    def test_expanded_size_and_entry_caps(self):
        with (
            mock.patch.object(MODULE, "MAX_BYTES", 4),
            self.assertRaisesRegex(ValueError, "expanded-size cap"),
        ):
            MODULE.tar_size(archive("bundle/data", b"12345"))
        with (
            mock.patch.object(MODULE, "MAX_ENTRIES", 0),
            self.assertRaisesRegex(ValueError, "too many"),
        ):
            MODULE.tar_size(archive("bundle/data"))

    def test_stage_reserve_and_disk_floor(self):
        plan = {"tar": 10, "deb": 20, "image": 30, "image_file": 40}
        with mock.patch.dict(
            MODULE.os.environ, {"PROFILE_DISK_FLOOR_BYTES": str(MODULE.DEFAULT_FLOOR)}
        ):
            sizes = {
                "initial": 130,
                "tar": 10,
                "deb": 20,
                "appimage": 130,
                "runtime": 0,
                "launch": 60,
            }
            for stage, size in sizes.items():
                need = MODULE.DEFAULT_FLOOR + MODULE.CUSHION + size
                with (
                    self.subTest(stage=stage),
                    mock.patch.object(
                        MODULE.shutil, "disk_usage", return_value=mock.Mock(free=need)
                    ),
                ):
                    MODULE.check(plan, stage, Path("."))
                with (
                    self.subTest(stage=stage),
                    mock.patch.object(
                        MODULE.shutil,
                        "disk_usage",
                        return_value=mock.Mock(free=need - 1),
                    ),
                    self.assertRaisesRegex(ValueError, "insufficient scratch"),
                ):
                    MODULE.check(plan, stage, Path("."))

    def test_missing_squashfs_tool_fails_before_image_access(self):
        with (
            mock.patch.object(MODULE.shutil, "which", return_value=None),
            self.assertRaisesRegex(ValueError, "unsquashfs is required"),
        ):
            MODULE.image_size(Path("missing.AppImage"))

    def test_ambiguous_squashfs_listing_and_size_are_rejected(self):
        def process(lines):
            result = mock.Mock()
            result.stdout = iter(lines)
            result.wait.return_value = 0
            return result

        row = "-rw-r--r-- 0/0 5 2026-01-01 00:00 squashfs-root/file\n"
        with (
            mock.patch.object(
                MODULE.shutil, "which", return_value="/usr/bin/unsquashfs"
            ),
            mock.patch.object(MODULE, "image_offset", return_value=64),
            mock.patch.object(MODULE.subprocess, "Popen", return_value=process([row])),
        ):
            self.assertEqual(MODULE.image_size(Path("x")), 5)
        with (
            mock.patch.object(
                MODULE.shutil, "which", return_value="/usr/bin/unsquashfs"
            ),
            mock.patch.object(MODULE, "image_offset", return_value=64),
            mock.patch.object(
                MODULE.subprocess, "Popen", return_value=process([row, "name\n"])
            ),
            self.assertRaisesRegex(ValueError, "ambiguous"),
        ):
            MODULE.image_size(Path("x"))
        with (
            mock.patch.object(
                MODULE.shutil, "which", return_value="/usr/bin/unsquashfs"
            ),
            mock.patch.object(MODULE, "image_offset", return_value=64),
            mock.patch.object(MODULE, "MAX_BYTES", 4),
            mock.patch.object(MODULE.subprocess, "Popen", return_value=process([row])),
            self.assertRaisesRegex(ValueError, "expanded-size cap"),
        ):
            MODULE.image_size(Path("x"))


if __name__ == "__main__":
    unittest.main()
