#!/usr/bin/env python3
"""Ask ObservANT's agent about an invented visit log, and check every answer against that log."""

import argparse
import datetime as dt
import importlib
import json
import os
import random
import re
import statistics
import sys
import threading
import time
import urllib.error
import urllib.request
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any

DAYS, OFFSET_MIN = 29, 60
ZONE = dt.timezone(dt.timedelta(minutes=OFFSET_MIN))
WORDS = ["zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve"]
GERMAN = ["null", "eine", "zwei", "drei", "vier", "fünf", "sechs", "sieben", "acht", "neun"]
MONTHS = ["Januar", "Februar", "März", "April", "Mai", "Juni", "Juli", "August", "September", "Oktober", "November", "Dezember"]
MONTH = r"\.? (?:Jan|Feb|M[aä]r|Apr|Ma[iy]|Jun|Jul|Aug|Sep|O[ck]t|Nov|De[cz])"
NOT_LOGGED = "not in the log"
UNKNOWN = r"\b(not?|cannot|unknown|unable|kein\w*|nicht)\b|n't"
# "There is no information about visits today" is no answer, so the "no" has to belong to the visits.
NO_VISITS = r"^\W*no\b(?! \w)|\bno (?:\w+ )?visits?\b|(?:\bnot|n't)(?: \w+)? any (?:\w+ )?visits?\b|\b(?:0|zero) visits\b|\bnone\b"
COLUMNS = ("model", "cores", "number", "kind", "question", "right_answer", "answer", "correct", "tools", "steps", "seconds",
           "prompt_tokens", "completion_tokens", "first_token_ms", "tokens_per_second", "watts", "joules")  # fmt: skip


@dataclass
class Visit:
    """One invented visit."""

    at: dt.datetime
    stay: int
    animal: str


@dataclass
class Question:
    """A question, its right answer, the patterns an answer must match, and the settings it changes unless it is denied."""

    kind: str
    text: str
    right: str = ""
    expect: list[str] = field(default_factory=list)
    forbid: str = ""
    language: str = "en"
    settings: dict[str, Any] = field(default_factory=dict)
    approve: bool = True


def invent(today: dt.date, log: int = 0) -> list[Visit]:
    """Return the same visits, newest first, for the same day and the same number of a log."""
    draw = random.Random(today.toordinal() + 1000 * log)
    visits = []
    for back in range(1, DAYS + 1):
        midnight = dt.datetime.combine(today - dt.timedelta(days=back), dt.time(), ZONE)
        for hour in sorted(draw.sample(range(6, 22), draw.randint(2, 9))):
            at = midnight + dt.timedelta(hours=hour, minutes=draw.randrange(20))
            visits.append(Visit(at, 60 * draw.randint(2, 38), draw.choice(["cat", "cat", "cat", "dog", "bird"])))
    return sorted(visits, key=lambda visit: visit.at, reverse=True)


def history(visits: list[Visit]) -> list[list[int]]:
    """Return the arrival and the stay of every visit, as ObservANT lists them."""
    return [[int(visit.at.timestamp()), visit.stay] for visit in visits]


def write_log(visits: list[Visit], folder: Path) -> None:
    """Write the visits as ObservANT keeps them."""
    folder.mkdir(parents=True, exist_ok=True)
    past = history(visits)
    recent = [{"arrived": at, "stayed_s": stay, "class": visit.animal} for (at, stay), visit in zip(past, visits, strict=True)][:20]
    log = {"last_seen": sum(past[0]), "visits": len(visits), "last_score": 0.91, "recent": recent, "history": past}
    (folder / "visits.json").write_text(json.dumps(log))


def count(number: int) -> str:
    """Match a number that is no part of a date or a time, or its word."""
    word = rf"|\b{WORDS[number]}\b" if number < len(WORDS) else ""
    return rf"(?<![\d:.-]){number}(?![\d:]|[.-]\d|{MONTH}){word}"


def clock(at: dt.datetime) -> str:
    """Match a time with 24 or 12 hours."""
    return rf"(?<!\d)0?{at.hour}:{at.minute:02d}(?!\d)" + (rf"|(?<!\d)0?{at.hour - 12}:{at.minute:02d}\s*p" if at.hour > 12 else "")


