# M11 — Ecological Systems (Implemented)

## Scope delivered
- `data/ecology.json` v1: four metrics (forest_health, soil_health, air_quality, biodiversity) with starting values (0.75/0.75/0.80/0.70), natural regeneration per second and building impacts.
- EcologyData parser/validator; EcologySimulator advances metrics every simulation step (including offline), applies building impacts scaled by level × staffing, clamps 0–1, and builds reports with percentages/statuses/overall health.
- New buildings:
  - Repair and recycling centre (required technology `circular_repair`): 50 wood, 30 stone, 6 tools, 10 construction materials; 1 worker; restores air/soil/biodiversity while staffed.
  - Solar array (required technology `renewable_grid`): 40 wood, 20 stone, 6 tools, 12 construction materials; 1 worker; outputs 0.30 energy/s cleanly with small ecological gains.
- Research data v3 adds category Ecology and circularity with Circular repair (requires Public education) and Renewable grid (requires Advanced machinery).
- Economy data v10; save schema v8 persists ecology with legacy defaults and validation.
- Settlement Ecology panel (metrics + ecosystem health) and building cards show ecological impacts per level/current contribution.
- Docs updated: README, NEXT_STEPS, DECISIONS D-045–D-047, DEVELOPMENT, ROADMAP, GAME_DESIGN, ECONOMY, PROGRESSION.

## Verification
- `godot --headless --path . -s res://tests/run_tests.gd` → 98 tests, 0 failures (M11 tests including aggregate-before-clamp/step-independence + all M1–M10 tests).
- `godot --headless --path . --quit-after 2` → exits 0.

## Known limitations
- Deterministic impacts only; no seasonal/stochastic events or separate pollution pools beyond air/soil metrics.
- No ecosystem-service feedback into production/wellbeing yet.
- Federation (M12) and release polish (M13) remain; Android export unverified.
