# NEXT_STEPS — LA COMUNA

## Project status
- Overall status: M1 implemented; M2 next.
- Last completed milestone: M1 — First playable economic loop.
- Current implementation status: Runnable Godot 4.8 settlement screen with production, build/upgrade, local save/load and automated tests.
- Current milestone: M2 — Population and labour (not started).

## What M1 delivered
- Single settlement screen (`scenes/settlement/settlement_screen.tscn`) with resource stocks, rates per minute, housing capacity and building cards.
- Four resources: food, wood, stone and energy.
- Five data-driven buildings: Community garden, Forestry, Quarry, Community energy (added to close the energy gap) and Housing.
- Passive production independent of render FPS using explicit delta-time advancement.
- Build and upgrade actions with data-driven cost growth, cost deduction and missing-resource feedback.
- Versioned local save/load (`schema_version` 1) with validation and temp-file replacement.
- Architecture layers: `scripts/domain/economy/`, `scripts/app/`, `scripts/infrastructure/persistence/`, `scripts/ui/`, `data/economy.json`.
- Documentation updated in `README.md`, `docs/DEVELOPMENT.md`, `docs/PLAN_M0_M1.md` and `docs/DECISIONS.md`.

## Tests performed
- `godot --headless --path . -s res://tests/run_tests.gd` → 17 tests, 0 failures.
  - Data definitions and initial state.
  - Build/upgrade costs, deduction, rejection and production updates.
  - Housing capacity and energy building.
  - FPS/step-size independence and non-positive delta handling.
  - Save/load round trip, corrupt/missing saves, schema validation and invalid values.
  - Project/main-scene smoke checks.
- `godot --headless --path . --quit-after 2` → main scene loads and exits 0.
- Headless UI interaction check: scene builds UI, Forestry build button enables/updates and Save writes the save file.

## Known limitations
- No workers, population, food consumption, growth, wellbeing, events or offline progression yet.
- No resource storage limits or production-chain inputs (M5).
- Workshop deferred to M5; Assembly hall and governance deferred to M6.
- Android export still unverified end-to-end: only `android_release.apk` template is installed (no debug template), no release keystore is configured and no device test was performed.
- Placeholder art; no audio or animations.
- Save file writes replace via remove-then-rename for compatibility; hardening/migrations are part of M4.

## Decisions made for M1
- Scope follows `ROADMAP.md`: workers/population/wellbeing deferred to M2/M3 and offline progression to M4.
- Added the simple `Community energy` building to produce the energy resource (D-010).
- M1 roster trimmed to five buildings; workshop and assembly hall deferred (D-009).
- Economy data lives in JSON (`data/economy.json`) and is included in exports (D-011).
- Save schema version 1 with validation and defensive rejection of invalid saves (D-012).

## Next task — M2: Population and labour
Implement only after reviewing M2 acceptance with the user. Planned features from `ROADMAP.md`:
- Population count and housing capacity.
- Workforce pool.
- Worker assignment to buildings.
- Production affected by assigned workers.
- Basic food consumption.
- Basic growth conditions.

Acceptance:
- Workers cannot be assigned twice.
- Unassigned workforce is visible.
- Food demand scales with population.
- Housing capacity constrains growth.
- Automated tests cover labour allocation, food demand and growth conditions; simulation remains FPS-independent.
- Update documentation, `NEXT_STEPS.md` and `docs/DECISIONS.md`.

Open M2 design questions to resolve before coding:
- Starting population and initial food consumption per person.
- Whether buildings require workers for production or scale from zero to a worker capacity.
- Growth/decline rules and recovery from food shortage.
- Whether existing M1 buildings need worker requirements in data or a separate M2 labour field.
- How worker assignment is exposed on the existing settlement screen.

## Decisions already established
- Product: LA COMUNA, Android-first incremental/idle game.
- Engine direction: Godot 4.x and GDScript; baseline Godot 4.8.stable.
- Initial mode: single-player, offline-capable, local save.
- Product audience: general audience.
- Political approach: mixed influences — Marxist, libertarian communist, cooperative, democratic socialist and ecosocialist.
- These approaches should be combinable principles, not mutually exclusive factions.
- Core success measure: quality of life, not resource accumulation alone.
- Initial prototype should use placeholder art until the gameplay loop is proven.

## Update rule
After every delivery, update this file with:
- Last completed milestone.
- Actual implementation status.
- Tests performed.
- Known bugs and limitations.
- Exact next task and acceptance criteria.
