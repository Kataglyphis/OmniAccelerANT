#!/usr/bin/env python3
"""Write a half-precision copy of an ONNX detector for the SpacemiT K3's AI cores; inputs and outputs keep their types."""

import argparse
from pathlib import Path

import numpy as np
import onnx
from onnx import TensorProto, helper, numpy_helper
from onnxconverter_common import float16

FLOAT16_MAX = 65504.0


def close_open_clips(model: onnx.ModelProto) -> int:
    """Give every Clip without an upper limit the largest half-precision number."""
    closed = 0
    for node in model.graph.node:
        if node.op_type != "Clip" or (len(node.input) == 3 and node.input[2]):
            continue
        name = f"{node.name}_max"
        model.graph.initializer.append(numpy_helper.from_array(np.array(FLOAT16_MAX, dtype=np.float32), name))
        limits = [*node.input, "", ""][:2]
        del node.input[:]
        node.input.extend([*limits, name])
        closed += 1
    return closed


def convert(model: onnx.ModelProto) -> onnx.ModelProto:
    """Convert the weights and operators, and the casts that the converter leaves at single precision."""
    casts = {
        node.name
        for node in model.graph.node
        if node.op_type == "Cast" and helper.get_node_attr_value(node, "to") == TensorProto.FLOAT
    }
    half = float16.convert_float_to_float16(model, keep_io_types=True)
    for node in half.graph.node:
        if node.name in casts:
            node.attribute[0].i = TensorProto.FLOAT16
    del half.graph.value_info[:]
    return half


def main() -> None:
    """Convert SOURCE to TARGET."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("target", type=Path)
    parser.add_argument("--keep-single", action="store_true", help="only close the open Clips")
    args = parser.parse_args()
    model = onnx.load(args.source)
    closed = close_open_clips(model)
    onnx.save(model if args.keep_single else convert(model), args.target)
    print(f"{args.target}: {args.target.stat().st_size / 1e6:.1f} MB, {closed} open Clips closed")


if __name__ == "__main__":
    main()
