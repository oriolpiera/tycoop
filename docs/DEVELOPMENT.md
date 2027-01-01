# Development Guide

## Verified environment

- Godot: `4.8.stable.official.6b1d9928d` at `/home/oriol/.local/bin/godot`.
- Android SDK: `/home/oriol/Android/Sdk` with `platforms/android-36`, `build-tools/36.1.0` and `platform-tools` (`adb`).
- JDK: OpenJDK `21.0.13.1` at `/usr/lib/jvm/java-1.21.0-openjdk-amd64` (configured in Godot editor settings).
- Godot export templates: `4.8.stable/android_release.apk` is installed. `android_debug.apk` is **not** installed.
- Debug keystore exists at `/home/oriol/.local/share/godot/keystores/debug.keystore`.
- No physical Android device was verified.

## Project layout

```text
res://
  project.godot                       Godot project configuration
  export_presets.cfg                  Android export preset (includes data/*.json)
  data/
    economy.json                      Versioned resources, buildings and starting state
    governance.json                   Policies, approaches, proposals, events and indicators config
    research.json                     Research categories, technologies, costs and unlocks
    services.json                     Public service definitions (healthcare/education/culture/mobility)
    ecology.json                      Ecological metrics, regeneration and building impacts
    federation.json                   Member communities, specialization, governance and shared projects
  scenes/settlement/
    settlement_screen.tscn            Single settlement screen (main scene)
  scripts/
    app/game_session.gd               Player actions and session facade
    domain/economy/
      game_data.gd                    Economy + governance JSON loader/validator
      resource_definition.gd
      building_definition.gd
      game_state.gd                   Authoritative stocks, buildings and governance state
      economy_simulator.gd            Rates, costs, planning and delta-time advancement
    domain/governance/
      governance_data.gd              Governance content parser/validator
      governance_simulator.gd         Modifiers, indicators and event triggers
    domain/research/
      research_data.gd                Research tree parser/validator (acyclic)
      research_simulator.gd           Research modifiers and prerequisite checks
    domain/services/
      service_data.gd                 Public service definitions parser/validator
      service_simulator.gd            Service coverage and status report
    domain/ecology/
      ecology_data.gd                 Ecology metrics/impacts parser/validator
      ecology_simulator.gd            Regeneration, impacts and ecology report
    domain/federation/
      federation_data.gd              Communities/governance/projects parser/validator
      federation_simulator.gd         Partner simulation, transfers/report support and project modifiers
    infrastructure/persistence/
      save_manager.gd                 Versioned validated local save/load with .bak recovery
    infrastructure/time/
      time_service.gd                 Unix time source for offline progression
    infrastructure/settings/
      settings_store.gd               Local accessibility/feedback settings
    ui/settlement_screen.gd           Presentation only; sends actions to GameSession
  tests/
    run_tests.gd                      Headless test runner
    test_case.gd                      Minimal assertion base class
    test_*.gd                         Test files grouped by feature
  docs/                               Design, architecture and delivery documents
```

Only folders with a current purpose are created.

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

Saves are written to `user://savegame.json` (on Linux typically under `~/.local/share/godot/app_userdata/LA COMUNA/`). The current save schema is version 13; version 1–12 saves are migrated on load (new resources/ecology/federation default to starting values, community spirit and claimed goals default to 0/empty, in-progress constructions, harvest baskets, building placements and unlocked plots default empty, governance/approach/research state defaults empty; legacy stock validation requires their original resource sets). A valid previous save is rotated to `savegame.json.bak` and used for recovery if the main save is missing or invalid.

## Federation rules (M12)

- Member communities keep independent stocks (capacity 100) and production/consumption; one community's missing inputs pause only that community.
- Transfers are explicit commands with amount/resource/community/capacity validation; no automatic extraction or pooling.
- Shared projects are one-time, validated for prerequisites/costs; project modifiers merge into the shared governance modifier pipeline.
- Save schema v9 stores community stocks and completed project IDs with validation and legacy defaults.

## Simulation rules (M2)

