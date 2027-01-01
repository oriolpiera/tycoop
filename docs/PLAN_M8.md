# M8 — Research and Technology (Implemented)

## Scope delivered
- New **Knowledge** resource (storage cap 200, starting 0), produced by new education buildings; Storehouse adds +50 knowledge capacity per level.
- New buildings:
  - **Learning centre** (available from start): cost 30 wood + 20 stone; 1 worker/level; output 0.06 knowledge/s.
  - **Community library** (requires `public_education`): cost 50 wood + 30 stone + 5 tools + 10 construction materials; 1 worker/level; output 0.11 knowledge/s.
  - **Greenhouse** (requires `season_extension`): cost 60 wood + 30 stone + 12 construction materials; 1 worker/level; input 0.04 energy/s; output 0.35 food/s.
- `data/research.json` version 1 with 3 categories and 5 technologies:
  - Food systems: Crop rotation (25 knowledge; food use ×0.95), Season extension (60 knowledge + 4 tools + 8 construction materials; prerequisite Crop rotation; unlocks Greenhouse).
  - Education and knowledge: Public education (40 knowledge; unlocks Community library; coordination +5%), Shared learning (70 knowledge; prerequisite Public education; coordination +5%, participation +5%).
  - Organization and coordination: Participatory planning (50 knowledge + 3 tools; prerequisite Crop rotation; production ×1.03, coordination +5%).
- ResearchData parser validates structure, categories, modifier keys, costs, and acyclic prerequisites; GameData cross-validates cost resources, unlock buildings and building `required_technology` links; economy data version 7.
- ResearchSimulator computes active research modifiers and missing prerequisites; modifiers merged into GovernanceSimulator modifier pipeline so simulation and indicators reflect research alongside policies/approaches.
- GameSession `research_technology` validates tech, prerequisites, affordability; deducts costs; marks researched; returns message with effects summary. Build/upgrade reject locked buildings with `Research <name> first.`.
- Research view/tab with summary (completed X/5, knowledge stock/capacity), categories, tech cards (description, effects, cost, prerequisites, missing resources, status, Research button), nav Settlement/Assembly/Research; locked buildings show `Requires research: ...` in Settlement.
- Save schema v7 persists researched map; v1–v6 migration defaults empty; legacy stock parsing tolerates missing `knowledge` for v1–v6 while requiring their original resource sets; invalid v7 research values rejected, unknown tech IDs ignored.
- Docs updated: README, NEXT_STEPS, DECISIONS D-035–D-038, DEVELOPMENT, ROADMAP, GAME_DESIGN, ECONOMY, PROGRESSION.

## Verification
- `godot --headless --path . -s res://tests/run_tests.gd` → 81 tests, 0 failures (8 new M8 tests including initial-economy first-research reachability and knowledge-less v6 migration fixture, plus all M1–M7 tests).
- `godot --headless --path . --quit-after 2` → exits 0.
- Headless UI check: Research nav works; categories/tech/building-lock labels render; research action updates completion to 1/5 and card state.
- Reachability from initial economy verified via real build/staff/simulate actions (no injected resources); v6 migration fixture omits knowledge stock and verifies zero default/preserved legacy stocks.

## Known limitations
- Research completes instantly on payment; no timed progress/queue/education levels yet.
- Only 5 technologies/3 categories and two unlocked buildings; deeper public services/needs are M9.
- No resource-specific research efficiency modifiers beyond existing global modifier keys.
- Android export remains unverified end-to-end.
