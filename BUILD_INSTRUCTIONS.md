# Build instructions

## Target

- Engine: Godot **4.8-stable** standard editor, GDScript build
- Renderer: Compatibility / OpenGL ES for broad mobile support
- Android package ID: `com.overdrive.driftdistrict`
- Application: `OVERDRIVE: DRIFT DISTRICT`, version `1.0.0`
- Orientation: landscape
- ABI: `arm64-v8a`
- Android minimum/target SDK: **24/36** (Godot 4.8-stable template defaults)
- Texture import: **ETC2/ASTC enabled**

## Prerequisites

Install on the build machine:

1. A standard Godot 4.8 **editor** binary (not a template-only runtime binary).
2. Export templates matching that exact Godot version and architecture.
3. OpenJDK 17 and an Android SDK with the platform/build-tools needed by Godot 4.8. Configure **Editor Settings → Export → Android** with the SDK and JDK paths.
4. For a local debug APK, an existing debug keystore configured in Godot or supplied through Godot's Android debug-keystore environment settings. No private key or password is included in this repository. A release build requires separately supplied, valid release credentials.

The checked-in `export_presets.cfg` contains the `Android Debug` preset. Its min/target SDK fields are intentionally empty so the standard APK template uses Godot 4.8's verified defaults; custom SDK overrides require **Use Gradle Build**. Do not commit a keystore, `.jks`, password, or other credential.

## Import and test

Run from the project root with the standard editor on `PATH`:

```bash
godot --headless --path . --import
godot --headless --path . --script res://tests/test_runner.gd
godot --headless --path . --script res://tests/gameplay_smoke.gd
python3 tests/source_check.py
python3 tests/android_config_check.py
```

The CI workflow additionally runs the native GDScript analyzer and validates Godot logs. Inspect logs for `SCRIPT ERROR`, `ERROR:`, missing resources, and leak warnings. Godot can return zero after runtime errors, so an exit code alone is not sufficient.

## Debug APK

With the editor, templates, Android SDK, JDK, and existing debug-signing setup installed:

```bash
mkdir -p build/android
godot --headless --path . --export-debug "Android Debug" \
  build/android/OVERDRIVE-DRIFT-DISTRICT-debug.apk \
  > build/android/build.log 2>&1
```

Alternatively, `tools/build_android.sh` accepts `GODOT_BIN=/path/to/godot` and these three existing local environment values:

- `GODOT_ANDROID_KEYSTORE_DEBUG_PATH`
- `GODOT_ANDROID_KEYSTORE_DEBUG_USER`
- `GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD`

The helper deliberately does not generate credentials or write passwords to disk. It has been shell-syntax-checked; the canonical engine-export validation is performed by CI. Inspect the log and confirm that the APK exists before installing it.

Verify the artifact with available Android tools:

```bash
aapt dump badging build/android/OVERDRIVE-DRIFT-DISTRICT-debug.apk
apkanalyzer manifest print build/android/OVERDRIVE-DRIFT-DISTRICT-debug.apk
adb install -r build/android/OVERDRIVE-DRIFT-DISTRICT-debug.apk
```

Use the tools appropriate to the installed SDK. A debug APK is not a Play Store-signed release. Device installation and launch must be tested separately.

## Cloud build and downloads

The canonical reproducible pipeline is `.github/workflows/anki-apk-build.yml`. It installs the matching Godot editor/templates, JDK 17, and Android SDK; runs static and gameplay tests before export; exports `app-debug.apk`; validates archive, manifest, ABI, and signature; publishes the artifacts to the `android-debug-artifacts` prerelease; downloads the published APK again; and validates that retrieved copy.

- [Release page](https://github.com/quixoratech/race/releases/tag/android-debug-artifacts)
- [app-debug.apk](https://github.com/quixoratech/race/releases/download/android-debug-artifacts/app-debug.apk)
- [source.zip](https://github.com/quixoratech/race/releases/download/android-debug-artifacts/source.zip)
- [test-logs.zip](https://github.com/quixoratech/race/releases/download/android-debug-artifacts/test-logs.zip)
- [build-report.txt](https://github.com/quixoratech/race/releases/download/android-debug-artifacts/build-report.txt)

The CI debug identity is disposable and is not a release credential. Release APK/AAB outputs are only attempted when valid release signing credentials are explicitly configured; none are currently configured.

## Local sandbox limitation

Earlier local editor/template compilation attempts were memory-killed, and the sandbox could not follow GitHub artifact redirects. The successful cloud build is the current evidence. Local rendering, device installation, and FPS measurement were not available; see `TEST_REPORT.md` for the exact limitations.