- Simulation advances in fixed 0.1-second steps using an accumulator in `GameState`, so results are independent of render FPS and call step size.
- Workforce is derived from population using `workforce_ratio` in `data/economy.json` (currently 1.0).
- Production buildings have `worker_capacity_per_level` worker slots per level and produce proportionally to assigned workers divided by total slots; unstaffed buildings produce nothing.
- Food consumption is `population * food_consumption_per_person` per second and clamps food stock at zero.
- Population grows by one every `growth_interval_seconds` when population is below housing capacity, food stock is positive and net food rate is non-negative; progress resets when growth is blocked.

## Run tests

```bash
godot --headless --path . -s res://tests/run_tests.gd
```

The test approach is a lightweight project-native GDScript harness stored in `tests/`. Test files are named `test_*.gd` and extend `res://tests/test_case.gd`; methods starting with `test_` are discovered and executed by the runner. No external test dependency is required. Reassess GUT only if later UI or scene-level fixtures justify it.

## Economy data

All resource and building definitions, storage capacities, costs, growth factors, inputs, outputs, starting stocks, starting buildings, population rules, wellbeing configuration and offline cap live in `data/economy.json` (`version: 10`). Governance content lives in `data/governance.json` (`version: 3`). Research content lives in `data/research.json` (`version: 3`). Public service definitions live in `data/services.json` (`version: 1`). Ecology metrics/regeneration/impacts live in `data/ecology.json` (`version: 1`). The loader validates IDs, references and numeric ranges across all files. Do not scatter balance values into UI scripts. The Android export preset includes `data/*.json` explicitly.

## Ecology rules (M11)

- Metrics: forest_health, soil_health, air_quality, biodiversity (0–1); natural regeneration per second plus staffed building impacts scaled by building level × staffing factor, clamped 0–1.
- Materials extraction/industry degrade metrics; unstaffed damaging buildings cause no impact; restorative/renewable buildings (recycling centre, solar array, community transport) improve metrics while staffed.
- EcologySimulator advances every simulation step including offline; report gives percent/status (healthy ≥0.7, strained ≥0.4, critical <0.4) and overall ecosystem health.
- Save schema v8 stores ecology; v1–v7 default to starting values; v8 validates all metrics numeric in [0,1].

## Automation and working time (M10)

- Research category `automation` has Advanced machinery (production ×1.04) and Automation (unlocks Automated workshop).
- Automated workshop has 0 worker slots; it consumes 0.08 energy/s and outputs tools/construction materials (scaled by level and input availability).
- `work_time` policy in governance data selects how saved time is used: standard, more leisure (production down/time autonomy up), care/community (service capacity up), culture/learning (service/time mix), more production (production up/time autonomy and participation down).
- Modifiers `service_capacity_multiplier` and `leisure_bonus` flow through the shared pipeline; ServiceSimulator applies service capacity multiplier; quality-of-life dimensions include Time autonomy (base 0.25 + leisure_bonus clamped).

## Public services (M9)

- Building definitions may set `service_type` and `service_capacity_per_level`; service definitions live in `data/services.json`.
- Service capacity = building level × capacity/level × staffing factor (assigned workers / worker slots; unstaffed = 0).
- Coverage = clamp(capacity / population, 0, 1); status covered (≥99.9%), partial (>0), unmet (0).
- Quality-of-life report combines wellbeing score/level with six dimensions: food, housing, healthcare, education, culture, mobility; `get_wellbeing_report()` includes `service_needs`.
- Service coverage derives from saved building levels/assignments/population, so save schema stays v7.

## Research rules (M8)

- Knowledge resource is produced by worker-staffed Learning centre (0.06/s) and unlocked Community library (0.11/s); storage cap 200 (+50 per Storehouse level).
- Technologies are one-time research paid immediately from stored resources; prerequisites must be researched first; research graph is validated acyclic.
- Active research modifiers merge into the same modifier pipeline as governance (multiplicative production/food/storage; additive participation/coordination) and show in active effects.
- Buildings may declare `required_technology`; build/upgrade rejects locked buildings until the technology is researched; locked buildings remain visible with requirement text.
- Save schema v7 stores `researched` bool map; unknown IDs ignored, non-boolean rejected; v1–v6 migrations default empty.

## Governance rules (M6/M7)

