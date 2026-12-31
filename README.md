# OVERDRIVE: DRIFT DISTRICT

An original, offline-first 3D drifting game built with Godot 4.x and GDScript. The project targets Android in landscape with the Compatibility renderer, and also supports keyboard/mouse testing on desktop.

## Current status — 2026-12-30

The source project is implemented and its GitHub Actions headless checks pass with Godot **4.8-stable**. The latest verified results are **51 unit checks** and **43 gameplay/world checks**, with **27 GDScript files analyzed, zero diagnostics**, and **69 resource references plus six WAV files** checked. A real Android debug APK has been exported, validated, published, downloaded again, and validated in CI.

Download the [debug APK](https://github.com/quixoratech/race/releases/download/android-debug-artifacts/app-debug.apk), [source ZIP](https://github.com/quixoratech/race/releases/download/android-debug-artifacts/source.zip), [test logs](https://github.com/quixoratech/race/releases/download/android-debug-artifacts/test-logs.zip), or [build report](https://github.com/quixoratech/race/releases/download/android-debug-artifacts/build-report.txt) from the [Android debug artifacts prerelease](https://github.com/quixoratech/race/releases/tag/android-debug-artifacts).

Rendered visuals, FPS, physical-device compatibility, installation, and release signing remain **NOT TESTED**. The published APK is a debug build, not a release-signed production build.

## Implemented game

- Three original procedural vehicles with distinct speed, acceleration, braking, grip, and steering tuning: KITSUNE GT, RONIN V8, and MOTEGI R.
- One original closed eight-segment Drift District circuit with collision, barriers, markings, checkpoints, props, lighting, and a start/finish area.
- Fixed-step vehicle movement with acceleration, braking/reverse, steering, handbrake, lateral slip, counter-steering assistance, and off-track recovery.
- Drift detection, score, combo, drift-time, lap, top-speed, and session-results tracking.
- Chase camera, pooled smoke and skid-mark effects, original WAV audio, and pause/resume/restart/menu flow.
- Functional garage, circuit selection screen, settings, touch controls, HUD, local best scores, and defensive local-save recovery.
- Two touch layouts (buttons and steering slider), Android safe-area handling, and landscape back-button routing.
- Five manual graphics presets plus Auto mode, with render scale, shadows, particles, skid-pool budget, vegetation, structures, lighting, reflections, fog, and camera distance applied by the performance manager.
- Offline single-player operation: no mandatory login, network service, ads, real-money purchases, gambling, or loot boxes.

## Project layout

```text
project.godot                 Godot project settings and Compatibility renderer
export_presets.cfg            Android Debug preset; package com.overdrive.driftdistrict
scenes/                       Main, menu, gameplay, vehicle, track, HUD, and control scenes
scripts/core/                 Application flow, input actions, and vehicle catalog
scripts/vehicle/              Vehicle controller and pure drift math
scripts/gameplay/             Race assembly, drift scoring, pause/results
scripts/camera/               Chase camera
scripts/ui/                   Menus, garage, HUD, touch controls, and safe areas
scripts/audio/                WAV loading, playback, volume, and shutdown cleanup
scripts/save/                 Local settings and best-score persistence
scripts/performance/          Graphics presets and adaptive quality
assets/                       Original procedural materials, tuning, and WAV audio
tests/                        Godot headless tests and dependency-free source checks
tools/                        Audio generation and Android build helper
```

## Controls

- **Keyboard:** W/Up = throttle, S/Down = brake/reverse, A/D or Left/Right = steer, Space = handbrake, Esc/P = pause, R = restart.
- **Touch buttons layout:** left/right steering, GAS, BRAKE, DRIFT, and pause. Inputs support simultaneous touches.
- **Touch slider layout:** steering slider plus the same pedal and drift controls.
- **Android back:** opens the menu quit action, pauses/resumes a race, and follows the current screen's routing.

## Build and verification

See `BUILD_INSTRUCTIONS.md` for reproducible editor import/test/export commands, `TEST_REPORT.md` for actual results and limitations, `PROJECT_STATUS.md` for phase status, and `ASSET_CREDITS.md` for asset provenance.

The canonical reproducible build is `.github/workflows/anki-apk-build.yml`: it installs the matching Godot editor/templates, JDK 17, Android SDK, runs tests before export, validates the APK and its published download, and uploads the artifacts. A standard Godot **editor** binary and matching Android export templates are required for a local export; the template-only binary used for older local headless tests cannot perform an editor export. See `BUILD_INSTRUCTIONS.md` for local commands and `TEST_REPORT.md` for the exact evidence and limitations.
