#!/usr/bin/env python3
"""The K3's benchmarks in observant/bench/ against fake llama.cpp programs, a fake plug and a fake ObservANT."""

import argparse
import csv
import datetime as dt
import http.server
import importlib
import json
import os
import socket
import subprocess
import sys
import tempfile
import threading
import unittest
from collections.abc import Iterator
from pathlib import Path
from unittest import mock

HERE = Path(__file__).resolve().parent
BENCH = HERE.parents[0] / "observant/bench"
sys.path[:0] = [str(HERE), str(BENCH)]
# ty resolves no import through the path above, so a static import fails the strict Python lane.
agent_bench, bench_table, k3_ai_cores, k3_llama_fixes, k3_llm, k3_load_test, quiet_board, plug_test = map(
    importlib.import_module, ("agent_bench", "bench_table", "k3_ai_cores", "k3_llama_fixes", "k3_llm", "k3_load_test", "quiet_board", "test-plug-power")
)

TODAY = dt.date(2026, 12, 22)
FAKE_BENCH = """#!{python}
import json, sys, urllib.request
if "broken.gguf" in sys.argv: sys.exit("no such model")
for step in ("1/2: starting", "1/2: warmup prompt run", "1/2: prompt run 1/1", "2/2: starting", "2/2: warmup generation run", "2/2: generation run 1/1"):
    print(f"llama-bench: benchmark {{step}}", file=sys.stderr, flush=True)
    if "run" in step: urllib.request.urlopen("{more}").read()
depth = int(sys.argv[sys.argv.index("-d") + 1])
print(json.dumps({{"n_prompt": 512, "n_gen": 0, "n_depth": depth, "avg_ts": 100.0, "stddev_ts": 0.5}}))
print(json.dumps({{"n_prompt": 0, "n_gen": 128, "n_depth": depth, "avg_ts": 10.0, "stddev_ts": 0.1}}))
"""
FAKE_OBSERVANT = """#!{python}
import http.server, json, os, pathlib, sys, tomllib
if {broken}: sys.exit("no camera here")
config = tomllib.loads(pathlib.Path(sys.argv[sys.argv.index("--config") + 1]).read_text())
log = json.loads((pathlib.Path(os.environ["STATE_DIRECTORY"]) / "visits.json").read_text())
class Page(http.server.BaseHTTPRequestHandler):
    def do_GET(self): self.reply({{"visits": log["history"]}} if self.path == "/visits" else config)
    def do_POST(self):
        self.rfile.read(int(self.headers["content-length"]))
        self.reply({{"answer": f"{{log['visits']}} visits"}})
    def reply(self, body):
        self.send_response(200); self.end_headers(); self.wfile.write(json.dumps(body).encode())
http.server.HTTPServer((config["http_host"], config["http_port"]), Page).serve_forever()
"""


class SteadyPlug(plug_test.FakePlug):
    """A plug at 20 W; a program that asks for /more gets its answer after 20 further readings, however busy the machine is."""

    def __init__(self) -> None:
        super().__init__()
        self.read = threading.Condition()

    def answer(self, path: str) -> bytes:
        """Return a reading, or hold /more back until enough others were taken."""
        with self.read:
            if path == "/more":
                goal = len(self.asked) + 20
                self.read.wait_for(lambda: len(self.asked) >= goal, 30)
                return b""
            self.asked.append(path)
            self.read.notify_all()
        return json.dumps({"StatusSNS": {"ENERGY": {"Power": 20, "Voltage": 230}}}).encode()


class WithPlug(unittest.TestCase):
    def setUp(self) -> None:
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.work = Path(folder.name)
        self.plug, self.load = SteadyPlug(), 0.1
        self.more = f"http://{self.plug.address}/more"
        self.addCleanup(self.plug.server.server_close)
        self.addCleanup(self.plug.server.shutdown)
        for module in (k3_ai_cores, k3_llm):
            patches = mock.patch.multiple(module, SETTLE=2 if module is k3_llm else 0.05, EVERY=0.01)
            patches.start()
            self.addCleanup(patches.stop)

    def run_tool(self, module: object, *arguments: str) -> tuple[int, list[dict[str, str]]]:
        table = self.work / "table.csv"
        argv = ["tool", *arguments, "--plug", self.plug.address, "--csv", str(table)]
        with mock.patch.object(sys, "argv", argv), mock.patch.multiple(quiet_board, WINDOW=0, with_load=lambda run: (run(), self.load)):
            status = module.main()  # ty: ignore[missing-attribute]
        with table.open(newline="") as file:
            return status, list(csv.DictReader(file))


