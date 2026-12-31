# PROJECT STATUS — OVERDRIVE: DRIFT DISTRICT

Status date: 2026-12-30 (UTC)
Branch: `arena/cf15e001-race`
Target: Godot **4.8-stable**, GDScript, Compatibility renderer
Android package: `com.overdrive.driftdistrict`

## Acceptance summary

- [x] Original offline Godot project implemented with menus, garage, circuit selection, driving, drifting, HUD, touch controls, audio, effects, saves, and performance profiles.
- [x] GDScript static analysis: **27 files, 0 errors, 0 warnings/other**.
- [x] Source/resource checks: **PASS — 69 references, 6 WAV files, required files present**.
- [x] Android configuration checks: **PASS — package, landscape, arm64-v8a, Godot 4.8 SDK defaults 24/36, ETC2/ASTC, offline permissions, WAV inclusion, empty credentials**.
- [x] Godot unit suite: **51 passed, 0 failed**.
- [x] Godot gameplay/world smoke suite: **43 checks, 0 failures**, with clean shutdown.
- [x] Headless main-scene startup: exit code 0 with no reported script/resource errors.
- [x] Android debug export: **real `app-debug.apk` produced by GitHub Actions** and uploaded.
- [x] APK validation: archive integrity, package ID, SDK 24/36, arm64-v8a, and debug signature checks passed.
- [x] Published download retrieval: the workflow downloaded the release asset again, compared it byte-for-byte with the export, and repeated validation successfully.
- [!] Rendered gameplay, visual quality, touch behavior on a device, FPS/memory/thermal measurements, installation, and physical-device launch: **NOT TESTED**.
- [!] Signed release APK/AAB: **not attempted**; no release-signing credentials are configured or invented.

No rendered, device, benchmark, installation, or release-signing success is implied by the headless checks or APK archive validation.

## Downloads

The public prerelease contains the current debug APK, source ZIP, test logs, and build report:

- [Release page](https://github.com/quixoratech/race/releases/tag/android-debug-artifacts)
- [app-debug.apk](https://github.com/quixoratech/race/releases/download/android-debug-artifacts/app-debug.apk)
- [source.zip](https://github.com/quixoratech/race/releases/download/android-debug-artifacts/source.zip)
- [test-logs.zip](https://github.com/quixoratech/race/releases/download/android-debug-artifacts/test-logs.zip)
- [build-report.txt](https://github.com/quixoratech/race/releases/download/android-debug-artifacts/build-report.txt)

The build report contains the exact source commit, workflow run, APK byte count, SHA-256, test summaries, and validation results for the latest build.

## Phase checklist

| Phase | Implementation | Verification / remaining acceptance |
| --- | --- | --- |
| 1 — Foundation | Complete | Headless startup and resource checks pass in CI |
| 2 — Scene architecture | Complete | Main/menu/race transitions exercised by gameplay smoke |
| 3 — Vehicle and drift physics | Complete | 51 unit checks and 43 smoke checks; floor-impact regression covered |
| 4 — Mobile UI and controls | Source complete | Headless state/layout checks pass; physical touch/safe-area acceptance pending |
| 5 — Original vehicle art | Source complete | Procedural models built; rendered visual inspection pending |
| 6 — Circuit and environment | Source complete | Track assembly exercised; rendered visual inspection pending |
| 7 — Effects and camera | Source complete | Preset/effect state checks pass; rendered effects/FPS pending |
| 8 — Scoring, audio, garage | Source complete | Scoring, audio assets, selection, and settings exercised headlessly |
| 9 — Save and reliability | Source complete | Save round-trip and malformed-JSON recovery pass |
| 10 — Performance profiles | Source complete | Five presets and Auto mode checked; no device performance claim |
| 11 — QA | Headless checks pass | Rendered/device/manual QA remains open |
| 12 — Android Debug APK | **Built and validated in CI** | Install/launch on a device remains pending |
| 13 — Release audit | Not started | Requires separately supplied valid signing credentials |

## Toolchain and build location

The canonical build is GitHub Actions workflow `.github/workflows/anki-apk-build.yml`. It uses the official Godot 4.8-stable editor and matching Android export templates, JDK 17, Android SDK platform/build-tools, and a disposable CI-only debug signing identity. The standard APK template uses Godot 4.8's verified defaults of minimum SDK 24 and target SDK 36; ETC2/ASTC import is enabled.

Earlier local editor/template compilation attempts were memory-killed, and the sandbox could not follow GitHub artifact redirects. Those attempts are historical; the successful cloud build is the current evidence. Local rendering, device installation, and FPS measurement were not available.

## Companion skills

Project-scoped skill installation and audit artifacts are retained in `SKILLS_AUDIT.md`, `SKILLS_INSTALL_REPORT.md`, and `SKILL_USAGE_MAP.md`. Native Claude Code activation is not claimed in Arena.ai Agent Mode.
