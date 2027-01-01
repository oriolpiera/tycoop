# Architecture and Design Decision Log

Record consequential decisions here. Newest entries go first.

## D-012 — M1 save schema version 1 with validation
**Status:** Accepted  
**Decision:** Save local state as versioned JSON (`schema_version: 1`) with resource stocks and building levels, written to a temp file and validated defensively on load; invalid saves are rejected without mutating current state.  
**Context:** M1 requires basic save/load; full migrations and offline progression are M4.  
**Consequences:** Unknown building IDs are ignored; unsupported versions, missing resources, negative/non-numeric stocks and invalid levels are rejected. Hardening and migrations remain M4 work.

## D-011 — JSON economy data for M1
**Status:** Accepted  
**Decision:** Define M1 resources, buildings, costs and starting state in `data/economy.json` loaded by `GameData`, and include `data/*.json` in the Android export preset.  
**Context:** M1 needs data-driven values without editor-authored resources; balancing edits and headless tests are simpler with JSON.  
**Consequences:** Runtime validates data version and references. Revisit Godot Resources only if editor authoring becomes valuable.

## D-010 — Community energy building fills the energy production gap
**Status:** Accepted  
**Decision:** Add a fifth initial building, `Community energy` (id `energy`), producing energy from the start of M1.  
**Context:** Food, wood, stone and energy are initial resources, but no listed initial building produced energy.  
**Consequences:** Energy has a simple data-driven producer with placeholder balance values; ecological and renewable-energy trade-offs remain later milestones.

## D-009 — M1 scope and trimmed building roster
**Status:** Accepted  
**Decision:** M1 implements the economic loop only: four resources, production, build/upgrade and basic save/load. Roster is Community garden, Forestry, Quarry, Community energy and Housing. Worker assignment, population and wellbeing are deferred to M2/M3, offline progression to M4, Workshop to M5 and Assembly hall/governance to M6.  
**Context:** `NEXT_STEPS.md` and `ROADMAP.md` conflicted on M1 scope; the user confirmed following the `ROADMAP.md` split and resolving the energy gap with a simple initial building.  
**Consequences:** M1 has five buildings instead of six; the trim is documented here and in the roadmap/game-design notes.

## D-008 — Provisional portrait baseline
**Status:** Accepted (provisional)  
**Decision:** Configure the M0 baseline viewport as 1080x1920 portrait with `canvas_items` stretch and `expand` aspect.  
**Context:** `UX_UI.md` recommends portrait initially unless testing supports landscape; exact orientation remains an open question.  
**Consequences:** Revisit after an editor/device visual check and responsive layout tests.

## D-007 — Lightweight project-native test harness
**Status:** Accepted  
**Decision:** Use a small GDScript test runner and assertion base under `tests/` instead of adding GUT for M0.  
**Context:** No test framework was installed; M0 only needs headless smoke tests and early domain tests.  
**Alternatives considered:** GUT (more features, external dependency); plain manual testing (not repeatable).  
**Reason:** Avoid an external dependency for a small simulation-focused test surface and keep tests runnable with a single Godot command.  
**Consequences:** The project owns its runner and assertions. Reassess GUT if later UI/scene fixtures justify it.

## D-006 — Godot 4.8 stable baseline
**Status:** Accepted  
**Decision:** Use the locally installed Godot `4.8.stable.official.6b1d9928d` with GDScript, GL Compatibility rendering and an Android export preset.  
**Context:** M0 environment discovery found Godot 4.8 and an Android SDK with JDK 21.  
**Reason:** Matches the Godot 4.x direction and is available in the development environment.  
**Consequences:** Export templates must match 4.8.stable. Only `android_release.apk` is currently installed; Android debug/release export remains unverified until templates and signing are completed.

## D-001 — Android-first incremental game
**Status:** Accepted  
**Decision:** Build LA COMUNA as an Android-first incremental/idle game using Godot 4.x and GDScript.  
**Reason:** Suitable for a 2D game with local simulation and Android export.  
**Consequences:** Touch UX, pause/resume and local persistence are core requirements.

## D-002 — Mixed socialist and cooperative influences
**Status:** Accepted  
**Decision:** Draw on Marxist, libertarian communist, cooperative, democratic socialist and ecosocialist ideas.  
**Reason:** The game should explore different ways of organizing collective life.  
**Consequences:** Systems must be composable; avoid mutually exclusive ideological factions and simplistic universal bonuses.

## D-003 — Quality of life as the main success measure
**Status:** Accepted  
**Decision:** The main objective is improving collective wellbeing, equality, autonomy, participation, leisure and ecological health.  
**Reason:** The game should not reduce progress to endless production or resource accumulation.  
**Consequences:** Economic systems must connect production to needs and social outcomes.

## D-004 — No backend in the initial game
**Status:** Accepted  
**Decision:** Initial releases are single-player, offline-capable and use local saves.  
**Reason:** Reduce cost, complexity and operational dependencies.  
**Consequences:** Cloud saves, shared community events and multiplayer are outside initial scope.

## D-005 — Placeholder art before full art production
**Status:** Accepted  
**Decision:** Validate the simulation with simple placeholder graphics before producing a large asset library.  
**Reason:** Core mechanics must be fun before visual content investment.  
**Consequences:** Art direction is documented, but final visual style can be validated with a small prototype.

## Decision template
### D-XXX — Title
**Status:** Proposed / Accepted / Superseded  
**Decision:**  
**Context:**  
**Alternatives considered:**  
**Reason:**  
**Consequences:**