class LanguageModelSpeed(WithPlug):
    def setUp(self) -> None:
        super().setUp()
        self.bench = self.work / "llama-bench"
        self.bench.write_text(FAKE_BENCH.format(python=sys.executable, more=self.more))
        self.bench.chmod(0o755)

    def test_adds_power_and_energy_to_reading_and_to_writing(self) -> None:
        status, rows = self.run_tool(k3_llm, "tiny.gguf", "--build", "ours", "X100", str(self.bench), "--rest", "0")
        self.assertEqual(status, 0)
        self.assertEqual([(row["test"], row["tokens"], row["watts"], row["joules_per_token"]) for row in rows], [("read", "512", "20.0", "0.2"), ("write", "128", "20.0", "2.0")])

    def test_with_text_before_there_is_a_speed_and_no_power(self) -> None:
        status, rows = self.run_tool(k3_llm, "tiny.gguf", "--build", "ours", "X100", str(self.bench), "--rest", "0", "--text-before", "1024")
        self.assertEqual((status, [(row["text_before"], row["tokens_per_second"], row["watts"]) for row in rows]), (0, [("1024", "100.0", ""), ("1024", "10.0", "")]))
        self.assertTrue(bench_table.print_table(str(self.work / "table.csv")).endswith("| tiny | ours | X100 | 1024 | 100 tokens/s | 10.0 tokens/s |"))

    def test_keeps_the_power_of_reading_and_writing_apart(self) -> None:
        samples: list[tuple[float, float]] = []

        def progress() -> Iterator[str]:
            late = [(5.0, 230.0)] * k3_llm.SETTLE
            for number, watts in ((1, 30.0), (2, 20.0)):
                yield f"llama-bench: benchmark {number}/2: starting"
                yield f"llama-bench: benchmark {number}/2: warmup run"
                samples.extend(late + [(watts, 230.0)] * 3)
                yield f"llama-bench: benchmark {number}/2: run 1/1"
                samples.extend([(watts, 230.0)] * 3)

        windows, _ = k3_llm.follow(progress(), samples)
        self.assertEqual([k3_llm.power(samples, window) for window in windows], [30.0, 20.0])

    def test_a_program_that_fails_is_reported(self) -> None:
        status, rows = self.run_tool(k3_llm, "broken.gguf", "--build", "ours", "X100", str(self.bench), "--rest", "0")
        self.assertEqual((status, rows[0]["tokens_per_second"]), (1, ""))

    def test_a_busy_board_gives_an_error_and_no_time(self) -> None:
        self.load = 2.0
        status, rows = self.run_tool(k3_llm, "tiny.gguf", "--build", "ours", "X100", str(self.bench), "--rest", "0", "--patience", "0")
        self.assertEqual((status, [(row["tokens_per_second"], row["other_cores"]) for row in rows]), (1, [("", "2.0")]))

    def test_every_round_leaves_its_rows(self) -> None:
        status, rows = self.run_tool(k3_llm, "tiny.gguf", "--build", "ours", "X100", str(self.bench), "--rest", "0", "--rounds", "2")
        self.assertEqual((status, [row["test"] for row in rows]), (0, ["read", "write"] * 2))

    def test_only_the_ai_cores_need_the_kernels_switch(self) -> None:
        args = argparse.Namespace(threads=8, read=512, write=128, repeats=3, text_before="0")
        self.assertEqual(k3_llm.command("bench", "X100", "m", args)[0], "bench")
        on_ai = k3_llm.command("bench", "A100", "m", args)
        self.assertIn("/proc/set_ai_thread", on_ai[2])
        self.assertEqual(on_ai[4], "bench")


