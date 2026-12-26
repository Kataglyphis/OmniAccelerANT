#!/usr/bin/env python3
"""Print the Markdown tables of the K3's benchmarks from their CSV files, or turn tool-use reports into a CSV file."""

import argparse
import csv
import itertools
import json
import statistics
import sys
from collections.abc import Callable
from decimal import ROUND_HALF_UP, Decimal
from pathlib import Path

Row = dict[str, str]
Groups = dict[tuple[str, ...], list[Row]]
CASES = ("model", "cores", "case", "kind", "correct", "seconds", "what_was_wrong")


def append(path: str, columns: tuple[str, ...], rows: list[dict]) -> None:
    """Add rows to a CSV file, so that several runs share one; a new file gets its header first."""
    file = Path(path)
    if file.exists() and file.stat().st_size:
        with file.open(newline="", encoding="utf-8") as old:
            if tuple(next(csv.reader(old), ())) != columns:
                raise SystemExit(f"{path} has other columns: name a new file")
    with file.open("a", newline="", encoding="utf-8") as out:
        table = csv.DictWriter(out, columns, extrasaction="ignore", lineterminator="\n")
        if not out.tell():
            table.writeheader()
        table.writerows(rows)


def group(rows: list[Row], *columns: str) -> Groups:
    """Gather the rows that share these columns, in the order of the file."""
    groups: Groups = {}
    for row in rows:
        groups.setdefault(tuple(row[column] for column in columns), []).append(row)
    return groups


def markdown(head: list[str], lines: list[list[str]]) -> str:
    """Write one table."""
    return "\n".join(f"| {' | '.join(cells)} |" for cells in [head, ["---"] * len(head), *lines])


def shown(value: str | float, digits: int = 0) -> str:
    """Round as people do: 5.85 becomes 5.9, where format() writes 5.8."""
    return str(Decimal(str(value)).quantize(Decimal(1).scaleb(-digits), ROUND_HALF_UP))


def median(rows: list[Row], column: str, unit: str, digits: int = 0) -> str:
    """Return the median of the rows that have a value: without a plug, none has an energy."""
    values = [float(row[column]) for row in rows if row[column]]
    return f"{shown(statistics.median(values), digits)} {unit}" if values else "not measured"


def detector_speed(rows: list[Row]) -> str:
    """One line per model and cores, one column per number of threads."""
    threads = sorted({int(row["threads"]) for row in rows})
    lines = []
    for names, group_rows in group(rows, "model", "build", "cores").items():
        cell = {}
        for (count,), rounds in group([row for row in group_rows if row["ms"]], "threads").items():
            energy = median(rounds, "joules", "J", 1) if any(row["joules"] for row in rounds) else ""
            cell[int(count)] = median(rounds, "ms", "ms") + (f", {energy}" if energy else "")
        lines.append([*names, *(cell.get(count, "failed") for count in threads)])
    return markdown(["Model", "ONNX Runtime", "Cores", *(f"{count} thread{'s' * (count > 1)}" for count in threads)], lines)


def accuracy(rows: list[Row]) -> str:
    """One line per model and cores."""
    return markdown(["Model", "Cores", "All classes", "Cats"], [[row["model"], row["cores"], row["average_precision"], row["average_precision_cats"]] for row in rows])


def answers(rows: list[Row]) -> str:
    """One line per model: right answers, time and energy per question."""
    lines = []
    for (model, cores), asked in group(rows, "model", "cores").items():
        right = sum(row["correct"] == "1" for row in asked)
        lines.append([model, cores, f"{right} of {len(asked)}", median(asked, "seconds", "s"), median(asked, "joules", "J")])
    return markdown(["Model", "Cores", "Right answers", "Time per question", "Energy per question"], lines)


def tool_use(rows: list[Row]) -> str:
    """One line per model: right tool calls and the time for one."""
    lines = []
    for (model, cores), cases in group(rows, "model", "cores").items():
        lines.append([model, cores, f"{sum(row['correct'] == '1' for row in cases)} of {len(cases)}", median(cases, "seconds", "s", 1)])
    return markdown(["Model", "Cores", "Right tool calls", "Time per call"], lines)