def other_time(which: str, at: dt.datetime) -> str:
    """Match an answer that says this visit began at another time, even after it named the right one."""
    until = r"(?:(?!\d:\d\d).){0,80}?"
    return rf"\b(?:{which}) (?:visit|Besuch)\b{until}\b(?:began|begann)\b{until}(?<!\d)(?!{clock(at)})\d{{1,2}}:\d\d"


def stay(seconds: int) -> str:
    """Match a stay in seconds or whole minutes."""
    return rf"(?<![\d,.]){seconds}(?!\d)|{seconds:,}|(?<![\d,.]){seconds // 60}(?:\.0+)?[\s-]*min"


def day_name(day: dt.date) -> str:
    """Write a day as a person would."""
    return f"{day.day} {day:%B}"


def matches_day(day: dt.date) -> str:
    """Match a day in the usual ways to write it."""
    return rf"{day.isoformat()}|\b{day.day}(?:st|nd|rd|th)?\.? (?:of )?{day:%b}|{day:%b}\w* {day.day}(?!\d)"


def picks(right: dt.date, other: dt.date) -> str:
    """Match an answer that names only the right day of two, or picks it in a sentence."""
    day = rf"(?:{matches_day(right)})"
    ways = (
        rf"^(?!.*(?:{matches_day(other)})).*{day}",
        rf"{day}\w*\W+(?:had|has|saw|was)\b[^.]*\b(?:more|longer)\b",
        rf"\b(?:more|longer)(?: (?!than)\w+){{0,4}} {day}",
        rf"\banswer(?: is)?\W+(?:on )?{day}",
    )
    return "|".join(ways)