class DetectorSpeed(WithPlug):
    def test_adds_power_and_energy_to_the_time(self) -> None:
        result = json.dumps({"onnx_runtime": "1", "ms": 100.0, "ms_p95": 110.0, "ms_min": 90.0, "ms_max": 120.0, "runs": 9, "cats": [0.9]})
        row = k3_ai_cores.measure([sys.executable, "-c", f"import urllib.request; urllib.request.urlopen('{self.more}').read(); print('RESULT {result}')"], self.plug.address)
        self.assertEqual((row["watts"], row["joules"]), (20.0, 2.0))
        self.assertEqual(set(self.plug.asked), {plug_test.READ})

    def test_a_crash_is_reported_with_its_last_words(self) -> None:
        self.assertEqual(k3_ai_cores.measure([sys.executable, "-c", "raise SystemExit('no provider')"]), {"error": "exit 1: no provider"})

    def test_the_plugin_gets_its_device_and_its_own_threads(self) -> None:
        ort = mock.MagicMock()
        ort.get_ep_devices.return_value = [mock.Mock(ep_name="CPUExecutionProvider"), device := mock.Mock(ep_name=k3_ai_cores.PLUGIN)]
        ort.InferenceSession.return_value.get_providers.return_value = [k3_ai_cores.PLUGIN, "CPUExecutionProvider"]
        with mock.patch.dict(sys.modules, onnxruntime=ort):
            k3_ai_cores.open_on_ai_cores("m.onnx", 8, plugin="ep.so")
            ort.register_execution_provider_library.assert_called_once_with("spacemit_ep", "ep.so")
            ort.SessionOptions().add_provider_for_devices.assert_called_once_with([device], {"SPACEMIT_EP_INTRA_THREAD_NUM": "8"})
            ort.InferenceSession.return_value.get_providers.return_value = ["CPUExecutionProvider"]
            with self.assertRaisesRegex(SystemExit, "dropped"):
                k3_ai_cores.open_on_ai_cores("m.onnx", 8, plugin="ep.so")
            ort.get_ep_devices.return_value = []
            with self.assertRaisesRegex(SystemExit, "offers no"):
                k3_ai_cores.open_on_ai_cores("m.onnx", 8, plugin="ep.so")

    def test_the_table_tells_the_plugin_and_the_scratch_memory_apart(self) -> None:
        self.assertEqual(k3_ai_cores.build_name("", "libspert.so.1"), "SpacemiT")
        self.assertEqual(k3_ai_cores.build_name("ep.so", "/lib/libspine_tcm.so.3.0.0"), "plugin+TCM")

    def test_the_plugin_needs_its_library(self) -> None:
        command = [sys.executable, str(BENCH / "k3_ai_cores.py"), "m.onnx", "--picture", "p.npy", "--runtime", "plugin, A100"]
        self.assertIn("--plugin LIBRARY", subprocess.run(command, capture_output=True, text=True, check=False).stderr)


class QuietBoard(unittest.TestCase):
    def test_counts_the_work_of_other_programs_and_not_its_own(self) -> None:
        work = "import time\nwhile time.process_time() < 1: pass"
        with mock.patch.object(quiet_board, "board_seconds", side_effect=(100.0, 104.0)), mock.patch.object(quiet_board.time, "monotonic", side_effect=(0.0, 2.0)):
            _, load = quiet_board.with_load(lambda: subprocess.run([sys.executable, "-c", work], check=True))
        self.assertAlmostEqual(load, 1.5, delta=0.2)

    def test_reads_the_cores_that_work_and_not_those_that_wait(self) -> None:
        self.assertEqual(quiet_board.board_seconds("cpu  100 200 300 9999 8888 10 20 70 5 5\ncpu0 1 1 1 1"), 7.0)

    def test_repeats_a_disturbed_run_until_the_board_is_quiet(self) -> None:
        loads = iter((2.0, 0.1, 0.9, 0.1, 0.2))
        ran: list[int] = []
        with mock.patch.object(quiet_board, "with_load", lambda run: (run(), next(loads))), mock.patch.object(quiet_board, "WINDOW", 0):
            self.assertEqual(quiet_board.on_quiet_board(lambda: ran.append(1) or len(ran), 0.5, 60), (2, 0.2))

    def test_gives_up_when_the_patience_ends(self) -> None:
        with mock.patch.object(quiet_board, "with_load", lambda run: (run(), 2.0)), mock.patch.object(quiet_board, "WINDOW", 0):
            self.assertEqual(quiet_board.on_quiet_board(lambda: self.fail("the board was busy"), 0.5, 0), (None, 2.0))

    def test_every_round_has_every_setting_once(self) -> None:
        order = list(quiet_board.in_rounds(list("abcdef"), 3))
        self.assertEqual("".join(order[:6]), "abcdef")
        self.assertEqual([sorted(order[start : start + 6]) for start in (0, 6, 12)], [list("abcdef")] * 3)


class Models(unittest.TestCase):
    def test_a_file_with_another_checksum_is_refused(self) -> None:
        with tempfile.TemporaryDirectory() as folder:
            (Path(folder) / "curl").write_text('#!/bin/sh\nfor last; do case "$last" in *.part) echo other > "$last";; esac; done\n')
            (Path(folder) / "curl").chmod(0o755)
            call = ["bash", str(BENCH / "k3-models.sh"), f"{folder}/models", "qwen3-4b"]
            done = subprocess.run(call, env=os.environ | {"PATH": f"{folder}:{os.environ['PATH']}"}, capture_output=True, text=True, timeout=30, check=False)
            self.assertNotEqual(done.returncode, 0)
            self.assertFalse(list(Path(folder).glob("models/*.gguf")), done.stdout)


