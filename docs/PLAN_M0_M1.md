# Implementation Plan — M0 and M1

## Discovery summary

- `/home/oriol/src/tycoop` was created as a new project folder and populated with the supplied design documentation.
- No prior code, scenes, assets or tests existed. There were no existing constraints to preserve.
- Installed engine: Godot `4.8.stable.official.6b1d9928d`.
- Android tooling is present (SDK at `/home/oriol/Android/Sdk`, platform android-36, build-tools 36.1.0, `adb`, JDK 21), but only the `4.8.stable/android_release.apk` template is installed. No debug template or release keystore is configured, so Android export is documented but not yet verified end-to-end.
- No test framework is installed. A project-native GDScript test harness was selected for M0 to avoid an external dependency.

## M0 — Completed baseline

Implemented:
- `project.godot` configured for Godot 4.8, GL Compatibility and a provisional 1080x1920 portrait viewport with `canvas_items` stretch and `expand` aspect.
- Minimal main scene `scenes/main/main.tscn` that opens and runs.
- Android export preset `export_presets.cfg` (unverified end-to-end, see limitations).
- Headless test harness and smoke tests in `tests/`.
- `docs/DEVELOPMENT.md` with run, test and export instructions.
- Architecture decisions recorded in `docs/DECISIONS.md`.

Verification:
- `godot --headless --path . -s res://tests/run_tests.gd` → 2 tests, 0 failures.
- `godot --headless --path . --quit-after 2` → exits 0, main scene loads.

Known limitations:
- Android APK export not verified (missing debug template and release keystore; no device test).
- No game simulation yet; only the M0 baseline scene exists.

## M1 — Proposed implementation plan (not implemented)

The M1 scope must be confirmed before coding because the documents conflict. Once resolved, implement the smallest complete vertical slice:

1. **Domain layer** (`scripts/domain/`): pure GDScript classes with an authoritative `GameState`; no scene-node dependencies.
2. **Content data** (`data/`): stable IDs for resources and buildings; all costs, rates and capacity values in data assets, not UI code. Choose Resources or JSON as a recorded decision.
3. **Simulation**: aggregate update driven by explicit elapsed seconds (`advance(delta_seconds)`), not frames; resource stocks clamped to capacity; deterministic results; include a fixed-step or aggregate boundary for M1.
4. **Application layer**: commands for build, upgrade and save/load; UI reads snapshots and sends commands without mutating economic state directly.
5. **Presentation** (`scenes/settlement/`): portrait settlement screen with resource stocks/rates, build/upgrade actions, costs, reasons when actions are unavailable.
6. **Persistence**: versioned local save with validation; write-to-temp-then-replace where supported; save/load round-trip tests.
7. **Tests**: resource arithmetic, production rates, build/upgrade cost deduction, save/load round trip, deterministic simulation independent of FPS. Add offline time tests only if offline progression is included in M1.
8. **Validation**: run headless tests, run project, update `NEXT_STEPS.md` and `docs/DECISIONS.md`.

Proposed M1 acceptance:
- Player can build and upgrade at least the agreed M1 buildings.
- Production rates update correctly and are displayed.
- Costs are deducted correctly and invalid actions are rejected without mutating state.
- Save/load round trip preserves state.
- Simulation is independent of render FPS and deterministic.
- Automated tests cover the simulation rules above.

## Decisions to resolve before coding M1

1. **M1 scope conflict.** `NEXT_STEPS.md` includes worker assignment, population/housing capacity, basic wellbeing and offline progression in M1. `ROADMAP.md` places worker assignment and population in M2, wellbeing in M3, and offline progression in M4. Proposed resolution: keep M1 as the economic loop from `ROADMAP.md` (production, buildings, build/upgrade, basic save/load) and defer labour/population/wellbeing/offline progression to M2/M3/M4. Confirm before coding.
2. **Building roster conflict.** `GAME_DESIGN.md` lists six initial buildings (garden, forestry, quarry, workshop, housing, assembly hall), but also says the workshop may be deferred after the basic loop, and `ROADMAP.md` places governance/assembly in M6. Proposed M1 roster: garden, forestry, quarry, housing plus the minimum needed for energy; defer workshop and assembly hall unless required now.
3. **Energy production gap.** Food, wood, stone and energy are required initial resources, but none of the six listed buildings produces energy. Need an explicit source (e.g. an initial energy building or a starting stock/rate rule). Proposed default: add a simple data-driven energy building defined in M1 data, or confirm energy as a starting stock with no M1 producer.
4. **Data format.** Godot Resources vs JSON for M1 definitions. Recommendation: start with JSON for simple external balancing and headless tests unless editor-authored resources are preferred.
5. **Provisional baseline values.** Starting stocks, starting population/capacity, production/consumption rates and optional offline cap need placeholder values for M1; they will remain data-driven and subject to balancing later.
6. **Orientation.** Portrait 1080x1920 is provisionally configured, matching `UX_UI.md`; confirm after a device/editor visual check.