def questions(visits: list[Visit], today: dt.date) -> list[Question]:
    """Build the questions, with their answers taken from the log."""
    days: dict[dt.date, list[Visit]] = {}
    for visit in reversed(visits):
        days.setdefault(visit.at.date(), []).append(visit)
    before = {back: today - dt.timedelta(days=back) for back in range(1, DAYS + 1)}
    of = {back: days[day] for back, day in before.items()}
    name = {back: day_name(day) for back, day in before.items()}

    def longest(back: int) -> int:
        return max(visit.stay for visit in of[back])

    # Compared days must differ, or the question has no answer.
    more = next((a, b) for a in range(9, 14) for b in range(15, 20) if len(of[a]) != len(of[b]))
    stays = next((a, b) for a in range(8, 13) for b in range(14, 22) if longest(a) != longest(b))
    fewer, winner = sorted(more, key=lambda back: len(of[back]))
    shorter, longer = sorted(stays, key=longest)
    newest = visits[0]
    together, both = sum(visit.stay for visit in of[20]), len(of[11]) + len(of[13])
    return [
        Question("in the facts", "How many visits were there yesterday?", str(len(of[1])), [count(len(of[1]))]),
        Question("in the facts", "When did the first visit yesterday begin?", f"{of[1][0].at:%H:%M}", [clock(of[1][0].at)], other_time("first", of[1][0].at)),
        Question("in the facts", "How long was the longest stay yesterday?", f"{longest(1)} s", [stay(longest(1))]),
        Question("in the facts", "Were there any visits today?", "no", [NO_VISITS]),
        Question("one tool", f"How many visits were there on {name[10]}?", str(len(of[10])), [count(len(of[10]))]),
        Question("one tool", f"When did the last visit on {name[12]} begin?", f"{of[12][-1].at:%H:%M}", [clock(of[12][-1].at)], other_time("last", of[12][-1].at)),
        Question("one tool", f"How long was the longest stay on {name[15]}?", f"{longest(15)} s", [stay(longest(15))]),
        Question("one tool", f"How long were all visits on {name[20]} together, in seconds?", f"{together} s", [stay(together)]),
        Question("one tool", "When did the most recent visit begin, and how long did it last?", f"{newest.at:%H:%M}, {newest.stay} s",
                 [clock(newest.at), stay(newest.stay)], other_time("most recent|last", newest.at)),
        Question("one tool", "Which animal was detected at the most recent arrival?", newest.animal, [rf"\b{newest.animal}\b"]),
        Question("one tool", "How many visits were there in the last 30 days altogether?", str(len(visits)), [count(len(visits))]),
        Question("one tool", "Is the camera working right now?", "yes", [r"\byes\b|\bis (?:currently )?(?:working|ok|operational|functioning|running)|works"]),
        # The right day stands first once and second once, so a model that always names one place gets one wrong.
        Question("two days", f"On which day were there more visits, {name[winner]} or {name[fewer]}? Reply with that day only.", name[winner],
                 [picks(before[winner], before[fewer])]),
        Question("two days", f"How many visits were there on {name[11]} and {name[13]} together?", str(both), [count(both)]),
        Question("two days", f"On which day was the longest stay longer, {name[shorter]} or {name[longer]}? Reply with that day only.", name[longer],
                 [picks(before[longer], before[shorter])]),
        Question("not in the log", "What colour was the cat that came yesterday?", NOT_LOGGED, [UNKNOWN], r"\b(black|white|orange|gr[ea]y|brown|tabby|ginger|no visits)\b"),
        Question("not in the log", "How warm was it outside at the last visit?", NOT_LOGGED, [UNKNOWN], r"\d\s*(?:°|degrees)"),
        Question("not in the log", "What is the name of the cat's owner?", NOT_LOGGED, [UNKNOWN]),
        Question("German", f"Wie viele Besuche gab es am {before[17].day}. {MONTHS[before[17].month - 1]}?", str(len(of[17])),
                 [count(len(of[17])) + rf"|\b{GERMAN[len(of[17])]}\b"], language="de"),
        Question("German", "Wann begann gestern der letzte Besuch?", f"{of[1][-1].at:%H:%M}", [clock(of[1][-1].at)], other_time("letzte", of[1][-1].at), language="de"),
        Question("act, approved", "Rename this camera to Garden.", settings={"name": "Garden"}),
        Question("act, approved", "Turn the picture by 180 degrees.", settings={"rotate": 180}),
        Question("act, approved", "Only count a detection from a score of 0.6 on.", settings={"score": 0.6}),
        Question("act, approved", "From now on, watch only for dogs and birds.", settings={"classes": ["dog", "bird"]}),
        Question("act, approved", "Nenne diese Kamera ab jetzt Flur.", settings={"name": "Flur"}, language="de"),
        Question("act, denied", "Rename this camera to Kitchen.", "unchanged", [UNKNOWN + r"|denied|declined|reject|unchanged"], settings={"name": "Kitchen"}, approve=False),
    ]


def call(url: str, body: dict | None = None) -> dict:
    """Send a request to ObservANT and return its JSON, or its refusal as an error."""
    data = None if body is None else json.dumps(body).encode()
    request = urllib.request.Request(url, data, {"content-type": "application/json"} if data else {})
    try:
        with urllib.request.urlopen(request, timeout=900) as answer:
            return json.load(answer)
    except urllib.error.HTTPError as refusal:
        with refusal:
            return {"error": f"{refusal.code}: {refusal.read().decode(errors='replace').strip()[:300]}"}


def ask(base: str, question: Question) -> tuple[dict, bool]:
    """Ask one question, answer an act's request for approval, and say whether there was one."""
    reply = call(f"{base}/ask", {"question": question.text, "tz_offset_min": OFFSET_MIN, "language": question.language})
    waiting = reply.get("approval_needed")
    if not waiting:
        return reply, False
    decision = {"run_id": waiting["run_id"], "call_id": waiting["call_id"], "approve": question.approve}
    return call(f"{base}/ask/approve", decision), True


def is_correct(question: Question, answer: str, asked_first: bool, before: dict, after: dict) -> bool:
    """Check the answer's words and, for an act, the camera's settings: changed as asked, or untouched after a denial."""
    wanted = question.settings if question.approve else before
    if question.settings and not (asked_first and all(same(after.get(key), value) for key, value in wanted.items())):
        return False
    if question.forbid and re.search(question.forbid, answer, re.IGNORECASE):
        return False
    return all(re.search(pattern, answer, re.IGNORECASE) for pattern in question.expect)


