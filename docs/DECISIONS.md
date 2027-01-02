# Architecture and Design Decision Log

Record consequential decisions here. Newest entries go first.

## D-069 — Up-arrow badge on upgradable buildings (map and Construction cards)
**Status:** Accepted  
**Decision:** Add `GameSession.is_building_upgradable(building_id)` (level > 0 and no construction in progress) and an `assets/ui/upgrade_arrow.svg` gold circular up-arrow badge. `SettlementWorld` draws the badge over each upgradable building sprite (top-left of the building graphic, 44 px, visible after completion and hidden during upgrades) and `_world_build_card_labels` overlay the same badge on built building cards in the Construction screen.  
**Context:** Player requested an up arrow over upgradable elements’ building drawings, both in the playable map and in the Construction screen. Built cards in the Construction grid stay disabled/greyed, so the coloured badge still marks them as upgradable.  
**Consequences:** Players can spot upgradable buildings at a glance on the map and in the Construction menu; construction/upgrade in progress hides the arrow until completion. Tests cover session upgradability, map texture loading and card badge visibility transitions; full suite 153 tests, 0 failures. Visual checks confirm badges on housing/garden map and built Garden card.

## D-068 — Compact icon resource HUD and title-less header
**Status:** Accepted  
**Decision:** Remove the “LA COMUNA” title/subtitle from the header (icon, Save and Sections menu remain to save vertical space). Replace the white resource HUD panel with a transparent icon HUD: 4-column grid of People + 7 resource chips, each with an SVG icon (`assets/ui/resources/*.svg`), current value, colored progress bar and `max N` label + net rate, plus the Wellbeing/Spirit line; all text uses dark outlines instead of a panel background. Bars show resource color and switch to warning color near capacity; People bar tracks population vs housing capacity.  
**Context:** Player feedback: UI still occupied too much space; remove game name from top and use DomiNations-style resource HUD (icon, owned number, visual bar, `max XXX` underneath) integrated into the interface without a white box.  
**Consequences:** Map gains vertical room and HUD is more visual/scannable in portrait and landscape; stock labels show current amount only (`max` is separate). Tests updated (`test_goals` checks `max 100`; HUD root is a transparent VBoxControl). Full suite 152 tests, 0 failures.

## D-067 — Sensor rotation, responsive landscape layout and Sections menu
**Status:** Accepted  
**Decision:** Switch `project.godot` handheld orientation to `6` (SCREEN_SENSOR). Compute `content_scale_factor = ui_scale * (1920/1080)` on landscape windows (`_display_scale_for_window`, applied on ready, text-size toggle and `Window.size_changed`) so the 1080×1920 portrait canvas remains physically readable when rotated. Replace the six top nav tabs and nav row with a header menu icon button (`assets/ui/menu.svg`) opening `_menu_view` Sections screen (Settlement, Community, Assembly, Research, Federation, Settings) that highlights the active section and returns to the previous view when toggled. Make layout responsive: `_world_top_area` is a GridContainer that stacks HUD/side row in portrait but places HUD left + goal/cycle right in landscape only when both fit (`_compute_top_area_layout`); the HUD width is 760 and the goal card shrinks down to 500 px when needed so 1.25× text landscape keeps all controls inside the map; construction grid columns scale with world width (2 in portrait, up to 5 wide); construction categories are inside a vertical `TouchScrollContainer`.  
**Context:** Player asked whether rotating the phone works; the app was locked portrait (`orientation=1`) with a nav row that consumed vertical space, and the user proposed moving the remaining top buttons into another hammer-style menu button. Landscape needed both rotation support and a less vertically dominated layout.  
**Consequences:** The game works in portrait and landscape rotation with touch-drag scrolling preserved; the map gains vertical space from the removed nav row; all sections remain one tap away via the Sections menu. Tests cover orientation config/scale math, menu navigation and responsive grid helpers; full suite 152 tests, 0 failures. Manual portrait and 960×540 landscape render checks confirmed map, construction menu and Sections screen layouts.

## D-066 — Hammer Construction screen with illustrated cards and top-left resource HUD
**Status:** Accepted  
**Decision:** Replace the persistent bottom build bar in the Settlement world with a bottom-right hammer button (`assets/ui/hammer.svg` + "Build" label). It opens `_world_construction_screen` in place of the middle spacer: categories are a left vertical tab list and buildings are a right two-column `TouchScrollContainer` grid of cards. Each card uses a dynamic-height `PanelContainer` (sprite from `assets/world/buildings/<id>.png`, name, cost/state) with a transparent overlay `Button` covering the full card for taps/tests. Unavailable cards (locked tech, under construction, built, unaffordable) are disabled, use a disabled grey panel style and a `grayscale.gdshader` `ShaderMaterial` on the sprite; available/selected cards show colour sprites and cost/state. The resource HUD becomes a compact `820`-wide panel anchored top-left (`SIZE_SHRINK_BEGIN`) with the People/Wellbeing/Spirit line and two-column resource table, remaining visible while the menu is open. While the menu is open the goal/cycle row, middle spacer, context sheet and hammer are hidden, map input is ignored and the menu fills the playable area; selecting a card closes the menu and enters placement (reopening marks the selected card; pressing it cancels; Close keeps placement), and switching top-level tabs closes the menu.  
**Context:** Player feedback (with DomiNations-style reference): start integrating UI into the playable map — a hammer bottom-right opening a construction screen with categories on the left, building elements right using ComfyUI images greyed when unavailable, and resources/people/wood/stone at top-left. The old build bar was text-only, cramped and always consumed the bottom of the map.  
**Consequences:** The map stays clear (just hammer + compact top-left HUD); construction browsing is image-led and obviously shows unavailable items; placement highlight/flow is preserved. Added `assets/ui/hammer.svg`, `assets/shaders/grayscale.gdshader`, `tests/test_world_build_menu.gd`; full suite 149 tests, 0 failures. Manual portrait checks cover default map, Production/Services menus and 1.25x text mode.

