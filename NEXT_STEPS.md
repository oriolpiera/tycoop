# NEXT_STEPS — LA COMUNA

## Project status
- Overall status: Milestones M0–M13 delivered; releases `v0.1.0` and `v0.2.0` published; GitHub Actions tests and signed Android release green; 118 tests passing.
- Last completed delivery: guided goals + resource HUD + focused tabs (issue #23, PR #24); interactive settlement map and quick actions released in `v0.2.0`.
- Current implementation status: Runnable Godot 4.8 with Settlement (resource HUD, interactive map, goal card, buildings), Community (onboarding checklist, people, wellbeing, services, ecology, detailed resources), Assembly, Research, Federation and Settings views; 8 data-driven sequential goals with claimable rewards; save schema v11 with v1–v10 migration; ComfyUI art assets integrated.
- Remaining: real-device Android testing/store review (see `docs/RELEASE.md`), and player feedback on whether the guided loop feels more Township-like.

## Latest delivery — guided goals, HUD and focused tabs
- `data/goals.json` + `GoalsData`: 8 guided goals evaluated from game state (building levels, assigned workers, research, federation project, all-composite), sequential by order.
- Resource HUD on Settlement: stock/capacity and net rate per resource, with warning colour near cap.
- Goal card: title, description, progress `Goal n / 8`, reward list, Claim button (disabled while in progress; advances to next goal).
- Settlement view keeps HUD, map, active goal and buildings; people/wellbeing/services/ecology/resources + onboarding checklist moved to new Community tab.
- Save schema v11 persists `claimed_goals`; v1–v10 migrate with empty claims; rewards preserve excess stock above capacity and report partial/lost rewards in the claim message.
- Tests: `tests/test_goals.gd` covers data validation, full 8-goal progression, incomplete-condition blocks, reward overflow handling, save roundtrip/v10 migration and goal/HUD UI.

## Tests performed
- `godot --headless --path . -s res://tests/run_tests.gd` → 118 tests, 0 failures.
- `godot --headless --path . --quit-after 2` → main scene loads and exits 0.

## Remaining release tasks
1. Verify Android build on real hardware/lifecycle and complete store/privacy listing review.
2. Gather player feedback on guided loop/map playability; iterate on Township-like feel (more direct actions/feedback) if still unclear.

## M13 code delivery
- SettingsStore (`user://settings.cfg`): ui_scale (1.0/1.25), sound_enabled, haptics_enabled, tutorial_enabled; persists locally.
- Settings tab: text size toggle (Window content_scale_factor), sound feedback toggle, haptics toggle, getting started checklist toggle, privacy note.
- Onboarding checklist panel in Settlement auto-checks five steps from game state; completion title when all done; can be hidden via Settings.
- Generated WAV feedback chime on successful actions; mobile haptics guarded.
- Release/privacy/balance docs: docs/RELEASE.md, docs/BALANCING.md M13 review, docs/PLAN_M13.md.

## Tests performed
- `godot --headless --path . -s res://tests/run_tests.gd` → 108 tests, 0 failures (2 new M13 tests + all M1–M12 tests).
- `godot --headless --path . --quit-after 2` → main scene loads and exits 0.

## Remaining release tasks
1. Generate/finish art via ComfyUI and integrate assets (icon, splash, backgrounds/illustrations) with provenance/licence notes.
2. Copy/adapt GitHub Actions from playtycoon for automated tests and Android release build.
3. Publish first release/tag and verify artifacts.
4. Verify Android build on real hardware/lifecycle and complete store/privacy listing review.

## Update rule
After every delivery, update this file with milestone/status, tests, limitations and next task.
