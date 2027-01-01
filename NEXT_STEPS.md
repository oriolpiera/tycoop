# NEXT_STEPS — LA COMUNA

## Project status
- Overall status: M7 implemented; M8 next.
- Last completed milestone: M7 — Organizational approaches.
- Current implementation status: Runnable Godot 4.8 Settlement + Assembly views with production chains, storage, population/workforce, wellbeing, policies, proposals, events, composable organizational approaches, offline progression and robust saves.
- Current milestone: M8 — Research and technology (not started).

## What M7 delivered
- Four composable organizational approaches in `data/governance.json` (version 2), adoptable/withdrawable in the Assembly view once Assembly hall is built:
  - Democratic planning: Production +4%, Storage +6%, Coordination +15%, Participation -8%.
  - Worker cooperatives: Production +7%, Participation +10%, Coordination -10%.
  - Self-management and federation: Participation +16%, Food use -5%, Production -6%, Coordination -6%.
  - Representative institutions: Coordination +12%, Food use -3%, Storage +4%, Participation -6%.
- Combination coordination overhead configurable via `approach_overhead_per_extra` (0.05 per additional approach beyond the first), subtracted from coordination.
- Active approaches feed the existing modifier pipeline (production/food/storage multipliers, participation/coordination bonuses), so simulation, indicators and effect summaries update consistently.
- Assembly UI section `Organizational approaches` with description, effects summary, status (Locked/Not adopted/Active) and Adopt/Withdraw/ Locked buttons; active effects summary and indicators update immediately.
- No single approach dominates: tests verify all pairs are non-dominating and every approach has an explicit trade-off.
- At least two viable combinations tested:
  - Planning + Representative institutions: coordination-heavy (coordination 67%, participation 26%, production >1, storage boost).
  - Worker cooperatives + Self-management: participation-heavy (participation 66%, coordination 24%, production >1, food demand reduced).
- Adopting all four demonstrates overhead: coordination bonus +11% minus 15% overhead, producing a real trade-off vs coordination-heavy combos.
- Save schema v6 persists active approaches; v1–v5 saves migrate with empty approaches; invalid v6 approach values rejected; unknown IDs ignored.
- Docs updated: README, NEXT_STEPS, DECISIONS D-031–D-034, DEVELOPMENT, PLAN_M7, ROADMAP, GAME_DESIGN, ECONOMY, POLITICAL_SYSTEMS.

## Tests performed
- `godot --headless --path . -s res://tests/run_tests.gd` → 72 tests, 0 failures.
  - New M7 tests: approach require hall/toggle/modifiers, pairwise non-dominance and explicit downsides, two viable combinations with different strengths, all-four overhead, approach save round trip + v5 migration + invalid/unknown validation.
  - All M1–M6 tests still pass.
- `godot --headless --path . --quit-after 2` → main scene loads and exits 0.
- Headless UI check: approach cards/effects render, after Assembly hall Adopt becomes enabled, adopting an approach updates indicators and active effects.

## Known limitations
- Approaches are global modifier bundles; no per-sector/per-building institutional variation, weighted voting/deliberation mechanics, or inter-community federation yet.
- Overhead applies uniformly to coordination; specific pairwise synergies/tensions are not yet modelled.
- No research/technology (M8), public services (M9), automation/work time (M10), ecology (M11), federation (M12) or release polish (M13).
- Android export still unverified end-to-end: only `android_release.apk` template installed, no release keystore, no device test.

## Next task — M8: Research and technology
Implement only after reviewing M8 acceptance with the user. Planned features from `ROADMAP.md`:
- Research categories.
- Unlocks.
- Efficiency and capability technologies.
- Education and knowledge systems.

Acceptance:
- Research unlocks meaningful new options.
- No progression dead ends.
- Technology data is maintainable.
- Update documentation, `NEXT_STEPS.md` and `docs/DECISIONS.md`.

Open M8 design questions to resolve before coding:
- Research categories, points/resource model, and how education/knowledge systems are represented.
- Which unlocks/technologies are meaningful capabilities vs simple percentage bonuses.
- UI for research screen and progression visibility.
- Save schema migration for research progress/unlocks.
- How to avoid dead ends and keep technology data maintainable.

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
