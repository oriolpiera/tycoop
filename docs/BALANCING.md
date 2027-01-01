# Balancing Guidelines

## 1. Purpose
This document defines how to balance the game, not final numerical values. All numbers remain provisional until tested in a playable build.

## 2. Principles
- The player should see progress within the first minute.
- Early decisions should be simple and forgiving.
- New systems should add decisions, not only more currencies.
- Avoid idle waits as the main difficulty.
- A shortage should be understandable and recoverable.
- Wellbeing and ecological health must be meaningful, not decorative.
- Multiple strategies should remain viable.

## 3. Economy measurements
Track:
- Time to afford first building.
- Time to first upgrade.
- Resource stock and net rate.
- Workforce utilization.
- Population demand.
- Time to unlock next milestone.
- Wellbeing trend.
- Offline gains relative to active play.

## 4. Cost curves
Use configurable base costs and growth factors. Tune each building and resource separately. Test long-run values for overflow and runaway scaling.

## 5. Progression pacing
Early game: frequent small achievements.
Middle game: planning and production-chain bottlenecks.
Late game: institutional choices, ecological constraints and inter-community coordination.

## 6. Offline balance
Offline progress should be helpful but should not make active decisions irrelevant. The cap should be generous enough for ordinary life interruptions and configurable during development.

## 7. Test scenarios
- New player who does not optimize.
- Player who builds production before housing.
- Player who over-assigns workforce.
- Player who neglects food production.
- Player who prioritizes public services.
- Player who prioritizes expansion.
- Player returning after a long offline interval.

## 8. Tuning process
Record each balance change and its reason. Prefer changing data values over changing simulation code. Do not balance solely by intuition; use repeatable scenarios.

## 9. M13 balance review (code delivery)
- Verified existing automated scenarios covering production/consumption, worker allocation, storage caps, policies/approaches/research/services/ecology/federation continue to pass (108 tests).
- Starting loop remains playable: garden produces food from the start; Forestry/Quarry/Learning centre affordable within the first minutes; first research (Crop rotation, 25 knowledge) reachable from the initial economy via real build/staff/simulate actions (tested).
- Trade-off systems intentionally non-dominant: work-time options trade production against time autonomy/service capacity/participation; organizational approaches non-dominant pairwise with 5% coordination overhead per extra approach; ecological damage can be offset by recycling/solar/transport; federation transfers explicit and capped.
- No changes to numeric balance were made in M13 so existing save/strategy assumptions remain stable; final device/store balance pass can tune data values without code changes.
