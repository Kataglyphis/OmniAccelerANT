#!/usr/bin/env python3
"""Keep a benchmark honest on a board that also does other work: wait for a quiet board, and repeat a disturbed run."""

import argparse
import random
import resource
import time
from collections.abc import Callable, Iterator
from pathlib import Path
from typing import TypeVar

Result = TypeVar("Result")
Setting = TypeVar("Setting")
WINDOW = 5
IDLE, WAITING = 3, 4


def add_options(parser: argparse.ArgumentParser) -> None:
    """Add the options that every benchmark on a board shares."""
    parser.add_argument("--rounds", type=int, default=1, help="repeat all settings, in a new random order each time")
    parser.add_argument("--busy", type=float, default=1, metavar="CORES", help="how many cores other programs may use; a resting ObservANT needs 0.3 to 0.6")
    parser.add_argument("--patience", type=float, default=600, metavar="SECONDS", help="how long a setting waits for a quiet board")


def in_rounds(settings: list[Setting], rounds: int) -> Iterator[Setting]:
    """Yield every setting once per round; a random order keeps a slow drift out of the comparison."""
    yield from settings
    for _ in range(rounds - 1):
        yield from random.sample(settings, len(settings))


def board_seconds(stat: str) -> float:
    """Return the CPU seconds that all cores worked since the start, from the text of /proc/stat."""
    ticks = [int(field) for field in stat.split(maxsplit=9)[1:9]]
    return sum(count for place, count in enumerate(ticks) if place not in (IDLE, WAITING)) / 100


def own_seconds() -> float:
    """Return the CPU seconds of this program and of the programs that it started and that have ended."""
    usage = [resource.getrusage(who) for who in (resource.RUSAGE_SELF, resource.RUSAGE_CHILDREN)]
    return sum(used.ru_utime + used.ru_stime for used in usage)


def with_load(run: Callable[[], Result]) -> tuple[Result, float]:
    """Return what *run* returns, and how many cores other programs used meanwhile."""
    stat = Path("/proc/stat")
    board, own, began = board_seconds(stat.read_text()), own_seconds(), time.monotonic()
    result = run()
    others = board_seconds(stat.read_text()) - board - (own_seconds() - own)
    return result, round(max(0.0, others) / max(time.monotonic() - began, 0.01), 2)


def on_quiet_board(run: Callable[[], Result], busy: float, patience: float) -> tuple[Result | None, float]:
    """Return the first result of *run* that no other program disturbed, or None when *patience* ran out."""
    until = time.monotonic() + patience
    while True:
        _, load = with_load(lambda: time.sleep(WINDOW))
        if load <= busy:
            result, load = with_load(run)
            if load <= busy:
                return result, load
        if time.monotonic() >= until:
            return None, load
