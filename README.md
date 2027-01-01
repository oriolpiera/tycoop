# LA COMUNA

**An incremental game about building a society together.**

LA COMUNA is an Android-first incremental/idle game. The player starts with a small community and gradually develops the production, infrastructure, institutions and knowledge needed to improve everyone's quality of life.

The game explores socialist and cooperative ideas through gameplay: collective ownership, democratic planning, worker self-management, mutual aid, equality, reduced necessary labour and ecological sustainability.

## Current status

**M9 — Public services and social development implemented.** The Godot 4.8 project opens and runs on Settlement, Assembly and Research views with production chains, storage, population/workforce, wellbeing, governance, research, public services (healthcare, education, culture, shared mobility), quality-of-life dimensions, offline progression and robust local saves.

Implemented so far:
- **M1–M4:** economy loop, population/workforce, wellbeing/warnings, offline progression and robust saves.
- **M5–M8:** production chains/storage, assemblies/policies, organizational approaches, research/knowledge/technology unlocks.
- **M9:** `data/services.json` with healthcare/education/culture/shared mobility; `service_type`/`service_capacity_per_level` on buildings; Community clinic, Community centre and Community transport; education coverage from Learning centre/Library; ServiceSimulator coverage report; quality-of-life report with six dimensions; Services UI panel and service effect text; save schema unchanged (derived).

Not yet implemented: automation/work time (M10), ecology (M11), federation networks (M12), release polish (M13).

See:
- `AGENTS.md` — permanent instructions for coding agents.
- `NEXT_STEPS.md` — current task and immediate next action (M10).
- `docs/DEVELOPMENT.md` — verified environment, run/test/export commands and rules.
- `docs/PLAN_M0_M1.md` … `docs/PLAN_M9.md` — milestone plans and verification.
- `docs/VISION.md`, `docs/GAME_DESIGN.md`, `docs/ECONOMY.md`, `docs/POLITICAL_SYSTEMS.md`, `docs/PROGRESSION.md`, `docs/TECHNICAL_ARCHITECTURE.md`, `docs/ROADMAP.md`, `docs/DECISIONS.md`.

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
