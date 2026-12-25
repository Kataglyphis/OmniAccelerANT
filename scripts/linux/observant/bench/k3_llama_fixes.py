#!/usr/bin/env python3
"""Fix llama.cpp's code for SpacemiT's A100 cores: ggml-org/llama.cpp#35658, and an instruction that clang 23 cannot name."""

import re
import sys
from pathlib import Path

# The first line sets only one row's maximum to -INFINITY; the rows after it start at 0 and lose low scores.
WRONG_START = re.compile(r"float M\[QLEN\] = \{ -INFINITY \};[^\n]*")
RIGHT_START = "float M[QLEN];\n    std::fill_n(M, QLEN, -INFINITY);"
VFWMADOT = re.compile(r"\bvfwmadot\s+v(\d+), v(\d+), v(\d+), fp16")


def word(match: re.Match[str]) -> str:
    """Return vfwmadot as the assembler's raw word, as buddy-mlir and ruapu encode it."""
    into, left, right = map(int, match.groups())
    return f".word 0x{0x9E00402B | into << 7 | left << 15 | right << 20:08x}"


def main() -> int:
    """Change the two files in place; 1 when llama.cpp no longer has the code to fix."""
    folder = Path(sys.argv[1])
    for name, pattern, new in (("rvv_kernels.cpp", WRONG_START, RIGHT_START), ("ime2_kernels.cpp", VFWMADOT, word)):
        text, count = pattern.subn(new, (folder / name).read_text(encoding="utf-8"))
        if not count:
            print(f"{name} has nothing to fix: check whether llama.cpp has the fix now", file=sys.stderr)
            return 1
        (folder / name).write_text(text, encoding="utf-8")
    return 0


if __name__ == "__main__":
    sys.exit(main())
