# NEXT_STEPS — LA COMUNA

## Project status
- Overall status: Milestones M0–M13 delivered plus playability iterations; releases `v0.1.0`–`v0.3.0` published; GitHub Actions tests and signed Android release green; 153 tests passing.
- Last completed delivery: sensor rotation support with responsive landscape layout and Sections menu button replacing the top tabs.
- Current implementation status: Runnable Godot 4.8 with an isometric Settlement world (9x9 plots, pan/zoom, top-left resource HUD, bottom-right hammer Construction menu with category list and ComfyUI sprite cards, top-right Sections menu for Community/Assembly/Research/Federation/Settings, spaced building placement, prev/next building cycling, contextual building/tile actions, land unlock, residents, construction/harvest feedback), portrait and landscape rotation, Community, Assembly, Research, Federation and Settings with touch-drag scrolling; 8 guided goals; save schema v13; ComfyUI UI art + isometric sprites for all 17 world buildings (procedural fallback kept as safety net).
- Remaining: real-device Android testing/store review (see `docs/RELEASE.md`), and player feedback on whether the guided loop feels more Township-like.

## Latest delivery — rotation support and Sections menu button
- `project.godot` Android orientation changed from locked portrait (`1`) to sensor rotation (`6`); `_display_scale_for_window` compensates landscape logical scale (`1920/1080` × text size) so UI keeps readable physical size when the phone rotates, applied in `_ready`/`ui_scale` toggle and connected to `Window.size_changed`.
- Removed the six top nav tabs; the header now has a top-right menu icon button (`assets/ui/menu.svg`, hammer-style) opening a Sections screen listing Settlement, Community, Assembly, Research, Federation and Settings, highlighting the current section and returning to the previous view when toggled.
- Responsive landscape layout: HUD + goal/cycle top area switches to 2 columns in landscape, construction grid columns adapt to available width (2 portrait up to 5 wide), construction category list is touch-scrollable, and the construction screen/tabs remain usable in landscape.
- Header title removed (icon + Save + Sections menu only); resource HUD redesigned as transparent DomiNations-style icon chips (SVG icon, current stock, colored progress bar, `max N` and net rate) for People + 7 resources, with Wellbeing/Spirit line underneath and no white panel.
- Upgradable buildings show a gold up-arrow badge over their drawing on the map (`SettlementWorld`, hidden while upgrading) and on built cards in the Construction screen; `GameSession.is_building_upgradable` drives both.
- Tests: `tests/test_orientation_menu.gd` covers rotation config/scale helpers, Sections menu open/switch/return and responsive grid helpers; `test_upgrade_arrow_shows_only_on_upgradable_buildings` covers badge transitions; updated mobile checks. Full suite: 153 tests, 0 failures.

## Previous delivery — hammer Construction screen with illustrated cards and top-left resources
- Removed the persistent bottom build bar; the Settlement map now has a bottom-right hammer button (`assets/ui/hammer.svg`) with a "Build" label that opens a dedicated Construction panel inside the playable world view.
- Construction panel: left column lists the five categories (Housing, Production, Services, Nature, Community); the right side is a touch-scrollable two-column grid of building cards showing the ComfyUI sprite, name, cost and state (locked/needs research, building countdown, built level, selected placement, not enough resources).
- Unavailable cards are disabled and rendered grey with a `grayscale.gdshader` material on the sprite plus dimmed labels; available cards show full-colour sprites and green accents. Selecting an available card closes the menu, highlights legal plots and enters placement; reopening the hammer marks the selected card and pressing it cancels placement; Close keeps placement active.
- Resource HUD moved to a compact top-left panel (People/Wellbeing/Spirit summary + 2-column resource stocks/rates) and remains visible while the Construction screen is open; goal/cycle row and hammer hide while the menu is open, map input is blocked, and switching tabs closes the menu.
- Tests: `tests/test_world_build_menu.gd` covers hammer/menu layout, resource HUD position/visibility, all 17 ComfyUI sprite cards, greyscale/disabled states for built/locked/unaffordable buildings, card selection/cancel/close placement flows, and updated `test_world.gd` mobile checks. Full suite: 149 tests, 0 failures.

