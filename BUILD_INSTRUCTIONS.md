# Build instructions

## Target

- Engine: Godot **4.8-stable** standard editor, GDScript build
- Renderer: Compatibility / OpenGL ES for broad mobile support
- Android package ID: `com.overdrive.driftdistrict`
- Application: `OVERDRIVE: DRIFT DISTRICT`, version `1.0.0`
- Orientation: landscape
- ABI: `arm64-v8a`
- Android minimum/target SDK: 24/36

## Prerequisites

Install on the build machine:

1. A standard Godot 4.8 **editor** binary (not a template-only runtime binary).
2. Export templates matching that exact Godot version and architecture.
3. OpenJDK 17 and an Android SDK with the platform/build-tools needed by Godot 4.8. Configure **Editor Settings → Export → Android** with the SDK and JDK paths.
4. For a debug APK, a local debug keystore configured in Godot or supplied through Godot's Android debug-keystore environment settings. No signing password or private key is included in this repository. A release build requires separately supplied release credentials.

The checked-in `export_presets.cfg` contains the `Android Debug` preset. If the editor does not recognize a hand-written preset, create it once through **Project → Export → Android**, retaining the package ID, landscape orientation, arm64-v8a, and SDK settings above. Do not commit a keystore, `.jks`, password, or other credential.

## Import and test

Run from the project root with the standard editor on `PATH`:

```bash
godot --headless --path . --import
godot --headless --path . --script res://tests/test_runner.gd
godot --headless --path . --script res://tests/gameplay_smoke.gd
python3 tests/source_check.py
python3 tests/android_config_check.py
```

The static analyzer used during development can be run with the external tool at `/tmp/race-tools/analyze.mjs` in this sandbox:

```bash
node /tmp/race-tools/analyze.mjs
```

Inspect logs for `SCRIPT ERROR`, `ERROR:`, missing resources, and leak warnings. Godot can return zero after runtime errors, so an exit code alone is not sufficient.

For the exact locally built test binary used in this sandbox, the equivalent commands are:

```bash
GODOT=/tmp/race-tools/godot-source/godot-4.8-stable/bin/godot.linuxbsd.template_release.x86_64
"$GODOT" --headless --path /home/user/race --script res://tests/test_runner.gd
"$GODOT" --headless --path /home/user/race --script res://tests/gameplay_smoke.gd
```

That template binary is suitable for the headless tests above, but **not** for `--export-debug`.

## Debug APK

With the editor, templates, Android SDK, JDK, and debug-signing setup installed:

```bash
mkdir -p build/android
godot --headless --path . --export-debug "Android Debug" \
  build/android/OVERDRIVE-DRIFT-DISTRICT-debug.apk \
  > build/android/build.log 2>&1
```

The helper can be used with `GODOT_BIN=/path/to/godot` and the three existing local `GODOT_ANDROID_KEYSTORE_DEBUG_PATH`, `GODOT_ANDROID_KEYSTORE_DEBUG_USER`, and `GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD` environment values. It deliberately does **not** generate credentials or write passwords to disk. The helper has been shell-syntax-checked only, not engine-export validated here. Inspect the log and confirm that the APK exists before installing it.

Verify the artifact with available Android tools, for example:

```bash
aapt dump badging build/android/OVERDRIVE-DRIFT-DISTRICT-debug.apk
apkanalyzer manifest print build/android/OVERDRIVE-DRIFT-DISTRICT-debug.apk
adb install -r build/android/OVERDRIVE-DRIFT-DISTRICT-debug.apk
```

Use the tools appropriate to the installed SDK. A debug APK is not a Play Store-signed release. Device installation and launch must be tested separately; no device test has been performed in this sandbox.

## Current sandbox limitation and reproducibility

No APK has been generated or verified. The official Godot binary and Android SDK download attempts were blocked by the sandbox's outbound host policy. A standard-editor source build was also attempted with `-j1` and reduced modules, but the compiler was killed while building `editor/translations/doc_translations.gen.cpp` under the memory limit. The template-only binary cannot perform an editor export.

Therefore the precise blockers are: **standard Godot editor/export templates + Android SDK + JDK + local debug signing setup**, in an environment without the sandbox memory/download restrictions. Exact attempted commands and results are recorded in `TEST_REPORT.md` and `PROJECT_STATUS.md`.