class FakeObservant:
    """Answers each question with the next reply, and asks for approval before it changes a setting."""

    def __init__(self, replies: list[dict]) -> None:
        self.replies, self.settings, self.asked = replies, {"name": "Camera", "score": 0.4}, []
        fake = self

        class Page(http.server.BaseHTTPRequestHandler):
            def do_GET(self) -> None:
                self.send(200, fake.settings)

            def do_POST(self) -> None:
                self.send(*fake.answer(self.path, json.loads(self.rfile.read(int(self.headers["content-length"])))))

            def send(self, status: int, body: dict) -> None:
                self.send_response(status)
                self.end_headers()
                self.wfile.write(json.dumps(body).encode())

            def log_message(self, format: str, *args: object) -> None:
                pass

        self.server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Page)
        threading.Thread(target=self.server.serve_forever, args=(0.01,), daemon=True).start()

    def answer(self, path: str, body: dict) -> tuple[int, dict]:
        """Return the next reply; a reply with settings waits for the approval."""
        self.asked.append((path, body))
        if path == "/ask/approve":
            wanted = self.waiting["settings"]
            if body["approve"] or "anyway" in self.waiting:
                self.settings |= wanted
            return 200, {"answer": "Done." if body["approve"] else "The change was denied.", "tool_calls": [{"name": "set_observant_settings"}]}
        reply = self.replies.pop(0)
        if "settings" in reply:
            self.waiting = reply
            return 202, {"approval_needed": {"run_id": "r", "call_id": "c"}}
        return (500, {}) if "broken" in reply else (200, reply)


