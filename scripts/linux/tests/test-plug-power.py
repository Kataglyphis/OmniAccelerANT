#!/usr/bin/env python3
"""bench/plug_power.py against a fake Tasmota plug: it averages after the settling time, warns and only ever reads."""

import contextlib
import http.server
import importlib
import io
import json
import subprocess
import sys
import threading
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "observant/bench"))
# ty resolves no import through the path above, so a static import fails the strict Python lane.
plug_power = importlib.import_module("plug_power")

READ = "/cm?cmnd=Status%208"
UNTIL_READ = "import sys, urllib.request; urllib.request.urlopen(sys.argv[1]); raise SystemExit(int(sys.argv[2]))"


class FakePlug:
    """Shows the next watts at each reading and remembers what it was asked."""

    def __init__(self) -> None:
        self.asked: list[str] = []
        self.watts = [18, 26, 22]
        self.volts = 231
        self.all_read = threading.Event()
        plug = self

        class Page(http.server.BaseHTTPRequestHandler):
            def do_GET(self) -> None:
                body = plug.answer(self.path)
                self.send_response(200)
                self.end_headers()
                self.wfile.write(body)

            def log_message(self, format: str, *args: object) -> None:
                pass

        self.server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Page)
        self.address = f"127.0.0.1:{self.server.server_port}"
        threading.Thread(target=self.server.serve_forever, args=(0.01,), daemon=True).start()

    def answer(self, path: str) -> bytes:
        """Return a reading; hold /until-read back until all watts were read."""
        if path == "/until-read":
            self.all_read.wait(30)
            return b""
        self.asked.append(path)
        watts = self.watts[min(len(self.asked), len(self.watts)) - 1]
        if len(self.asked) >= len(self.watts):
            self.all_read.set()
        return json.dumps({"StatusSNS": {"ENERGY": {"Power": watts, "Voltage": self.volts}}}).encode()


class PlugPower(unittest.TestCase):
    def setUp(self) -> None:
        self.plug = FakePlug()
        self.addCleanup(self.plug.server.server_close)
        self.addCleanup(self.plug.server.shutdown)

    def run_tool(self, command: list[str], settle: str = "0") -> tuple[int, str, str]:
        argv = ["plug_power.py", self.plug.address, "--every", "0.01", "--settle", settle, "--", *command]
        out, err = io.StringIO(), io.StringIO()
        with mock.patch.object(sys, "argv", argv), contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
            status = plug_power.main()
        return status, out.getvalue(), err.getvalue()

    def until_read(self, exit_code: int = 0) -> list[str]:
        return [sys.executable, "-c", UNTIL_READ, f"http://{self.plug.address}/until-read", str(exit_code)]

    def test_reports_the_mean_and_only_reads(self) -> None:
        status, out, err = self.run_tool(self.until_read())
        self.assertEqual((status, err), (0, ""))
        self.assertRegex(out, r"^22\.0 W \(18 to 26, \d+ samples, 231 V\)$")
        self.assertEqual(set(self.plug.asked), {READ})

    def test_reads_nothing_before_the_settling_time_is_over(self) -> None:
        asked_before = []
        wait = subprocess.Popen.wait

        def settled(process: subprocess.Popen, timeout: float | None = None) -> int:
            if timeout is None:
                return wait(process)
            asked_before.append((timeout, list(self.plug.asked)))
            raise subprocess.TimeoutExpired(process.args, timeout)

        with mock.patch.object(subprocess.Popen, "wait", settled):
            self.run_tool(self.until_read(), settle="5")
        self.assertEqual(asked_before, [(5.0, [])])

    def test_a_command_that_ends_too_early_is_an_error(self) -> None:
        status, out, err = self.run_tool([sys.executable, "-c", ""], settle="60")
        self.assertEqual((status, out), (1, ""))
        self.assertIn("run a longer command", err)

    def test_warns_about_a_plug_that_was_never_calibrated(self) -> None:
        self.plug.volts = 293
        status, _, err = self.run_tool(self.until_read())
        self.assertEqual(status, 0)
        self.assertIn("No mains has 293 V", err)

    def test_passes_on_the_exit_code_of_the_command(self) -> None:
        self.assertEqual(self.run_tool(self.until_read(exit_code=7))[0], 7)


if __name__ == "__main__":
    unittest.main()
