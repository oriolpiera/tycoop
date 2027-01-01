# LA COMUNA

**An incremental game about building a society together.**

LA COMUNA is an Android-first incremental/idle game about developing a cooperative society through shared production, public services, democratic governance, knowledge, ecological care and federation between communities.

## Current status

**M13 — Content, polish and release preparation (code delivery complete).** The Godot 4.8 project includes Settlement, Assembly, Research, Federation and Settings views with production chains, storage, population/workforce, wellbeing, governance, research, public services, automation/work-time, persistent ecology, federation cooperation, onboarding checklist, accessibility/feedback settings, offline progression and robust saves.

Implemented milestones:
- **M1–M4:** economy loop, population/workforce, wellbeing/warnings, offline progression and robust saves.
- **M5–M8:** production chains/storage, assemblies/policies, organizational approaches, research/technology.
- **M9–M11:** public services/quality dimensions, automation/work-time, persistent ecology.
- **M12:** member communities, explicit transfers, federation governance and shared projects.
- **M13:** Getting started onboarding checklist, Settings tab (text scale, sound feedback chime, haptics, checklist toggle), privacy/accessibility/release docs, balance review.

Release deliverables included: ComfyUI-generated original art in `assets/ui/` (icon, splash, settlement banner, launcher icon derivatives), GitHub Actions test/Android release workflows adapted from playtycoon, and signed release build configuration.

**First release:** [v0.1.0](https://github.com/oriolpiera/tycoop/releases/tag/v0.1.0) with signed APK artifact; Tests and Android Release workflows green. Remaining post-release verification is tracked in `docs/RELEASE.md` (real-device Android testing/store review).

See `AGENTS.md`, `NEXT_STEPS.md`, `docs/DEVELOPMENT.md`, `docs/RELEASE.md`, `docs/PLAN_M0_M1.md` … `docs/PLAN_M13.md`, design docs and `docs/DECISIONS.md`.

## Technology direction

- Godot 4.x (baseline verified with Godot 4.8.stable), GDScript, 2D, Android-first, local saves/no backend.

## Working with an AI coding agent

Start in the repository root, read `AGENTS.md`, `NEXT_STEPS.md` and relevant design docs, inspect the repository, work on the next approved delivery, run tests, update documentation and propose the next step.

## Core success criterion

The community should become better at meeting people's needs while reducing avoidable labour and ecological damage. More production is useful only when it contributes to a better life.
