# M7 — Organizational Approaches (Implemented)

## Scope delivered
- Governance data bumped to version 2 with four composable approaches and `approach_overhead_per_extra: 0.05` (coordination penalty per additional active approach beyond first).
- Approaches:
  - **Democratic planning:** production ×1.04, storage ×1.06, coordination +15%, participation -8%.
  - **Worker cooperatives:** production ×1.07, participation +10%, coordination -10%.
  - **Self-management and federation:** participation +16%, food use ×0.95, production ×0.94, coordination -6%.
  - **Representative institutions:** coordination +12%, food use ×0.97, storage ×1.04, participation -6%.
- Approaches require Assembly hall level 1 (data-driven); adopt/withdraw handled by `GameSession.set_approach_active` with clear messages and overhead note when combining.
- Modifiers from active approaches aggregate multiplicatively for production/food/storage and additively for participation/coordination through the existing GovernanceSimulator pipeline.
- Coordination overhead applied once per extra active approach in indicator calculation and reported in governance report (`active_approach_count`, `approach_overhead`).
- Assembly UI `Organizational approaches` section with cards, effects, Locked/Not adopted/Active status, Adopt/Withdraw buttons and overhead explanation in indicator panel.
- Save schema v6 persists approaches; v1–v5 migrate with empty approaches; invalid values rejected, unknown IDs ignored.
- Docs updated: README, NEXT_STEPS, DECISIONS D-031–D-034, DEVELOPMENT, ROADMAP, GAME_DESIGN, ECONOMY, POLITICAL_SYSTEMS.

## Non-dominance and viable combinations
Tested pairwise non-dominance across production, food efficiency, storage, participation and coordination:
- Planning vs representative: planning better production/storage/coordination; representative better food use/participation.
- Worker cooperatives vs self-management: workers better production/coordination; self-management better food use/participation.
- Every approach has at least one explicit downside.
Viable combinations:
- **Planning + Representative:** modifiers production ×1.04, food ×0.97, storage ×1.1024, participation -14%, coordination +27% minus 5% overhead → coordination 67%, participation 26% (hall 1).
- **Worker cooperatives + Self-management:** production ×1.0058 (>1), food ×0.95, participation +26%, coordination -16% minus 5% overhead → participation 66%, coordination 24% (hall 1).
- **All four:** participation +12%, coordination +11% minus 15% overhead -> 52% participation / 41% coordination, showing combination trade-off.

## Verification
- `godot --headless --path . -s res://tests/run_tests.gd` → 73 tests, 0 failures (5 new M7 tests plus UI overhead-summary regression test and all M1–M6 tests).
- `godot --headless --path . --quit-after 2` → exits 0.
- Headless UI check: approach cards/effects render, Adopt enabled after Assembly hall, adopting updates indicators and active effects; Active effects shows net coordination including combination overhead (all four: Coordination -4% including 15% overhead).

## Known limitations
- Approaches are global modifier bundles; no sector/building-level institutional variation, deliberation/voting mechanics or federation networks yet.
- Overhead is uniform coordination cost; specific pairwise synergies/tensions not modelled.
- Research (M8), public services (M9), automation (M10), ecology (M11), federation (M12) remain upcoming.
- Android export unverified end-to-end.