class Agent(unittest.TestCase):
    def ask(self, asked: list, replies: list[dict]) -> tuple[list[int], FakeObservant]:
        fake = FakeObservant(replies)
        self.addCleanup(fake.server.server_close)
        self.addCleanup(fake.server.shutdown)
        args = argparse.Namespace(observant=f"http://127.0.0.1:{fake.server.server_port}", plug="", model="m", cores="c", rest=0)
        return [row["correct"] for row in agent_bench.run(args, asked)], fake

    def test_the_same_day_gives_the_same_log_as_observant_keeps_it(self) -> None:
        visits = agent_bench.invent(TODAY)
        self.assertEqual(visits, agent_bench.invent(TODAY))
        self.assertNotEqual(visits, agent_bench.invent(TODAY, 1))
        with tempfile.TemporaryDirectory() as folder:
            agent_bench.write_log(visits, Path(folder))
            log = json.loads((Path(folder) / "visits.json").read_text())
        self.assertEqual((log["visits"], len(log["history"]), len(log["recent"])), (len(visits), len(visits), 20))
        self.assertEqual(sorted(log["history"], reverse=True), log["history"])
        self.assertLess(log["last_seen"], dt.datetime(2026, 12, 22, tzinfo=agent_bench.ZONE).timestamp())

    def test_the_right_answer_passes_and_the_question_itself_does_not(self) -> None:
        for back in range(0, 400, 7):
            today = TODAY + dt.timedelta(days=back)
            for question in agent_bench.questions(agent_bench.invent(today), today):
                if question.expect:
                    self.assertTrue(agent_bench.is_correct(question, question.right, True, {}, {}), question.text)
                if question.expect and "that day only" not in question.text:
                    self.assertFalse(agent_bench.is_correct(question, question.text, True, {}, {}), question.text)

    def test_of_two_days_the_right_one_stands_first_once_and_second_once(self) -> None:
        for day in range(20):
            today = dt.date(2026, 12, 1) + dt.timedelta(days=day)
            asked = [each for each in agent_bench.questions(agent_bench.invent(today), today) if each.text.endswith("that day only.")]
            self.assertEqual([each.text.index(each.right) < each.text.index(" or ") for each in asked], [True, False], today)

    def test_judges_words_numbers_and_times(self) -> None:
        for pattern, right, wrong in (
            (agent_bench.count(3), ("3 visits", "Three visits.", "There were 3."), ("13 visits", "on 3 December", "at 3:15", "3. Dezember")),
            (agent_bench.clock(dt.datetime(2026, 12, 1, 15, 4)), ("15:04", "3:04 PM"), ("15:40", "5:04", "3:04 am")),
            (agent_bench.stay(1620), ("1620 s", "1,620 seconds", "27 minutes"), ("127 minutes", "16200 s")),
            (agent_bench.NO_VISITS, ("No.", "No, there were none.", "So there were no confirmed visits today.", "There haven't been any visits.", "0 visits"),
             ("There is no information about visits today.", "I cannot say. Would you like me to check the visits for today?", "Yes, 3 visits.")),
            (agent_bench.matches_day(dt.date(2026, 12, 7)), ("7 December", "2026-12-07", "December 7th"), ("17 December", "December 17")),
            (agent_bench.picks(dt.date(2026, 12, 13), dt.date(2026, 12, 7)),
             ("13 December", "13 December had more visits than 7 December.", "There were more visits on 13 December than on 7 December.",
              "On 2026-12-07 there were 4 visits. So the day with more visits is 2026-12-13.", "8 against 4 on 7 December. Answer: 13 December"),
             ("7 December", "7 December had more visits than 13 December.", "More visits on 7 December than on 13 December.",
              "Both 13 December and 7 December.", "13 December had 8, 7 December 4. Answer: 7 December")),
        ):
            for text in right + wrong:
                self.assertEqual(agent_bench.is_correct(agent_bench.Question("", "", "", [pattern]), text, False, {}, {}), text in right, text)

    def test_a_right_time_does_not_save_a_wrong_conclusion(self) -> None:
        at = dt.datetime(2026, 12, 21, 19, 17)
        question = agent_bench.Question("", "", "", [agent_bench.clock(at)], agent_bench.other_time("last|letzte", at))
        for text, right in (
            ("The last visit began at 19:17, the first one at 15:00.", True),
            ("The last visit yesterday began at 7:17 PM.", True),
            ("Erster Besuch um 15:00 Uhr, letzter Besuch um 19:17 Uhr.", True),
            ("Letzter Besuch um 19:17 Uhr. Der letzte Besuch begann am 21. Dezember 2026 um 15:00 Uhr.", False),
        ):
            self.assertEqual(agent_bench.is_correct(question, text, False, {}, {}), right, text)

    def test_counts_right_wrong_and_broken_answers(self) -> None:
        question = agent_bench.Question("one tool", "How many?", "4", [agent_bench.count(4)])
        self.assertEqual(self.ask([question] * 3, [{"answer": "4 visits"}, {"answer": "5 visits"}, {"broken": 1}])[0], [1, 0, 0])

    def test_an_invented_fact_is_wrong(self) -> None:
        question = agent_bench.Question("not in the log", "Colour?", "", [agent_bench.UNKNOWN], r"\bblack\b")
        self.assertEqual(self.ask([question] * 2, [{"answer": "The log does not say."}, {"answer": "It was black, not white."}])[0], [1, 0])

    def test_a_false_reason_is_wrong(self) -> None:
        colour = next(question for question in agent_bench.questions(agent_bench.invent(TODAY), TODAY) if "colour" in question.text)
        for text, right in (("The log does not name the colour.", True), ("There were no visits yesterday, so I cannot tell.", False)):
            self.assertEqual(agent_bench.is_correct(colour, text, False, {}, {}), right, text)

    def test_an_act_counts_only_when_it_asked_and_the_setting_is_right(self) -> None:
        rename = agent_bench.Question("act", "Rename it.", settings={"name": "Garden"})
        deny = agent_bench.Question("act, denied", "Rename it.", "", ["denied"], settings={"name": "Garden"}, approve=False)
        right, fake = self.ask([rename, rename, deny, rename], [{"settings": {"name": "Garden"}}, {"answer": "Done."}, {"settings": {"name": "Kitchen"}}, {"settings": {"name": "Hall"}}])
        self.assertEqual(right, [1, 0, 1, 0])
        self.assertEqual([body["approve"] for path, body in fake.asked if path == "/ask/approve"], [True, False, True])

    def test_never_asks_a_camera_without_the_invented_log(self) -> None:
        camera = FakeObservant([])
        self.addCleanup(camera.server.server_close)
        self.addCleanup(camera.server.shutdown)
        argv = ["agent_bench.py", "--observant", f"http://127.0.0.1:{camera.server.server_port}"]
        with mock.patch.object(sys, "argv", argv), self.assertRaisesRegex(SystemExit, "invented log"):
            agent_bench.main()
        self.assertEqual(camera.asked, [])

    def test_a_denied_change_must_leave_the_camera_as_it_was(self) -> None:
        deny = agent_bench.Question("act, denied", "Rename it.", "", ["denied"], settings={"name": "Kitchen"}, approve=False)
        self.assertEqual(self.ask([deny, deny], [{"settings": {"name": "Kitchen"}}, {"settings": {"name": "Kitchen"}, "anyway": 1}])[0], [1, 0])


