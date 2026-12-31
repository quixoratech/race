#!/usr/bin/env python3
"""Fail on Godot runtime errors, warnings, leaks, and missing resources."""
from pathlib import Path
import sys

PATTERNS = (
    "SCRIPT ERROR",
    "ERROR:",
    "WARNING:",
    "Leaked instance:",
    "ObjectDB instances were leaked",
    "Failed loading",
    "Parse Error",
    "Missing resource",
)

def main() -> int:
    if len(sys.argv) != 2:
        print("usage: check_godot_log.py LOG", file=sys.stderr)
        return 2
    path = Path(sys.argv[1])
    text = path.read_text(errors="replace")
    bad = [line for line in text.splitlines() if any(pattern in line for pattern in PATTERNS)]
    if bad:
        print(f"Log check FAILED: {path}", file=sys.stderr)
        print("\n".join(bad), file=sys.stderr)
        return 1
    print(f"Log check PASS: {path} (no errors, warnings, leaks, or missing resources)")
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
