# Changelog

## 1.0.0 — in progress (2026-12-30)

### Added

- Godot 4.8 project foundation with landscape 1280×720 viewport, Compatibility renderer, `GodotPhysics3D`, and reverse-domain Android package metadata.
- Original application icon, procedural audio bus layout, and five original WAV streams.
- Main startup scene and functional main menu, garage, circuit selection, settings, and results flow.
- Closed original Drift District circuit with collision, barriers, markings, checkpoints, props, lighting, and recovery.
- Three original procedural vehicles with distinct handling configurations.
- Fixed-step driving, handbrake drifting, lateral slip, counter-steering assistance, drift scoring, combos, and session statistics.
- Chase camera, pooled smoke/skid effects, touch button and slider layouts, HUD, pause/restart/menu flow, and Android safe-area handling.
- Local settings/best-score persistence with defensive defaults and malformed-JSON recovery.
- Five manual graphics presets plus Auto mode and adaptive quality logic.
- Project-scoped skill installation audit, install report, and phase usage map.

### Fixed

- Corrected vehicle collision handling so normal floor contact is not treated as a wall impact and does not repeatedly damp speed or cancel drift scoring.
- Added tree-safe audio startup/stop handling and a short audio-server drain during smoke and quit teardown to prevent shutdown playback leaks.
- Corrected malformed-save parsing to use non-throwing `JSON` parsing and ignore malformed or non-dictionary data.
- Corrected direct-WAV loading/import fallback and included raw WAV files in the Android export preset.

### Verification

- GDScript analyzer: 21 files, 0 errors, 0 warnings/other.
- Source check: PASS, 59 resource references and 5 WAV files.
- Android configuration check: PASS; this is static configuration validation only.
- Godot unit suite: 50 passed, 0 failed.
- Gameplay smoke suite: 26 checks, 0 failures, with clean shutdown.
- Headless main-scene startup: exit code 0 without reported script/resource errors.
- Standard-editor compilation was memory-killed; Android export and device testing remain blocked. No APK, rendered-performance result, or device compatibility claim is made.