## D-065 — Touch-drag scrolling for ScrollContainers on mobile
**Status:** Accepted  
**Decision:** Add `scripts/ui/touch_scroll_container.gd` extending `ScrollContainer`; it handles `InputEventScreenTouch`/`InputEventScreenDrag` in `_input` when the touch starts inside its visible rect (excluding visible scrollbar rects), applies vertical/horizontal drags to `scroll_vertical`/`scroll_horizontal` for enabled axes with a 24 px deadzone and sub-pixel accumulation, and consumes drag events once active. When a drag leaves the deadzone it pushes one synthetic far-away drag to clear any pressed Button state, so scrolling never activates buttons/cards while taps still work. Replace all eight `ScrollContainer` instances in `settlement_screen.gd` (Community/Assembly/Research/Federation/Settings vertical views plus nav, build category and build-card horizontal strips) with this class.  
**Context:** Player feedback: vertical scrolling on Research/Community only worked by dragging the desktop-style sidebar scrollbar; touch drag did nothing, and the horizontal nav/build strips were similarly unusable on Android. Godot's ScrollContainer does not provide content drag scrolling out of the box on this mobile setup.  
**Consequences:** Finger press-drag scrolls every scrollable area naturally, including horizontal strips; short taps still trigger buttons, and drags starting over buttons/cards cancel the press. No project settings or scene changes needed; tests run with synthetic screen touch events via `root.push_input(..., true)` and verify component and screen integration. Full suite 146 tests, 0 failures.

## D-064 — Automatic-build plot guard and sheet-aware focus panning
**Status:** Accepted  
**Decision:** `start_build` (used by Community build cards) now finds and reserves a free spaced unlocked plot before `_start_construction` charges resources; if none is available it fails with an explanatory message and leaves stocks/constructions untouched. `start_build_at` validates placement, spacing and tech first, then runs `_start_construction` directly and stores the chosen tile on success. `ensure_world_layout` falls back to any free unlocked plot for migrated/legacy buildings when all spaced plots are occupied, so existing buildings never disappear from the map. Cycling defer panning one frame via `_apply_pending_cycle_focus` so the context sheet has been laid out, then calls `SettlementWorld.ensure_building_visible` with a `_world_visible_map_rect` computed from the actual HUD bottom, context sheet/build bar top and cycle-column margin. `SettlementWorld.ensure_tile_visible` accepts an explicit visible rect; the test runner awaits async tests.  
**Context:** Greptile review on PR #36 found (P1) automatic Community builds could charge for a building that `ensure_world_layout` then failed to place once spaced plots were full, and (P2) cycling could leave a building under the bottom context sheet because visibility used a fixed `0.20–0.78` rectangle before the sheet was laid out.  
**Consequences:** Automatic builds cannot pay for invisible buildings, migrated buildings always get a map position, and cycling reliably brings the selected building's full sprite bounds into the uncovered map area after the sheet renders. Tests cover the denied/paid build path, 17-building legacy fallback, and the covered-by-sheet cycle scenario; full suite 142 tests, 0 failures.

## D-063 — Per-sprite ground anchors and ground-slope calibration
**Status:** Accepted  
**Decision:** Replace the single shared `SPRITE_ANCHOR_Y` guess with `SPRITE_ANCHOR_Y_BY_BUILDING`, mapping each illustrated sprite to the vertical centre of its painted ground diamond (measured from the bottom-edge contour; e.g., `garden: 0.554`, `housing: 0.652`, `solar_array: 0.579`). Add `SPRITE_VERTICAL_SCALE_BY_BUILDING` (e.g., `garden: 0.718`) to vertically scale each sprite so its painted ground-diamond edges match the map's 2:1 tile slope (`TILE_H/TILE_W = 0.5`); generated art was painted steeper, so garden fences and other base edges cut across the grid. Keep `SPRITE_ANCHOR_Y = 0.68` and vertical scale 1.0 only as fallbacks for missing entries, and use `_sprite_anchor_y`/`_sprite_height` consistently in drawing, bubble/marker anchoring and tap hit rectangles.  
**Context:** Player feedback: the garden looked badly placed, and then that its edges still did not follow the grid lines. The shared 0.68 anchor misaligned its painted ground centre (55.4% of image height), and the garden ground diamond was ~0.70 slope instead of the tile grid's 0.5, so its fence edges visibly crossed grid lines after anchoring.  
**Consequences:** Every illustrated building sits on its tile centre with base edges parallel to the grid; selection outlines and markers follow the corrected geometry. No sprites are edited; only calibrated draw data changes. Tests assert garden/housing anchors, vertical scales and fallbacks; visual checks confirm the garden fence matches the selected tile diamond.

