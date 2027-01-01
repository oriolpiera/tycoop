# Game Design Document

## 1. Genre and format
- Incremental / idle management game.
- Android-first, single-player.
- 2D settlement view with management panels.
- Offline production and local saves.
- No competitive leaderboard in the initial scope.

## 2. Core loop
1. Observe resource stocks, rates and community needs.
2. Build or upgrade a facility.
3. Assign or rebalance workers.
4. Allow production and consumption to run.
5. Resolve a community decision or event.
6. Unlock a technology or service.
7. Improve wellbeing and unlock the next stage.

The loop must be understandable from the UI: show production rates, consumption rates, bottlenecks and the effects of policies.

## 3. Main interface
### Settlement
A visual view of the community and its buildings. Select a building to inspect production, workforce, inputs, outputs, upgrades and status.

### Economy
Resource stock, production/consumption rates, storage capacity and bottleneck warnings.

### People
Population, housing, workforce, assignments, needs, services and leisure.

### Research
Technology tree, research progress and unlocked capabilities.

**M8 implementation note:** Research view lists 3 categories and 5 technologies from `data/research.json`; technologies cost stored Knowledge and materials, require prerequisites, apply efficiency/capability modifiers and unlock Community library and Greenhouse buildings. Learning centre produces Knowledge from the start; locked buildings remain visible with research requirements. See D-035 to D-038 and `docs/PLAN_M8.md`.

### Assembly
Current proposals, decisions, policy settings and community priorities.

**M6 implementation note:** Assembly view (reachable via Settlement/Assembly tabs) shows participation/coordination indicators, active effects, policy settings with trade-offs, one-time proposals and triggered events. Assembly hall unlocks decisions; decisions modify production, food use, storage and indicators; choices are saved in schema v5. See D-027 to D-030 and `docs/PLAN_M6.md`.

**M7 implementation note:** four composable organizational approaches (democratic planning, worker cooperatives, self-management/federation, representative institutions) can be adopted/withdrawn in the Assembly after building an Assembly hall. Each has explicit trade-offs and combining beyond one adds coordination overhead; state persists in save schema v6. See D-031 to D-034 and `docs/PLAN_M7.md`.

**M9 implementation note:** public services (healthcare, education, culture, shared mobility) are building-based and worker-staffed; coverage = capacity/population; quality-of-life report includes food, housing and four service dimensions; Public services UI shows coverage/status and explains build/labour costs. See D-039 to D-041 and `docs/PLAN_M9.md`.

**M10 implementation note:** Advanced machinery and Automation research unlock an Automated workshop that runs with zero workers using energy; Work-time allocation policy trades production against time autonomy, service capacity and participation; quality-of-life gains Time autonomy dimension. See D-042 to D-044 and `docs/PLAN_M10.md`.

**M11 implementation note:** ecological metrics (forest health, soil health, air quality, biodiversity) change over time from natural regeneration and staffed building impacts; Recycling and repair centre/Solar array and circular/renewable research offer sustainable paths; Ecology UI panel and persistent metrics show trade-offs. See D-045 to D-047 and `docs/PLAN_M11.md`.

**M12 implementation note:** Federation view lists specialized member communities with independent stocks/production/needs, explicit Send/Request transfers (local autonomy preserved) and shared projects with prerequisites/costs/benefits under a federation council. See D-048 to D-050 and `docs/PLAN_M12.md`.

The first vertical slice may combine these into fewer screens, but navigation should not prevent later separation.

## 4. Initial MVP content
### Resources
- Food
- Wood
- Stone
- Energy

Tools and knowledge may be introduced as secondary resources in the next content pass, but should not be required for the first functional loop unless implementation planning finds a compelling reason.

### Buildings
1. Community garden — produces food; consumes water only when water is introduced.
2. Forestry — produces wood; later affected by regeneration and biodiversity.
3. Quarry — produces stone; later affects land and resource depletion.
4. Workshop — converts raw materials into tools; can be introduced after the basic loop.
5. Housing — increases population capacity and requires construction materials.
6. Assembly hall — improves participation/coordination and unlocks decisions.

For the smallest M1 slice, the workshop may be simplified or deferred if it adds too much complexity. The roadmap must record the decision.

