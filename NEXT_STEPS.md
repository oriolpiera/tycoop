# NEXT_STEPS — LA COMUNA

## Project status
- Overall status: M0 baseline complete; M1 planned, not implemented.
- Last completed delivery: M0 — Repository discovery and project baseline.
- Current implementation status: Godot 4.8 project with a minimal runnable scene and headless smoke tests; no game simulation yet.
- Current milestone: M1 — First playable economic loop (blocked on scope decisions below).

## What M0 delivered
- `project.godot` configured with Godot 4.8, GL Compatibility and a provisional portrait 1080x1920 viewport.
- Minimal scene `scenes/main/main.tscn` that opens and runs.
- Android export preset and documented export requirements in `docs/DEVELOPMENT.md`.
- Headless project-native test harness and smoke tests in `tests/`.
- Discovery findings, M1 plan and open decisions in `docs/PLAN_M0_M1.md`.
- Development and export instructions in `docs/DEVELOPMENT.md`.

## Tests performed
- `godot --headless --path . -s res://tests/run_tests.gd` → 2 tests, 0 failures.
- `godot --headless --path . --quit-after 2` → exits 0, main scene loads.

## Known limitations
- Android export is not verified end-to-end: only `android_release.apk` template is installed (no debug template), no release keystore is configured, and no device test was performed.
- No game systems, UI panels, persistence or content data exist yet.

## Decisions needed before M1 coding
1. Confirm M1 scope conflict: `NEXT_STEPS.md` previously put worker assignment, population/housing, basic wellbeing and offline progression in M1, while `ROADMAP.md` places those in M2/M3/M4. Proposed: M1 = economic loop only (production, six-or-trimmed buildings, build/upgrade, basic save/load).
2. Confirm building roster: `GAME_DESIGN.md` says workshop may be deferred; assembly hall governance belongs to M6. Proposed M1 roster: garden, forestry, quarry, housing, plus the minimum needed for energy.
3. Resolve the energy production gap: the four initial resources include energy, but no listed initial building produces it. Proposed: add a simple data-driven energy building or confirm energy as a starting stock without an M1 producer.
4. Confirm data format for definitions: JSON (recommended for simple balancing/tests) or Godot Resources.
5. Confirm provisional baseline values and portrait orientation after a visual check.

## Next task
After the decisions above are approved, implement M1 — First playable economic loop as the smallest complete vertical slice. Acceptance:
- One settlement screen.
- Food, wood, stone and energy displayed with production/consumption rates.
- Basic production with deterministic, FPS-independent simulation.
- Six initial building definitions as agreed (or documented trimmed roster).
- Build and upgrade actions with correct cost deduction and invalid-action handling.
- Basic local save/load round trip with validation.
- Automated tests for resource arithmetic, production, build/upgrade costs, save/load and determinism.
- Update documentation, `NEXT_STEPS.md` and `docs/DECISIONS.md`, and run project validation.

## Decisions already established
- Product: LA COMUNA, Android-first incremental/idle game.
- Engine direction: Godot 4.x and GDScript; installed baseline Godot 4.8.stable.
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