## D-062 — Building spacing rule, 9×9 world and prev/next building cycling
**Status:** Accepted  
**Decision:** Add `world.building_min_distance = 2` to economy data v13 and enforce Chebyshev grid distance ≥ 2 between buildings: `GameSession.start_build_at` rejects too-close plots with an explanatory message, `ensure_world_layout`/`_find_free_unlocked_tile` keep automatic placements spaced and use a pairwise-spaced preferred-tile map for all 17 buildings, and `SettlementWorld` highlights only placeable plots in placement mode. Expand the grid from 7×7 to 9×9 while keeping the initially unlocked 1..5 region and centring the camera on that initial region, so 17 buildings can fit with one-plot gaps (25 spaced positions) without a save-schema change; legacy saves with adjacent placements still load unchanged. Add Prev/Next cycle buttons with a `current / total` counter at the top-right of the Settlement overlay; cycling selects the previous/next placed building in data order, opens its context sheet, clears placement mode, pulses the target and pans only when the building is outside the comfortable viewport.  
**Context:** Player feedback: the map felt crowded and it was hard to click the needed building. The old 7×7 grid allowed adjacent placements (and preferred tiles put several buildings next to each other), causing overlapping sprites and ambiguous taps.  
**Consequences:** New placements always leave an empty plot between buildings and placement highlights make valid spots obvious; the map is roomier and old saves remain compatible. The 9×9 grid gives enough room for all 17 building types with spacing; cycling provides deterministic access to any building without relying on tap hit-testing. Economy data version bumps to 13; save schema remains v13. Tests cover spacing rejection, auto-layout spacing, legacy adjacent-save loading, legal-tile highlighting, and cycling/focus behavior.

## D-061 — Mobile playability scale and context focus mode
**Status:** Accepted  
**Decision:** Treat the 1080×1920 canvas as a 360 dp phone canvas: `_make_label` scales base font sizes 2× (`UI_TEXT_SCALE`), `_make_style` scales panel padding/radius 1.5× (`UI_METRIC_SCALE`), buttons use a bold `FontVariation` and minimum heights of 100–112 px, and `_make_tab_button`/`_style_tab_button` render active vs inactive navigation and build categories as filled vs outlined. The Settlement HUD uses a 2-column resource table with bold stock values; build cards are 400×172 px custom buttons with wrapping name/cost labels inside a horizontal scroll strip; the nav row and build category row are horizontal scroll containers. Selecting a building or locked plot hides the goal card and build bar and shows the context panel as a bottom sheet; closing restores them. `SettlementWorld` defaults to zoom 1.35, 28 px tap slop, 34 px bold map markers, 28 px harvest bubbles and a +5.5% vertical content bias so the map centers in the free band between overlays.  
**Context:** Player feedback on Android: the playable area still felt impractical and buttons/important information looked too small and did not stand out. Root cause: the UI was authored in desktop pixel sizes on a 1080×1920 logical canvas (≈360 dp wide), so body text was 7–8 sp and buttons were 13–20 dp tall.  
**Consequences:** Settlement actions are readable and tappable on phones and the map stays visible during contextual actions; desktop development windows still work (layout expands vertically/horizontally). The 1.25× text-size setting reflows the HUD, scrollable tabs and wrapping labels; nav/build category/tab rows can scroll horizontally instead of clipping. Tests assert the minimum sizes, focus-mode visibility and marker constants.

## D-060 — Complete ComfyUI isometric building sprite library
**Status:** Accepted  
**Decision:** Generate the remaining 13 building sprites (energy, workshop, storehouse, assembly_hall, learning_centre, library, greenhouse, clinic, community_centre, community_transport, automated_workshop, recycling_centre, solar_array) with the local ComfyUI pipeline using the same warm painterly 2D isometric prompt formula and magenta chroma-key workflow as the first four. Process with the same key/trim script and commit under `assets/world/buildings/`. The procedural isometric fallback remains only as a defensive safety net when a sprite is missing or fails to load. Add a test asserting all 17 building sprites exist and load as textures.  
**Context:** The isometric gameplay shift shipped with only four illustrated buildings and procedural fallbacks for the rest; the visual gap stood out next to the finished housing/garden/forestry/quarry sprites.  
**Consequences:** All building types are visually consistent in the world; new buildings can be added by dropping `<building_id>.png` into `assets/world/buildings/`. CPU-only ComfyUI generation required using 320×320 for the second batch (still above display size); provenance/seeds are documented in `assets/world/README.md`.

## D-059 — Isometric sprite footprint calibration and spaced starting layout
**Status:** Accepted  
**Decision:** Draw building sprites at `TILE_W × 1.22` with the sprite's ground-diamond center anchored at 68% of image height (and a 5% scale growth per level), so single-tile buildings sit inside/just over their own tile instead of floating above it or covering neighbours. Move default starting garden from `(3,3)` to `(4,3)` (housing stays `(2,2)`, center plaza stays open) and redistribute default preferred tiles so no two building types share a default plot. In placement mode, taps on an empty unlocked ground tile take priority over overlapping tall sprites so building behind a foreground structure remains possible; normal taps still prioritize visible buildings/bubbles.  
**Context:** New-game screenshot showed housing and garden heavily overlapping and looking misplaced. The generated sprites included a wide ground slab (~96% of image width) but were drawn at 1.55 tiles wide anchored at 82% height, shifting them upward and making the slab ~1.4 tiles wide; initial defaults also placed housing and garden on adjacent diagonal tiles.  
**Consequences:** Starting village reads clearly with visible plaza and separated buildings; placement highlight/pointer accuracy improved; remaining illustration sprites can be added without changing layout rules.

## D-058 — Confirmed in-app new settlement reset
**Status:** Accepted  
**Decision:** Add Settings → New settlement with an explicit two-step confirmation (`Start a new settlement` then `Erase and restart` / `Cancel`). Confirming deletes `savegame.json`, `.bak` and `.tmp` via `SaveManager.delete_save_files`, replaces the session with a fresh `GameSession`, resets world/camera/UI state, saves the fresh initial settlement immediately and reports success or removal failure. Player settings are preserved.  
**Context:** Android users clearing device cache still saw the old settlement because saves live in app-private storage (`user://`), not cache. Reinstalling or manually clearing app storage was the only workaround.  
**Consequences:** Players can restart from inside the game on Android and desktop; the confirmation prevents accidental loss; tests cover deletion, confirmation/cancel and fresh-save persistence.