**M1 implementation note:** the delivered trimmed roster is Community garden, Forestry, Quarry, Community energy (added as the simple energy producer) and Housing. Workshop is deferred to M5 and Assembly hall to M6 (D-009, D-010).

## 5. Building lifecycle
Each building has:
- Stable ID.
- Display name and description.
- Construction cost.
- Production inputs and outputs.
- Worker capacity or requirement.
- Upgrade levels.
- Maintenance requirements where relevant.
- Unlock conditions.
- Optional visual stage.

Buildings should be data-driven. Balance values must not be scattered through UI scripts.

## 6. Population
Population is a group-level simulation initially, not a detailed individual life simulator.

Track:
- Total inhabitants.
- Housing capacity.
- Available workforce.
- Assigned workers by building.
- Unassigned workers.
- Basic food demand.
- Wellbeing.
- Available leisure time (initially simplified).

Later, population may gain skill categories, education, age structure and more detailed needs. Do not implement individual agents or pathfinding in the MVP.

**M2 implementation note:** population starts at 4, workforce is derived from population (`workforce_ratio: 1.0`), production buildings provide 1 worker slot per level, production scales with staffing, food demand is 0.01/person/second, and basic growth occurs every 20 seconds when housing capacity is available and food is secure. See D-013 to D-016 and `docs/PLAN_M2.md`.

**M3 implementation note:** derived wellbeing combines food security and housing access with transparent factors, levels and actionable warnings; ordinary shortages are recoverable and do not cause deaths. See D-017 to D-019 and `docs/PLAN_M3.md`.

**M5 implementation note:** Workshop converts wood, stone and energy into tools and construction materials; resource storage caps and Storehouse expansion limit stocks; per-building bottleneck statuses explain missing inputs, low inputs, unstaffed buildings and full storage in the UI. See D-023 to D-026 and `docs/PLAN_M5.md`.

## 7. Events and decisions
Events introduce dilemmas and variety:
- A neighbouring settlement requests help.
- A storm damages production.
- Workers propose a shorter workday.
- A new farming technique becomes available.
- The community debates investing in a clinic or expanding production.

Each event must have:
- Trigger conditions.
- Choices.
- Immediate effects.
- Long-term effects where applicable.
- Clear explanation of consequences.
- A way to avoid repeated or exploitative event farming.

## 8. Incremental progression
Use a combination of:
- Passive resource generation.
- Building upgrades.
- Milestone unlocks.
- Research.
- New production chains.
- New community institutions.
- New settlement eras.

Avoid excessive exponential inflation. Cost curves should create planning choices, not arbitrary grind.

## 9. Offline progression
When the app resumes:
- Calculate elapsed time from a saved timestamp.
- Apply simulation for elapsed time, capped by a configurable maximum.
- Avoid running thousands of per-frame ticks.
- Apply deterministic aggregate production where possible.
- Show a summary of resources gained and any important shortages.
- Handle clock changes and negative elapsed time safely.

Offline progression must not silently create impossible resource states. The simulation design must decide whether consumption and production are applied continuously or using a bounded step simulation.

**M4 implementation note:** elapsed time since `last_saved_unix_time` is capped (default 8h, data-driven) and applied once using deterministic 1.0s coarse steps plus 0.1s remainder; a welcome-back summary lists duration/cap, resource changes and population growth. Clock rollback and non-finite/negative time apply nothing; save schema v3 keeps a `.bak` backup and migrates older saves safely. See D-020 to D-022 and `docs/PLAN_M4.md`.

## 10. Retention without manipulation
Use:
- Clear medium-term goals.
- Unlockable content.
- Optional daily community projects.
- Meaningful milestones.
- Visual settlement evolution.

Do not use:
- Energy systems that block play.
- Artificially punishing streak loss.
- Loot boxes.
- Pay-to-win upgrades.
- Excessive push notifications.
- Time-limited pressure as the main progression mechanism.

## 11. Failure and recovery
The game may represent shortages, pollution, low participation or poor coordination. Ordinary mistakes should be recoverable.

Avoid instant game-over for a single bad decision. Provide warnings, mitigation options and recovery paths.

## 12. Accessibility
- Scalable text and clear contrast.
- Colour is never the only way to communicate status.
- Large touch targets.
- No essential information conveyed only by animation.
- Adjustable sound and haptics.
- Respect Android safe areas and different aspect ratios.
