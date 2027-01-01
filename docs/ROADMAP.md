# Roadmap and Delivery Plan

## Delivery rules
- Each milestone must result in a runnable, testable build.
- Complete the smallest coherent vertical slice.
- Do not begin the next milestone until acceptance criteria are met or explicitly deferred.
- Future milestones inform architecture, but are not an excuse to implement them early.
- Update `NEXT_STEPS.md` after every delivery.

## M0 — Repository discovery and project baseline
**Goal:** understand the repository and establish a reliable Godot baseline.

Tasks:
- Inspect existing files, Git status and project configuration.
- Confirm Godot 4 version and Android export requirements.
- Decide test approach.
- Create or adapt project structure.
- Record architecture decisions.

Acceptance:
- Project opens in the selected Godot version.
- A minimal scene runs.
- Development and export instructions exist.
- No unexplained repository changes.

## M1 — First playable economic loop
**Goal:** demonstrate resource production and construction.

Features:
- One settlement.
- Food, wood, stone and energy resource display.
- Basic production.
- Six initial building definitions, with scope trimmed if necessary.
- Build and upgrade.
- Simple resource rates.
- Basic save/load.

Acceptance:
- Player can build and upgrade.
- Production rates update correctly.
- Costs are deducted correctly.
- Save/load round trip works.
- Simulation is independent of render FPS.

**Implementation note (M1 delivered):** trim approved — five buildings (Community garden, Forestry, Quarry, Community energy, Housing); Workshop deferred to M5 and Assembly hall to M6; workers/population/wellbeing/offline deferred to M2/M3/M4. See D-009 and D-010.

## M2 — Population and labour
**Goal:** make people central to production.

Features:
- Population count and housing capacity.
- Workforce pool.
- Worker assignment to buildings.
- Production affected by assigned workers.
- Basic food consumption.
- Basic growth conditions.

Acceptance:
- Workers cannot be assigned twice.
- Unassigned workforce is visible.
- Food demand scales with population.
- Housing capacity constrains growth.

**Implementation note (M2 delivered):** workforce equals population (`workforce_ratio: 1.0`), production buildings have 1 worker slot per level, food consumption is 0.01/person/second, growth is 1 inhabitant per 20s when housing is available and food is secure (food stock > 0 and net food rate >= 0), with no starvation deaths yet. Uses fixed 0.1s simulation steps and save schema v2 with v1 migration. See D-013 to D-016 and `docs/PLAN_M2.md`.

## M3 — Needs and wellbeing
**Goal:** connect economic output to quality of life.

Features:
- Food security.
- Housing access.
- Basic wellbeing calculation.
- Clear warnings and explanations.
- Recovery from shortages.

Acceptance:
- Wellbeing responds to actual conditions.
- UI explains major positive and negative factors.
- Ordinary shortages do not create irreversible failure.

**Implementation note (M3 delivered):** derived 0–100 wellbeing from food security (50%) and housing access (50%); data-configurable weights/thresholds; actionable warnings with cause and hint; recoverable shortages with no deaths; Wellbeing UI panel; data version 3, save schema unchanged. See D-017 to D-019 and `docs/PLAN_M3.md`.

## M4 — Offline progression and robust persistence
**Goal:** make the idle loop reliable.

Features:
- Timestamp-based offline progress.
- Configurable cap.
- Return summary.
- Save versioning and validation.
- Safe handling of app pause/resume.

Acceptance:
- Offline production is applied once.
- Cap works.
- Invalid or older saves are handled safely.
- Tests cover time edge cases.

**Implementation note (M4 delivered):** save schema v3 with `last_saved_unix_time`, v1/v2 migration, backup `.bak` recovery, timestamp-based offline progression capped by data (default 8h), 1.0s deterministic offline steps, return summary with resource/population changes, clock rollback handling, pause/resume saving and welcome-back UI panel. See D-020 to D-022 and `docs/PLAN_M4.md`.

## M5 — Production chains and tools
**Goal:** introduce interdependent production.

Features:
- Workshop.
- Tools and construction materials.
- Inputs and outputs.
- Storage limits.
- Bottleneck explanations.

Acceptance:
- Missing inputs stop or reduce production predictably.
- Production chains are data-driven.
- Player can identify and fix bottlenecks.

**Implementation note (M5 delivered):** Workshop converts data-driven inputs (wood, stone, energy) into tools and construction materials; input shortages scale/stop production proportionally; per-resource storage capacities plus Storehouse expansion prevent overflow without wasting inputs; per-building status reasons explain bottlenecks in the UI; data version 5, save schema v4 with legacy migration. See D-023 to D-026 and `docs/PLAN_M5.md`.

## M6 — Assemblies and first governance policies
**Goal:** make collective decisions affect the simulation.

Features:
- Assembly screen.
- Proposals and choices.
- Basic policy settings.
- Participation and coordination indicators.
- First events.

Acceptance:
- Decisions change documented simulation values.
- Consequences are visible and understandable.
- Policies are not merely cosmetic.

**Implementation note (M6 delivered):** Assembly hall unlocks governance; `data/governance.json` defines 2 policies, 2 proposals and 2 triggered events with costs/choices/modifiers; modifiers change production, food consumption, storage and participation/coordination indicators; Assembly view shows indicators, active effects and decisions with locked/active/need-resources/resolved states; save schema v5 persists governance state. See D-027 to D-030 and `docs/PLAN_M6.md`.

## M7 — Organizational approaches
**Goal:** introduce composable institutional principles.

Features:
- Democratic planning.
- Worker cooperatives.
- Self-management/federation.
- Representative institutions.
- Initial combinations and trade-offs.

Acceptance:
- At least two combinations are viable.
- No approach is universally dominant.
- Effects are transparent and tested.

