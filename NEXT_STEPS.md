# NEXT_STEPS — LA COMUNA

## Project status
- Overall status: M10 implemented; M11 next.
- Last completed milestone: M10 — Automation and working-time choices.
- Current implementation status: Runnable Godot 4.8 Settlement, Assembly and Research views with production chains, storage, population/workforce, wellbeing, governance, research, public services, automation/work-time allocation, quality-of-life dimensions, offline progression and robust saves.
- Current milestone: M11 — Ecological systems (not started).

## What M10 delivered
- Research data version 2: category **Automation and work** with:
  - **Advanced machinery** (knowledge 80, tools 6, construction materials 10; requires Public education): Production +4%.
  - **Automation** (knowledge 120, tools 10, construction materials 16; requires Advanced machinery): unlocks Automated workshop.
- New building **Automated workshop**: cost 80 wood, 50 stone, 10 tools, 16 construction materials; 0 worker slots; input 0.08 energy/s; outputs 0.04 tools/s + 0.05 construction materials/s; required technology Automation. Runs with zero assigned workers, freeing labour while keeping production.
- Governance data version 3 adds **Work-time allocation** policy with five options:
  - Standard workday (default, no modifiers).
  - More leisure time: Production -10%, Time autonomy +30%, Participation +5%.
  - Care and community time: Production -7%, Service capacity +20%, Participation +5%.
  - Culture and learning time: Production -5%, Service capacity +10%, Time autonomy +15%, Participation +10%.
  - More production: Production +10%, Time autonomy -10%, Participation -5%.
- New modifier keys `service_capacity_multiplier` and `leisure_bonus` integrated in shared modifiers pipeline; service capacity multiplier affects service coverage; time autonomy dimension = base 0.25 + leisure_bonus clamped 0–1.
- Quality-of-life report now has seven dimensions (food, housing, four services, time autonomy); Settlement Public services panel shows Time autonomy and Services UI explains build/labour coverage.
- Assembly active effects summary shows Service capacity and Time autonomy changes.
- Economy data version 9; save schema remains v7 (all new state already covered by buildings/policies/researched maps).
- Docs updated: README, NEXT_STEPS, DECISIONS D-042–D-044, DEVELOPMENT, PLAN_M10, ROADMAP, GAME_DESIGN, ECONOMY, PROGRESSION.

## Tests performed
- `godot --headless --path . -s res://tests/run_tests.gd` → 91 tests, 0 failures.
  - New M10 tests: automation unlock/zero-worker production/energy inputs; freeing worker while keeping output; work-time policy trade-offs (production/leisure/service multipliers, coverage 75%→90%, time autonomy 15/25/40/55%); persistence of work time + automated workshop.
  - All M1–M9 tests still pass.
- `godot --headless --path . --quit-after 2` → main scene loads and exits 0.

## Known limitations
- Automation is represented by the automated workshop building; existing buildings cannot be automated in place yet.
- Work-time allocation is one global policy setting; no per-building workweek or time-budget ledger/UI yet.
- Leisure/care/culture are reflected through time-autonomy and service-capacity dimensions, not detailed individual time-use statistics.
- Ecology (M11), federation (M12), release polish (M13) remain.
- Android export still unverified end-to-end.

## Next task — M11: Ecological systems
Implement only after reviewing M11 acceptance with the user. Planned features from `ROADMAP.md`:
- Regeneration and depletion.
- Pollution.
- Recycling and repair.
- Renewable energy.
- Biodiversity or ecosystem resilience.

Acceptance:
- Environmental effects persist over time.
- Short-term and long-term trade-offs exist.
- Sustainable strategies are viable.
- Update documentation, `NEXT_STEPS.md` and `docs/DECISIONS.md`.

Open M11 design questions:
- Which ecological stocks/indicators (forest/soil/water/air/biodiversity) and how they change with extraction/energy/population.
- Pollution generation/absorption, renewable vs polluting energy options, recycling/repair building/tech.
- UI/ecological report and warnings, persistence/migration.
- Avoiding dead ends and balancing sustainable paths.

## Update rule
After every delivery, update this file with last milestone, actual status, tests, limitations, next task/acceptance.