## D-057 — Isometric settlement world as the default gameplay view
**Status:** Accepted  
**Decision:** Replace the dashboard-first Settlement view with an isometric 7×7 tile world (`SettlementWorld`) covering most of the screen: pan (drag/mouse), zoom (wheel/pinch), direct placement of buildings from a 5-category bottom build bar, contextual tile/building panel (build/upgrade, harvest, workers, unlock land), compact top HUD (people, wellbeing, spirit, stocks/rates), compact guided goal card, and animated residents/decorations. Buildings live on persistent grid placements; outer locked plots can be unlocked with wood/stone (data-driven cost/growth). Selection, placement and camera are presentation; simulation rules stay in `GameSession`/`GameState`. Construction timing, harvest baskets, production, goals and all existing systems are reused. Save schema v13 persists `placements` + `unlocked_plots` with validation; v1–v12 migrate empty (UI auto-places legacy buildings deterministically). Economy data v12 adds world config. Detailed management cards and quick actions move to the Community tab; Assembly/Research/Federation/Settings remain. Art direction: 2D isometric illustrated, first ComfyUI sprites for housing/garden/forestry/quarry with consistent procedural fallbacks for the rest.  
**Context:** Player feedback: repeated "I don't understand/find the game fun; I expected Township-style socialist settlement". External design review recommended a radical gameplay shift to direct world manipulation rather than adding more dashboard buttons: isometric world, direct placement/collection, visible inhabitants and contextual actions.  
**Consequences:** Main loop is now build/place → wait visible construction → harvest/upgrade → expand land; legacy dashboard remains accessible for deep management. Tap hit-testing checks visible building sprites/bubbles before ground tiles so raised buildings receive taps. First prototype uses single-tile buildings, deterministic auto-layout for old saves and no timed build queue beyond existing construction timers; remaining building sprites wait for a follow-up art batch.

## D-056 — Timed construction and tap-to-collect harvest baskets
**Status:** Accepted  
**Decision:** Player-facing build/upgrade commands (`GameSession.start_build`/`start_upgrade`, used by the settlement UI) spend cost up front and schedule construction in `GameState.constructions` with a data-driven duration (`building.construction_seconds`, ×(1+0.5×level) for upgrades); the previous level keeps operating during upgrades. `EconomySimulator._step` advances construction progress so offline progression completes buildings predictably. Producing buildings (staffed, with inputs available) also accrue up to `active_collection.max_baskets` harvest baskets every `interval_seconds` (configured in `data/economy.json` v11); tapping a building marker (or its Collect button) adds each ready basket's bonus equal to `bonus_seconds` of base output and resets progress. Save schema v12 persists `constructions` and `collectables`; v1–v11 migrate with both empty. Legacy `build`/`upgrade` immediate helpers remain for existing tests/tools.  
**Context:** Player feedback asked for Township-like active play: direct collection from buildings, visible progress/timers and upgrades that feel tangible.  
**Consequences:** Active tapping gives a modest optional production bonus (no punishment for idle play, no energy/pay mechanics); map markers show countdown/progress rings, ready bubbles, pulses and floating gain text; invalid save entries for timers/baskets are rejected defensively.

## D-055 — Guided goals, resource HUD and focused tabs
**Status:** Accepted  
**Decision:** Add data-driven guided goals (`data/goals.json`, `GoalsData`) evaluated from game state with sequential claimable resource rewards persisted in save schema v11 (`claimed_goals`; v1–v10 migrate empty). Settlement view leads with a resource HUD (stock/cap/net rate), the settlement map, the active goal card and buildings. People, wellbeing, services, ecology, resources and the onboarding checklist move to a Community tab; Assembly, Research, Federation and Settings remain separate tabs.  
**Context:** Player feedback: still hard to understand the game and not fun enough; expected a Township-like socialist settlement loop.  
**Consequences:** The next objective is always visible and reward-driven; screen is less overwhelming on mobile; schema v11 requires validation of goal claim booleans and ignores unknown goal IDs.

## D-054 — Interactive settlement map, share-meal action and community spirit
**Status:** Accepted  
**Decision:** Replace the static settlement banner with an interactive SettlementMap control (clickable building markers for all buildings, animated residents, selected-building build/upgrade/staff panel) and quick actions: Share meal (costs 5 food, adds +30% community spirit, clamped 1.0; spirit decays 0.0015/s and adds participation/coordination/time-autonomy bonuses) and Assign idle workers. Persist community_spirit in save schema v10 (v1–v9 migrate as 0).  
**Context:** Player feedback: dashboard felt boring; expected a map with people and buttons for actions like eating/constructing.  
**Consequences:** Core actions are directly playable from the map, with visible residents/spirit feedback; existing building lists remain below for detailed management.

## D-053 — Onboarding checklist derived from game state
**Status:** Accepted  
**Decision:** Add Settlement getting-started checklist with five steps (Forestry/Quarry, Workshop, Learning centre+research, Assembly hall, Federation council project) derived from state and refreshed with UI; checklist visibility persisted in SettingsStore; completion title when all done.  
**Context:** M13 requires core loop understandable/onboarding without long tutorial text.  
**Consequences:** Players see next goals automatically; no extra save schema fields.

## D-052 — Local accessibility/feedback settings
**Status:** Accepted  
**Decision:** Add SettingsStore persisted to `user://settings.cfg` with ui_scale (1.0/1.25), sound_enabled, haptics_enabled, tutorial_enabled; Settings tab exposes toggles; ui scale applies Window content_scale_factor in tree; successful actions play generated WAV chime when sound enabled; mobile haptics guarded.  
**Context:** M13 requires sound/accessibility options and local-only privacy.  
**Consequences:** Options persist locally without backend; headless tests verify round trip/toggles.

