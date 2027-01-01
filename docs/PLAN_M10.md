# M10 — Automation and Working-Time Choices (Implemented)

## Scope delivered
- Research data version 2 with category **Automation and work**:
  - Advanced machinery (knowledge 80, tools 6, construction materials 10; prerequisite Public education): production ×1.04.
  - Automation (knowledge 120, tools 10, construction materials 16; prerequisite Advanced machinery): unlocks Automated workshop.
- Automated workshop building: cost 80 wood/50 stone/10 tools/16 construction materials; cost growth 1.6; 0 worker slots; input 0.08 energy/s; outputs 0.04 tools/s + 0.05 construction materials/s; required technology Automation.
- Governance data version 3 adds Work-time allocation policy (`work_time`) with options Standard workday, More leisure time, Care and community time, Culture and learning time, More production, and `time_autonomy_base` 0.25.
- New modifier keys `service_capacity_multiplier` and `leisure_bonus` supported in governance/research parsers and shared modifier aggregation.
- ServiceSimulator multiplies service capacity by `service_capacity_multiplier`; quality-of-life report adds seventh dimension `time_autonomy` = clamp(base + leisure_bonus, 0, 1).
- UI Services panel shows Time autonomy; Assembly active effects summary shows Service capacity and Time autonomy changes; work_time policy automatically appears in Policy settings.
- Economy data version 9; save schema stays v7 (no new persisted state shapes).
- Docs updated: README, NEXT_STEPS, DECISIONS D-042–D-044, DEVELOPMENT, ROADMAP, GAME_DESIGN, ECONOMY, PROGRESSION.

## Verification
- `godot --headless --path . -s res://tests/run_tests.gd` → 92 tests, 0 failures (M10 tests including UI service-card capacity multiplier consistency + all M1–M9 tests).
- `godot --headless --path . --quit-after 2` → exits 0.

## Known limitations
- Automation is via new Automated workshop rather than retrofitting existing buildings.
- Work-time allocation is a global policy; no per-building work hours or time-use ledger UI.
- Ecology (M11), federation (M12), release polish (M13) remain.
- Android export unverified end-to-end.
