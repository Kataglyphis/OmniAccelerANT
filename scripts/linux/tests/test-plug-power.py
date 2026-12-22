#!/usr/bin/env python3
"""bench/plug_power.py against a fake Tasmota plug: it averages after the settling time, warns and only ever reads."""

import contextlib
import http.server
import importlib.util
import io
import json
import subprocess
import sys
import threading
import unittest
from pathlib import Path
from unittest import mock

TOOL = Path(__file__).resolve().parents[1] / "observant/bench/plug_power.py"
SPEC = importlib.util.spec_from_file_location("plug_power", TOOL)
plug_power = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(plug_power)

READ = "/cm?cmnd=Status%208"
UNTIL_READ = "import sys, urllib.request; urllib.request.urlopen(sys.argv[1]); raise SystemExit(int(sys.argv[2]))"


class FakePlug(http.server.BaseHTTPRequestHandler):
    """Answer a reading with the next watts; hold every /until-read request until all watts were read."""

    def do_GET(self):
        body = b""
        if self.path == "/until-read":
            self.server.all_read.wait(30)
        else:
            self.server.asked.append(self.path)
            watts = self.server.watts[min(len(self.server.asked), len(self.server.watts)) - 1]
            body = json.dumps({"StatusSNS": {"ENERGY": {"Power": watts, "Voltage": self.server.volts}}}).encode()
        self.send_response(200)
        self.end_headers()
        self.wfile.write(body)
        if len(self.server.asked) >= len(self.server.watts):
            self.server.all_read.set()

    def log_message(self, *_args):
        pass


class PlugPower(unittest.TestCase):
    def setUp(self):
        self.plug = http.server.ThreadingHTTPServer(("127.0.0.1", 0), FakePlug)
        self.plug.asked, self.plug.watts, self.plug.volts = [], [18, 26, 22], 231
        self.plug.all_read = threading.Event()
        self.address = f"127.0.0.1:{self.plug.server_address[1]}"
        threading.Thread(target=self.plug.serve_forever, args=(0.01,), daemon=True).start()
        self.addCleanup(self.plug.server_close)
        self.addCleanup(self.plug.shutdown)

    def run_tool(self, command, settle="0"):
        argv = ["plug_power.py", self.address, "--every", "0.01", "--settle", settle, "--", *command]
        out, err = io.StringIO(), io.StringIO()
        with mock.patch.object(sys, "argv", argv), contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
            status = plug_power.main()
        return status, out.getvalue(), err.getvalue()

    def until_read(self, exit_code=0):
        return [sys.executable, "-c", UNTIL_READ, f"http://{self.address}/until-read", str(exit_code)]

    def test_reports_the_mean_and_only_reads(self):
        status, out, err = self.run_tool(self.until_read())
        self.assertEqual((status, err), (0, ""))
        self.assertRegex(out, r"^22\.0 W \(18 to 26, \d+ samples, 231 V\)$")
        self.assertEqual(set(self.plug.asked), {READ})

    def test_reads_nothing_before_the_settling_time_is_over(self):
        asked_before = []
        wait = subprocess.Popen.wait

        def settled(process, timeout=None):
            if timeout is None:
                return wait(process)
            asked_before.append((timeout, list(self.plug.asked)))
            raise subprocess.TimeoutExpired(process.args, timeout)

        with mock.patch.object(subprocess.Popen, "wait", settled):
            self.run_tool(self.until_read(), settle="5")
        self.assertEqual(asked_before, [(5.0, [])])

    def test_a_command_that_ends_too_early_is_an_error(self):
        status, out, err = self.run_tool([sys.executable, "-c", ""], settle="60")
        self.assertEqual((status, out), (1, ""))
        self.assertIn("run a longer command", err)

    def test_warns_about_a_plug_that_was_never_calibrated(self):
        self.plug.volts = 293
        status, _, err = self.run_tool(self.until_read())
        self.assertEqual(status, 0)
        self.assertIn("No mains has 293 V", err)

    def test_passes_on_the_exit_code_of_the_command(self):
        self.assertEqual(self.run_tool(self.until_read(exit_code=7))[0], 7)


if __name__ == "__main__":
    unittest.main()