## D-051 — Release/privacy/balance preparation
**Status:** Accepted  
**Decision:** Document privacy summary (no network permission, no accounts/analytics/ads, local saves/settings only), store listing draft, release checklist, known limitations and M13 balance review; keep numeric balance stable in M13 to preserve save/strategy behavior.  
**Context:** M13 requires store/privacy review and balance pass before release.  
**Consequences:** Release documentation is explicit about remaining art/CI/device tasks and honest limitations.

## D-050 — Save schema v9 for federation state
**Status:** Accepted  
**Decision:** Save schema v9 stores federation community stocks and completed project bool map; v1–v8 migrate with default partner stocks; v9 requires all known communities/resources numeric within community capacity, rejects invalid values and ignores unknown project IDs.  
**Context:** M12 adds persistent partner stocks/projects while older saves stay loadable.  
**Consequences:** Federation state persists across save/offline; invalid state rejected safely.

## D-049 — Explicit transfers and shared federation projects
**Status:** Accepted  
**Decision:** Add GameSession explicit transfer commands to/from each community with resource/amount/storage-capacity validation; no automatic resource extraction or pooling. Add one-time shared projects with prerequisites/costs whose modifiers merge into the shared modifier pipeline via FederationSimulator.  
**Context:** M12 requires explicit testable transfers and cooperation benefits without erasing local autonomy.  
**Consequences:** Partners keep independent stocks/production; transfers alter only named resource/community and are testable; shared projects provide federation-wide benefits after explicit contributions.

## D-048 — Member communities data and independent partner simulation
**Status:** Accepted  
**Decision:** `data/federation.json` v1 defines governance description, capacity 100 and three communities with distinct roles/specializations/starting stocks/production/consumption/imports. FederationSimulator advances each community independently (production halts for that community if its own needs are missing) and exposes reports.  
**Context:** M12 requires additional communities with different conditions and understandable roles.  
**Consequences:** Communities have distinct identities and autonomous stocks; cooperation is voluntary through explicit transfers/projects; UI Federation view makes roles/status/transfers/projects visible.

## D-047 — Save schema v8 for persistent ecology
**Status:** Accepted  
**Decision:** Save schema v8 stores `ecology` metric values; v1–v7 migrate with starting ecology defaults; v8 requires all metrics numeric in [0,1], rejects missing/non-numeric/out-of-range values and ignores unknown metric IDs.  
**Context:** M11 requires environmental effects to persist across time/saves while older saves stay loadable.  
**Consequences:** Ecology changes survive save/load and offline progression; invalid v8 ecology rejected with backup recovery.

## D-046 — Ecology data, metrics and staffed building impacts
**Status:** Accepted  
**Decision:** Add `data/ecology.json` v1 with metrics (forest health, soil health, air quality, biodiversity), starting values, natural regeneration per second and per-building impacts; EcologySimulator advances metrics each simulation step (online/offline), applying impacts scaled by building level and staffing factor and clamping 0–1. Report exposes percent/status/overall; Settlement shows Ecology panel and building cards show ecology effects.  
**Context:** M11 requires regeneration/depletion, pollution, biodiversity/resilience and short/long-term trade-offs.  
**Consequences:** Extraction and industrial activity degrade ecosystems unless offset by regeneration and restorative buildings; unstaffed damaging buildings do not degrade; sustainable strategies can recover metrics over time.

## D-045 — Ecology research and restorative/renewable buildings
**Status:** Accepted  
**Decision:** Research data v3 adds category Ecology and circularity with Circular repair (unlocks Repair and recycling centre) and Renewable grid (unlocks Solar array); economy data v10 adds those buildings. Recycling centre restores air/soil/biodiversity while staffed; Solar array produces 0.30 energy/s cleanly with small ecological gains; existing wind energy remains clean.  
**Context:** M11 requires recycling/repair and renewable energy options.  
**Consequences:** Players can invest research/materials/worker time to offset ecological damage or choose renewable energy; trade-offs remain transparent and tested.

## D-044 — Work-time allocation policy and time-autonomy dimension
**Status:** Accepted  
**Decision:** Governance data v3 adds `work_time` policy with five options (standard, more leisure, care and community, culture and learning, more production) and indicator `time_autonomy_base` (0.25). Modifiers introduce `service_capacity_multiplier` (multiplies service coverage capacity) and `leisure_bonus` (adds to time autonomy). Quality-of-life report gains a seventh dimension `time_autonomy`; UI shows Time autonomy and Assembly active-effects includes Service capacity/Time autonomy.  
**Context:** M10 requires player choice over how saved time is used, leisure/care/cultural development and that more production is not always best.  
**Consequences:** More production boosts output but lowers time autonomy/participation; leisure/care/culture options lower production but improve time autonomy/services/participation; clear transparent trade-offs.

## D-043 — Research category Automation and work; automated workshop
**Status:** Accepted  
**Decision:** Research data v2 adds category `automation` with Advanced machinery (Production +4%, requires Public education) and Automation (requires Advanced machinery; unlocks Automated workshop). Automated workshop has 0 worker slots, consumes 0.08 energy/s and outputs 0.04 tools/s + 0.05 construction materials/s (scaled by level/input availability); it can be built only after Automation research.  
**Context:** M10 requires advanced machinery, automation and reduced labour requirements.  
**Consequences:** Operations can shift from staffed Workshop (1 worker) to automated production using energy, freeing workers while preserving output; clean testable reduction in necessary labour.

