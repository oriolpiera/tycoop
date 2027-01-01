# LA COMUNA — Agent Instructions

## Mission
Build **LA COMUNA**, an Android-first incremental/idle game about developing a cooperative society. The player grows from a small settlement into a network of communities through production, shared infrastructure, democratic governance, technological progress, ecological stewardship and mutual aid.

The game must be enjoyable as a game first. It should communicate ideas through systems, trade-offs and consequences rather than lectures or one-dimensional propaganda.

## Read before working
At the start of every task, read:
1. `README.md`
2. `docs/VISION.md`
3. `docs/ROADMAP.md`
4. The design documents relevant to the task
5. `NEXT_STEPS.md`

Do not assume the documentation perfectly matches the implementation. Inspect the repository and verify actual code and tests.

## Product principles
- Collective ownership of core productive assets is the default setting.
- Explore Marxist, libertarian communist, cooperative, democratic socialist and ecosocialist influences without reducing them to caricatures.
- Organizational approaches are composable principles, not mutually exclusive factions.
- No single policy should be universally optimal in every context.
- Make trade-offs legible and fair; avoid hidden punishment.
- Measure success through quality of life, equality, autonomy, participation, resilience and ecological health—not endless production.
- Respect player agency. Do not force a political conclusion through arbitrary mechanics.
- Accessibility and mobile usability matter more than simulation complexity.

## Technical direction
- Engine: Godot 4.x.
- Language: GDScript, typed where practical.
- Platform: Android first; desktop builds may be useful for development.
- Initial persistence: local save files.
- Initial game mode: single-player, offline-capable.
- No backend, accounts, ads, analytics or monetization dependency in the MVP.
- Keep simulation rules and content data separate from presentation.
- Prefer small, testable systems over premature frameworks.

## Architecture constraints
Design the initial systems so that later deliveries can add:
- New resources and production chains.
- New building definitions and upgrade paths.
- More population needs and services.
- Policies and governance institutions.
- Research and automation.
- Environmental effects and circular production.
- Multiple communities and inter-community exchanges.
- Events, scenarios and balancing changes.

Do not implement these future systems prematurely. Preserve extension points only where there is a concrete, documented reason.

## Delivery workflow
For each delivery:
1. Read the relevant design and roadmap sections.
2. Inspect current code, tests and git status.
3. State the intended scope and acceptance criteria.
4. Implement the smallest complete vertical slice.
5. Add or update automated tests for simulation rules.
6. Run project validation and tests available in the repository.
7. Test the game manually where automation is insufficient.
8. Update documentation and `NEXT_STEPS.md`.
9. Record meaningful architecture changes in `docs/DECISIONS.md`.
10. Report completed work, tests run, known limitations and the next logical delivery.

Do not silently expand scope. If requirements conflict, explain the conflict and propose options before making a consequential product decision.

## Quality rules
- Never claim a feature is implemented unless it works and has been tested.
- Never mark a planned feature as implemented because only its data model or UI placeholder exists.
- Avoid hard-coded economic values scattered across scripts.
- Avoid frame-rate-dependent simulation.
- Handle save versioning and invalid/corrupt save data defensively.
- Offline progression must have explicit caps and predictable behaviour.
- Avoid pay-to-win, energy timers or manipulative engagement mechanics.
- Do not introduce external dependencies without explaining why they are needed.
- Keep Android touch targets readable and usable.

## Definition of done for a delivery
A delivery is complete only when:
- Its acceptance criteria are met.
- Existing functionality still works.
- Relevant tests pass.
- The project opens and runs.
- Documentation reflects reality.
- Remaining limitations are stated.
- The next step is identified.

## First assignment
If the repository is empty or only contains a starter project, do not immediately build the entire game. First complete the project discovery and design task described in `docs/ROADMAP.md` milestone M0. Then implement only the approved first playable slice.
