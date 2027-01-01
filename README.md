# LA COMUNA

**An incremental game about building a society together.**

LA COMUNA is an Android-first incremental/idle game. The player starts with a small community and gradually develops the production, infrastructure, institutions and knowledge needed to improve everyone's quality of life.

The game explores socialist and cooperative ideas through gameplay: collective ownership, democratic planning, worker self-management, mutual aid, equality, reduced necessary labour and ecological sustainability.

## Current status

**M10 — Automation and working-time choices implemented.** The Godot 4.8 project opens and runs on Settlement, Assembly and Research views with production chains, storage, population/workforce, wellbeing, governance, research, public services, automation/working-time choices, quality-of-life dimensions, offline progression and robust local saves.

Implemented so far:
- **M1–M4:** economy loop, population/workforce, wellbeing/warnings, offline progression and robust saves.
- **M5–M8:** production chains/storage, assemblies/policies, organizational approaches, research/knowledge/technology unlocks.
- **M9:** public services (healthcare, education, culture, shared mobility) and quality-of-life dimensions.
- **M10:** Automation and work research category; Advanced machinery (+4% production) and Automation (unlocks Automated workshop: 0 workers, energy input, tools/construction materials output); Work-time allocation policy with standard/more leisure/care & community/culture & learning/more production options; time-autonomy quality-of-life dimension and service-capacity multiplier; Assembly/UI transparency and docs.

Not yet implemented: ecology (M11), federation networks (M12), release polish (M13).

See `AGENTS.md`, `NEXT_STEPS.md`, `docs/DEVELOPMENT.md`, `docs/PLAN_M0_M1.md` … `docs/PLAN_M10.md`, design docs and `docs/DECISIONS.md`.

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

## Core success criterion

The community should become better at meeting people's needs while reducing avoidable labour and ecological damage. More production is useful only when it contributes to a better life.