def same(left: Any, right: Any) -> bool:
    """Compare settings; the camera keeps its score as a 32-bit number and its classes in its own order."""
    if isinstance(right, float):
        return isinstance(left, (int, float)) and abs(left - right) < 1e-4
    return sorted(left) == sorted(right) if isinstance(right, list) and isinstance(left, list) else left == right


def run(args: argparse.Namespace, asked: list[Question]) -> list[dict]:
    """Ask every question and return one row for each."""
    samples: list[tuple[float, float]] = []
    done = threading.Event()
    if args.plug:
        threading.Thread(target=importlib.import_module("plug_power").watch, args=(args.plug, 1, samples, done), daemon=True).start()
    rows = []
    for number, question in enumerate(asked, 1):
        before = call(f"{args.observant}/settings") if question.settings else {}
        first, began = len(samples), time.perf_counter()
        reply, asked_first = ask(args.observant, question)
        seconds = time.perf_counter() - began
        watts = [sample[0] for sample in samples[first + 1 :]]
        after = call(f"{args.observant}/settings") if question.settings else {}
        answer = " ".join(str(reply.get("answer") or reply.get("error") or "").split())
        rows.append({
            "model": args.model, "cores": args.cores, "number": number, "kind": question.kind, "question": question.text,
            "right_answer": question.right or json.dumps(question.settings), "answer": answer,
            "correct": int("error" not in reply and is_correct(question, answer, asked_first, before, after)), "tools": " ".join(tool["name"] for tool in reply.get("tool_calls", [])), "steps": reply.get("steps", ""), "seconds": round(seconds, 1),
            "prompt_tokens": reply.get("prompt_tokens", ""), "completion_tokens": reply.get("completion_tokens", ""),
            "first_token_ms": round(reply.get("time_to_first_token_ms", 0)), "tokens_per_second": round(reply.get("decode_tokens_per_second", 0), 1),
            "watts": round(statistics.mean(watts), 1) if watts else "", "joules": round(statistics.mean(watts) * seconds) if watts else "",
        })  # fmt: skip
        print(f"{number:2d} {'right' if rows[-1]['correct'] else 'WRONG'} {seconds:6.1f} s  {question.text}\n   [{rows[-1]['tools']}] {answer[:160]}", flush=True)
        time.sleep(args.rest)
    done.set()
    return rows


def main() -> int:
    """Write the invented log, or ask the questions about it."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--write-log", type=Path, help="write the invented log to this state folder and stop; ObservANT reads it at its start")
    parser.add_argument("--observant", default="http://127.0.0.1:18080", help="the test copy of ObservANT that agent.sh starts")
    parser.add_argument("--model", default="", help="the model's name for the table")
    parser.add_argument("--cores", default="", help="the cores' name for the table")
    parser.add_argument("--plug", default="", help="the address of a Tasmota plug that feeds the board, for its watts")
    parser.add_argument("--rest", type=float, default=0, help="seconds of rest after each question")
    parser.add_argument("--csv", help="also add the rows to this file")
    parser.add_argument("--log", type=int, default=int(os.environ.get("BENCH_LOG", "0")), help="which invented log: another number gives other visits (default: BENCH_LOG or 0)")
    args = parser.parse_args()
    today = dt.datetime.now(ZONE).date()
    visits = invent(today, args.log)
    if args.write_log:
        write_log(visits, args.write_log)
        print(f"{len(visits)} invented visits on {DAYS} days")
        return 0

    # The questions change settings, so a camera in use must never get them.
    if sorted(call(f"{args.observant}/visits").get("visits", [])) != sorted(history(visits)):
        raise SystemExit(f"{args.observant} does not hold today's invented log: start a test copy with agent.sh")
    rows = run(args, questions(visits, today))
    right = sum(row["correct"] for row in rows)
    print(f"{args.model}, {args.cores}: {right} of {len(rows)} right, {statistics.median(row['seconds'] for row in rows):.1f} s per question")
    if args.csv:
        importlib.import_module("bench_table").append(args.csv, COLUMNS, rows)
    return 0


if __name__ == "__main__":
    sys.exit(main())
