#!/usr/bin/env python3
"""Create byte-per-line and little-endian word-per-line Verilog hex images."""

import argparse
from pathlib import Path

def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("binary", type=Path)
    parser.add_argument("--byte-hex", required=True, type=Path)
    parser.add_argument("--word-hex", required=True, type=Path)
    args = parser.parse_args()

    data = args.binary.read_bytes()
    args.byte_hex.write_text("".join("{:02x}\n".format(value) for value in data))

    padded = data + bytes((-len(data)) % 4)
    words = []
    for index in range(0, len(padded), 4):
        words.append("{:08x}\n".format(int.from_bytes(padded[index:index + 4], "little")))
    args.word_hex.write_text("".join(words))
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
