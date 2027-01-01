# M9 — Public Services and Social Development (Implemented)

## Scope delivered
- `data/services.json` version 1: Healthcare, Education, Culture, Shared mobility with descriptions/hints.
- Building definitions support `service_type` and `service_capacity_per_level`; GameData validates service references.
- New buildings:
  - Community clinic: cost 45 wood/30 stone/6 tools/10 construction materials; 1 worker/level; healthcare capacity 6/level.
  - Community centre: cost 35 wood/20 stone/3 tools/6 construction materials; 1 worker/level; culture capacity 6/level.
  - Community transport: cost 40 wood/20 stone/8 tools/12 construction materials; 1 worker/level; mobility capacity 8/level.
  - Learning centre and Community library provide education coverage (6 and 10/level) alongside knowledge production.
- ServiceSimulator computes capacity × staffing factor, coverage clamped to 1, percent and status covered/partial/unmet; unstaffed service buildings give zero coverage.
- GameSession: `get_service_report`, `get_service_coverage`, `get_quality_of_life_report` (wellbeing score/level + six dimensions), and `get_wellbeing_report` now includes `service_needs`.
- Settlement UI Public services panel (2-column service statuses, covered count/cost note) and building effect/contribution text for service coverage.
- Save schema remains v7 (derived state); economy data version 8.
- Docs updated: README, NEXT_STEPS, DECISIONS D-039–D-041, DEVELOPMENT, ROADMAP, GAME_DESIGN, ECONOMY, PROGRESSION.

## Verification
- `godot --headless --path . -s res://tests/run_tests.gd` → 87 tests, 0 failures (6 new M9 tests plus all M1–M8 tests).
- `godot --headless --path . --quit-after 2` → exits 0.
- UI test verifies Public services initial statuses and service effect/contribution descriptions.

## Known limitations
- Services influence quality-of-life dimensions but not yet wellbeing score weights or labour/health mechanics.
- No ongoing inputs besides worker time and build costs; no quality tiers.
- Automation/work-time (M10), ecology (M11), federation (M12), polish (M13) remain.
- Android export unverified end-to-end.
