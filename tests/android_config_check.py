#!/usr/bin/env python3
"""Validate the credential-free Android export configuration."""
from configparser import ConfigParser
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]
errors: list[str] = []
parser = ConfigParser(interpolation=None)
parser.optionxform = str
try:
    with (ROOT / "export_presets.cfg").open() as stream:
        parser.read_file(stream)
except Exception as exc:
    print(f"export_presets.cfg: {exc}")
    sys.exit(1)

if not parser.has_section("preset.0") or not parser.has_section("preset.0.options"):
    errors.append("missing Android preset sections")
else:
    preset = parser["preset.0"]
    options = parser["preset.0.options"]
    expected = {
        "package/unique_name": "com.overdrive.driftdistrict",
        # Godot 4.8-stable Android SDK defaults are min 24 / target 36.
        # Empty overrides are valid only with the standard APK template export.
        "gradle_build/use_gradle_build": "false",
        "gradle_build/min_sdk": "",
        "gradle_build/target_sdk": "",
        "architectures/arm64-v8a": "true",
        "architectures/armeabi-v7a": "false",
        "architectures/x86": "false",
        "architectures/x86_64": "false",
        "permissions/internet": "false",
        "permissions/access_network_state": "false",
        "package/signed": "true",
    }
    def clean(value: str) -> str:
        return value.strip().strip('"')

    for key, value in expected.items():
        actual = clean(options.get(key, ""))
        if actual != value:
            errors.append(f"{key}: expected {value!r}, got {actual!r}")
    for key in ("keystore/debug", "keystore/debug_user", "keystore/debug_password",
                "keystore/release", "keystore/release_user", "keystore/release_password"):
        if clean(options.get(key, "")) != "":
            errors.append(f"credential field is not empty: {key}")
    if not clean(preset.get("export_path", "")).endswith("OVERDRIVE-DRIFT-DISTRICT-debug.apk"):
        errors.append("debug APK output path is incorrect")
    if "assets/audio/*.wav" not in clean(preset.get("include_filter", "")):
        errors.append("raw WAV assets are not included for direct loading")

project = (ROOT / "project.godot").read_text()
for setting in ("window/handheld/orientation=0", 'renderer/rendering_method="gl_compatibility"',
                'renderer/rendering_method.mobile="gl_compatibility"',
                "textures/vram_compression/import_etc2_astc=true"):
    if setting not in project:
        errors.append(f"missing project setting: {setting}")

if errors:
    print("\n".join(errors))
    sys.exit(1)
print("Android configuration PASS: package, landscape, arm64, Godot 4.8 SDK defaults 24/36, ETC2/ASTC, offline permissions, WAVs, empty credentials")
