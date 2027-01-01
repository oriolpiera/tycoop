# UX and Interface Design

## 1. Platform
Android-first. Design for touch, variable screen sizes, safe areas and interrupted sessions.

## 2. Navigation
Proposed primary areas:
- Settlement
- Economy
- People
- Research
- Assembly

The MVP may consolidate these, but preserve clear information hierarchy.

## 3. Information priorities
The player should quickly understand:
- What resources are available?
- What is being produced and consumed?
- What is currently limiting progress?
- What can be built or upgraded?
- What needs are not being met?
- What effect will a decision have?

## 4. Feedback
Every action should provide clear feedback:
- Construction cost and result.
- Production rate before and after an upgrade.
- Worker allocation changes.
- Policy effects.
- Resource shortages.
- Milestone completion.

Use icons and colour with labels; colour must not be the only signal.

## 5. Settlement view
Buildings should be visually identifiable and selectable. Their visual appearance can evolve with upgrades.

The settlement view is a presentation layer, not the source of economic truth. Simulation state must remain independent from scene nodes.

## 6. Mobile usability
- Large touch targets.
- Avoid dense tables on small screens.
- Use progressive disclosure for advanced statistics.
- Support portrait orientation initially unless a tested design reason favours landscape.
- Respect Android safe areas.
- Provide pause/resume-safe saving.
- Do not require precise drag gestures for essential actions.

## 7. Onboarding
Teach one concept at a time:
1. Collect or generate food.
2. Build housing.
3. Assign workers.
4. Observe consumption and production.
5. Upgrade a building.
6. Make a first community decision.

Avoid long introductory text.

## 8. Accessibility
- Adjustable text size where practical.
- High contrast.
- Reduced motion option.
- Sound and haptics toggles.
- Clear language and consistent terminology.
- No critical information conveyed only by animation.
