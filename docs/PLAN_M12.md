# M12 — Multiple Communities and Federation (Implemented)

## Scope delivered
- `data/federation.json` v1: governance (`Federation council` description), storage_capacity 100, communities:
  - riverside (Riverside growers / Food growers; produces food 0.04/s; consumes tools 0.002/s, energy 0.001/s; starts food40/tools10/energy6; imports tools/energy)
  - forest_coop (Forest cooperative / Woodland stewards; produces wood 0.04/s; consumes food 0.004/s, tools 0.002/s; starts wood40/food12/tools8; imports food/tools)
  - quarry_commune (Quarry commune / Stone workers; produces stone 0.03/s; consumes food 0.004/s, energy 0.002/s; starts stone35/food12/energy8; imports food/energy)
- Shared projects: federation_council (20 knowledge + 8 construction materials; Coordination +5%), intercommunity_tool_library (requires council; 10 tools + 8 construction materials; Production +3%), shared_seed_bank (requires council; 20 food + 15 knowledge; Food use -3%).
- FederationData parser/validator; GameData loads/validates federation sibling; FederationSimulator initial state, independent production/consumption advance, project modifiers, reports; integrated into EconomySimulator step and GovernanceSimulator modifiers.
- GameSession federation report, community stock query, explicit validated transfers to/from communities, project completion with prerequisites/costs/once-only; local autonomy preserved (no automatic transfers).
- Federation UI tab/cards: governance, member communities with roles/rates/stocks/status and Send 5/Request 5 buttons, shared project cards with effects/costs/prerequisites/status/buttons.
- Save schema v9 persists federation with validation and v1–v8 migration defaults; economy data v10, governance v3, research v3, ecology v1, federation v1.
- Docs updated: README, NEXT_STEPS, DECISIONS D-048–D-050, DEVELOPMENT, ROADMAP, GAME_DESIGN, ECONOMY, POLITICAL_SYSTEMS, PROGRESSION.

## Verification
- `godot --headless --path . -s res://tests/run_tests.gd` → 106 tests, 0 failures (M12 tests including overflow-safe transfer clamp, partner full-storage input scaling and failed-project resource preservation + all M1–M11 tests).
- `godot --headless --path . --quit-after 2` → exits 0.

## Known limitations
- Partner communities use simplified specialized production/needs rather than full local building/economy simulation.
- Transfers in UI use fixed 5-unit buttons; API supports arbitrary amounts.
- Federation governance is project/coordination based; no delegate/voting simulation yet.
- M13 release polish/art/CI/Android release remain; Android export still unverified.
