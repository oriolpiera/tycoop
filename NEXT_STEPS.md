# NEXT_STEPS — LA COMUNA

## Project status
- Overall status: M11 implemented; M12 next.
- Last completed milestone: M11 — Ecological systems.
- Current implementation status: Runnable Godot 4.8 with Settlement, Assembly and Research views, production chains, storage, population/workforce, wellbeing, governance, research, public services, automation/work-time, persistent ecology, quality-of-life dimensions, offline progression and robust saves.
- Current milestone: M12 — Multiple communities and federation (not started).

## What M11 delivered
- `data/ecology.json` version 1 with four metrics and natural regeneration per second:
  - Forest health start 0.75, regen 0.00025/s; Soil health 0.75, 0.00020/s; Air quality 0.80, 0.00030/s; Biodiversity 0.70, 0.00015/s.
  - Building impacts per level at current staffing: forestry depletes forest/biodiversity; quarry depletes soil/biodiversity; workshop/automated workshop pollute air; greenhouse impacts soil/biodiversity; garden small impact; community transport, recycling centre and solar array improve air/soil/biodiversity; wind energy small clean gain.
- EcologyData/EcologySimulator: metric updates every simulation step (online and offline), staffed-only impacts, clamps 0–1, report with percent/status healthy/strained/critical and overall ecosystem health.
- New buildings:
  - Repair and recycling centre (requires Circular repair): cost 50 wood/30 stone/6 tools/10 construction materials; 1 worker; no outputs; improves air/soil/biodiversity while staffed.
  - Solar array (requires Renewable grid): cost 40 wood/20 stone/6 tools/12 construction materials; 1 worker; produces 0.30 energy/s (clean, double wind output); small ecological gains.
- Research data v3 adds category Ecology and circularity with Circular repair (requires Public education) and Renewable grid (requires Advanced machinery).
- Save schema v8 persists ecology metrics; v1–v7 migrate with starting ecology defaults; v8 validates all metrics numeric in [0,1], rejects missing/invalid values and ignores unknown extra metrics.
- Economy data version 10.
- Settlement Ecology panel (metrics percentage/status + ecosystem health), building cards show ecology impact per level/current contribution.
- Docs updated: README, NEXT_STEPS, DECISIONS D-045–D-047, DEVELOPMENT, PLAN_M11, ROADMAP, GAME_DESIGN, ECONOMY, PROGRESSION.

## Tests performed
- `godot --headless --path . -s res://tests/run_tests.gd` → 97 tests, 0 failures.
  - New M11 tests: ecology data/initial report; regeneration + forestry depletion/unstaffed recovery; recycling/transport/solar improvements; save round trip/v7 migration/validation; ecology UI/effect text.
  - All M1–M10 tests still pass.
- `godot --headless --path . --quit-after 2` → main scene loads and exits 0.

## Known limitations
- Ecology impacts are deterministic per building level/staffing with no seasonality, stochastic events or pollution accumulation pools beyond the four metrics.
- No explicit biodiversity habitat mechanics or ecosystem services feedback into production/wellbeing yet.
- Federation (M12), release polish/art/Android release (M13) remain.
- Android export still unverified end-to-end.

## Next task — M12: Multiple communities and federation
Implement only after reviewing M12 acceptance with the user. Planned features from `ROADMAP.md`:
- Additional communities with different conditions.
- Specialization.
- Resource exchange.
- Shared projects.
- Federation governance.

Acceptance:
- Communities have distinct but understandable roles.
- Transfers are explicit and testable.
- Cooperation offers benefits without making local autonomy meaningless.
- Update documentation, `NEXT_STEPS.md` and `docs/DECISIONS.md`.

Open M12 design questions:
- Community model/instances vs multi-settlement state, starting conditions/specializations.
- Explicit transfer/exchange mechanics and costs; shared projects/federation governance.
- UI for switching communities/federation, save schema migration.
- Balancing cooperation vs autonomy and avoiding dominant strategy.

## Update rule
After every delivery, update this file with last milestone, actual status, tests, limitations, next task/acceptance.