**Implementation note (M7 delivered):** four composable approaches in governance data v2 (democratic planning, worker cooperatives, self-management/federation, representative institutions) with explicit non-dominant trade-offs; coordination overhead 5% per extra active approach; Assembly approach cards with Adopt/Withdraw and effects; save schema v6 persists approaches with v1–v5 migration. Tests cover pairwise non-dominance, two viable combinations (planning+representative vs worker+self-management) and all-four overhead. See D-031 to D-034 and `docs/PLAN_M7.md`.

## M8 — Research and technology
**Goal:** provide medium- and long-term progression.

Features:
- Research categories.
- Unlocks.
- Efficiency and capability technologies.
- Education and knowledge systems.

Acceptance:
- Research unlocks meaningful new options.
- No progression dead ends.
- Technology data is maintainable.

**Implementation note (M8 delivered):** `data/research.json` v1 with 3 categories and 5 technologies (costs/prerequisites/modifiers/unlocks); Knowledge resource from Learning centre and unlocked Community library; Greenhouse unlocked by Season extension; crop rotation/shared learning/participatory planning provide efficiency/capability modifiers; research tree validated acyclic/reachable; Research view and locked-building requirements in Settlement; save schema v7 persists researched techs with v1–v6 migration. See D-035 to D-038 and `docs/PLAN_M8.md`.

## M9 — Public services and social development
**Goal:** expand beyond subsistence.

Features:
- Healthcare.
- Education.
- Culture.
- Public transport or equivalent shared infrastructure.
- More detailed needs and wellbeing.

Acceptance:
- Services improve identifiable needs.
- Resource and labour costs are clear.
- Quality of life is more than a single score.

**Implementation note (M9 delivered):** `data/services.json` defines healthcare, education, culture and shared mobility; Community clinic/centre/transport plus education coverage from Learning centre/Library; capacity = level × capacity × staffing, coverage = capacity/population; quality-of-life report has six dimensions; Settlement Public services panel shows coverage/status/cost note. Save schema unchanged (derived state), economy data v8. See D-039 to D-041 and `docs/PLAN_M9.md`.

## M10 — Automation and working-time choices
**Goal:** turn productivity into social choices.

Features:
- Advanced machinery.
- Automation.
- Reduced labour requirements.
- Work-time allocation.
- Leisure, care and cultural development.

Acceptance:
- Automation can reduce necessary labour.
- Player can choose how saved time is used.
- Increased production is not always the best choice.

**Implementation note (M10 delivered):** research category Automation and work (Advanced machinery +4% production; Automation unlocks Automated workshop with 0 workers, energy input, tools/materials output); work_time policy with standard/more leisure/care/community/culture/learning/more production trade-offs; service capacity multiplier and time-autonomy dimension; UI services/time-autonomy and active-effects updates. Economy data v9, governance v3, research v2; save schema unchanged v7. See D-042 to D-044 and `docs/PLAN_M10.md`.

## M11 — Ecological systems
**Goal:** make environmental limits part of the economy.

Features:
- Regeneration and depletion.
- Pollution.
- Recycling and repair.
- Renewable energy.
- Biodiversity or ecosystem resilience.

Acceptance:
- Environmental effects persist over time.
- Short-term and long-term trade-offs exist.
- Sustainable strategies are viable.

**Implementation note (M11 delivered):** `data/ecology.json` v1 with forest/soil/air/biodiversity metrics, regeneration and staffed building impacts; Recycling and repair centre + Solar array buildings and Circular repair/Renewable grid research; EcologySimulator each step/offline; Ecology UI panel and building effects; save schema v8 with validation/legacy defaults; economy data v10, research v3. Tests cover depletion/regeneration, restorative/renewable improvements, persistence/migration/UI. See D-045 to D-047 and `docs/PLAN_M11.md`.

## M12 — Multiple communities and federation
**Goal:** expand from one settlement to a network.

Features:
- Additional communities with different conditions.
- Specialization.
- Resource exchange.
- Shared projects.
- Federation governance.

Acceptance:
- Communities have distinct but understandable roles.
- Transfers are explicit and testable.
- Cooperation offers benefits without making local autonomy meaningless.

**Implementation note (M12 delivered):** `data/federation.json` v1 with three specialized communities (Riverside growers food, Forest cooperative wood, Quarry commune stone), independent partner stocks/production/needs; explicit validated transfers in GameSession; federation council + tool library + seed bank shared projects with prerequisites/costs/modifiers; Federation UI tab; save schema v9 with legacy defaults/validation. See D-048 to D-050 and `docs/PLAN_M12.md`.

## M13 — Content, polish and release preparation
**Goal:** produce a coherent public release.

Features:
- Art and animation pass.
- Sound and accessibility options.
- Tutorial and onboarding.
- Balance pass.
- Android performance and lifecycle testing.
- Privacy and store listing review.

Acceptance:
- No critical bugs.
- Core loop is understandable.
- Saves are robust.
- Android build is tested on real hardware.
- All included content has appropriate licences.

**Implementation note (M13 code delivered):** onboarding checklist, Settings tab (text scale/sound/haptics/checklist), local SettingsStore, privacy/release docs and balance review delivered with 108 tests. Remaining post-M13 release tasks: ComfyUI art integration, GitHub Actions tests/Android release adapted from playtycoon, first release and real-device Android verification. See D-051 to D-053 and `docs/PLAN_M13.md`, `docs/RELEASE.md`.

## Prioritization rule
If time is limited, prioritize:
1. Correct simulation.
2. Understandable feedback.
3. Satisfying progression.
4. Reliable saves/offline progress.
5. Visual polish.
6. Additional content.

## Release strategy
Use internal Android APK builds for testing. Consider AAB / Play Store distribution only when the game is stable and the release requirements are known.
