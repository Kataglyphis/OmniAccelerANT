#!/usr/bin/env python3
# Copyright (c) 2026 Kataglyphis
# SPDX-License-Identifier: MIT
"""The list names the source of the version that the images hold, not that of the hub's recipe."""
# suite-runner: scripts/linux/tests/test-third-party-licenses.sh

import importlib.util
import json
import tempfile
import unittest
from pathlib import Path
from unittest import mock

GENERATOR = Path(__file__).resolve().parents[1] / "generate-third-party-licenses.py"
spec = importlib.util.spec_from_file_location("omni_license_generator", GENERATOR)
assert spec and spec.loader
generator = importlib.util.module_from_spec(spec)
spec.loader.exec_module(generator)

CATALOGUE = generator.Catalogue()
CHAIN = {
    "onnxruntime": "ONNXRUNTIME_VERSION",
    "onnxruntime-genai": "ONNXRUNTIME_GENAI_VERSION",
    "gstreamer": "GSTREAMER_VERSION",
    "gst-editing-services": "GSTREAMER_VERSION",
}


def recipe(platform="linux"):
    """The version whose source the hub's catalogue names today."""
    return CATALOGUE.evidence("onnxruntime", [platform])[0]["version"]


def row(**keys):
    return {"id": "onnxruntime", "files": {"linux": ["libonnxruntime.so"], "windows": ["onnxruntime.dll"]}} | keys


def shipped(version, linux="https://example.org/tree/v0.0.1", windows="https://example.org/tree/v0.0.1"):
    return row(
        version=version,
        version_var="ONNXRUNTIME_VERSION",
        shipped_sources={"v0.0.1": {"linux": linux, "windows": windows}},
    )


class ShippedSourceTest(unittest.TestCase):
    def source(self, entry):
        return generator.shared_component(entry, CATALOGUE)["source"]

    def test_the_catalogue_answers_for_its_own_version(self):
        named = self.source(row())
        self.assertIn(f"/onnxruntime/tree/{recipe()}", named)
        self.assertEqual(self.source(shipped(recipe())), named)

    def test_an_older_version_brings_its_own_address(self):
        self.assertEqual(self.source(shipped("v0.0.1")), "https://example.org/tree/v0.0.1")
        self.assertEqual(
            self.source(shipped("v0.0.1", windows="https://example.org/win/v0.0.1")),
            "linux: https://example.org/tree/v0.0.1; windows: https://example.org/win/v0.0.1",
        )

    def test_the_images_own_patches_win_over_those_of_the_recipe(self):
        entry = shipped(recipe()) | {"shipped_sources": {recipe(): dict.fromkeys(("linux", "windows"), f"https://example.org/tree/{recipe()}")}}
        self.assertEqual(self.source(entry), f"https://example.org/tree/{recipe()}")

    def test_an_older_version_without_its_address_is_refused(self):
        for entry in (
            row(version="v0.0.1", version_var="ONNXRUNTIME_VERSION"),
            shipped("v0.0.1", windows=""),
            shipped("v0.0.1", windows=f"https://example.org/tree/{recipe()}"),
            shipped("v0.0.2"),
        ):
            with self.subTest(entry=entry), self.assertRaisesRegex(
                generator.NoticeError, rf"the source of {recipe()}, but the package has v0\.0\.[12]"
            ):
                self.source(entry)

    def test_a_version_comes_with_the_variable_that_the_lane_compares(self):
        for entry in (row(version="v0.0.1"), row(version_var="ONNXRUNTIME_VERSION"), row(shipped_sources={})):
            with self.subTest(entry=entry), self.assertRaisesRegex(ValueError, "onnxruntime: .*version_var"):
                self.source(entry)


class ImageVersionTest(unittest.TestCase):
    def test_the_committed_list_states_what_the_images_hold(self):
        rows = {r["id"]: r for r in generator.load_json(generator.NATIVE)["components"]}
        self.assertEqual({name: rows[name].get("version_var") for name in CHAIN}, CHAIN)
        listed = {c["name"]: c["source"] for c in generator.load_json(generator.INDEX)["components"]}
        for name in CHAIN:
            address = listed[CATALOGUE.component(name)["name"]]
            self.assertTrue(self.named(address, name, rows[name]["version"]), name)
            if rows[name]["version"] in rows[name].get("shipped_sources", {}):
                self.assertNotIn("/ANTfrastructure/tree/develop/", address, "patches that change after the image was built")

    def named(self, address, name, version):
        """The recipe's address may give the version by its commit, which only the catalogue's evidence knows."""
        proofs = [proof for proof in CATALOGUE.evidence(name, ["linux"]) if proof["version"] == version]
        return generator.names_version(address, [{"version": version}, *proofs])

    def test_the_list_may_follow_the_recipe_to_a_version_named_by_its_commit(self):
        genai = CATALOGUE.evidence("onnxruntime-genai", ["linux"])[0]["version"]
        self.assertTrue(self.named(CATALOGUE.source("onnxruntime-genai", "linux"), "onnxruntime-genai", genai))
        self.assertFalse(self.named(CATALOGUE.source("onnxruntime-genai", "linux"), "onnxruntime-genai", "v0.0.1"))

    def check(self, environment, *rows):
        with tempfile.TemporaryDirectory() as folder:
            table = Path(folder) / "native-components.json"
            table.write_text(json.dumps({"components": [*rows, {"id": "zlib", "files": {}}]}), encoding="utf-8")
            with mock.patch.object(generator, "NATIVE", table):
                return generator.check_image(environment)

    def test_an_image_with_the_listed_version_passes(self):
        self.assertEqual(self.check({"ONNXRUNTIME_VERSION": "v0.0.1"}, shipped("v0.0.1")), [])

    def test_an_image_with_another_version_says_what_to_do(self):
        errors = self.check({"ONNXRUNTIME_VERSION": "v0.0.2"}, shipped("v0.0.1"))
        self.assertEqual(len(errors), 1)
        for part in (
            "onnxruntime",
            "this image holds v0.0.2",
            "the source of v0.0.1",
            "version to v0.0.2 in scripts/licenses/native-components.json",
            "generate-third-party-licenses.py --write",
        ):
            self.assertIn(part, errors[0])

    def test_a_new_image_also_ends_the_patches_of_an_unchanged_version(self):
        patched = shipped("v0.0.1") | {"id": "gstreamer", "version_var": "GSTREAMER_VERSION"}
        image = {"ONNXRUNTIME_VERSION": "v0.0.2", "GSTREAMER_VERSION": "v0.0.1"}
        errors = self.check(image, shipped("v0.0.1"), patched)
        self.assertEqual(len(errors), 2)
        self.assertRegex(errors[1], "^gstreamer: .*patches.*shipped_sources")
        self.assertEqual(self.check(image | {"ONNXRUNTIME_VERSION": "v0.0.1"}, shipped("v0.0.1"), patched), [])

    def test_outside_the_image_nothing_passes(self):
        for environment in ({}, {"ONNXRUNTIME_VERSION": ""}):
            errors = self.check(environment, shipped("v0.0.1"))
            self.assertEqual(len(errors), 1)
            self.assertIn("ONNXRUNTIME_VERSION is not set", errors[0])

    def test_a_list_that_states_no_version_checks_nothing_and_fails(self):
        self.assertEqual(len(self.check({"ONNXRUNTIME_VERSION": "v0.0.1"})), 1)


if __name__ == "__main__":
    unittest.main()