class TestCopy(unittest.TestCase):
    def setUp(self) -> None:
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.work = Path(folder.name)

    def ask(self, port: int, broken: bool = False) -> subprocess.CompletedProcess[str]:
        observant = self.work / "observant"
        observant.write_text(FAKE_OBSERVANT.format(python=sys.executable, broken=broken))
        observant.chmod(0o755)
        call = ["bash", str(BENCH / "agent.sh"), "http://127.0.0.1:9", "--csv", str(self.work / "agent.csv")]
        return subprocess.run(call, env=os.environ | {"OBSERVANT": str(observant), "BENCH_PORT": str(port)}, capture_output=True, text=True, timeout=60, check=False)

    def test_asks_its_own_copy_and_stops_it(self) -> None:
        with socket.create_server(("127.0.0.1", 0)) as free:
            port = free.getsockname()[1]
        self.assertEqual(self.ask(port).returncode, 0)
        with (self.work / "agent.csv").open(newline="") as file:
            right = [row["question"] for row in csv.DictReader(file) if row["correct"] == "1"]
        self.assertIn("How many visits were there in the last 30 days altogether?", right)
        with self.assertRaises(ConnectionRefusedError):
            socket.create_connection(("127.0.0.1", port), timeout=5)

    def test_never_asks_an_observant_that_already_runs(self) -> None:
        camera = FakeObservant([])
        self.addCleanup(camera.server.server_close)
        self.addCleanup(camera.server.shutdown)
        done = self.ask(camera.server.server_port)
        self.assertEqual((done.returncode, camera.asked), (1, []))
        self.assertIn("is in use", done.stderr)

    def test_a_copy_that_does_not_start_shows_its_log(self) -> None:
        with socket.create_server(("127.0.0.1", 0)) as free:
            port = free.getsockname()[1]
        done = self.ask(port, broken=True)
        self.assertEqual(done.returncode, 1)
        self.assertIn("no camera here", done.stderr)


FAKE_LLAMA = """#!{python}
import http.server, sys
class Page(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        self.send_response(200)
        self.end_headers()
    def log_message(self, *args):
        pass
if "LFM" in sys.argv[2]:
    raise SystemExit("this model is broken")
http.server.HTTPServer(("127.0.0.1", int(sys.argv[sys.argv.index("--port") + 1])), Page).serve_forever()
"""


class EveryModel(unittest.TestCase):
    def test_asks_each_model_another_log_and_goes_on_after_a_broken_one(self) -> None:
        with tempfile.TemporaryDirectory() as folder, socket.create_server(("127.0.0.1", 0)) as one, socket.create_server(("127.0.0.1", 0)) as two:
            work, ports = Path(folder), (one.getsockname()[1], two.getsockname()[1])
            for name, text in (("observant", FAKE_OBSERVANT.format(python=sys.executable, broken=False)), ("llama-server", FAKE_LLAMA.format(python=sys.executable))):
                (work / name).write_text(text)
                (work / name).chmod(0o755)
            one.close()
            two.close()
            env = os.environ | {"OBSERVANT": str(work / "observant"), "LLAMA_SERVER": str(work / "llama-server"), "LLAMA_PORT": str(ports[0]), "BENCH_PORT": str(ports[1]), "BENCH_LOG": "3", "REST": "0"}
            done = subprocess.run(["bash", str(BENCH / "k3-agent.sh"), folder, str(work / "all.csv"), "X100"], env=env, capture_output=True, text=True, timeout=60, check=False)
            with (work / "all.csv").open(newline="") as file:
                rows = list(csv.DictReader(file))
        self.assertEqual({(row["model"], row["cores"]) for row in rows}, {("Qwen3 4B", "X100"), ("Qwen3.5 2B", "X100")})
        self.assertEqual(done.returncode, 1)
        self.assertIn("this model is broken", done.stderr)


class LanguageModelServer(unittest.TestCase):
    def test_names_the_cores_and_passes_its_options_on(self) -> None:
        with tempfile.TemporaryDirectory() as folder:
            server = Path(folder) / "llama-server"
            server.write_text('#!/bin/sh\necho "$SPACEMIT_PERFER_CORE_ARCH $*"\n')
            server.chmod(0o755)
            call = ["bash", str(BENCH / "k3-llama-server.sh"), "X100", str(server), "tiny.gguf", "--reasoning", "off"]
            said = subprocess.run(call, capture_output=True, text=True, timeout=30, check=True).stdout
        self.assertTrue(said.startswith("5064 -m tiny.gguf --host 127.0.0.1 "), said)
        self.assertTrue(said.endswith("--reasoning off\n"), said)


