# NEXT_STEPS — LA COMUNA

## Project status
- Overall status: M8 implemented; M9 next.
- Last completed milestone: M8 — Research and technology.
- Current implementation status: Runnable Godot 4.8 Settlement, Assembly and Research views with production chains, storage, population/workforce, wellbeing, governance, organizational approaches, research/knowledge systems, offline progression and robust saves.
- Current milestone: M9 — Public services and social development (not started).

## What M8 delivered
- New resource **Knowledge** (storage capacity 200; Storehouse adds +50 knowledge capacity per level).
- New buildings:
  - **Learning centre:** base cost 30 wood + 20 stone; 1 worker slot per level; produces 0.06 knowledge/s; available from start.
  - **Community library:** base cost 50 wood + 30 stone + 5 tools + 10 construction materials; 1 worker slot; produces 0.11 knowledge/s; requires research **Public education**.
  - **Greenhouse:** base cost 60 wood + 30 stone + 12 construction materials; 1 worker slot; inputs 0.04 energy/s, outputs 0.35 food/s; requires research **Season extension**.
- `data/research.json` (version 1) with 3 categories and 5 technologies:
  - Food systems: **Crop rotation** (25 knowledge; Food use -5%), **Season extension** (60 knowledge + 4 tools + 8 construction materials; requires Crop rotation; unlocks Greenhouse).
  - Education and knowledge: **Public education** (40 knowledge; unlocks Community library; Coordination +5%), **Shared learning** (70 knowledge; requires Public education; Coordination +5%, Participation +5%).
  - Organization and coordination: **Participatory planning** (50 knowledge + 3 tools; requires Crop rotation; Production +3%, Coordination +5%).
- Research is immediate on paying costs from stock; prerequisites must be researched; technology modifiers merge through existing governance modifier pipeline and combine with policies/approaches; unlocked buildings become buildable/upgradable.
- Building definitions support `required_technology`; locked buildings show `Locked` / `Requires research: ...` in Settlement.
- Research view/tab with summary, knowledge capacity, category sections, tech cards (description, effects, cost, prerequisites, status `Available`/`Locked`/`Completed`, missing resources, Research button), and navigation.
- Technology graph validated acyclic; all techs reachable from start with renewable knowledge/resources (no dead ends).
- Save schema v7 persists `researched` map with validation; v1–v6 migrations default to empty research and tolerate missing knowledge stock in older saves.
- Economy data version 7.
- Docs updated: README, NEXT_STEPS, DECISIONS D-035–D-038, DEVELOPMENT, PLAN_M8, ROADMAP, GAME_DESIGN, ECONOMY, PROGRESSION.

## Tests performed
- `godot --headless --path . -s res://tests/run_tests.gd` → 80 tests, 0 failures.
  - New M8 tests: research data/categories/techs; building locks; learning centre knowledge production; prerequisites/costs; crop rotation food modifier; season extension unlock + greenhouse rates; public education unlock/library + knowledge/modifier; reachability/no dead ends and reference validation; research save round trip/v6 migration/invalid/unknown validation; Research UI elements.
  - All M1–M7 tests still pass.
- `godot --headless --path . --quit-after 2` → main scene loads and exits 0.
- Headless UI check: Research nav switches view, categories/tech cards/locked building requirements render, research action increments completion to 1/5 and updates card state.

## Known limitations
- Research is instant upon paying costs rather than timed progress; no research queue/education levels or scholars yet.
- Only 5 technologies/3 categories and 2 unlocked buildings; M9 expansion will add public services and deeper needs.
- Building-level efficiency targeting and research speed modifiers are not modelled yet.
- No public services (M9), automation/work time (M10), ecology (M11), federation (M12) or release polish (M13).
- Android export still unverified end-to-end: only `android_release.apk` template installed, no release keystore, no device test.

## Next task — M9: Public services and social development
Implement only after reviewing M9 acceptance with the user. Planned features from `ROADMAP.md`:
- Healthcare.
- Education.
- Culture.
- Public transport or equivalent shared infrastructure.
- More detailed needs and wellbeing.

Acceptance:
- Services improve identifiable needs.
- Resource and labour costs are clear.
- Quality of life is more than a single score.
- Update documentation, `NEXT_STEPS.md` and `docs/DECISIONS.md`.

Open M9 design questions to resolve before coding:
- Which services (clinic, school/library, cultural centre, shared transport) and which needs they satisfy.
- How needs and wellbeing become multi-dimensional beyond food security/housing access.
- Service coverage/capacity and worker assignment model.
- UI for services/needs and explanations.
- Save schema migration for service state/needs.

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
