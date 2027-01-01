# NEXT_STEPS — LA COMUNA

## Project status
- Overall status: M6 implemented; M7 next.
- Last completed milestone: M6 — Assemblies and first governance policies.
- Current implementation status: Runnable Godot 4.8 Settlement + Assembly views with production chains, storage, population/workforce, wellbeing, governance policies/proposals/events, offline progression and robust saves.
- Current milestone: M7 — Organizational approaches (not started).

## What M6 delivered
- Assembly hall building (cost wood 45, stone 30, tools 3, construction materials 8; no workers) unlocking policies, proposals and events and raising participation/coordination indicators by +30%/+35% per level.
- Separate `data/governance.json` (version 1) with indicators config, 2 policies, 2 proposals and 2 triggered events; data version 6.
- Governance indicators: participation and coordination (0–100%), with explanations and active modifiers display.
- Policy settings (2 policies × 3 options) with meaningful trade-offs:
  - Work organization: shared tasks (neutral), rotating duties (production -5%, participation +15%), specialized roles (production +8%, participation -10%).
  - Food sharing: equal share (neutral), needs first (food use -10%, coordination -5%), reserve priority (storage +10%, participation -5%).
- Proposals with choices, costs and modifiers:
  - Workshop charter: worker management, community planning, shared rotation.
  - Neighbour solidarity: send support (costs wood/tools), share knowledge, focus local.
- First triggered events:
  - First shared harvest (needs hall level 1 and population 4): festival (food cost, participation), store surplus (storage), work as usual.
  - Storm damages the garden (needs hall level 1 and food ≥ 50): repair together (wood cost), accept food loss, ask neighbours (participation/coordination trade-off).
- Domain applies active modifiers from policies/proposals/events: multiplicative production/food consumption/storage multipliers and additive participation/coordination bonuses; simulation rates reflect them.
- Assembly view in the settlement screen with nav tabs, indicator panel, active effects summary, policy cards, proposal cards and event cards; locked/active/need-resources/resolved states; choices apply via GameSession commands and save immediately.
- Save schema v5 persists policies/proposals/events with validation; v1-v4 saves migrate with empty governance defaults; invalid v5 governance choices rejected.
- Docs updated: README, NEXT_STEPS, DECISIONS D-027–D-030, DEVELOPMENT, PLAN_M6, ROADMAP, GAME_DESIGN, ECONOMY, POLITICAL_SYSTEMS.

## Tests performed
- `godot --headless --path . -s res://tests/run_tests.gd` → 65 tests, 0 failures.
  - New M6 tests: governance data loading, assembly hall unlock/indicator changes, policies changing simulation/food/storage/indicators, proposal costs/modifiers/once-only/affordability, event triggers/costs/effects/once-only, population coordination penalty/clamping, governance save round trip and invalid choice validation.
  - All M1–M5 tests still pass.
- `godot --headless --path . --quit-after 2` → main scene loads and exits 0.
- Headless UI check: Assembly nav switches views, indicators/policy/proposal/event labels render, building Assembly hall unlocks choices, selecting a choice changes active effects.

## Known limitations
- Governance has 2 policies, 2 proposals and 2 events; M7 will deepen composable organizational approaches (democratic planning, worker cooperatives, federation/self-management, representative institutions) with further trade-offs.
- Modifiers are global production/food/storage and indicator bonuses; no per-building or per-resource policy targeting yet.
- No research (M8), public services (M9), automation (M10), ecology (M11), federation (M12) or release polish (M13).
- 8h offline benchmark ~1.1s headless with current planning/governance lookups.
- Android export still unverified end-to-end: only `android_release.apk` template installed, no release keystore, no device test.

## Next task — M7: Organizational approaches
Implement only after reviewing M7 acceptance with the user. Planned features from `ROADMAP.md`:
- Democratic planning.
- Worker cooperatives.
- Self-management/federation.
- Representative institutions.
- Initial combinations and trade-offs.

Acceptance:
- At least two combinations are viable.
- No approach is universally dominant.
- Effects are transparent and tested.
- Update documentation, `NEXT_STEPS.md` and `docs/DECISIONS.md`.

Open M7 design questions to resolve before coding:
- Which organizational approaches are selectable and how they combine (principles vs exclusive choices).
- Which governance/economic values each approach modifies and trade-offs to keep options viable.
- How participation/coordination and planning/worker autonomy indicators interact with existing wellbeing/economy.
- UI for combinations and transparency of effects; save schema migration.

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