## D-042 — Modifier pipeline extension and data/save versions
**Status:** Accepted  
**Decision:** Extend governance/research modifier keys with `service_capacity_multiplier` and `leisure_bonus` (defaults 1.0/0.0) through existing additive/multiplicative merge; ServiceSimulator applies service capacity multiplier. Economy data bumps to v9, governance to v3, research to v2; save schema remains v7 because work-time selection persists in `policies`, automation research in `researched`, and automated workshop level in `buildings`.  
**Context:** M10 adds choices/effects without new persisted state shape.  
**Consequences:** Existing v7 saves load unchanged with default work-time policy and no research; new effects are transparent in active effects and tests.

## D-041 — Service coverage report and quality-of-life dimensions
**Status:** Accepted  
**Decision:** ServiceSimulator computes coverage per service (capacity × staffing / population, clamped), percent and status; GameSession exposes service report and quality-of-life report with six dimensions (food, housing, healthcare, education, culture, mobility). Wellbeing report gains `service_needs`; existing wellbeing score formula remains compatibility-preserved. UI adds Public services panel and service coverage text on buildings.  
**Context:** M9 requires services to improve identifiable needs and quality of life to be more than a single score.  
**Consequences:** Players see separate coverage levels/statuses for each service need and service cards; future milestones can incorporate dimensions into scoring/needs mechanics.

## D-040 — Public service buildings and data-driven service definitions
**Status:** Accepted  
**Decision:** `data/services.json` v1 defines healthcare, education, culture and shared mobility with descriptions/hints. BuildingDefinition adds `service_type` and `service_capacity_per_level`; add Community clinic, Community centre, Community transport, and make Learning centre/Library also provide education. Service capacity scales by building level and staffing factor, so build costs and assigned worker time are the explicit resource/labour costs.  
**Context:** M9 requires healthcare, education, culture, shared infrastructure and clear costs.  
**Consequences:** Unstaffed services give zero coverage; upgrades increase capacity and required worker slots; coverage falls as population grows unless services expand.

## D-039 — Economy data v8 with derived service state
**Status:** Accepted  
**Decision:** Bump economy data to version 8 for new service fields/buildings; keep save schema v7 because service coverage derives entirely from saved building levels/assignments and population. GameData loads/validates services sibling file and service references.  
**Context:** M9 introduces new service buildings but no new persistent state.  
**Consequences:** Existing v7 saves remain valid without migration; new buildings default unbuilt; service reports recalculate on load.

## D-038 — Save schema v7 for researched technologies
**Status:** Accepted  
**Decision:** Save schema v7 stores `researched` as an id→bool map validated against research definitions (non-boolean rejected, unknown IDs ignored). v1–v6 saves migrate with empty research; legacy stock parsing allows missing newly introduced `knowledge` resource while keeping prior required resources strict (v1–v3 require the original four, v4–v6 require the six M5 resources, v7 requires all seven).  
**Context:** M8 adds persistent research state and a new stock while older saves must remain loadable.  
**Consequences:** Existing saves remain compatible; invalid research state is rejected safely.

## D-037 — Research modifiers share the governance modifier pipeline
**Status:** Accepted  
**Decision:** ResearchSimulator contributes active technology modifiers to GovernanceSimulator.get_active_modifiers so production, food use, storage and participation/coordination modifiers combine multiplicatively/additively with policies, proposals, events and approaches and are reflected in the active-effects summary.  
**Context:** M8 efficiency/capability technologies must change real simulation values transparently.  
**Consequences:** One modifier path for all governance/research effects; tests verify research changes consumption/coordination/indicators.

## D-036 — Research-gated buildings and unlock lists
**Status:** Accepted  
**Decision:** BuildingDefinition supports optional `required_technology`; GameSession build/upgrade rejects locked buildings; technology definitions list `unlock_buildings`; locked buildings remain visible in Settlement with requirement text. Learning centre is available from the start; Community library is unlocked by Public education; Greenhouse by Season extension.  
**Context:** M8 requires meaningful unlocks rather than only numeric bonuses.  
**Consequences:** New options are visible and explained; cross-references are validated at load; unlocking makes buildings buildable/upgradable immediately.

## D-035 — Knowledge resource and data-driven research tree
**Status:** Accepted  
**Decision:** Add Knowledge resource (storage 200) produced by worker-staffed Learning centre (0.06/s) and Community library (0.11/s); research content lives in separate `data/research.json` (version 1) with categories and one-time technologies having cost, prerequisites, modifiers, unlock_buildings and effects summary. Researching deducts costs immediately once prerequisites are met; graph must be acyclic and every technology reachable from the start.  
**Context:** M8 requires research categories, unlocks, efficiency/capability technologies and education/knowledge systems with maintainable data and no dead ends.  
**Consequences:** Content is editable without code changes; economy data version 7; Research view shows category/tech cards and actions; tests verify reachability and costs.

## D-034 — Save schema v6 for organizational approaches
**Status:** Accepted  
**Decision:** Save schema v6 persists active approaches as an id→bool map with validation (non-boolean rejected, unknown IDs ignored). v1–v5 saves migrate with empty approaches so defaults apply.  
**Context:** M7 adds persistent organizational approach state while older saves must remain loadable safely.  
**Consequences:** Existing saves stay compatible; invalid approach state is rejected via schema validation and backup recovery.

## D-033 — Coordination overhead for combined approaches
**Status:** Accepted  
**Decision:** Combining approaches beyond the first adds a configurable `approach_overhead_per_extra` coordination penalty (currently 0.05 per additional active approach), subtracted from coordination in indicators.  
**Context:** Composable principles should combine with real tensions rather than stacking free bonuses; M7 requires no approach/combination universally dominant.  
**Consequences:** All four approaches yield coordination penalty 0.15; participation-heavy and coordination-heavy combinations retain distinct trade-offs.

