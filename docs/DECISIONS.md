# Architecture and Design Decision Log

Record consequential decisions here. Newest entries go first.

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