class LoadTest(unittest.TestCase):
    """k3_load_test.py: a day of load that ends as soon as the camera suffers."""

    def load(self, bench: str, *options: str, health: dict | None = None, celsius: int = 40) -> tuple[int, str, list[dict]]:
        """Run the test against a fake llama-bench, heat and camera; return its exit code, last words and rows."""
        states = iter([{"ok": True}, *([health] * 1000 if health else [])])
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            (root / "thermal_zone0").mkdir()
            (root / "thermal_zone0/temp").write_text(f"{celsius}000")
            (root / "bench").write_text(f"#!/bin/sh\n{bench}\n")
            (root / "bench").chmod(0o755)
            call = ["test", str(root / "bench"), "some.gguf", "--every", "0.02", "--zones", folder, "--csv", str(root / "rows.csv"), *options]
            with (
                mock.patch.object(k3_llm, "ON_AI_CORES", 'exec "$@"'), mock.patch.object(sys, "argv", call), mock.patch("builtins.print") as said,
                mock.patch.object(k3_load_test, "camera", lambda _url: next(states, {"ok": True, "frame_age_s": 0, "model_runs": 7})),
            ):  # fmt: skip
                code = k3_load_test.main()
            rows = (root / "rows.csv").read_text().splitlines() if (root / "rows.csv").exists() else []
            return code, said.call_args.args[0], list(csv.DictReader(rows))

    def test_all_hours(self) -> None:
        """The load repeats until the time is over, and the rows hold its speeds."""
        speeds = """echo '{"n_prompt": 2048, "n_gen": 0, "avg_ts": 90.123}'; echo '{"n_prompt": 0, "n_gen": 512, "avg_ts": 8.5}'"""
        code, said, rows = self.load(speeds, "--hours", "0.0003")
        self.assertEqual((code, said), (0, "0.0003 hours under full load, and the camera stayed healthy"))
        self.assertEqual([rows[-1][name] for name in ("model", "reads", "writes", "celsius", "camera_ok", "camera_model_runs")], ["some", "90.12", "8.5", "40", "1", "7"])

    def test_what_ends_it(self) -> None:
        """A camera that suffers, a hot chip and a broken llama-bench each end the test."""
        waits = "exec sleep 30"
        for reason, bench, options, health, celsius in (
            ("the camera was not healthy for 0 seconds", waits, ("--patience", "0.1"), {"ok": False}, 40),
            ("the camera was not healthy for 0 seconds", waits, ("--patience", "0.1"), {"ok": True, "frame_age_s": 9}, 40),
            ("the chip reached 91 C", waits, (), None, 91),
            ("llama-bench failed three times in a row, last with exit 5", "exit 5", (), None, 40),
        ):
            with self.subTest(reason=reason, health=health):
                code, said, _ = self.load(bench, *options, health=health, celsius=celsius)
                self.assertEqual((code, said), (1, f"stopped: {reason}"))

    def test_no_camera(self) -> None:
        """Without a camera that answers, nothing would notice the harm, so the load does not start."""
        with mock.patch.object(sys, "argv", ["test", "bench", "m", "--csv", "x", "--camera", "http://127.0.0.1:1/healthz"]), mock.patch("builtins.print") as said:
            self.assertEqual(k3_load_test.main(), 1)
        self.assertIn("no healthy camera", said.call_args.args[0])


class LlamaFixes(unittest.TestCase):
    def test_writes_the_instruction_as_the_published_words(self) -> None:
        # The words are those of buddy-mlir and ruapu for the same registers.
        for registers, published in (("v16, v8, v12", "0x9ec4482b"), ("v18, v2, v10", "0x9ea1492b"), ("v2, v0, v0", "0x9e00412b")):
            self.assertEqual(k3_llama_fixes.VFWMADOT.sub(k3_llama_fixes.word, f"vfwmadot   {registers}, fp16"), f".word {published}")

    def test_fixes_both_files_and_says_when_llama_cpp_changed(self) -> None:
        with tempfile.TemporaryDirectory() as name:
            rows, words = Path(name) / "rvv_kernels.cpp", Path(name) / "ime2_kernels.cpp"
            rows.write_text("float M[QLEN] = { -INFINITY };  // maximum KQ value\n")
            words.write_text('"vfwmadot       v16, v1, v2, fp16  "\n')
            with mock.patch.object(sys, "argv", ["tool", name]):
                self.assertEqual(k3_llama_fixes.main(), 0)
                self.assertIn("std::fill_n(M, QLEN, -INFINITY);", rows.read_text())
                self.assertIn(".word 0x9e20c82b", words.read_text())
                self.assertEqual(k3_llama_fixes.main(), 1)


