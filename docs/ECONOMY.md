# Economy and Simulation Design

## 1. Purpose
Define a transparent, extensible economy that supports incremental gameplay without becoming a full macroeconomic simulator.

The economy exists to model the relationship between resources, production, labour, needs, distribution and ecological constraints.

## 2. Resource categories
### Physical stocks
Initial:
- Food
- Wood
- Stone
- Energy

Planned:
- Water
- Tools
- Metal
- Construction materials
- Machinery
- Electronics
- Medicine
- Research materials

### Knowledge and social capacities
Knowledge, organizational capacity, skills and cultural capacity may be represented as progress values or capacities rather than ordinary stockpiled commodities. Do not treat every social value as a spendable currency.

### Social indicators
- Wellbeing
- Equality
- Participation
- Sustainability
- Autonomy
- Leisure time

These are indicators derived from conditions and policies, not resources to spend.

## 3. Production model
A building definition describes:
- Inputs per simulation time unit.
- Outputs per simulation time unit.
- Worker requirement/capacity.
- Efficiency modifiers.
- Upgrade effects.
- Unlock conditions.
- Optional maintenance.

Effective production should be affected by:
- Assigned workers / required workers.
- Technology.
- Input availability.
- Relevant policy.
- Environmental conditions in later phases.

A building with missing inputs should reduce or stop production predictably. The UI must explain why.

## 4. Initial economy loop
Initial example, values are placeholders for balancing:
- Community garden produces food.
- Forestry produces wood.
- Quarry produces stone.
- Housing consumes construction resources and increases capacity.
- Assembly hall improves coordination or unlocks governance.
- Workshop may convert wood/stone into tools in a later MVP iteration.

The first prototype should use a small number of buildings and avoid unnecessary resource dependencies.

## 5. Population needs
Food demand should scale with population. Housing capacity constrains growth. Later needs may include water, healthcare, education, energy and cultural access.

Do not simulate individual hunger timers in the initial version. Use aggregate demand and clear community status.

## 6. Labour
Track total workforce, assignments and unassigned workers.

A worker allocation rule must be explicit:
- Buildings may require a minimum number of workers.
- Production scales up to a defined capacity.
- Over-assignment is impossible.
- Unassigned people remain available for future buildings and non-production activities.

Later, split time into:
- Necessary work.
- Care and community work.
- Education/research.
- Leisure.

The player should be able to turn productivity improvements into reduced working time rather than always increasing output.

**M2 implementation note:** workforce is derived from population (`workforce_ratio: 1.0` in `data/economy.json`); production buildings have `worker_capacity_per_level: 1`; effective output scales linearly with assigned workers divided by capacity; unassigned workers are tracked and visible; food consumption is `population * food_consumption_per_person` per second. Basic population growth uses a fixed 20s interval with housing and food-security conditions (D-013 to D-015).

## 7. Distribution
Policies may include:
- Needs-based allocation.
- Equal basic allocation.
- Contribution-sensitive supplementary allocation.
- Community reserves.
- Emergency prioritization.

These are policy parameters, not necessarily separate currencies.

Effects should depend on context. For example, needs-based allocation can improve protection during scarcity; reserves can improve resilience; equal allocation can improve perceived fairness but may not address unequal needs by itself.

Avoid a single policy being best in all situations.

## 8. Economic balance and bottlenecks
The game should create understandable bottlenecks:
- Not enough workers.
- Missing input resources.
- Insufficient storage.
- Inadequate infrastructure.
- Ecological constraints in later phases.

Always show the player the cause of a bottleneck and at least one plausible response.

## 9. Costs and progression curves
Use data-driven cost formulas. A typical building upgrade may use:
`cost(level) = base_cost * growth_factor ^ level`

This is a candidate formula, not a fixed requirement. Balance each resource independently and test that costs do not create dead ends.

Avoid runaway exponential costs that make progress depend on long idle waits.

## 10. Wellbeing model
Wellbeing should be derived from multiple factors, such as:
- Food security.
- Housing access.
- Healthcare access (later).
- Education (later).
- Leisure time.
- Equality.
- Ecological quality.
- Participation and autonomy.

Use bounded values and transparent explanations. Avoid a single opaque “happiness” number that hides the causes.

**M3 implementation note:** wellbeing is derived (not saved) from food security and housing access, weighted 50/50 in data. Food security combines reserve coverage against a 60s demand target with whether net food rate is non-negative; housing access is capacity divided by population clamped to 1. Scores map to Thriving/Stable/Strained/Critical levels, with factor explanations and actionable warnings. Shortages are recoverable with no deaths. See D-017 to D-019 and `docs/PLAN_M3.md`.

