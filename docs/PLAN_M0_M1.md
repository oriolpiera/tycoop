# Implementation Plan — M0 and M1 (Completed)

Status: M0 and M1 delivered. The M1 scope questions were resolved in favor of the `ROADMAP.md` split, with a simple initial energy building added to close the resource gap.

## Discovery summary

- `/home/oriol/src/tycoop` was created as a new project folder and populated with the supplied design documentation.
- No prior code, scenes, assets or tests existed.
- Installed engine: Godot `4.8.stable.official.6b1d9928d`.
- Android tooling is present (SDK at `/home/oriol/Android/Sdk`, platform android-36, build-tools 36.1.0, `adb`, JDK 21), but only the `4.8.stable/android_release.apk` template is installed. No debug template or release keystore is configured, so Android export is documented but not yet verified end-to-end.
- No test framework is installed; a project-native GDScript test harness was selected to avoid an external dependency.

## M0 — Completed baseline

- `project.godot` configured for Godot 4.8, GL Compatibility and a provisional 1080x1920 portrait viewport.
- Minimal main scene that opens and runs (later replaced by the M1 settlement screen).
- Android export preset and documented export requirements.
- Headless test harness and smoke tests.
- `docs/DEVELOPMENT.md` and architecture decisions recorded.

Known M0 limitations carried forward: Android APK export is still unverified end-to-end.

## M1 — Implemented economic loop

Delivered:
- **Domain** (`scripts/domain/economy/`): validated JSON loader, definitions, authoritative `GameState`, deterministic delta-time simulation, cost growth and housing capacity.
- **Data** (`data/economy.json`): four resources (food, wood, stone, energy) and five buildings (Community garden, Forestry, Quarry, Community energy, Housing), starting stocks and starting garden in versioned JSON.
- **Application** (`scripts/app/game_session.gd`): build/upgrade commands, cost/missing calculations, session save/load.
- **Persistence** (`scripts/infrastructure/persistence/save_manager.gd`): schema version 1, validation, temp-file write and replace.
- **Presentation** (`scenes/settlement/settlement_screen.tscn`, `scripts/ui/settlement_screen.gd`): portrait settlement screen with resource cards, rates per minute, housing capacity, building cards, build/upgrade buttons, costs, missing-resource feedback and save controls.
- **Tests**: 17 automated tests covering definitions, initial state, build/upgrade costs, rejection paths, energy/housing, FPS-independent advancement, save/load round trip, corrupt/invalid saves and smoke checks.

Verification run:
- `godot --headless --path . -s res://tests/run_tests.gd` → 17 tests, 0 failures.
- `godot --headless --path . --quit-after 2` → exits 0, settlement scene loads.
- Headless UI interaction check → UI builds, build action updates state/button and save writes `user://savegame.json`.

M1 limitations:
- No workers/population/wellbeing/offline progression yet (M2/M3/M4).
- No storage limits or production-chain inputs (M5); Workshop deferred to M5.
- Assembly hall/governance deferred to M6.
- Placeholder art and no audio.
- Android export still unverified end-to-end.

## Resolved decisions

1. **M1 scope:** followed `ROADMAP.md`; workers/population/wellbeing and offline progression deferred.
2. **Building roster:** five buildings in M1; Workshop deferred to M5, Assembly hall to M6 (D-009).
3. **Energy gap:** added data-driven `Community energy` building (D-010).
4. **Data format:** JSON for M1 definitions (D-011).
5. **Placeholder values:** starting stocks, costs, growth factor 1.6, outputs and housing capacity are provisional and data-driven.
6. **Orientation:** portrait 1080x1920 remains provisional pending device visual testing.
