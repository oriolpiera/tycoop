# M6 — Assemblies and First Governance Policies (Implemented)

## Scope delivered
- Assembly hall building in economy data (version 6): base cost 45 wood, 30 stone, 3 tools, 8 construction materials; 0 workers; unlocks policies/proposals/events and gives +30% participation and +35% coordination per level (via governance indicator config).
- `data/governance.json` (version 1) with indicator config, 2 policies (work organization, food sharing) with 3 options each, 2 proposals with choices/costs/modifiers and 2 triggered events with choices/effects/modifiers.
- Governance indicators: participation and coordination (0–100%), computed from hall level, base values, population penalty beyond 10 residents for coordination, and active modifiers.
- Policies, proposals and events apply modifiers to simulation:
  - production multiplier affects building outputs;
  - food consumption multiplier affects population food demand;
  - storage multiplier affects resource storage capacities;
  - participation/coordination bonuses affect indicators.
- Active modifiers summary shown in Assembly view to keep consequences visible.
- Proposals/events validate hall requirements, one-time resolution, affordability of costs, apply costs/effects and persist chosen choices.
- Assembly view UI inside main screen with Settlement/Assembly navigation tabs, indicator panel, policy cards, proposal cards, event cards, locked/active/need-resources/resolved states, and event visibility based on triggers.
- Save schema v5 persists policies/proposals/events; v1–v4 migration keeps empty governance state; invalid v5 governance references rejected.
- Docs updated: README, NEXT_STEPS, DECISIONS D-027–D-030, DEVELOPMENT, ROADMAP, GAME_DESIGN, ECONOMY, POLITICAL_SYSTEMS.

## Governance content summary
- Policies:
  - Work organization: shared tasks (neutral), rotating duties (production -5%, participation +15%), specialized roles (production +8%, participation -10%).
  - Food sharing: equal share (neutral), needs first (food use -10%, coordination -5%), reserve priority (storage +10%, participation -5%).
- Proposals:
  - Workshop charter: worker management (production +5%, participation +5%), community planning (storage +5%, coordination +10%), shared rotation (production -2%, participation +15%).
  - Neighbour solidarity: send support (costs 20 wood + 2 tools; participation +10%, coordination +5%), share knowledge (coordination +5%), focus local (no modifiers).
- Events:
  - First shared harvest (requires hall 1, population 4): festival (costs 10 food; participation +5%), store surplus (storage +3%), work as usual.
  - Storm damages the garden (requires hall 1, food ≥ 50): repair together (costs 15 wood), accept loss (food -10), ask neighbours (participation +5%, coordination -5%).

## Verification
- `godot --headless --path . -s res://tests/run_tests.gd` → 67 tests, 0 failures (governance/UI tests including stock preservation on policy change and policy-adjusted food demand plus all M1–M5 tests).
- `godot --headless --path . --quit-after 2` → exits 0.
- Headless UI check: Assembly nav toggles views; indicators/policy/proposal/event labels render; building Assembly hall unlocks choices; pressing a choice updates active effects.
- Policy switches that lower storage capacity preserve existing stock above the new cap (no hidden discard); food security/wellbeing use policy-adjusted consumption rates.
- 8h offline benchmark ~1.1s headless with governance lookups cached per plan step.

## Known limitations
- Only 2 policies, 2 proposals and 2 events; M7 expands composable organizational approaches and trade-offs.
- Modifiers are global rather than per-building/per-resource and do not yet model work time, ecology or federation.
- Android export remains unverified end-to-end.
