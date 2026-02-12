#!/usr/bin/env python3
"""Run each BASE_SCRIPT from test_runner individually and record pass/fail/skip.
Usage: run_each_and_record.py [--start N] [--end N] [--timeout SEC]
Output: .cursor/functional_test_results.txt (and .json)
"""
import subprocess
import sys
import os
import argparse
import json
import time

# Add test_framework to path
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from test_runner import BASE_SCRIPTS

CURSOR_DIR = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(__file__))), ".cursor")
RESULTS_TXT = os.path.join(CURSOR_DIR, "functional_test_results.txt")
RESULTS_JSON = os.path.join(CURSOR_DIR, "functional_test_results.json")


def run_one(script_spec, timeout_sec=600):
    """Run test_runner.py for one script. Return (status, duration_sec, message)."""
    argv = [sys.executable, os.path.join(os.path.dirname(__file__), "test_runner.py")]
    argv.extend(script_spec.split())
    start = time.time()
    try:
        r = subprocess.run(
            argv,
            capture_output=True,
            text=True,
            timeout=timeout_sec,
            cwd=os.path.dirname(os.path.dirname(__file__)),
        )
        duration = time.time() - start
        if r.returncode == 0:
            return ("PASS", duration, "")
        if r.returncode == 77:
            return ("SKIP", duration, (r.stderr or r.stdout or "")[:500])
        err = (r.stderr or r.stdout or "")[:800]
        return ("FAIL", duration, err)
    except subprocess.TimeoutExpired:
        duration = time.time() - start
        return ("TIMEOUT", duration, "")
    except Exception as e:
        duration = time.time() - start
        return ("ERROR", duration, str(e)[:500])


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--start", type=int, default=0, help="Start index (0-based)")
    ap.add_argument("--end", type=int, default=None, help="End index (exclusive); default all")
    ap.add_argument("--timeout", type=int, default=600, help="Per-test timeout in seconds")
    args = ap.parse_args()
    scripts = BASE_SCRIPTS
    end = args.end if args.end is not None else len(scripts)
    scripts = scripts[args.start:end]
    start_idx = args.start

    os.makedirs(CURSOR_DIR, exist_ok=True)
    results = []
    with open(RESULTS_TXT, "a" if start_idx > 0 else "w") as f:
        if start_idx == 0:
            f.write("# Functional test results (script, status, duration_sec)\n")
        for i, spec in enumerate(scripts):
            idx = start_idx + i + 1
            total = len(BASE_SCRIPTS)
            print(f"{idx}/{total} - {spec} ... ", end="", flush=True)
            status, duration, msg = run_one(spec, args.timeout)
            results.append({"script": spec, "status": status, "duration_sec": round(duration, 1), "message": msg})
            line = f"{spec}\t{status}\t{duration:.1f}\t{msg[:200].replace(chr(10), ' ')}\n"
            f.write(line)
            f.flush()
            print(f"{status} ({duration:.0f}s)")
        f.write("\n")

    with open(RESULTS_JSON, "w") as f:
        json.dump({"results": results, "scripts_run": [args.start, end]}, f, indent=2)
    print(f"Results written to {RESULTS_TXT} and {RESULTS_JSON}")
    passed = sum(1 for r in results if r["status"] == "PASS")
    failed = sum(1 for r in results if r["status"] == "FAIL")
    skipped = sum(1 for r in results if r["status"] == "SKIP")
    print(f"Summary: PASS={passed} FAIL={failed} SKIP={skipped}")


if __name__ == "__main__":
    main()