## 11. Ecological model (planned)
Introduce:
- Renewable resource regeneration.
- Non-renewable stock depletion.
- Pollution.
- Land and water impacts.
- Recycling and repair.
- Biodiversity and resilience.

Production should have environmental costs where appropriate. Ecological indicators should respond over time, not only as instant penalties.

## 12. Offline simulation
Prefer aggregate simulation over per-frame loops:
- Compute elapsed seconds.
- Apply production and consumption using stable rates.
- Apply caps and storage limits.
- For interacting chains, use bounded simulation steps or a deterministic solver.
- Persist the last simulation timestamp.

Document any simplifications. Test edge cases: zero workers, missing inputs, full storage, app closed for longer than cap, clock moving backwards and save version changes.

**M4 implementation note:** offline progress is timestamp-based (`last_saved_unix_time`), capped by `offline_progression.cap_seconds` (default 8h), simulated deterministically with 1.0s coarse steps plus 0.1s remainder, and applied once on load/resume with an immediate save of the updated timestamp. Negative/zero/non-finite elapsed applies nothing; clock rollback resets timestamp. Summary reports applied/capped duration, resource changes and population growth. Save schema v3 adds backup/recovery (`.bak`). See D-020 to D-022 and `docs/PLAN_M4.md`.

## 13. Testing
Create unit tests for:
- Production rates.
- Input shortages.
- Worker allocation.
- Population consumption.
- Construction costs.
- Upgrade costs.
- Storage caps.
- Offline elapsed-time caps.
- Save/load round trips.
- Deterministic simulation results.

**M5 implementation note:** building definitions carry data-driven `inputs` and `outputs`; production scales proportionally with staffing, global input availability and output storage headroom. Resources have `storage_capacity` (food/wood/stone 300, energy 200, tools/construction materials 100); Storehouse adds per-level capacity. Workshop (1 worker/level) turns wood+stone+energy into tools+construction materials. Stocks clamp to capacity; output-full and input-missing bottlenecks are explained via building status reports. See D-023 to D-026 and `docs/PLAN_M5.md`.

**M6 implementation note:** governance policies, proposals and events apply data-driven modifiers to simulation: multiplicative production/food-consumption/storage modifiers and additive participation/coordination bonuses. Assembly hall gates decisions and raises participation/coordination indicators. See D-027 to D-030 and `docs/PLAN_M6.md`.

**M7 implementation note:** four composable organizational approaches feed the same modifier pipeline with explicit trade-offs; combining approaches beyond the first applies data-driven coordination overhead (`approach_overhead_per_extra` 0.05). Active approach state persists in save schema v6. See D-031 to D-034 and `docs/PLAN_M7.md`.

**M8 implementation note:** Knowledge resource is produced by Learning centre and unlocked Community library; data-driven research technologies cost stored resources, require prerequisites, unlock buildings (Community library, Greenhouse) and/or apply efficiency/capability modifiers through the shared modifier pipeline. Research modifiers combine with governance effects in production, food use, storage and indicators. See D-035 to D-038 and `docs/PLAN_M8.md`.

**M9 implementation note:** service buildings define `service_type`/`service_capacity_per_level`; coverage = level × capacity/level × staffing / population (clamped). Services are healthcare, education, culture and shared mobility; cost is build materials plus assigned worker time. See D-039 to D-041 and `docs/PLAN_M9.md`.

**M10 implementation note:** Automated workshop consumes energy to produce tools/construction materials with 0 worker slots; Work-time allocation policy modifies production, service capacity, participation and time autonomy via shared modifiers; quality-of-life report adds time autonomy dimension. See D-042 to D-044 and `docs/PLAN_M10.md`.

**M11 implementation note:** EcologySimulator updates forest/soil/air/biodiversity metrics each step (online/offline) with natural regeneration and staffed building impacts; extraction/industry degrade while recycling centre, solar array and shared transport restore; metrics persist in save schema v8. See D-045 to D-047 and `docs/PLAN_M11.md`.

**M12 implementation note:** FederationSimulator advances independent specialized member community stocks/production/needs each step; GameSession provides explicit validated transfers and one-time shared projects whose modifiers merge into the shared modifier pipeline; federation state persists in save schema v9. See D-048 to D-050 and `docs/PLAN_M12.md`.
