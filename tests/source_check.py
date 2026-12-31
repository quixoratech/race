#!/usr/bin/env python3
"""Dependency-free source/resource checks; not a replacement for Godot tests."""
from pathlib import Path
import re
import sys
import wave

ROOT = Path(__file__).resolve().parents[1]
errors = []
checked_resources = 0
for path in ROOT.rglob("*"):
    if not path.is_file() or ".git" in path.parts or ".claude" in path.parts or "build" in path.parts:
        continue
    if path.suffix not in {".gd", ".tscn", ".tres", ".godot"}:
        continue
    text = path.read_text(errors="ignore")
    for ref in re.findall(r"res://[^\"'\s)]+", text):
        ref = ref.rstrip(".,);")
        checked_resources += 1
        if not (ROOT / ref[6:]).exists():
            errors.append(f"{path.relative_to(ROOT)}: missing {ref}")
for audio in (ROOT / "assets" / "audio").glob("*.wav"):
    try:
        with wave.open(str(audio), "rb") as stream:
            if stream.getnchannels() != 1 or stream.getframerate() <= 0 or stream.getnframes() <= 0:
                errors.append(f"{audio.relative_to(ROOT)}: invalid WAV header")
    except Exception as exc:
        errors.append(f"{audio.relative_to(ROOT)}: {exc}")
required = [
    "project.godot", "scenes/main/main.tscn", "scenes/gameplay/race.tscn",
    "scripts/vehicle/vehicle.gd", "scripts/gameplay/drift_scorer.gd",
    "assets/vehicle_tuning.cfg", "tests/test_runner.gd",
]
for name in required:
    if not (ROOT / name).is_file():
        errors.append(f"missing required file: {name}")
if errors:
    print("\n".join(errors))
    sys.exit(1)
print(f"Source checks PASS: {checked_resources} resource references, {len(list((ROOT / 'assets' / 'audio').glob('*.wav')))} WAV files, required files present")
