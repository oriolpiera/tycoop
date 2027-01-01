# M2 — Population and Labour (Implemented)

## Scope delivered
- Population count and housing capacity displayed on the settlement screen.
- Workforce pool derived from population (`workforce_ratio: 1.0`), showing assigned and unassigned workers.
- Worker assignment per production building via `+`/`-` controls; each production building level provides 1 worker slot; Housing needs none.
- Production scales linearly with staffing; unstaffed buildings produce nothing.
- Food demand scales with population (`0.01` food/second per person, shown per minute); stock clamps at zero.
- Basic growth every 20 seconds when housing capacity is available, food stock is positive and net food rate is non-negative; blocked growth shows a reason and resets progress.
- Fixed 0.1s simulation step with accumulator; deterministic and independent of render FPS.
- Save schema v2 with population, assignments, growth progress and simulation remainder; v1 saves migrate safely.
- UI People panel and building worker controls.

## Data changes (`data/economy.json`, version 2)
- Starting buildings: Community garden level 1 and Housing level 1; starting assignment: 1 worker in the garden.
- Population block: starting population 4, workforce ratio 1.0, food consumption 0.01/person/second, growth interval 20 seconds.
- Production buildings get `worker_capacity_per_level: 1`; Housing `0`.

## Domain and persistence changes
- `BuildingDefinition` parses `worker_capacity_per_level`.
- `GameData` validates population fields, worker capacity and starting assignments against slots and workforce.
- `GameState` tracks `population`, `assignments`, `growth_progress` and `simulation_remainder`.
- `EconomySimulator` computes production, consumption and net rates, workforce/assignment counts, growth conditions, and advances in fixed steps.
- `GameSession` exposes population/workforce queries and `assign_worker`/`unassign_worker` commands with clear rejection messages.
- `SaveManager` uses schema version 2, validates v2 fields and migrates v1 saves by preserving stocks/buildings and applying M2 defaults.
- Settlement UI adds People panel (population, housing, workforce, food demand, growth status), worker rows and preserves build/upgrade/save flows.

## Verification
- `godot --headless --path . -s res://tests/run_tests.gd` → 24 tests, 0 failures.
- `godot --headless --path . --quit-after 2` → exits 0.
- Headless UI interaction check verified People labels, Forestry build, worker assignment, updated workforce label and save creation.

## Known limitations
- No wellbeing/needs warnings/recovery (M3).
- No starvation deaths; food shortage only pauses growth in M2.
- No offline progression (M4), storage limits/production chains (M5), governance (M6).
- Android export remains unverified end-to-end.
