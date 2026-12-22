#!/usr/bin/env python3
"""Compare a detector's accuracy between runtimes: find the objects on COCO pictures, then score the answers."""

import argparse
import contextlib
import importlib
import io
import json
import sys
import time
from pathlib import Path
from typing import Any

SIDE = 640
COLUMNS = ("model", "cores", "pictures", "average_precision", "average_precision_50", "average_precision_cats")


def detect(args: argparse.Namespace) -> int:
    """Run the model on every picture and write its boxes in COCO's result format."""
    # The board brings these packages, so a static import fails the strict Python lane.
    np, image, ort = (importlib.import_module(name) for name in ("numpy", "PIL.Image", "onnxruntime"))
    providers = ["CPUExecutionProvider"]
    options = ort.SessionOptions()
    options.intra_op_num_threads = args.threads
    settings: list[dict[str, str]] = [{}]
    if args.spacemit:
        importlib.import_module("spacemit_ort")
        providers = ["SpaceMITExecutionProvider"]
        settings = [{"SPACEMIT_EP_INTRA_THREAD_NUM": str(args.threads)}]
        options.intra_op_num_threads = 1
    session = ort.InferenceSession(args.model, options, providers=providers, provider_options=settings)
    if session.get_providers()[0] != providers[0]:
        raise SystemExit(f"the session dropped {providers[0]}: {session.get_providers()}")
    name = session.get_inputs()[0].name
    found: list[dict[str, Any]] = []
    pictures = sorted(Path(args.pictures).glob("*.jpg"))
    busy = 0.0
    for path in pictures:
        picture = image.open(path).convert("RGB")
        square = picture.resize((SIDE, SIDE), image.Resampling.BILINEAR)
        pixels = (np.asarray(square, dtype=np.float32) / 255.0).transpose(2, 0, 1)[None]
        began = time.perf_counter()
        rows = session.run(None, {name: np.ascontiguousarray(pixels)})[0][0]
        busy += time.perf_counter() - began
        wide, high = picture.width / SIDE, picture.height / SIDE
        found += [
            {
                "image_id": int(path.stem),
                "category_id": int(row[5]),
                "bbox": [round(float(v), 2) for v in (row[0] * wide, row[1] * high, (row[2] - row[0]) * wide, (row[3] - row[1]) * high)],
                "score": round(float(row[4]), 4),
            }
            for row in rows
            if row[4] > 0.001
        ]
    cores = args.cores or ("A100" if args.spacemit else "")
    Path(args.out).write_text(json.dumps({"model": Path(args.model).stem, "cores": cores, "pictures": [int(path.stem) for path in pictures], "found": found}))
    print(f"{len(pictures)} pictures, {len(found)} boxes, {busy / max(1, len(pictures)) * 1000:.0f} ms per picture -> {args.out}")
    return 0


def average_precision(truth: Any, boxes: list[dict[str, Any]], pictures: list[int], category: int = 0) -> tuple[float, float]:
    """Return COCO's average precision over all overlaps, and at an overlap of one half."""
    evaluation = importlib.import_module("pycocotools.cocoeval").COCOeval(truth, truth.loadRes(boxes), "bbox")
    evaluation.params.imgIds = pictures
    if category:
        evaluation.params.catIds = [category]
    evaluation.evaluate()
    evaluation.accumulate()
    evaluation.summarize()
    return round(float(evaluation.stats[0]) * 100, 1), round(float(evaluation.stats[1]) * 100, 1)


def score(args: argparse.Namespace) -> int:
    """Score every file of answers against COCO's own marks and write one row for each."""
    with contextlib.redirect_stdout(io.StringIO()):
        truth = importlib.import_module("pycocotools.coco").COCO(args.truth)
    # The model numbers its 80 classes without COCO's gaps.
    categories = sorted(truth.getCatIds())
    rows = []
    for file in args.answers:
        answers = json.loads(Path(file).read_text())
        boxes = [box | {"category_id": categories[box["category_id"]]} for box in answers["found"]]
        with contextlib.redirect_stdout(io.StringIO()):
            overall, half = average_precision(truth, boxes, answers["pictures"])
            cats, _ = average_precision(truth, boxes, answers["pictures"], truth.getCatIds(catNms=["cat"])[0])
        rows.append(dict(zip(COLUMNS, (answers["model"], answers["cores"], len(answers["pictures"]), overall, half, cats), strict=True)))
        print(rows[-1])
    if args.csv:
        importlib.import_module("bench_table").append(args.csv, COLUMNS, rows)
    return 0


def main() -> int:
    """Run one of the two steps."""
    parser = argparse.ArgumentParser(description=__doc__)
    steps = parser.add_subparsers(required=True)
    first = steps.add_parser("detect", help="on the board: needs NumPy, Pillow and an ONNX Runtime")
    first.add_argument("model")
    first.add_argument("pictures", help="a folder of COCO pictures, named by their number")
    first.add_argument("out", help="the file for the answers")
    first.add_argument("--threads", type=int, default=8)
    first.add_argument("--spacemit", action="store_true", help="run on the K3's AI cores")
    first.add_argument("--cores", default="", help="the cores' name for the table")
    first.set_defaults(step=detect)
    second = steps.add_parser("score", help="anywhere: needs pycocotools")
    second.add_argument("truth", help="COCO's instances_val2017.json")
    second.add_argument("answers", nargs="+")
    second.add_argument("--csv", help="also add the rows to this file")
    second.set_defaults(step=score)
    args = parser.parse_args()
    return args.step(args)


if __name__ == "__main__":
    sys.exit(main())