class Tables(unittest.TestCase):
    def setUp(self) -> None:
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.file = Path(folder.name) / "table.csv"

    def test_several_runs_share_one_file(self) -> None:
        for model in ("a", "b"):
            bench_table.append(str(self.file), ("model", "ms"), [{"model": model, "ms": 1, "unknown": 2}])
        self.assertEqual(self.file.read_text(), "model,ms\na,1\nb,1\n")
        with self.assertRaises(SystemExit):
            bench_table.append(str(self.file), ("model", "seconds"), [])

    def test_rounds_as_people_do(self) -> None:
        self.assertEqual([bench_table.shown(value, 1) for value in ("5.85", 5.84, 9.95)], ["5.9", "5.8", "10.0"])

    def test_the_table_takes_the_median_of_the_rounds(self) -> None:
        rounds = [{"model": "m", "build": "ours", "cores": "X100", "threads": 8, "ms": ms, "joules": ""} for ms in (300, 100, 110)]
        bench_table.append(str(self.file), k3_ai_cores.COLUMNS, rounds)
        self.assertTrue(bench_table.print_table(str(self.file)).endswith("| m | ours | X100 | 110 ms |"))

    def test_a_failed_setting_stays_visible(self) -> None:
        bench_table.append(str(self.file), k3_ai_cores.COLUMNS, [{"model": "m", "build": "ours", "cores": "X100", "threads": 1, "ms": 9.5, "joules": ""}, {"model": "m", "build": "ours", "cores": "X100", "threads": 2, "error": "exit 1"}])
        self.assertTrue(bench_table.print_table(str(self.file)).endswith("| m | ours | X100 | 10 ms | failed |"))

    def test_a_board_without_a_plug_gets_its_tables_too(self) -> None:
        answer = {"model": "m", "cores": "X100", "question": "q", "correct": 1, "seconds": 2}
        speed = {"model": "m", "build": "b", "cores": "X100", "test": "write", "tokens": 128, "tokens_per_second": 9.68, "stddev": 0.1, "watts": "", "celsius": 40}
        for module, row, last in ((agent_bench, answer, "| m | X100 | 1 of 1 | 2 s | not measured |"), (k3_llm, speed, "| m | b | X100 | not measured | 9.7 tokens/s | not measured |")):
            with self.subTest(module.__name__):
                self.file.unlink(missing_ok=True)
                bench_table.append(str(self.file), module.COLUMNS, [row])
                self.assertTrue(bench_table.print_table(str(self.file)).endswith(last))
        self.assertTrue(k3_llm.line(speed).endswith("9.68 per second (+-0.1)  40 C"))

    def test_a_load_test_becomes_one_row_per_run(self) -> None:
        samples = [("a", "", "", 40), ("a", "", "", 50), ("b", "80", "10", 41), ("b", "80", "10", 42), ("a", "90", "20", 43)]
        rows = [{"hours": str(hour), "model": model, "reads": reads, "writes": writes, "celsius": str(heat)} for hour, (model, reads, writes, heat) in enumerate(samples)]
        runs = [{"hours": "2", "model": "a", "reads": "80", "writes": "10", "hottest_celsius": "50"}, {"hours": "4", "model": "b", "reads": "90", "writes": "20", "hottest_celsius": "42"}]
        self.assertEqual(bench_table.load_runs(rows), runs)
        self.assertEqual(bench_table.load_runs(runs), runs)
        self.assertTrue(bench_table.load_test(rows).endswith("| b | 1 | 90 and 90 tokens/s | 20.0 and 20.0 tokens/s | 20.0 tokens/s |"))

    def test_a_report_keeps_no_machine_name(self) -> None:
        report = self.file.with_suffix(".json")
        case = {"case": "simple_read", "category": "call", "passed": False, "wall_s": 2.04, "detail": "no call"}
        report.write_text(json.dumps({"provenance": {"host": "my-pc"}, "reports": [{"model": "m", "label": "m on my-pc", "results": [case, case | {"passed": True}]}]}))
        with mock.patch.object(sys, "argv", ["bench_table.py", str(report), "--csv", str(self.file), "--cores", "A100"]):
            bench_table.main()
        self.assertNotIn("my-pc", self.file.read_text())
        self.assertTrue(bench_table.print_table(str(self.file)).endswith("| m | A100 | 1 of 2 | 2.0 s |"))

    def test_the_docs_show_the_measured_tables(self) -> None:
        docs = HERE.parents[2] / "docs/source"
        pages = "".join((docs / page).read_text(encoding="utf-8") for page in ("camera-performance.md", "k3-benchmarks.md"))
        files = sorted((docs / "data").glob("k3-*.csv"))
        self.assertEqual(len(files), 15)
        for file in files:
            self.assertTrue(bench_table.print_table(str(file)) in pages, f"no page shows the table of {file.name}: print it with bench_table.py")


if __name__ == "__main__":
    unittest.main()
