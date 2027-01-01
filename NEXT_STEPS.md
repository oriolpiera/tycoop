# NEXT_STEPS — LA COMUNA

## Project status
- Overall status: Milestones M0–M13 delivered plus playability iterations; releases `v0.1.0`–`v0.3.0` published; GitHub Actions tests and signed Android release green; 135 tests passing.
- Last completed delivery: isometric settlement world gameplay shift (direct placement, pan/zoom, contextual actions, land unlocking, animated residents); previously timed construction + harvests, goals/HUD and interactive map.
- Current implementation status: Runnable Godot 4.8 with an isometric Settlement world (7x7 plots, pan/zoom, build bar, contextual building/tile actions, land unlock, residents, construction/harvest feedback), Community (quick actions, onboarding, people, wellbeing, services, ecology, resources, detailed building cards), Assembly, Research, Federation and Settings; 8 guided goals; save schema v13; ComfyUI UI art + first 4 world building sprites with procedural fallbacks.
- Remaining: real-device Android testing/store review (see `docs/RELEASE.md`), and player feedback on whether the guided loop feels more Township-like.

## Latest delivery — world layout/sprite footprint fix
- Calibrated building sprite footprint to ~1.22 tiles wide anchored at ground-diamond centre (68% height, +5% scale per level), removing floating/overlapping look from tall sprites.
- New-game default layout keeps center plaza open: housing (2,2), garden (4,3); all default preferred tiles made unique.
- Placement mode now prioritizes empty unlocked ground tiles over overlapping foreground sprites.
- Tests updated/added for spaced layout and placement priority; 135 tests pass.

## Previous delivery — in-app new settlement reset for Android
- Settings → New settlement removes `savegame.json`, `.bak` and `.tmp` after a two-step confirmation, creates a fresh session, resets world/camera/UI and writes the fresh save immediately; settings are kept.
- Explains that clearing Android cache does not erase app data; addresses old settlement reappearing on Android after clearing cache.
- Tests: `tests/test_reset.gd` covers save/backup/temp deletion, confirmation/cancel safety and fresh-save persistence.

## Previous delivery — isometric settlement world (playability shift)
- New `SettlementWorld` control: 7×7 isometric plots, grass/path/locked terrain, decorative trees/flowers, animated residents, placed building sprites (ComfyUI housing/garden/forestry/quarry + procedural fallbacks), zoom/pan (drag, wheel, two-finger pinch), tap-to-select via screen↔tile mapping.
- Default Settlement view is world-first: compact HUD (population, wellbeing, spirit, 7 resources with rates/caps), compact goal card, bottom 5-category build bar (Housing/Production/Services/Nature/Community), contextual panel for buildings (upgrade, harvest, workers, status/harvest timers) and locked land (unlock cost).
- Direct gameplay: select a building → tap an empty unlocked plot to start timed construction there; tap ready buildings to harvest; unlock outer plots with wood/stone; build bar disables locked/built/unaffordable items with reasons; guest/worker assignment contextual.
- Domain: `data/economy.json` v12 `world` config; `GameSession` placements, `ensure_world_layout`, `start_build_at`, tile locking/unlocking and cost growth; save schema v13 persists placements + unlocked plots with validation; v1–v12 migrate empty.
- Detail management cards moved to Community; quick actions Share meal/Assign idle workers moved there. All existing systems/tests retained.
- Tests: `tests/test_world.gd` covers world config, unlock costs/validation, placement rules, legacy auto-layout, save roundtrip/v12 migration, camera mapping and world UI build/context/unlock flow; 131 tests pass.

## Previous delivery — active settlement loop (timed construction + tap-to-collect)
- `data/economy.json` v11 adds per-building `construction_seconds` and `active_collection` config (`interval_seconds` 25, `bonus_seconds` 4, `max_baskets` 2).
- UI build/upgrade uses `GameSession.start_build`/`start_upgrade`: cost is paid up front, construction runs on the fixed-step simulator (including offline), old level keeps producing during upgrades, map markers show countdown rings and the map/list show progress.
- Staffed producing buildings accrue harvest baskets up to 2; map markers show a progress ring then a golden ready bubble; tapping a marker or the Collect button adds bonus resources (16% of base output at full tapping), preserves excess stock, and reports lost overflow.
- Map feedback: floating gain text, completion pulses, automatic completion message/save; construction completion tracked in the UI without FPS-dependent simulation.
- Save schema v12 persists `constructions` + `collectables` with defensive validation; v1–v11 migrate empty.
- Tests: `tests/test_active_play.gd` covers timed build/upgrade, offline completion, staffing/caps, storage limits, save roundtrip/migration and map UI construction/collection.

## Previous delivery — guided goals, HUD and focused tabs
- `data/goals.json` + `GoalsData`: 8 guided goals evaluated from game state (building levels, assigned workers, research, federation project, all-composite), sequential by order.
- Resource HUD on Settlement: stock/capacity and net rate per resource, with warning colour near cap.
- Goal card: title, description, progress `Goal n / 8`, reward list, Claim button (disabled while in progress; advances to next goal).
- Settlement view keeps HUD, map, active goal and buildings; people/wellbeing/services/ecology/resources + onboarding checklist moved to new Community tab.
- Save schema v11 persists `claimed_goals`; v1–v10 migrate with empty claims; rewards preserve excess stock above capacity and report partial/lost rewards in the claim message.
- Tests: `tests/test_goals.gd` covers data validation, full 8-goal progression, incomplete-condition blocks, reward overflow handling, save roundtrip/v10 migration and goal/HUD UI.

## Tests performed
- `godot --headless --path . -s res://tests/run_tests.gd` → 135 tests, 0 failures.
- `godot --headless --path . --quit-after 2` → main scene loads and exits 0.

## Remaining release tasks
1. Verify Android build on real hardware/lifecycle and complete store/privacy listing review.
2. Generate the remaining isometric building sprites via ComfyUI and replace procedural fallbacks.
3. Gather player feedback on the world loop (placement, camera feel, build bar, land expansion) and iterate; consider explicit plant/harvest crop cycle and multi-tile buildings next.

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
