# Test report

Date: 2026-12-30 (UTC)

## Environment

| Check | Actual result |
| --- | --- |
| OS / architecture | Linux x86_64, bash |
| CPU / memory / disk | 2 CPUs; approximately 3.8 GiB RAM; approximately 20 GiB free disk |
| Node / npm / npx | v22.22.3 / 10.9.8 / 10.9.8 |
| Godot test binary | `/tmp/race-tools/godot-source/godot-4.8-stable/bin/godot.linuxbsd.template_release.x86_64` (`4.8.stable.custom_build`) |
| Android SDK / JDK / Gradle / ADB / AAPT | Not installed |
| Emulator / physical device | None available |

## Final automated results

All commands below were run from `/home/user/race` unless noted otherwise.

| Check | Exact result |
| --- | --- |
| GDScript analyzer (`node /tmp/race-tools/analyze.mjs`) | **PASS — 21 files, errors=0, warnings/other=0** |
| Resource/source check (`python3 tests/source_check.py`) | **PASS — 59 resource references, 5 WAV files, required files present** |
| Android configuration (`python3 tests/android_config_check.py`) | **PASS — package, landscape, arm64, SDK 24/36, offline permissions, WAVs, empty credentials** |
| Godot unit suite | **PASS — Results: 50 passed, 0 failed** |
| Gameplay smoke suite | **PASS — Gameplay smoke: 26 checks, 0 failures** |
| Main-scene headless startup (`--quit-after 30`) | **Exit code 0**, no reported script/resource errors |
| Final Godot test stderr | Empty; no ObjectDB leak warning in the final smoke run |

### Reproduce the Godot suites

```bash
GODOT=/tmp/race-tools/godot-source/godot-4.8-stable/bin/godot.linuxbsd.template_release.x86_64
"$GODOT" --headless --path /home/user/race --script res://tests/test_runner.gd
"$GODOT" --headless --path /home/user/race --script res://tests/gameplay_smoke.gd
"$GODOT" --headless --path /home/user/race --quit-after 30
```

The smoke suite covers cold launch, race assembly, acceleration, steering, handbrake input, sustained drift detection/scoring, grip recovery, floor-contact collision handling, restart, pause/resume, results, garage selection, settings persistence, audio settings, and the alternate touch layout.

## Source checks that do not require Godot

- Native `@gdscript-analyzer/core` **0.6.1**: 21 GDScript files analyzed, 0 errors, 0 warnings/other. This is static analysis, not a substitute for Godot runtime validation.
- Python resource scan: 59 references checked, 5 WAV headers validated, required files present.
- Python Android preset/project check: package, landscape, arm64-v8a, SDK 24/36, offline permissions, raw WAV inclusion, and empty credential fields pass.

## Build attempts and blockers

| Attempt | Result |
| --- | --- |
| Official Godot binary download | Blocked after redirect to an unavailable asset host |
| apt dependency installation | Blocked; Debian repositories unreachable |
| Android SDK download | Blocked; external Android host unreachable |
| Lightweight template engine build | Completed; produced the headless test binary listed above |
| Standard-editor build with reduced modules and `-j1` | **Failed — memory-killed** while compiling `editor/translations/doc_translations.gen.cpp`: `g++: fatal error: Killed signal terminated program cc1plus` |
| Android export using template-only binary | **Not a valid export attempt**; the binary lacks the editor exporter and kept running the main scene until terminated |
| Android debug export | **Not completed — no APK produced** |
| APK signature / installation / device launch | **Not run — no APK and no device** |
| Rendered gameplay / FPS / memory / thermal measurement | **Not measured** |

The missing standard editor and matching export templates, Android SDK, JDK, and local debug-signing setup are the external prerequisites. The editor compilation additionally encountered the sandbox memory limit. Do not interpret the static Android configuration pass as a successful Android build.

## Required disclosure

No rendered gameplay, FPS, device compatibility, successful APK build, or physical-device gameplay acceptance is claimed. Any later successful check should be appended with its exact command, output, environment, and artifact checksum.