## D-032 — Composable organizational approaches with explicit trade-offs
**Status:** Accepted  
**Decision:** Add four approaches in governance data v2: democratic planning, worker cooperatives, self-management/federation, and representative institutions. Each has an explicit effects summary, positive and negative modifiers, and is adoptable/withdrawable after Assembly hall unlock; modifiers flow through existing governance modifier pipeline.  
**Context:** M7 requires democratic planning, worker cooperatives, self-management/federation, representative institutions and initial combinations/trade-offs.  
**Consequences:** No approach Pareto-dominates another; planning+representative and worker+self-management are tested viable; effects remain transparent and data-driven.

## D-031 — Assembly UI for organizational approaches
**Status:** Accepted  
**Decision:** Add an `Organizational approaches` section to the Assembly view listing each approach with description, effects, Locked/Not adopted/Active status and Adopt/Withdraw button; indicators, active effects and combined-approach overhead explanation update immediately.  
**Context:** M7 requires transparent effects and tested combinations.  
**Consequences:** Players can see costs/benefits before adopting and can experiment with combinations; UI test covers rendering and adoption updates.

## D-030 — Separate governance content and Assembly hall
**Status:** Accepted  
**Decision:** Store policies, proposals, events and indicator configuration in `data/governance.json` loaded alongside `data/economy.json`; add Assembly hall building to economy data (version 6) as the requirement for assembly decisions and source of indicator gains.  
**Context:** M6 introduces governance content that is large enough to separate from economy balance data.  
**Consequences:** Governance content is data-driven and validated against economy resource/building IDs; future approaches/events can extend governance data without code changes.

## D-029 — Governance state persistence in save schema v5
**Status:** Accepted  
**Decision:** Save schema v5 stores active policy options, resolved proposal choices and resolved event choices with validation against loaded governance definitions. v1–v4 saves migrate with empty governance state (defaults apply); unknown IDs are ignored, invalid choices rejected.  
**Context:** M6 decisions persist across sessions and random/invalid IDs must be handled defensively.  
**Consequences:** Existing saves remain loadable; invalid governance state is rejected safely with backup recovery.

## D-028 — Policy/proposal/event modifier model
**Status:** Accepted  
**Decision:** Aggregate active modifiers from policy options choices and resolved proposal/event choices: production, food-consumption and storage multipliers multiply; participation/coordination bonuses add. Modifiers feed EconomySimulator production/consumption/storage and governance indicators; effects are summarized in UI.  
**Context:** M6 requires decisions to change documented simulation values, not be cosmetic.  
**Consequences:** Every choice has transparent trade-offs (e.g., rotating duties -5% production +15% participation; specialized roles +8% production -10% participation); options remain composable.

## D-027 — Assembly view, policies, proposals and first events
**Status:** Accepted  
**Decision:** Provide an Assembly view reachable from settlement navigation with indicators, active effects, policy selectors, one-time proposals and triggered first events. Proposals/events support costs, costs affordability checks, effects and permanent modifiers; assembly hall level gates decisions; events trigger once from data conditions.  
**Context:** M6 requires assembly screen, proposals/choices, policy settings, participation/coordination indicators and first events.  
**Consequences:** UI exposes locked/active/need-resources/resolved states; decisions persist and update simulation immediately; event farming is avoided by one-time resolution.

## D-026 — Resource storage caps and Storehouse
**Status:** Accepted  
**Decision:** Every resource definition has `storage_capacity`; buildings can add per-level capacity via `storage_capacity_per_level`; stocks clamp at capacity. Output storage limits scale/stop producing buildings without consuming inputs; a Storehouse building (costs wood, stone, tools, construction materials) expands capacity for all resources.  
**Context:** M5 requires storage limits and a way to identify/fix bottlenecks.  
**Consequences:** Production stops or throttles when output storage is full instead of wasting inputs; tools/construction materials have a sink in Storehouse construction/upgrades.

## D-025 — Workshop production chain and new resources
**Status:** Accepted  
**Decision:** Add Tools and Construction materials resources and a data-driven Workshop converting wood, stone and energy inputs into both outputs, with 1 worker slot per level. Building definitions support `inputs` and `outputs` maps validated against known resources.  
**Context:** M5 introduces interdependent production and tools/construction materials.  
**Consequences:** Production chains are data-driven; recipes can be rebalanced in `data/economy.json` without code changes.

## D-024 — Proportional input scaling and building statuses
**Status:** Accepted  
**Decision:** Each simulation step computes building staffing, global input availability ratios per input resource, and output storage headroom scaling. Buildings scale proportionally when inputs are short and stop predictably when missing/full; `get_building_status` exposes producing/reduced/stopped/passive/unbuilt with human-readable reasons.  
**Context:** M5 requires predictable missing-input behaviour and player-identifiable bottlenecks.  
**Consequences:** UI shows per-building status reasons; inputs and outputs remain deterministic and FPS-independent.

## D-023 — Save schema v4 for expanded resource set
**Status:** Accepted  
**Decision:** Bump save schema to 4 and data version to 5. Legacy v1-v3 saves migrate with new resources defaulting to their starting values (0 for tools/construction materials) and keep existing validation for legacy core resources; v4 requires all current resources and timestamp.  
**Context:** M5 adds resources, while older saves must remain loadable safely.  
**Consequences:** Existing M4 saves migrate; corrupt/incomplete v4 saves are rejected and backup recovery still applies.

