# LA COMUNA

**An incremental game about building a society together.**

LA COMUNA is an Android-first incremental/idle game. The player starts with a small community and gradually develops the production, infrastructure, institutions and knowledge needed to improve everyone's quality of life.

The game explores socialist and cooperative ideas through gameplay: collective ownership, democratic planning, worker self-management, mutual aid, equality, reduced necessary labour and ecological sustainability.

## Current status

**M0 baseline complete; M1 planned, not implemented.** The repository contains a runnable Godot 4.8 baseline (minimal scene, headless test harness and development/export documentation). No game simulation features are implemented yet.

See:
- `AGENTS.md` — permanent instructions for coding agents.
- `NEXT_STEPS.md` — current task and immediate next action.
- `docs/DEVELOPMENT.md` — verified environment, run/test/export commands and limitations.
- `docs/PLAN_M0_M1.md` — M0 evidence, proposed M1 plan and open decisions.
- `docs/VISION.md` — product vision and principles.
- `docs/GAME_DESIGN.md` — gameplay systems.
- `docs/ECONOMY.md` — resources, production and simulation rules.
- `docs/POLITICAL_SYSTEMS.md` — governance and organizational approaches.
- `docs/PROGRESSION.md` — eras, unlocks and long-term progression.
- `docs/TECHNICAL_ARCHITECTURE.md` — proposed Godot architecture.
- `docs/ROADMAP.md` — milestones and delivery sequence.
- `docs/DECISIONS.md` — recorded architecture decisions.

## Technology direction

- Godot 4.x
- GDScript
- 2D game
- Android first
- Local saves; no backend required for the initial game

The exact Godot minor version and Android export configuration should be selected after checking the development environment.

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
