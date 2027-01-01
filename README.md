# LA COMUNA

**An incremental game about building a society together.**

LA COMUNA is an Android-first incremental/idle game. The player starts with a small community and gradually develops the production, infrastructure, institutions and knowledge needed to improve everyone's quality of life.

The game explores socialist and cooperative ideas through gameplay: collective ownership, democratic planning, worker self-management, mutual aid, equality, reduced necessary labour and ecological sustainability.

## Current status

**M8 — Research and technology implemented.** The Godot 4.8 project opens and runs on Settlement, Assembly and Research views with resource production chains, storage, population/workforce, wellbeing, policies, proposals, events, organizational approaches, research categories/technologies, knowledge systems, offline progression and robust local saves.

Implemented so far:
- **M1:** resources, buildings, build/upgrade and production; local save/load.
- **M2:** population, housing, workforce assignment, staffing-scaled production, food demand and growth; fixed simulation step.
- **M3:** derived food security, housing access, wellbeing score/levels, explanations, warnings and recoverable shortages.
- **M4:** timestamp-based offline progression with cap/summary, clock rollback handling, backup/recovery saves and pause/resume safety.
- **M5:** Workshop production chain, data-driven inputs/outputs, storage caps, Storehouse and bottleneck statuses.
- **M6:** Assembly hall, Assembly view, indicators, policies, proposals, triggered events and governance persistence.
- **M7:** Composable organizational approaches with explicit trade-offs, combination overhead and save schema v6.
- **M8:** Research data (`data/research.json`), 3 research categories, 5 technologies with prerequisites/costs/modifiers/building unlocks, Knowledge resource, Learning centre/Library/Greenhouse buildings, Research view, locked-building requirements and save schema v7.

Not yet implemented: public services and social development (M9), automation/work time (M10), ecology (M11), federation networks (M12), release polish (M13).

See:
- `AGENTS.md` — permanent instructions for coding agents.
- `NEXT_STEPS.md` — current task and immediate next action (M9).
- `docs/DEVELOPMENT.md` — verified environment, run/test/export commands and rules.
- `docs/PLAN_M0_M1.md` — M0/M1 plan, completion evidence and resolved decisions.
- `docs/PLAN_M2.md` — M2 implementation rules, verification and limitations.
- `docs/PLAN_M3.md` — M3 wellbeing model, warnings, verification and limitations.
- `docs/PLAN_M4.md` — M4 offline progression and persistence details.
- `docs/PLAN_M5.md` — M5 production chains, storage limits and bottleneck details.
- `docs/PLAN_M6.md` — M6 governance model, content, verification and limitations.
- `docs/PLAN_M7.md` — M7 organizational approaches, trade-offs and verification.
- `docs/PLAN_M8.md` — M8 research system, content, unlocks and verification.
- `docs/VISION.md` — product vision and principles.
- `docs/GAME_DESIGN.md` — gameplay systems.
- `docs/ECONOMY.md` — resources, production and simulation rules.
- `docs/POLITICAL_SYSTEMS.md` — governance and organizational approaches.
- `docs/PROGRESSION.md` — eras, unlocks and long-term progression.
- `docs/TECHNICAL_ARCHITECTURE.md` — proposed Godot architecture.
- `docs/ROADMAP.md` — milestones and delivery sequence.
- `docs/DECISIONS.md` — recorded architecture decisions.

## Technology direction

- Godot 4.x (baseline verified with Godot 4.8.stable)
- GDScript
- 2D game
- Android first
- Local saves; no backend required for the initial game

The exact Android export configuration must still be verified on a device once debug templates and signing are configured.

## Working with an AI coding agent

Start the agent in the repository root and ask it to:
1. Read `AGENTS.md`, `NEXT_STEPS.md` and the relevant design documents.
2. Inspect the actual repository.
3. Work only on the next approved delivery.
4. Run tests and update documentation.
5. Propose the next delivery without implementing it automatically.

## Design status vocabulary

Use these labels consistently:
- **Implemented** — working and tested.
- **Partially implemented** — some functionality exists; limitations are documented.
- **Designed** — requirements and behaviour are specified, not implemented.
- **Planned** — accepted direction, details may still need design.
- **Under consideration** — an option, not an approved requirement.

## Core success criterion

The community should become better at meeting people's needs while reducing avoidable labour and ecological damage. More production is useful only when it contributes to a better life.