## D-022 — Save schema version 3 with timestamp and backup recovery
**Status:** Accepted  
**Decision:** Bump save schema to 3 with required `last_saved_unix_time`; migrate v1/v2 saves keeping data with no offline timestamp (so no bogus offline). Writes remain temp-file based, rotate a validated existing save to `.bak` before replacing, recover from `.bak` if main is invalid/missing, and never overwrite a good backup with a corrupt main. Loading a valid save applies offline and immediately rewrites with the updated timestamp.  
**Context:** M4 requires robust persistence, versioning, validation and applied-once offline behaviour.  
**Consequences:** Invalid v3 timestamps are rejected; older saves remain loadable safely; recovery falls back to last valid backup.

## D-021 — Offline progression model and app lifecycle
**Status:** Accepted  
**Decision:** Apply elapsed time from `last_saved_unix_time` on load/resume, capped by `offline_progression.cap_seconds` in data (default 28800s). Simulate offline with deterministic 1.0s coarse steps plus existing 0.1s remainder to bound work; return a summary with raw/applied seconds, cap/capped, resource changes and population before/after. Negative/zero/non-finite elapsed applies nothing; clock rollback resets timestamp. Save on pause/close; resume applies offline once and UI clamps active frame delta to 0.5s.  
**Context:** M4 idle loop must work across app restarts/pauses without unbounded catch-up loops or double application.  
**Consequences:** Offline boundary events may differ within one second from active play; summary reveals gains/caps; applied-once is enforced by immediately saving the new timestamp.

## D-020 — Welcome-back offline summary panel
**Status:** Accepted  
**Decision:** Show a dismissible Wellbeing-style panel titled `Welcome back` when offline progress is at least 1 second or when the clock moved backwards; list applied/capped duration, resource changes and population growth.  
**Context:** M4 requires a return summary and clear feedback after time away.  
**Consequences:** Short sub-second gaps do not interrupt play; capped and clock-rollback states are explained in the UI.

## D-019 — Recoverable shortages with actionable warnings
**Status:** Accepted  
**Decision:** M3 has no starvation deaths or irreversible failure. Warnings expose cause and remedy for food reserves, overcrowding, unstaffed buildings, full housing and unassigned workers; recovery happens by reassigning workers or upgrading housing.  
**Context:** M3 requires clear warnings and recovery from ordinary shortages.  
**Consequences:** Population remains stable during shortage; wellbeing can drop and recover as conditions improve. More severe consequences remain future design work.

## D-018 — Food security and warning model
**Status:** Accepted  
**Decision:** Food security is half reserve coverage (`stock / (consumption * 60s)`) and half sustainability (`net food rate >= 0`), clamped to 0–1. Warnings cover low reserves, draining reserves, empty reserves with critical shortage, and give a hint.  
**Context:** M3 needs food security that responds to both stock and production.  
**Consequences:** Partial security is visible when reserves are low or shrinking; replenishing reserves or restoring sustainable production recovers the factor.

## D-017 — Derived wellbeing score and factors
**Status:** Accepted  
**Decision:** Compute a 0–100 wellbeing score from food security and housing access using configurable weights in `data/economy.json` (currently 50/50) and thresholds (`Thriving` >= 90, `Stable` >= 70, `Strained` >= 45, else `Critical`). Wellbeing is derived from state and not saved. Data version bumps to 3; save schema stays 2.  
**Context:** M3 requires a basic wellbeing calculation with transparent explanations and future extensibility.  
**Consequences:** Additional factors can be added to the report later; old saves remain compatible because no wellbeing fields are persisted.

## D-016 — Save schema version 2 with v1 migration
**Status:** Accepted  
**Decision:** Bump local save schema to 2, adding population, assignments, growth progress and simulation remainder with validation; migrate version 1 saves by preserving stocks/buildings and adding M2 starting population, housing and assignment defaults.  
**Context:** M2 adds state that did not exist in M1 saves.  
**Consequences:** Unsupported versions and invalid assignments/stocks/population are rejected. Offline progression and broader migration tooling remain M4 work.

## D-015 — Fixed 0.1 second simulation step
**Status:** Accepted  
**Decision:** Advance the economy in fixed 0.1-second steps driven by an accumulator in `GameState`; cap a single advance call at 36000 steps.  
**Context:** M2 adds threshold events (population growth) where raw variable-delta updates would make timing depend on frame rate.  
**Consequences:** Production and growth are deterministic for the same total elapsed time regardless of call step size. Offline catch-up policy remains M4 work.

## D-014 — Basic population growth rules
**Status:** Accepted  
**Decision:** Grow population by one every 20 seconds when population is below housing capacity, food stock is positive and net food rate is non-negative; reset growth progress when blocked. No starvation deaths occur in M2.  
**Context:** M2 requires basic growth conditions while M3 owns needs and wellbeing.  
**Consequences:** Growth is explainable (`Housing full`, `Food shortage`, `No food`) and recoverable; shortages pause growth and drain food to zero without irreversible failure.

## D-013 — M2 workforce and staffing model
**Status:** Accepted  
**Decision:** Derived workforce equals `floor(population * workforce_ratio)` with `workforce_ratio: 1.0`; each production building has 1 worker slot per level; production scales linearly with staffed fraction; Housing needs no workers. Start state has population 4, Housing level 1, Garden level 1 with 1 assigned worker.  
**Context:** M2 needs visible workforce and worker assignment without introducing skill categories yet.  
**Consequences:** Assignments cannot exceed building capacity or total workforce; unstaffed production buildings produce nothing. Assignment to unbuilt buildings and Housing is rejected. Later milestones can refine workforce composition in data/state.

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
