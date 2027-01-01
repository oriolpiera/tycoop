# NEXT_STEPS — LA COMUNA

## Project status
- Overall status: M12 implemented; M13 next.
- Last completed milestone: M12 — Multiple communities and federation.
- Current implementation status: Runnable Godot 4.8 with Settlement, Assembly, Research and Federation views, production/storage, population/workforce, wellbeing, governance, research, public services, automation/work-time, ecology, federation cooperation, offline progression and robust saves.
- Current milestone: M13 — Content, polish and release preparation (next).

## What M12 delivered
- `data/federation.json` v1 with governance description, storage capacity and 3 member communities:
  - Riverside growers (Food growers): produces food 0.04/s, consumes tools 0.002/s + energy 0.001/s; starts food40/tools10/energy6.
  - Forest cooperative (Woodland stewards): produces wood 0.04/s, consumes food 0.004/s + tools 0.002/s; starts wood40/food12/tools8.
  - Quarry commune (Stone workers): produces stone 0.03/s, consumes food 0.004/s + energy 0.002/s; starts stone35/food12/energy8.
  - Each community owns its own stocks (cap100), independent production if needs available; missing needs pauses only that community.
- FederationSimulator advances partner production each step (online/offline), creates initial state, computes reports and active project modifiers; federated project modifiers merge into shared governance modifier pipeline.
- Explicit GameSession transfers `transfer_to_community`/`transfer_from_community`: validate community/resource/amount, home stock/storage cap and partner stock/cap; no automatic transfers; local stocks/autonomy remain separate.
- Shared projects: Federation council (20 knowledge + 8 construction materials; Coordination +5%), Inter-community tool library (requires council; 10 tools + 8 construction materials; Production +3%), Shared seed bank (requires council; 20 food + 15 knowledge; Food use -3%); one-time completion with prerequisite/cost validation.
- Federation UI tab with governance, member community cards (roles, specializations, rates, stocks, producing/paused status, Send 5/Request 5 transfer buttons) and shared project cards (effects/costs/prerequisites/status/action).
- Save schema v9 persists federation community stocks and completed projects; v1–v8 migration initializes default partner stocks; v9 validates all community resources/caps and project booleans.
- Docs updated: README, NEXT_STEPS, DECISIONS D-048–D-050, DEVELOPMENT, PLAN_M12, ROADMAP, GAME_DESIGN, ECONOMY, POLITICAL_SYSTEMS, PROGRESSION.

## Tests performed
- `godot --headless --path . -s res://tests/run_tests.gd` → 104 tests, 0 failures.
  - New M12 tests: distinct roles/data; partner production/needs/autonomy; explicit transfers/cap/insufficient checks; shared project prerequisites/costs/modifiers/once-only; save schema9 roundtrip/v8 migration/validation; Federation UI elements.
  - All M1–M11 tests still pass.
- `godot --headless --path . --quit-after 2` → main scene loads and exits 0.

## Next task — M13: Content, polish and release preparation
Complete:
- Art and animation pass (ComfyUI-generated art assets integrated into UI/scene/icon/splash, documented sources/licences).
- Sound/accessibility options.
- Tutorial/onboarding.
- Balance pass and known limitation review.
- Android performance/lifecycle verification and CI/release workflows copied/adapted from playtycoon.
- Privacy/store listing review and first release.

## Update rule
After every delivery, update this file with last milestone, actual status, tests, limitations, next task/acceptance.
