# Development Guide

## Verified environment (M0)

- Godot: `4.8.stable.official.6b1d9928d` at `/home/oriol/.local/bin/godot`.
- Android SDK: `/home/oriol/Android/Sdk` with `platforms/android-36`, `build-tools/36.1.0` and `platform-tools` (`adb`).
- JDK: OpenJDK `21.0.13.1` at `/usr/lib/jvm/java-1.21.0-openjdk-amd64` (configured in Godot editor settings).
- Godot export templates: `4.8.stable/android_release.apk` is installed. `android_debug.apk` is **not** installed.
- Debug keystore exists at `/home/oriol/.local/share/godot/keystores/debug.keystore`.
- No physical Android device was verified during M0.

## Project layout

```text
res://
  project.godot            Godot project configuration
  export_presets.cfg       Android export preset
  scenes/main/main.tscn    Minimal M0 scene
  tests/
    run_tests.gd           Headless test runner
    test_case.gd           Minimal assertion base class
    test_*.gd              Test files grouped by feature
  docs/                    Design, architecture and delivery documents
```

Only folders with a current purpose are created. Domain, data, persistence and UI folders will be added when M1 introduces them.

## Run the project

```bash
godot --path .
```

Open the editor:

```bash
godot --path . --editor
```

Headless smoke check (loads the main scene and quits):

```bash
godot --headless --path . --quit-after 2
```

## Run tests

```bash
godot --headless --path . -s res://tests/run_tests.gd
```

The M0 test approach is a lightweight project-native GDScript harness stored in `tests/`. Test files are named `test_*.gd` and extend `res://tests/test_case.gd`; methods starting with `test_` are discovered and executed by the runner. No external test dependency is required. Reassess GUT only if later UI or scene-level fixtures justify it.

## Android export

The project includes an Android preset (`Android`, package `com.oriolpiera.lacomuna`, arm64-v8a, portrait).

Requirements:
1. Install the matching Godot `4.8.stable` export templates, including `android_debug.apk` for debug builds and `android_release.apk` for release builds.
2. Configure `export/android/android_sdk_path` and `export/android/java_sdk_path` in Godot editor settings.
3. Configure a release keystore before producing a signed release APK.

Commands (once the required template and signing configuration exist):

```bash
mkdir -p build/android
godot --headless --path . --export-debug "Android" build/android/lacomuna.apk
godot --headless --path . --export-release "Android" build/android/lacomuna.apk
```

Current limitation: Android export has not been verified end-to-end. The installed templates contain only `android_release.apk`; no debug template or release keystore is configured yet. M0 acceptance only requires the project baseline and documented export requirements.

## Engineering rules

- Keep domain simulation separate from scene nodes and presentation.
- Drive simulation from explicit elapsed time, never render FPS or frame count.
- Keep economic values in data definitions, not scattered UI scripts.
- Never claim a feature is implemented until it is tested.
- Update `NEXT_STEPS.md` and `docs/DECISIONS.md` after each delivery.
