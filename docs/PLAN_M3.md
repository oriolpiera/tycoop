# M3 — Needs and Wellbeing (Implemented)

## Scope delivered
- Food security factor (0–1): half food reserve coverage against a 60s demand target, half sustainability (net food rate >= 0).
- Housing access factor (0–1): everyone housed gives 1.0; overcrowding scales by capacity / population.
- Derived wellbeing score 0–100 with levels `Thriving`, `Stable`, `Strained`, `Critical` using configurable weights and thresholds in data.
- Wellbeing report with factor percentages, status and plain-language explanations.
- Actionable warnings with severity, title, message and hint: low food reserves, shrinking food reserves, no food reserves, overcrowded housing, unstaffed buildings, full housing and unassigned workers.
- Recoverable shortages: no starvation deaths or irreversible failure; worker reassignment and Housing upgrades restore wellbeing.
- Settlement UI Wellbeing panel showing score/level, food and housing factors, and warnings.
- Data version 3 with `wellbeing` config; save schema remains version 2 because wellbeing is derived.

## Data changes (`data/economy.json`, version 3)
Added `wellbeing` block:
- `food_weight: 0.5`, `housing_weight: 0.5`
- `food_cover_target_seconds: 60.0`
- `thriving_threshold: 90`, `stable_threshold: 70`, `strained_threshold: 45`

## Domain changes
- `GameData` validates and exposes wellbeing weights, reserve cover target and ordered thresholds.
- `EconomySimulator` computes food security, housing access, wellbeing score/level and the full report with factors and warnings; formatting helpers produce per-minute numbers.
- `GameSession` exposes `get_food_security`, `get_housing_access`, `get_wellbeing_score`, `get_wellbeing_report` and `get_warnings`.
- Settlement UI renders the Wellbeing panel and updates factor/warning colors.

## Verification
- `godot --headless --path . -s res://tests/run_tests.gd` → 29 tests, 0 failures (existing M1/M2 tests plus 5 wellbeing tests).
- `godot --headless --path . --quit-after 2` → exits 0.
- Headless UI check verified Wellbeing title, `100 / 100 · Thriving`, factor lines and initial housing/unassigned warnings.

## Known limitations
- Only food security and housing access are modelled; other wellbeing factors are future milestones.
- No starvation deaths or irreversible failure by design in M3.
- Offline progression (M4), storage/production chains (M5) and governance (M6) remain unimplemented.