- Assembly hall (`assembly_hall`) unlocks policies, approaches, proposals and events; hall level contributes to participation/coordination indicators.
- Active modifiers aggregate from selected policy options, adopted approaches and resolved proposal/event choices: production/food-consumption/storage multipliers multiply; participation/coordination bonuses add.
- Indicators: participation = base + hall_level × per_hall + bonuses; coordination = base + hall_level × per_hall − max(0, population − free_population) × per_person_penalty − max(0, active_approaches − 1) × approach_overhead_per_extra + bonuses, clamped 0–1.
- Approaches are composable and adoptable/withdrawable after Assembly hall unlock; each has explicit trade-offs; combining beyond one adds coordination overhead (currently 0.05 each).
- Proposals/events resolve once, validate hall level and affordability, deduct costs, apply effects/modifiers and are persisted in save schema v6. Event triggers use deterministic conditions from governance data (no random farming).

## Production chains and storage (M5)

- Building definitions may have `inputs` and `outputs` maps; per-step simulation calculates staffing, global input availability ratios and output storage headroom.
- Input shortages scale consuming buildings proportionally; missing inputs stop production; recovering inputs resumes on the next step.
- Output storage full reduces/stops production without consuming inputs; resource stocks clamp to `storage_capacity` plus any `storage_capacity_per_level` building bonuses.
- `EconomySimulator.get_building_status` returns `state` (`producing`/`reduced`/`stopped`/`passive`/`unbuilt`) and human-readable `reasons` shown in the settlement UI.
- Workshop consumes wood, stone and energy to produce tools and construction materials; Storehouse raises storage caps for all resources and is the sink for tools/construction materials.

## Offline progression and persistence (M4)

- Save schema v3 stores `last_saved_unix_time`; invalid timestamps are rejected, v1/v2 saves migrate without offline timestamp.
- On load/resume, elapsed = `now - last_saved_unix_time`, clamped to `[0, offline_progression.cap_seconds]` and applied deterministically (1.0s coarse steps plus 0.1s remainder); negative/zero/non-finite elapsed applies nothing.
- After applying, the updated timestamp is saved immediately so offline progress is never applied twice.
- `GameSession.save_to_file(path, now_unix)` and `load_from_file(path, now_unix)` accept explicit timestamps for deterministic tests; UI uses `TimeService.now_unix()` by default.
- `SaveManager.save_to_file` writes temp, rotates valid existing save to `.bak`, replaces main, and restores on failure; `load_from_file` falls back to `.bak` if main is invalid/missing. UI startup also attempts load when only `.bak` exists.
- Save failures are exposed via `GameSession.last_save_failed`; the settlement screen shows a persistent warning until a save succeeds.

## Wellbeing rules (M3)

- Wellbeing is derived from state and not stored in saves.
- Food security = `0.5 * clamp(stock / (consumption * food_cover_target_seconds), 0, 1) + 0.5 * (net_food >= 0 ? 1 : 0)`.
- Housing access = `1.0` when capacity covers population, otherwise `clamp(capacity / population, 0, 1)`.
- Score = weighted average of factors × 100 using `food_weight` and `housing_weight` from data.
- Levels use ordered thresholds from data (`thriving_threshold`, `stable_threshold`, `strained_threshold`).
- Warnings are derived and include cause/hint; shortages are recoverable (no deaths in M3).

## Android export

The project includes an Android preset (`Android`, package `com.oriolpiera.lacomuna`, arm64-v8a, portrait).

Requirements:
1. Install the matching Godot `4.8.stable` export templates, including `android_debug.apk` for debug builds and `android_release.apk` for release builds.
2. Configure `export/android/android_sdk_path` and `export/android/java_sdk_path` in Godot editor settings.
3. Configure a release keystore before producing a signed release APK.

Commands once the required template and signing configuration exist:

```bash
mkdir -p build/android
godot --headless --path . --export-debug "Android" build/android/lacomuna.apk
godot --headless --path . --export-release "Android" build/android/lacomuna.apk
```

Current limitation: Android export has not been verified end-to-end. The installed templates contain only `android_release.apk`; no debug template or release keystore is configured yet.

## Engineering rules

- Keep domain simulation separate from scene nodes and presentation.
- Drive simulation from explicit elapsed time, never render FPS or frame count.
- Keep economic values in data definitions, not scattered UI scripts.
- Never claim a feature is implemented until it is tested.
- Update `NEXT_STEPS.md` and `docs/DECISIONS.md` after each delivery.
