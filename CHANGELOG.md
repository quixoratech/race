# Changelog

## 1.0.0 — in progress (2026-12-30)

### Added

- Godot 4.8 project foundation with landscape 1280×720 viewport, Compatibility renderer, `GodotPhysics3D`, and reverse-domain Android package metadata.
- Original application icon, procedural audio bus layout, and six original WAV streams.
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
- Corrected Godot's debug-keystore password variable, installed matching Android build-tools, enabled ETC2/ASTC, and removed invalid non-Gradle SDK overrides.
- Added CI publication and independent retrieval validation for the debug APK, source ZIP, test logs, and build report.

### Verification

- GDScript analyzer: 27 files, 0 errors, 0 warnings/other.
- Source check: PASS, 69 resource references and 6 WAV files.
- Android configuration check: PASS; this is static configuration validation only.
- Godot unit suite: 51 passed, 0 failed.
- Gameplay smoke suite: 43 checks, 0 failures, with clean shutdown.
- Headless main-scene startup: exit code 0 without reported script/resource errors.
- GitHub Actions exported a real `app-debug.apk`; archive, package ID, SDK 24/36, arm64-v8a, and debug-signature checks passed.
- The published APK was downloaded again and matched the export byte-for-byte; the retrieved copy also passed validation.
- Rendered visuals, FPS, device installation/launch, and release signing remain **NOT TESTED**. No release APK/AAB was produced because release credentials are not configured.
