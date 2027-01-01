# LA COMUNA

**An incremental game about building a society together.**

LA COMUNA is an Android-first incremental/idle game about developing a cooperative society through shared production, collective infrastructure, democratic governance, knowledge and ecological care.

## Current status

**M12 — Multiple communities and federation implemented.** The Godot 4.8 project includes Settlement, Assembly, Research and Federation views with production chains, storage, population/workforce, wellbeing, governance, research, public services, automation/work-time, persistent ecology and federation cooperation, offline progression and robust local saves.

Implemented:
- **M1–M4:** economy loop, population/workforce, wellbeing/warnings, offline progression and robust saves.
- **M5–M8:** production chains/storage, assemblies/policies, organizational approaches, research/knowledge/technology.
- **M9–M11:** public services, quality-of-life dimensions, automation/work-time, persistent ecology.
- **M12:** 3 member communities with distinct specializations/roles, independent partner production/needs/stocks (autonomy), explicit validated transfers to/from communities, federation governance, shared projects with prerequisites/costs/modifiers (federation council, tool library, seed bank), Federation UI tab, save schema v9 with legacy defaults/validation.

Not yet implemented: final polish/art/audio/Android release (M13 — in progress next).

See `AGENTS.md`, `NEXT_STEPS.md`, `docs/DEVELOPMENT.md`, `docs/PLAN_M0_M1.md` … `docs/PLAN_M12.md`, design docs and `docs/DECISIONS.md`.

## Technology direction

- Godot 4.x (baseline verified with Godot 4.8.stable), GDScript, 2D, Android first, local saves/no backend.

The Android export configuration still needs end-to-end verification, CI/release setup, art/audio/accessibility polish and device testing.

## Working with an AI coding agent

Start the agent in the repository root and ask it to read `AGENTS.md`, `NEXT_STEPS.md` and relevant design docs, inspect the repository, work only on the next approved delivery, run tests, update documentation and propose the next delivery without implementing it automatically.

## Core success criterion

The community should become better at meeting people's needs while reducing avoidable labour and ecological damage. More production is useful only when it contributes to a better life.
