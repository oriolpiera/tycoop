# NEXT_STEPS — LA COMUNA

## Project status
- Overall status: M3 implemented; M4 next.
- Last completed milestone: M3 — Needs and wellbeing.
- Current implementation status: Runnable Godot 4.8 settlement screen with production, build/upgrade, population, workforce assignment, food consumption, basic growth, derived wellbeing, actionable warnings, local save/load and automated tests.
- Current milestone: M4 — Offline progression and robust persistence (not started).

## What M3 delivered
- Food security derived from reserve coverage against a 60s target and whether production covers demand (0–1 score).
- Housing access derived from housing capacity vs population (0–1 score).
- Derived wellbeing score 0–100 and levels (`Thriving`, `Stable`, `Strained`, `Critical`) weighted 50/50 from food and housing in data (`data/economy.json` version 3); not stored in saves.
- Transparent factor explanations on the settlement screen (Wellbeing panel).
- Actionable warnings with cause and hint: low food reserves, shrinking food reserves, no food reserves, overcrowded housing, unstaffed buildings, full housing and unassigned workers.
- Recoverable shortages: no deaths or irreversible failure; reassigning workers or upgrading housing restores wellbeing.
- Documentation updated in `README.md`, `docs/DEVELOPMENT.md`, `docs/PLAN_M3.md`, `docs/DECISIONS.md`, `docs/ROADMAP.md`, `docs/GAME_DESIGN.md` and `docs/ECONOMY.md`.

## Tests performed
- `godot --headless --path . -s res://tests/run_tests.gd` → 29 tests, 0 failures.
  - Existing M1/M2 economy, labour, growth and persistence tests still pass.
  - Initial wellbeing is Thriving (100) with positive food and housing factors.
  - Food draining warning, empty reserve critical warning, no deaths, and recovery after reassigning a worker.
  - Low food reserves warning and recovery after reserves rebuild.
  - Overcrowding warning and recovery after Housing upgrade.
  - Warning titles/messages/hints present; unstaffed building warning names building and clears when staffed.
- `godot --headless --path . --quit-after 2` → main scene loads and exits 0.
- Headless UI check: Wellbeing panel renders score, both factors and initial info warnings.

## Known limitations
- Wellbeing only models food security and housing access for now; health, education, leisure, equality and ecology factors remain later milestones.
- No starvation deaths or irreversible failure in M3 (intentional recoverable shortages).
- No offline progression yet (M4).
- No storage limits or production-chain inputs (M5).
- Android export still unverified end-to-end: only `android_release.apk` template is installed (no debug template), no release keystore is configured and no device test was performed.
- Placeholder art; no audio or animations.

## Next task — M4: Offline progression and robust persistence
Implement only after reviewing M4 acceptance with the user. Planned features from `ROADMAP.md`:
- Timestamp-based offline progress.
- Configurable cap.
- Return summary.
- Save versioning and validation.
- Safe handling of app pause/resume.

Acceptance:
- Offline production is applied once.
- Cap works.
- Invalid or older saves are handled safely.
- Tests cover time edge cases.
- Update documentation, `NEXT_STEPS.md` and `docs/DECISIONS.md`.

Open M4 design questions to resolve before coding:
- Offline cap duration and whether it lives in data.
- Whether offline simulation uses the existing 0.1s fixed-step loop with a bounded cap or an aggregate shortcut for long periods.
- How the return summary is presented and dismissed.
- Handling clock moving backwards, negative elapsed time and device timezone/clock changes.
- Save backup/recovery behaviour and pause/resume save triggers.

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
