# Technical Architecture

## 1. Goals
Build a maintainable Godot 4 project with a deterministic, testable simulation separated from UI and presentation.

Do not overengineer for hypothetical scale. The architecture should make planned systems possible without implementing them prematurely.

## 2. Proposed layers
### Presentation
Godot scenes, controls, animations, input and visual feedback.

### Application/game flow
Coordinates player actions: build, upgrade, assign workers, enact policy, save/load and advance simulation.

### Domain simulation
Pure or mostly pure GDScript classes/functions for resources, buildings, population, production, needs and policies.

### Data/content
Godot Resources or JSON definitions for buildings, resource definitions, upgrades, technologies and events.

### Persistence
Versioned local save data, validation and migration.

## 3. Suggested structure
```text
res://
  project.godot
  scenes/
    main/
    settlement/
    panels/
    components/
  scripts/
    app/
    domain/
      economy/
      population/
      buildings/
      governance/
      ecology/
    infrastructure/
      persistence/
      time/
  data/
    resources/
    buildings/
    technologies/
    policies/
    events/
  assets/
    buildings/
    characters/
    environment/
    ui/
    audio/
  tests/
  docs/
```

Adjust this structure to the actual project and Godot conventions. Avoid creating empty folders without a current purpose.

## 4. Simulation model
Use a fixed simulation step or deterministic aggregate update. Do not tie production to render frame rate.

Represent quantities consistently (e.g. floating-point units per second internally, formatted units per minute in UI). Document rounding and precision.

Keep a single authoritative game state. UI reads state and sends commands; it must not directly mutate economic values in arbitrary scripts.

## 5. Data-driven content
Buildings and resources should be defined in data assets rather than hard-coded UI logic.

Each definition needs stable identifiers. Save files should store IDs and state, not scene paths or display names.

Choose Godot Resources or JSON after a small prototype. Prefer Resources for editor integration; JSON may be useful for external balancing. Avoid supporting both without a clear need.

## 6. Persistence
Local save should include:
- Save schema version.
- Resource stocks.
- Building instances and levels.
- Population and assignments.
- Policies and unlocks.
- Last simulation timestamp.
- Relevant settings.

Implement safe writes (temporary file then replace where supported), validation and backup/recovery behaviour.

Never assume save data is valid. Handle missing fields and unknown IDs.

## 7. Offline progression
Use a time service to calculate elapsed time. Apply a configurable cap.

For simple independent production, aggregate elapsed production and consumption. For interacting production chains, use bounded deterministic steps to preserve dependencies.

Prevent:
- Negative elapsed time.
- Unbounded catch-up loops.
- Resource overflow beyond storage.
- Production from buildings without required workers or inputs.
- Offline progress being applied twice.

## 8. Testing
Test domain logic independently of scenes where possible.

Required test areas:
- Resource arithmetic.
- Production and consumption.
- Worker assignment.
- Build/upgrade costs.
- Population demand.
- Wellbeing calculation.
- Offline progression.
- Save versioning and validation.

If no test framework is installed, assess GUT or a lightweight project-native test harness before adding dependencies.

## 9. Android
Configure Android export after the core project runs on desktop/editor.

Verify:
- Touch interaction.
- Different aspect ratios.
- Pause/resume lifecycle.
- Save safety on app interruption.
- Offline time behaviour.
- Performance on a modest Android device.

## 10. Future multi-community support
Do not build multiplayer or networking in the initial architecture.

However, avoid global singleton assumptions that make multiple settlements impossible. Prefer state objects that can eventually be instantiated per community.

Inter-community exchange should later be modelled as explicit transfers or agreements, not direct mutation of another settlement's resources.
