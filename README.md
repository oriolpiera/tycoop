# LA COMUNA

**An incremental game about building a society together.**

LA COMUNA is an Android-first incremental/idle game. The player starts with a small community and gradually develops the production, infrastructure, institutions and knowledge needed to improve everyone's quality of life.

The game explores socialist and cooperative ideas through gameplay: collective ownership, democratic planning, worker self-management, mutual aid, equality, reduced necessary labour and ecological sustainability.

## Current status

**M5 — Production chains and tools implemented.** The Godot 4.8 project opens and runs on a single settlement screen with resources, buildings, population, workforce assignment, food consumption, growth, derived wellbeing, warnings, bidirectional production chains, storage limits, bottleneck feedback, timestamp-based offline progression and validated local save/load with backup recovery.

Implemented so far:
- **M1:** food, wood, stone and energy; data-driven buildings; build/upgrade costs and production; local save/load.
- **M2:** population and housing capacity; workforce pool; worker assignment; production scaled by staffing; food demand; growth every 20s when housing and food allow; fixed 0.1s simulation step.
- **M3:** derived food security, housing access, 0–100 wellbeing score with levels, transparent factor explanations and actionable warnings; recoverable shortages.
- **M4:** timestamp-based offline progression with configurable cap (default 8h), return summary, clock-rollback handling, save schema v3/v1-v2 migration, backup/recovery (`.bak`), pause/resume saving and welcome-back UI panel.
- **M5:** Workshop chain (wood + stone + energy → tools + construction materials), data-driven building inputs/outputs, proportional input-shortage scaling and recovery, per-resource storage capacities, Storehouse building expanding storage, bottleneck status explanations per building, save schema v4 with legacy migration, and storage/bottleneck UI feedback.

Not yet implemented: governance and assembly proposals (M6), research, ecology, multiple communities and final art.

See:
- `AGENTS.md` — permanent instructions for coding agents.
- `NEXT_STEPS.md` — current task and immediate next action (M6).
- `docs/DEVELOPMENT.md` — verified environment, run/test/export commands and simulation notes.
- `docs/PLAN_M0_M1.md` — M0/M1 plan, completion evidence and resolved decisions.
- `docs/PLAN_M2.md` — M2 implementation rules, verification and limitations.
- `docs/PLAN_M3.md` — M3 wellbeing model, warnings, verification and limitations.
- `docs/PLAN_M4.md` — M4 offline progression and persistence details.
- `docs/PLAN_M5.md` — M5 production chains, storage limits and bottleneck details.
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
