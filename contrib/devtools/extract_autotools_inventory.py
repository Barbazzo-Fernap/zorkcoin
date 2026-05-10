#!/usr/bin/env python3
# Copyright (c) 2026 The Zork Network Node developers
# SPDX-License-Identifier: MIT
"""Extract Autotools surface (fuzz targets, CI configs, AC_DEFINE names) for CMake parity."""

from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path


def parse_fuzz_targets(makefile_test: Path) -> list[dict]:
    text = makefile_test.read_text(encoding="utf-8", errors="replace")
    # FUZZ_TARGETS = \n  test/fuzz/foo \n ...
    m = re.search(r"^FUZZ_TARGETS\s*=\s*\\?\s*\n((?:[ \t]+[^\n]+\\\n|[ \t]+[^\n]+\n)+)", text, re.MULTILINE)
    if not m:
        return []
    block = m.group(1)
    targets = []
    for line in block.splitlines():
        line = line.strip().rstrip("\\").strip()
        if not line or line.startswith("#"):
            continue
        targets.append(line.replace("test/fuzz/", "").strip())
    return targets


def parse_fuzz_programs(makefile_test: Path) -> list[dict]:
    """Parse test_fuzz_NAME_CPPFLAGS, SOURCES, etc."""
    text = makefile_test.read_text(encoding="utf-8", errors="replace")
    entries: dict[str, dict] = {}
    for attr in ("CPPFLAGS", "SOURCES", "CXXFLAGS", "LDFLAGS", "LDADD"):
        pat = re.compile(
            rf"^test_fuzz_([A-Za-z0-9_]+)_{attr}\s*=\s*(.*?)(?=\n\S|\Z)",
            re.MULTILINE | re.DOTALL,
        )
        for m in pat.finditer(text):
            name, val = m.group(1), m.group(2).strip()
            if name not in entries:
                entries[name] = {"name": name}
            # Flatten continuation lines
            lines = [ln.strip().rstrip("\\").strip() for ln in val.splitlines() if ln.strip()]
            entries[name][attr.lower()] = " ".join(lines) if lines else ""
    return list(entries.values())


def parse_ci_bitcoin_config(ci_dir: Path) -> list[dict]:
    rows = []
    for sh in sorted(ci_dir.glob("00_setup_env_*.sh")):
        body = sh.read_text(encoding="utf-8", errors="replace")
        m = re.search(r'export\s+BITCOIN_CONFIG="([^"]*)"', body)
        cfg = m.group(1) if m else ""
        rows.append({"script": sh.name, "BITCOIN_CONFIG": cfg})
    return rows


def parse_ac_defines(configure_ac: Path) -> list[str]:
    text = configure_ac.read_text(encoding="utf-8", errors="replace")
    names = set()
    for m in re.finditer(r"AC_DEFINE(?:_UNQUOTED)?\(\[([^\]]+)\]", text):
        names.add(m.group(1))
    for m in re.finditer(r"AC_DEFINE\(([A-Za-z0-9_]+)", text):
        names.add(m.group(1))
    return sorted(names)


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--repo", type=Path, default=Path(__file__).resolve().parents[2])
    ap.add_argument("--out", type=Path, default=None)
    args = ap.parse_args()
    repo = args.repo
    makefile_test = repo / "src" / "Makefile.test.include"
    configure_ac = repo / "configure.ac"
    ci_test = repo / "ci" / "test"

    data = {
        "fuzz_target_names": parse_fuzz_targets(makefile_test),
        "fuzz_programs": parse_fuzz_programs(makefile_test),
        "ci_configs": parse_ci_bitcoin_config(ci_test) if ci_test.is_dir() else [],
        "ac_define_names": parse_ac_defines(configure_ac),
    }
    out = args.out or (repo / "cmake" / "data" / "inventory.json")
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")
    print(f"Wrote {out} ({len(data['fuzz_target_names'])} fuzz names, {len(data['fuzz_programs'])} fuzz programs)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
