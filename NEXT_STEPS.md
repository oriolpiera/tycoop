# NEXT_STEPS — LA COMUNA

## Project status
- Overall status: M2 implemented; M3 next.
- Last completed milestone: M2 — Population and labour.
- Current implementation status: Runnable Godot 4.8 settlement screen with production, build/upgrade, population, workforce assignment, food consumption, basic growth, local save/load and automated tests.
- Current milestone: M3 — Needs and wellbeing (not started).

## What M2 delivered
- Population (starts at 4) and housing capacity (starts at 4 from starting Housing level 1).
- Workforce pool derived from population (`workforce_ratio: 1.0` in data); assigned and unassigned workers visible.
- Worker capacity per building level (1 worker per production building level; Housing needs none).
- Assign/unassign worker commands enforcing capacity and unassigned pool; workers cannot be assigned twice.
- Production scales linearly with staffing; unstaffed production buildings produce nothing.
- Basic food consumption (`0.01` food/second per person, displayed per minute); stock clamps at zero without deaths in M2.
- Basic growth: one inhabitant every 20 seconds when population is below housing capacity, food stock is above zero and net food rate is non-negative; progress resets when blocked. Growth reason is shown (`Housing full`, `Food shortage`, `No food`).
- Fixed simulation step of 0.1s with accumulator for deterministic FPS-independent simulation.
- Save schema v2 adds population, assignments, growth progress and simulation remainder; v1 saves migrate safely.
- Settlement UI adds a People panel, worker assignment controls and rate/growth feedback.
- Documentation updated in `README.md`, `docs/DEVELOPMENT.md`, `docs/PLAN_M2.md`, `docs/DECISIONS.md`, `docs/ROADMAP.md`, `docs/GAME_DESIGN.md` and `docs/ECONOMY.md`.

## Tests performed
- `godot --headless --path . -s res://tests/run_tests.gd` → 24 tests, 0 failures.
  - Data definitions, initial state, production and consumption rates.
  - Build/upgrade costs and rejection paths.
  - Worker assignment capacity, pool exhaustion, unassign/reassign and unbuilt/housing rules.
  - Production scaling with staffing and upgrade capacity.
  - Food demand scaling, stock clamping and growth conditions.
  - Growth paused by housing, food shortage and no food; growth capped at housing capacity.
  - Step-size independence for production and growth.
  - Save/load round trip, corrupt/invalid saves, schema v1 migration and validation.
  - Project/main-scene smoke checks.
- `godot --headless --path . --quit-after 2` → main scene loads and exits 0.
- Headless UI interaction check: People panel labels render correctly; building Forestry enables worker assignment; assigning a worker updates workforce and building labels; Save writes `user://savegame.json`.

## Known limitations
- No wellbeing score, needs warnings or recovery mechanics yet (M3).
- No starvation deaths in M2; food shortage only pauses growth.
- No offline progression yet (M4).
- No storage limits or production-chain inputs (M5).
- Workshop deferred to M5; Assembly hall and governance deferred to M6.
- Android export still unverified end-to-end: only `android_release.apk` template is installed (no debug template), no release keystore is configured and no device test was performed.
- Placeholder art; no audio or animations.

## Next task — M3: Needs and wellbeing
Implement only after reviewing M3 acceptance with the user. Planned features from `ROADMAP.md`:
- Food security.
- Housing access.
- Basic wellbeing calculation.
- Clear warnings and explanations.
- Recovery from shortages.

Acceptance:
- Wellbeing responds to actual conditions.
- UI explains major positive and negative factors.
- Ordinary shortages do not create irreversible failure.
- Automated tests cover wellbeing factors, shortage warnings and recovery; simulation remains FPS-independent.
- Update documentation, `NEXT_STEPS.md` and `docs/DECISIONS.md`.

Open M3 design questions to resolve before coding:
- Wellbeing scale and formula factors (food security, housing access, later services/leisure/ecology).
- How food shortage is represented now that M2 only pauses growth (warnings, wellbeing penalty, temporary recovery path).
- Housing access rule when population equals or exceeds capacity; overcrowding modelling.
- Which warnings are shown and how they explain causes and remedies.
- Whether wellbeing needs new save fields or can be derived from state.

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
