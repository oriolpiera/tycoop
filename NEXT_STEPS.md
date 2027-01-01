# NEXT_STEPS — LA COMUNA

## Project status
- Overall status: M9 implemented; M10 next.
- Last completed milestone: M9 — Public services and social development.
- Current implementation status: Runnable Godot 4.8 Settlement, Assembly and Research views with production chains, storage, population/workforce, wellbeing, governance, research, public services, quality-of-life dimensions, offline progression and robust saves.
- Current milestone: M10 — Automation and working-time choices (not started).

## What M9 delivered
- `data/services.json` version 1 with four service needs and hints: Healthcare, Education, Culture, Shared mobility.
- Building `service_type`/`service_capacity_per_level` support; new buildings:
  - Community clinic (cost 45 wood, 30 stone, 6 tools, 10 construction materials; 1 worker slot/level; healthcare capacity 6 people/level).
  - Community centre (cost 35 wood, 20 stone, 3 tools, 6 construction materials; 1 worker slot/level; culture capacity 6 people/level).
  - Community transport (cost 40 wood, 20 stone, 8 tools, 12 construction materials; 1 worker slot/level; mobility capacity 8 people/level).
  - Learning centre and Community library now provide education coverage (6 and 10 people/level) alongside knowledge.
- ServiceSimulator computes per-service capacity (level × capacity × staffing factor), coverage = capacity/population clamped, percent and status `covered`/`partial`/`unmet`; unstaffed services give zero coverage.
- Extended quality-of-life report: wellbeing score/level plus six dimensions (food security, housing access, healthcare, education, culture, mobility); wellbeing report includes service_needs.
- Public services UI panel shows each service percent/status, covered count and explains costs are covered by build costs and worker time; building cards describe service coverage per level and current total.
- Save schema unchanged (v7): service coverage derives from building levels/assignments/population. Economy data version 8.
- Docs updated: README, NEXT_STEPS, DECISIONS D-039–D-041, DEVELOPMENT, PLAN_M9, ROADMAP, GAME_DESIGN, ECONOMY, PROGRESSION.

## Tests performed
- `godot --headless --path . -s res://tests/run_tests.gd` → 87 tests, 0 failures.
  - New M9 tests: service data/building definitions; initial unmet services/quality-of-life dimensions; clinic staffing/cost/population scaling/upgrade needing second worker/unassign; education/culture/mobility coverage; persistence through building/assignment save; services UI/effect text.
  - All M1–M8 tests still pass.
- `godot --headless --path . --quit-after 2` → main scene loads and exits 0.

## Known limitations
- Services only improve identified coverage dimensions; they do not yet feed back into wellbeing score weights or reduce labour/illness mechanics.
- No service quality tiers or ongoing resource inputs beyond build costs and worker time.
- Automation/work-time choices (M10), ecology (M11), federation (M12), polish (M13) remain.
- Android export still unverified end-to-end: only `android_release.apk` template installed, no release keystore, no device test.

## Next task — M10: Automation and working-time choices
Implement only after reviewing M10 acceptance with the user. Planned features from `ROADMAP.md`:
- Advanced machinery.
- Automation.
- Reduced labour requirements.
- Work-time allocation.
- Leisure, care and cultural development.

Acceptance:
- Automation can reduce necessary labour.
- Player can choose how saved time is used.
- Increased production is not always the best choice.
- Update documentation, `NEXT_STEPS.md` and `docs/DECISIONS.md`.

Open M10 design questions to resolve before coding:
- What automation technologies/buildings reduce worker slots or add productive capacity?
- How to represent necessary labour, free time, care/leisure/culture use of saved time.
- How work-time choices affect production, participation, wellbeing/services.
- UI and save schema migration for work-time settings.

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
