# NEXT_STEPS — LA COMUNA

## Project status
- Overall status: M5 implemented; M6 next.
- Last completed milestone: M5 — Production chains and tools.
- Current implementation status: Runnable Godot 4.8 settlement screen with production chains, storage limits, bottleneck statuses, population/workforce, wellbeing/warnings, offline progression and robust local saves.
- Current milestone: M6 — Assemblies and first governance policies (not started).

## What M5 delivered
- Two new resources: Tools and Construction materials.
- Workshop building: 1 worker slot per level; consumes wood 0.15/s, stone 0.10/s and energy 0.05/s; produces tools 0.04/s and construction materials 0.05/s; build cost 40 wood + 25 stone.
- Data-driven building `inputs` and `outputs` maps; simulation scales production proportionally when inputs are insufficient and stops when depleted or storage full.
- Storage capacity per resource (`storage_capacity` in resource definitions): food 300, wood 300, stone 300, energy 200, tools 100, construction materials 100.
- Storehouse building: increases storage for every resource per level (food/wood/stone/energy +100, tools/construction materials +50); costs wood, stone, tools and construction materials; no workers required.
- Output storage limits reduce/stop production without wasting inputs; stocks clamp at capacity.
- Per-building bottleneck status (`producing`, `reduced`, `stopped`, `passive`, `unbuilt`) with reasons: no workers, understaffed, missing input, low input, storage full/nearly full.
- UI shows stock/capacity per resource, input/output recipes in building cards, building status line with bottleneck reasons, and existing resource/worker/build/upgrade controls.
- Save schema v4: v1-v3 saves migrate safely; legacy saves get new resources default 0; v4 requires all current resources and timestamp.
- Data version 5.
- Documentation updated in `README.md`, `docs/DEVELOPMENT.md`, `docs/PLAN_M5.md`, `docs/DECISIONS.md`, `docs/ROADMAP.md`, `docs/GAME_DESIGN.md` and `docs/ECONOMY.md`.

## Tests performed
- `godot --headless --path . -s res://tests/run_tests.gd` → 53 tests, 0 failures.
  - New M5 tests: data-driven workshop inputs/outputs, conversion over time, proportional scaling when wood runs out, recovery after adding wood, unstaffed/missing-energy bottlenecks, storage full stopping workshop without wasting inputs, Storehouse restoring production, storage clamping/throttling, Storehouse upgrade capacity, passive status.
  - Save schema v4 validation and legacy resource defaults.
  - All existing M1-M4 tests continue to pass.
- `godot --headless --path . --quit-after 2` → main scene loads and exits 0.
- Headless UI check: Tools/Construction materials cards, Workshop/Storehouse cards, stock/capacity labels, Producing status and recipe `Uses` text render.

## Known limitations
- Only one production chain (Workshop) and one storage building (Storehouse); no multi-step chains/tools consumption in other upgrades yet.
- Offline simulation now includes chains/storage; 8h offline benchmark ~750ms headless with current plan computation.
- No governance/proposals/events yet (M6).
- No research, ecology, multiple communities or final art.
- Android export still unverified end-to-end: only `android_release.apk` template is installed (no debug template), no release keystore is configured and no device test was performed.

## Next task — M6: Assemblies and first governance policies
Implement only after reviewing M6 acceptance with the user. Planned features from `ROADMAP.md`:
- Assembly screen.
- Proposals and choices.
- Basic policy settings.
- Participation and coordination indicators.
- First events.

Acceptance:
- Decisions change documented simulation values.
- Consequences are visible and understandable.
- Policies are not merely cosmetic.
- Update documentation, `NEXT_STEPS.md` and `docs/DECISIONS.md`.

Open M6 design questions to resolve before coding:
- Which first proposals/policies and which simulation values they modify.
- How participation/coordination indicators are calculated and displayed.
- Decision cadence/requirements (resources, timing, cooldowns) and event triggers.
- How to keep policies composable and avoid one dominant option.
- Save schema migration for policies/events state.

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