def model_speed(rows: list[Row]) -> str:
    """One line per model, build and cores: tokens per second and the energy of a written token."""
    lines = []
    for names, tests in group(rows, "model", "build", "cores").items():
        read, write = ([row for row in tests if row["test"] == test] for test in ("read", "write"))
        lines.append([*names, median(read, "tokens_per_second", "tokens/s"), median(write, "tokens_per_second", "tokens/s", 1), median(write, "joules_per_token", "J", 1)])
    return markdown(["Model", "llama.cpp", "Cores", "Reads", "Writes", "Energy per written token"], lines)


def model_speed_with_text(rows: list[Row]) -> str:
    """One line per model, build, cores and length of the text that the model holds already."""
    lines = []
    for names, tests in group(rows, "model", "build", "cores", "text_before").items():
        read, write = ([row for row in tests if row["test"] == test] for test in ("read", "write"))
        lines.append([*names, median(read, "tokens_per_second", "tokens/s"), median(write, "tokens_per_second", "tokens/s", 1)])
    return markdown(["Model", "llama.cpp", "Cores", "Text before", "Reads", "Writes"], lines)


def load_runs(rows: list[Row]) -> list[Row]:
    """Turn k3_load_test.py's row every 30 seconds into one row per finished run; the speeds change when a run ends."""
    if "celsius" not in rows[0]:
        return rows
    runs, hottest = [], 0
    for row, following in itertools.pairwise(rows):
        hottest = max(hottest, int(row["celsius"]))
        if following["writes"] and (row["reads"], row["writes"]) != (following["reads"], following["writes"]):
            runs.append({"hours": following["hours"], "model": row["model"], "reads": following["reads"], "writes": following["writes"], "hottest_celsius": str(hottest)})
            hottest = 0
    return runs


def load_test(rows: list[Row]) -> str:
    """One line per model: the speeds in the first and the last quarter of its runs."""
    lines = []
    for (model,), runs in group(load_runs(rows), "model").items():
        quarter = max(1, len(runs) // 4)
        first, last = runs[:quarter], runs[-quarter:]
        slowest = min(runs, key=lambda run: float(run["writes"]))
        speeds = [f"{median(first, column, '', digits).strip()} and {median(last, column, 'tokens/s', digits)}" for column, digits in (("reads", 0), ("writes", 1))]
        lines.append([model, str(len(runs)), *speeds, median([slowest], "writes", "tokens/s", 1)])
    return markdown(["Model", "Runs", "Reads, first and last quarter", "Writes, first and last quarter", "Slowest run writes"], lines)


# A column that only this kind of file has.
TABLES: dict[str, Callable[[list[Row]], str]] = {
    "average_precision": accuracy, "question": answers, "case": tool_use, "text_before": model_speed_with_text, "tokens_per_second": model_speed, "ms": detector_speed,
    "writes": load_test,
}  # fmt: skip


def print_table(path: str) -> str:
    """Return the table that fits the file's columns."""
    with open(path, newline="", encoding="utf-8") as file:
        rows = list(csv.DictReader(file))
    kind = next((column for column in TABLES if rows and column in rows[0]), None)
    if not kind:
        raise SystemExit(f"{path} is no CSV file of these benchmarks")
    return TABLES[kind](rows)


def cases(path: str, cores: str) -> list[dict]:
    """Read a report of OrchestrANT's bench_tools.py, without the name of the machine that wrote it."""
    return [
        {"model": report["model"], "cores": cores, "case": case["case"], "kind": case["category"], "correct": int(case["passed"]),
         "seconds": round(case["wall_s"], 1), "what_was_wrong": "" if case["passed"] else case["detail"]}
        for report in json.loads(Path(path).read_text(encoding="utf-8"))["reports"] for case in report["results"]
    ]  # fmt: skip


def main() -> int:
    """Print the tables, or add the reports to a CSV file."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("file", nargs="+", help="CSV files of these benchmarks, or with --csv reports of OrchestrANT's bench_tools.py")
    parser.add_argument("--csv", help="add the reports' cases to this file")
    parser.add_argument("--cores", default="", help="the cores' name for the reports")
    args = parser.parse_args()
    for path in args.file:
        if args.csv:
            append(args.csv, CASES, cases(path, args.cores))
        else:
            print(print_table(path) + "\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
