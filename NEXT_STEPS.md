# NEXT_STEPS — LA COMUNA

## Project status
- Overall status: M4 implemented; M5 next.
- Last completed milestone: M4 — Offline progression and robust persistence.
- Current implementation status: Runnable Godot 4.8 settlement screen with production, build/upgrade, population, workforce, food consumption, growth, derived wellbeing, warnings, timestamp-based offline progression and robust local saves.
- Current milestone: M5 — Production chains and tools (not started).

## What M4 delivered
- Save schema v3 stores `last_saved_unix_time`; v1 and v2 saves migrate safely without granting bogus offline time.
- On load, elapsed time since last save is applied once (bounded by configurable `offline_progression.cap_seconds`, default 28800s = 8h) using deterministic offline steps (1.0s coarse steps plus 0.1s remainder), and the updated timestamp is saved immediately so reopening cannot apply it twice.
- Offline summary returned from domain: raw elapsed, applied seconds, cap/capped flag, clock-backwards flag, resource changes and population before/after/gained.
- Clock edge cases handled: negative elapsed (clock moved backwards) applies nothing and resets timestamp; zero elapsed applies nothing; non-finite elapsed is safe.
- Pause/resume: saves on pause and close; resume applies offline progress from last saved timestamp once; active frame delta clamped to 0.5s to avoid double counting.
- Backup/recovery: writes temp file, validates existing save before rotating to `.bak`, restores backup if main save is invalid/missing; invalid main never overwrites a good backup.
- UI welcome-back summary panel appears for offline progress (>=1s) or clock rollback, with resource/population changes and a Continue dismiss button.
- Data version 4 adds `offline_progression` config; documentation updated in `README.md`, `docs/DEVELOPMENT.md`, `docs/PLAN_M4.md`, `docs/DECISIONS.md`, `docs/ROADMAP.md`, `docs/GAME_DESIGN.md` and `docs/ECONOMY.md`.

## Tests performed
- `godot --headless --path . -s res://tests/run_tests.gd` → 42 tests, 0 failures.
  - Existing M1–M3 economy, labour, wellbeing, warnings and persistence tests.
  - Offline applied once and not reapplied on repeated load; later load applies only new elapsed period.
  - Configurable cap, cap boundary (exact cap not flagged capped), capped resource gain.
  - Offline population growth and summary, capped by housing.
  - Clock backwards, zero elapsed, non-finite elapsed, timestamp reset and forward recovery.
  - Old v2 save without timestamp gets no bogus offline, then saves v3 timestamp.
  - Resume offline application once.
  - Save schema v3 timestamp validation, backup rotation/recovery, corrupt main preserving good backup.
- `godot --headless --path . --quit-after 2` → main scene loads and exits 0.
- Headless UI check with a 60s-old save verified `Welcome back`, offline resource summary, Continue button and clean load.
- Offline performance check: 8h offline in ~160ms headless with coarse step.

## Known limitations
- Offline simulation uses 1.0s coarse steps (with 0.1s remainder), so boundary events within a second may differ slightly from active 0.1s simulation; documented in `docs/PLAN_M4.md`.
- No storage limits or production-chain inputs/bottlenecks yet (M5).
- No governance (M6), research, ecology or multiple communities.
- Android export still unverified end-to-end: only `android_release.apk` template is installed (no debug template), no release keystore is configured and no device test was performed.
- Placeholder art; no audio or animations.

## Next task — M5: Production chains and tools
Implement only after reviewing M5 acceptance with the user. Planned features from `ROADMAP.md`:
- Workshop.
- Tools and construction materials.
- Inputs and outputs.
- Storage limits.
- Bottleneck explanations.

Acceptance:
- Missing inputs stop or reduce production predictably.
- Production chains are data-driven.
- Player can identify and fix bottlenecks.
- Update documentation, `NEXT_STEPS.md` and `docs/DECISIONS.md`.

Open M5 design questions to resolve before coding:
- Workshop input/output recipe and whether tools/construction materials are new resources.
- Storage capacity model per resource or global, and how storage buildings/upgrades affect it.
- Whether offline simulation needs finer steps once inputs/outputs interact.
- How bottleneck states are presented in UI and included in warnings.
- Save schema migration for new resources/buildings/storage state.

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
