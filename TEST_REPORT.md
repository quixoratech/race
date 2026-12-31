# Test report

Status date: 2026-12-30 (UTC)
Canonical evidence: [GitHub Actions workflow](https://github.com/quixoratech/race/actions/workflows/anki-apk-build.yml) and the [published build report](https://github.com/quixoratech/race/releases/download/android-debug-artifacts/build-report.txt).

## Verified automated results

The latest cloud workflow runs both jobs successfully: **Static and gameplay regression** followed by **Real Android debug APK**. The published build report contains the exact run ID, source commit, artifact hashes, and summaries.

| Check | Actual result |
| --- | --- |
| GDScript analyzer | **PASS — 27 files, errors=0, warnings=0, other=0** |
| Resource/source check | **PASS — 69 resource references, 6 WAV files, required files present** |
| Android configuration | **PASS — package, landscape, arm64-v8a, Godot 4.8 SDK defaults 24/36, ETC2/ASTC, offline permissions, WAV inclusion, empty credentials** |
| Godot unit suite | **PASS — 51 passed, 0 failed** |
| Gameplay/world smoke suite | **PASS — 43 checks, 0 failures** |
| Main-scene headless startup | **PASS — exit code 0**, no reported script/resource errors |
| Godot import/log validation | **PASS** in the test and APK jobs |

The smoke suite covers cold launch, race assembly, acceleration, steering, handbrake input, drift detection/scoring, grip recovery, floor-contact collision handling, restart, pause/resume, results, garage selection, settings persistence, audio settings, and the alternate touch layout.

## Android debug artifact

| Check | Actual result |
| --- | --- |
| Engine / templates | Godot **4.8-stable** official editor and matching Android export templates |
| Output | `app-debug.apk` |
| Package | `com.overdrive.driftdistrict` |
| SDK / ABI | minimum SDK **24**, target SDK **36**, **arm64-v8a** |
| Archive integrity | **PASS** with `unzip -t` |
| Manifest validation | **PASS** with Android `aapt` |
| Debug signature | **PASS** with Android `apksigner verify` |
| Published retrieval | **PASS** — CI downloaded the release asset, compared it byte-for-byte with the export, and repeated archive/manifest/signature checks |
| Exact size and SHA-256 | See the current [build report](https://github.com/quixoratech/race/releases/download/android-debug-artifacts/build-report.txt) |

Download links:

- [app-debug.apk](https://github.com/quixoratech/race/releases/download/android-debug-artifacts/app-debug.apk)
- [source.zip](https://github.com/quixoratech/race/releases/download/android-debug-artifacts/source.zip)
- [test-logs.zip](https://github.com/quixoratech/race/releases/download/android-debug-artifacts/test-logs.zip)
- [build-report.txt](https://github.com/quixoratech/race/releases/download/android-debug-artifacts/build-report.txt)

## Not tested / not claimed

- Rendered visual appearance, camera composition, water/shoreline appearance, vehicle materials, and effects quality.
- FPS, memory, thermal behavior, and real-device performance; no unmeasured FPS claim is made.
- Physical touch input, safe-area behavior, audio output, installation, and launch on an Android device or emulator.
- Release APK/AAB production and release signing. No release-signing credentials are configured; neither release output was attempted.

Static analysis and headless tests do not constitute visual or device validation.

## Reproduce

Run `.github/workflows/anki-apk-build.yml` on the current branch, or use the local instructions in `BUILD_INSTRUCTIONS.md`. The workflow runs tests before export and fails if the APK, published download, or validation steps fail.

## Historical local attempts

Earlier local editor/template builds were stopped or memory-killed, and the sandbox could not retrieve GitHub artifact redirects. Those attempts produced no usable local APK. They are superseded by the successful GitHub Actions debug export and published-download verification above; they are not presented as current build blockers.
