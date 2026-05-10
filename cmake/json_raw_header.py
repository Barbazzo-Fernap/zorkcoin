#!/usr/bin/env python3
"""Generate test/bench .json.h and .raw.h files (same layout as Makefile.test.include)."""
import pathlib
import sys


def main() -> int:
    if len(sys.argv) != 3:
        print("usage: json_raw_header.py <input.json|.raw> <output.h>", file=sys.stderr)
        return 1
    inp = pathlib.Path(sys.argv[1])
    outp = pathlib.Path(sys.argv[2])
    data = inp.read_bytes()
    outp.parent.mkdir(parents=True, exist_ok=True)
    stem = inp.stem
    if inp.suffix == ".json":
        lines = ['namespace json_tests{', f"static unsigned const char {stem}[] = {{"]
        for i in range(0, len(data), 8):
            chunk = data[i : i + 8]
            lines.append("  " + ", ".join(f"0x{b:02x}" for b in chunk) + ",")
        lines.append("};};")
        outp.write_text("\n".join(lines) + "\n")
    else:
        lines = [f"static unsigned const char {stem}_raw[] = {{"]
        for i in range(0, len(data), 8):
            chunk = data[i : i + 8]
            lines.append("  " + ", ".join(f"0x{b:02x}" for b in chunk) + ",")
        lines.append("};")
        outp.write_text("\n".join(lines) + "\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