## Previous delivery — touch-drag scrolling for mobile views
- New `scripts/ui/touch_scroll_container.gd` (`TouchScrollContainer`, extends `ScrollContainer`): tracks single-finger `InputEventScreenTouch`/`InputEventScreenDrag` inside the visible rect, translates drags into vertical/horizontal scroll changes with a 24 px tap deadzone and sub-pixel accumulation, ignores disabled axes and visible scrollbar grabs.
- Once a drag leaves the deadzone it injects one synthetic far-away drag so any Button under the initial touch clears its pressed state; releasing after a scroll does not activate buttons or cards, while normal taps still work.
- Replaced all eight `ScrollContainer` instances in `settlement_screen.gd` (Community, Assembly, Research, Federation, Settings, top nav, build category tabs and build cards strip) with `TouchScrollContainer`.
- Tests: `tests/test_touch_scroll.gd` covers vertical drag scrolling, button-click cancellation during drag, tap still working, deadzone jitter, horizontal-only strips ignoring vertical drags, screen-wide wiring and an end-to-end Community touch drag. Full suite: 146 tests, 0 failures.

## Previous delivery — building spacing and prev/next building cycling
- Economy data v13 adds `world.building_min_distance = 2` on a 9×9 grid (initial unlocked 1..5 area unchanged; camera centres on the initial area). New placements require a one-plot gap (Chebyshev distance ≥ 2) between buildings; `start_build_at` rejects too-close plots with an explanatory message.
- Automatic/legacy layout (`ensure_world_layout`, `_find_free_unlocked_tile`) uses spaced preferred tiles for all 17 buildings and keeps fallback placements apart; existing saves with adjacent buildings still load unchanged (save schema remains v13).
- Placement mode highlights only legal spaced plots (`SettlementWorld._placeable_tiles` via `GameSession.get_placeable_tiles`), and the placement hint/card text says "highlighted plot".
- Fixed illustrated building alignment and grid trajectory with per-building ground-centre anchors (`SPRITE_ANCHOR_Y_BY_BUILDING`) and vertical ground-slope calibration (`SPRITE_VERTICAL_SCALE_BY_BUILDING`; garden anchor 0.554 and vertical scale 0.718 flatten its 0.70-slope ground diamond to the grid's 0.5 slope), applied to sprites, markers and tap rects.
- Prev/Next buttons with a `current / total` counter at the top-right of the Settlement overlay cycle through placed buildings, open the focused context sheet, cancel placement mode, pulse the target and pan (after the sheet is laid out) only when the building is outside the uncovered map area.
- Automatic builds from Community check for a free spaced plot before charging resources; migrated/legacy buildings fall back to any free unlocked plot so none vanish from the map.
- Tests: `test_world_layout_and_placement_rules` covers spacing rejection/highlighting/auto-layout gaps; `test_placement_mode_highlights_only_spaced_plots`; `test_world_cycle_building_buttons_and_focus` covers cycling/wrap/placement-cancel/focus; `test_cycle_pans_selected_building_clear_of_context_sheet` covers sheet-aware panning; `test_world_save_roundtrip_and_migrations` covers legacy adjacent saves; anchor checks cover garden/housing/fallback; `tests/test_world_placement_guard.gd` covers automatic-build payment guard and 17-building legacy fallback. Full suite: 142 tests, 0 failures.

## Previous delivery — all 17 building sprites via ComfyUI
- Generated the remaining 13 isometric building sprites with local ComfyUI (`energy`, `workshop`, `storehouse`, `assembly_hall`, `learning_centre`, `library`, `greenhouse`, `clinic`, `community_centre`, `community_transport`, `automated_workshop`, `recycling_centre`, `solar_array`); keyed magenta backgrounds, trimmed, imported and documented with prompts/seeds in `assets/world/README.md`.
- Cleaned pink chroma spill from greenhouse glass panes; procedural isometric fallback kept only as a safety net when a sprite is missing.
- Test `test_all_building_sprites_are_present` verifies all 17 sprite files resolve and load as textures.
- Full suite: 138 tests, 0 failures.

## Previous delivery — mobile playability and legibility pass
- Mobile-first UI scale in `scripts/ui/settlement_screen.gd`: text sizes scale 2x from the desktop-authored base (body ~40–44 px, headings 52–76 px on the 1080×1920 canvas), bold `FontVariation` on headings/buttons/numbers, panel padding and radii scaled 1.5x, and higher-contrast disabled button text.
- Settlement world HUD: stats line plus 2-column resource table (name, bold stock/capacity, right-aligned rate) sized for phone readability; goal card widened to 680 px with larger title/description/claim button; active nav and build category tabs use filled accent vs outlined inactive styling.
- Bigger touch targets everywhere in the play sheet: nav tabs 104 px tall, build category tabs 104 px, build cards 400×172 px with wrapping name/cost labels (horizontal scroll, fixed bar height), goal claim 220×100, context close 140×104, ± worker buttons 108×112, Harvest/Upgrade 112 px tall; long view rows are scrollable/wrapping (nav, build tabs, build cards, actions, federation sends).
- Context focus mode: tapping a building or locked plot hides the goal card and build bar and shows a full-width contextual bottom sheet above the map; closing it restores both. Keeps the map visible while acting.
- World readability: default zoom 1.35, tap slop 28 px, bold 34 px construction/harvest/floating markers, 28 px harvest bubbles, thicker progress bars, and a lower vertical content bias so the map centers in the free area between overlays.
- Responsive at 1.25x text size: compact 2-column HUD rows, scrollable build category tabs, wrapping action buttons and long labels across Community/Assembly/Research/Federation/Settings.
- Tests: `tests/test_world.gd::test_mobile_playability_sizes_and_context_focus` covers touch/text metrics, focus-mode visibility and readable labels; full suite 138 tests pass.

## Previous delivery — world layout/sprite footprint fix
- Calibrated building sprite footprint to ~1.22 tiles wide anchored at ground-diamond centre (68% height, +5% scale per level), removing floating/overlapping look from tall sprites.
- New-game default layout keeps center plaza open: housing (2,2), garden (4,3); all default preferred tiles made unique.
- Placement mode now prioritizes empty unlocked ground tiles over overlapping foreground sprites.
- Tests updated/added for spaced layout and placement priority; 138 tests pass.

## Previous delivery — in-app new settlement reset for Android
- Settings → New settlement removes `savegame.json`, `.bak` and `.tmp` after a two-step confirmation, creates a fresh session, resets world/camera/UI and writes the fresh save immediately; settings are kept.
- Explains that clearing Android cache does not erase app data; addresses old settlement reappearing on Android after clearing cache.
- Tests: `tests/test_reset.gd` covers save/backup/temp deletion, confirmation/cancel safety and fresh-save persistence.

## Previous delivery — isometric settlement world (playability shift)
- New `SettlementWorld` control: 7×7 isometric plots, grass/path/locked terrain, decorative trees/flowers, animated residents, placed building sprites (ComfyUI isometric sprites for all 17 buildings; procedural fallback retained), zoom/pan (drag, wheel, two-finger pinch), tap-to-select via screen↔tile mapping.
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
- `godot --headless --path . -s res://tests/run_tests.gd` → 138 tests, 0 failures.
- `godot --headless --path . --quit-after 2` → main scene loads and exits 0.
- Manual portrait render check at 540×960 (1080×1920 canvas) for Settlement default, context sheet, placement mode, Community, Assembly, Research, Federation and Settings, plus 1.25x text-size mode.

## Remaining release tasks
1. Verify Android build on real hardware/lifecycle and complete store/privacy listing review.
2. Review the full 17-sprite world on a real Android device and polish any individual sprite scale/anchor if needed.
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
