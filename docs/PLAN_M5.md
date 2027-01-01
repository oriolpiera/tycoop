# M5 — Production Chains and Tools (Implemented)

## Scope delivered
- New resources: `tools` and `construction_materials`, each with storage capacity and starting stock 0.
- Workshop building: base cost 40 wood + 25 stone, 1 worker slot per level, inputs wood 0.15/s + stone 0.10/s + energy 0.05/s, outputs tools 0.04/s + construction materials 0.05/s.
- Data-driven `inputs`/`outputs` support in BuildingDefinition and validation in GameData (data version 5).
- Proportional input shortage scaling across consuming buildings; missing inputs stop production predictably; recovery when inputs become available.
- Resource storage capacities (`storage_capacity` on ResourceDefinition):
  - food/wood/stone 300, energy 200, tools/construction materials 100.
- Storehouse building: 0 workers; storage capacity per level food/wood/stone/energy +100, tools/construction materials +50; base cost 40 wood + 30 stone + 4 tools + 8 construction materials.
- Output storage headroom scaling: production reduces/stops rather than wasting inputs when output storage is full; stocks clamp to capacity.
- Building statuses (`get_building_status`) with states producing/reduced/stopped/passive/unbuilt and reasons: no workers, understaffed, missing input, low input, storage full/nearly full.
- Building rates (`get_building_rates`) used by UI to display actual current output.
- UI resource cards show stock / storage capacity; building cards show recipe effect, status/bottleneck line, worker controls, costs and actions.
- Save schema v4 with legacy migration for v1-v3 (new resources default to starting values 0), strict v4 validation requiring all current resources and timestamp.
- Docs updated: README, NEXT_STEPS, DECISIONS D-023–D-026, DEVELOPMENT, ROADMAP, GAME_DESIGN, ECONOMY.

## Verification
- `godot --headless --path . -s res://tests/run_tests.gd` → 57 tests, 0 failures (including production-chain/bottleneck/storage tests, tightest-limit/full-stock flow tests, Storehouse UI storage-bonus test and v4 migration/validation test).
- `godot --headless --path . --quit-after 2` → exits 0.
- Headless UI check verified Tools/Construction materials cards, Workshop/Storehouse cards, stock/capacity labels (`40 / 300`, `0 / 100`), `Producing` status and recipe `Uses` text; Storehouse effect and per-level contribution show storage bonuses.
- 8h offline benchmark: ~900ms headless with iterative chain planning/storage.

## Known limitations
- Only one recipe chain and one storage building; tools/construction materials are consumed by Storehouse construction/upgrades.
- Offline coarse step remains 1.0s + 0.1s remainder; chain bottleneck boundary timing within a second may differ from active play.
- No governance (M6), research, ecology or multiple communities yet.
- Android export remains unverified end-to-end.
