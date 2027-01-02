extends "res://tests/test_case.gd"

const DATA_PATH := "res://data/economy.json"
const TEST_SAVE_PATH := "user://test_lacomuna_world.json"


func _make_session() -> GameSession:
	var data := GameData.load_from_file(DATA_PATH)
	assert_true(data != null, "economy data must load")
	if data == null:
		return null
	return GameSession.new(data)


func _fund(session: GameSession) -> void:
	for resource_id in session.data.resource_ids:
		session.state.stocks[resource_id] = session.get_storage_capacity(resource_id)


func _cleanup() -> void:
	for suffix in ["", ".tmp", ".bak"]:
		var path: String = TEST_SAVE_PATH + str(suffix)
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


func test_world_data_and_initial_tiles() -> void:
	var data := GameData.load_from_file(DATA_PATH)
	assert_true(data != null)
	if data == null:
		return
	assert_eq(data.data_version, 13)
	assert_eq(data.world_grid_size, 9)
	assert_eq(data.world_initial_min, 1)
	assert_eq(data.world_initial_max, 5)
	assert_eq(data.world_building_min_distance, 2)
	assert_almost_eq(data.world_unlock_cost_growth, 1.35, 0.0001)
	var session := GameSession.new(data)
	assert_true(session.is_tile_unlocked(3, 3), "center plot starts unlocked")
	assert_true(session.is_tile_unlocked(1, 1), "inner corner unlocked")
	assert_true(session.is_tile_unlocked(5, 5), "inner corner unlocked")
	assert_true(not session.is_tile_unlocked(0, 0), "outer ring starts locked")
	assert_true(not session.is_tile_unlocked(6, 6), "outer ring starts locked")
	assert_true(not session.is_tile_in_bounds(-1, 3))
	assert_true(not session.is_tile_in_bounds(9, 3))
	assert_true(session.is_tile_in_bounds(8, 8), "expanded grid holds 9x9")
	assert_eq(session.get_extra_unlocked_count(), 0)


func test_unlock_tile_cost_growth_and_validation() -> void:
	var session := _make_session()
	if session == null:
		return
	session.state.stocks["wood"] = 0.0
	session.state.stocks["stone"] = 0.0
	var poor := session.unlock_tile(0, 0)
	assert_true(not bool(poor.get("ok", true)), "needs resources to unlock")
	assert_true(not session.is_tile_unlocked(0, 0))
	var initial_cost := session.get_unlock_cost()
	assert_almost_eq(float(initial_cost.get("wood", 0.0)), 20.0, 0.0001)
	assert_almost_eq(float(initial_cost.get("stone", 0.0)), 10.0, 0.0001)
	session.state.stocks["wood"] = 100.0
	session.state.stocks["stone"] = 100.0
	var unlocked := session.unlock_tile(0, 0)
	assert_true(bool(unlocked.get("ok", false)))
	assert_true(session.is_tile_unlocked(0, 0))
	assert_almost_eq(session.state.get_stock("wood"), 80.0, 0.0001)
	assert_almost_eq(session.state.get_stock("stone"), 90.0, 0.0001)
	assert_eq(session.get_extra_unlocked_count(), 1)
	var next_cost := session.get_unlock_cost()
	assert_almost_eq(float(next_cost.get("wood", 0.0)), 27.0, 0.0001)
	assert_almost_eq(float(next_cost.get("stone", 0.0)), 14.0, 0.0001)
	assert_true(not bool(session.unlock_tile(0, 0).get("ok", true)),
		"cannot unlock twice")
	assert_true(not bool(session.unlock_tile(2, 2).get("ok", true)),
		"initial plot already unlocked")
	assert_true(not bool(session.unlock_tile(9, 9).get("ok", true)),
		"out of bounds rejected")


func test_world_layout_and_placement_rules() -> void:
	var session := _make_session()
	if session == null:
		return
	session.ensure_world_layout()
	assert_eq(session.get_building_tile("housing"), Vector2i(2, 2))
	assert_eq(session.get_building_tile("garden"), Vector2i(4, 3))
	var housing_tile := session.get_building_tile("housing")
	var garden_tile := session.get_building_tile("garden")
	assert_true(
		absi(housing_tile.x - garden_tile.x) + absi(housing_tile.y - garden_tile.y) >= 3,
		"starting buildings are spaced apart"
	)
	assert_eq(session.get_building_at_tile(2, 2), "housing")
	assert_eq(session.get_building_at_tile(4, 3), "garden")
	assert_eq(session.get_building_at_tile(3, 3), "", "central plaza stays open")
	var occupied: Dictionary = {}
	for building_id in session.data.building_ids:
		var tile := session.get_building_tile(building_id)
		if tile.x < 0:
			continue
		assert_true(session.is_tile_unlocked(tile.x, tile.y), "placed on unlocked land")
		assert_true(not occupied.has(tile), "layout has unique tiles")
		occupied[tile] = true

	_fund(session)
	assert_true(not session.is_tile_available_for_building(4, 2),
		"adjacent plot blocked by minimum building distance")
	assert_true(session.is_tile_available_for_building(4, 1),
		"spaced plot is available")
	var too_close := session.start_build_at("forestry", 4, 2)
	assert_true(not bool(too_close.get("ok", true)), "too-close placement rejected")
	assert_true(str(too_close.get("message", "")).contains("empty plot"),
		"spacing rejection explains the empty plot rule")
	assert_true(not session.has_construction("forestry"))
	var placed := session.start_build_at("forestry", 4, 1)
	assert_true(bool(placed.get("ok", false)))
	assert_true(session.has_construction("forestry"))
	assert_eq(session.get_building_tile("forestry"), Vector2i(4, 1))
	assert_eq(session.get_building_at_tile(4, 1), "forestry")
	assert_true(not bool(session.start_build_at("quarry", 4, 1).get("ok", true)),
		"occupied plot rejected")
	assert_true(not bool(session.start_build_at("quarry", 0, 0).get("ok", true)),
		"locked plot rejected")
	assert_true(not bool(session.start_build_at("quarry", 9, 9).get("ok", true)),
		"out of bounds plot rejected")
	session.advance(10.2)
	assert_eq(session.get_level("forestry"), 1)
	assert_eq(session.get_building_tile("forestry"), Vector2i(4, 1),
		"placement survives completion")

	assert_true(bool(session.unlock_tile(0, 0).get("ok", false)))
	var quarry := session.start_build_at("quarry", 0, 0)
	assert_true(bool(quarry.get("ok", false)), "can build on newly unlocked land")
	assert_eq(session.get_building_tile("quarry"), Vector2i(0, 0))

	# Immediate helper builds without placement still get a valid free tile.
	assert_true(bool(session.build("workshop").get("ok", false)))
	session.ensure_world_layout()
	var workshop_tile := session.get_building_tile("workshop")
	assert_true(workshop_tile.x >= 0 and session.is_tile_unlocked(
		workshop_tile.x,
		workshop_tile.y
	), "legacy build auto-placed on unlocked free tile")
	assert_eq(session.get_building_at_tile(workshop_tile.x, workshop_tile.y), "workshop")
	assert_true(not occupied.has(workshop_tile), "auto placement avoids existing tiles")
	for building_id in ["housing", "garden", "forestry", "quarry", "workshop"]:
		var first_tile := session.get_building_tile(building_id)
		for other_id in ["housing", "garden", "forestry", "quarry", "workshop"]:
			if other_id == building_id:
				continue
			var second_tile := session.get_building_tile(other_id)
			assert_true(
				maxi(
					absi(first_tile.x - second_tile.x),
					absi(first_tile.y - second_tile.y)
				) >= session.data.world_building_min_distance,
				"auto layout keeps %s and %s spaced" % [building_id, other_id]
			)


func test_world_save_roundtrip_and_migrations() -> void:
	_cleanup()
	var session := _make_session()
	if session == null:
		return
	_fund(session)
	assert_true(bool(session.unlock_tile(0, 0).get("ok", false)))
	assert_true(bool(session.start_build_at("forestry", 4, 1).get("ok", false)))
	assert_true(session.save_to_file(TEST_SAVE_PATH, 1000.0))
	var restored := GameSession.new(session.data)
	assert_true(restored.load_from_file(TEST_SAVE_PATH, 1000.0))
	assert_true(restored.is_tile_unlocked(0, 0))
	assert_eq(restored.get_building_tile("forestry"), Vector2i(4, 1))

	var payload := SaveManager.serialize(session.state, session.data)
	var legacy_adjacent := payload.duplicate(true)
	legacy_adjacent["placements"]["forestry"] = {"x": 4, "y": 2}
	assert_true(SaveManager.deserialize(legacy_adjacent, session.data) != null,
		"legacy saves with adjacent buildings still load")
	var v12_payload := payload.duplicate(true)
	v12_payload["schema_version"] = 12
	v12_payload.erase("placements")
	v12_payload.erase("unlocked_plots")
	var migrated := SaveManager.deserialize(v12_payload, session.data)
	assert_true(migrated != null, "v12 save migrates")
	if migrated != null:
		assert_true(migrated.placements.is_empty())
		assert_true(migrated.unlocked_plots.is_empty())

	var missing_placements := payload.duplicate(true)
	missing_placements.erase("placements")
	assert_true(SaveManager.deserialize(missing_placements, session.data) == null,
		"v13 missing placements rejected")
	var missing_unlocked := payload.duplicate(true)
	missing_unlocked.erase("unlocked_plots")
	assert_true(SaveManager.deserialize(missing_unlocked, session.data) == null,
		"v13 missing unlocked plots rejected")
	var out_of_bounds := payload.duplicate(true)
	out_of_bounds["placements"]["forestry"] = {"x": 9, "y": 4}
	assert_true(SaveManager.deserialize(out_of_bounds, session.data) == null,
		"placement out of bounds rejected")
	var duplicate_tile := payload.duplicate(true)
	duplicate_tile["placements"]["housing"] = {"x": 4, "y": 1}
	assert_true(SaveManager.deserialize(duplicate_tile, session.data) == null,
		"duplicate tile placement rejected")
	var bad_plots := payload.duplicate(true)
	bad_plots["unlocked_plots"] = [12]
	assert_true(SaveManager.deserialize(bad_plots, session.data) == null,
		"invalid unlocked plots rejected")
	var bad_plot_coord := payload.duplicate(true)
	bad_plot_coord["unlocked_plots"] = ["0"]
	assert_true(SaveManager.deserialize(bad_plot_coord, session.data) == null,
		"malformed plot coordinate rejected")
	var free_plot_in_paid_list := payload.duplicate(true)
	free_plot_in_paid_list["unlocked_plots"] = ["0,0", "2,2"]
	var sanitized := SaveManager.deserialize(free_plot_in_paid_list, session.data)
	assert_true(sanitized != null, "save with initial plot in paid list still loads")
	if sanitized != null:
		assert_true(not sanitized.unlocked_plots.has("2,2"),
			"initially free plot discarded from paid unlock list")
		assert_eq(sanitized.unlocked_plots.size(), 1,
			"paid unlock count not inflated by free plot")
	_cleanup()


func test_world_view_ui_camera_build_bar_and_context() -> void:
	_cleanup()
	var settings_path := "user://test_lacomuna_world_settings.cfg"
	if FileAccess.file_exists(settings_path):
		DirAccess.remove_absolute(settings_path)
	var scene: PackedScene = load("res://scenes/settlement/settlement_screen.tscn")
	var screen: Control = scene.instantiate()
	screen.set("save_path", TEST_SAVE_PATH)
	screen.set("settings_path", settings_path)
	screen.call("_ready")
	var world: SettlementWorld = screen.get("_world")
	assert_true(world != null, "isometric world exists")
	var session: GameSession = screen.get("_session")
	world.reset_camera()
	var probe := Vector2i(3, 2)
	assert_eq(world.screen_to_tile(world.tile_to_screen(probe)), probe,
		"screen/tile mapping round-trips")
	world.pan_by(Vector2(70.0, -35.0))
	world.zoom_at(Vector2(400.0, 500.0), 1.5)
	assert_true(world.get_zoom() > 1.0, "zoom changes")
	assert_eq(world.screen_to_tile(world.tile_to_screen(probe)), probe,
		"mapping round-trips after pan/zoom")

	# Build bar tabs and placement flow.
	assert_true(screen.get("_world_category_buttons").has("production"))
	screen.call("_on_world_category_pressed", "production")
	var buttons: Dictionary = screen.get("_world_build_buttons")
	assert_true(buttons.has("forestry"))
	var forestry_button: Button = buttons["forestry"]
	assert_true(not forestry_button.disabled, "affordable unbuilt forestry selectable")
	forestry_button.emit_signal("pressed")
	assert_eq(str(screen.get("_placement_building_id")), "forestry")
	var place_tile := Vector2i(4, 1)
	world._emit_tap(world.tile_to_screen(place_tile))
	assert_eq(session.get_building_at_tile(place_tile.x, place_tile.y), "forestry")
	assert_true(session.has_construction("forestry"), "world tap placed construction site")
	var context_panel: PanelContainer = screen.get("_world_context_panel")
	assert_true(context_panel.visible, "context panel opens on placed building")
	assert_true(str(screen.get("_world_context_title").text).contains("Forestry"))
	assert_true(str(screen.get("_world_stats_label").text).contains("Spirit:"))
	assert_true(str(screen.get("_world_stats_label").text).contains("Wellbeing"))

	# Tapping a locked tile opens unlock context and can unlock it.
	session.state.stocks["wood"] = 100.0
	session.state.stocks["stone"] = 100.0
	screen.call("_refresh_ui")
	world.reset_camera()
	var locked_tile := Vector2i(6, 0)
	world._emit_tap(world.tile_to_screen(locked_tile))
	assert_true(context_panel.visible)
	assert_true(str(screen.get("_world_context_title").text).contains("Wild land"))
	var primary: Button = screen.get("_world_context_primary_button")
	assert_true(primary.text == "Unlock" and not primary.disabled)
	primary.emit_signal("pressed")
	assert_true(session.is_tile_unlocked(6, 0), "unlock action works from world UI")
	screen.free()
	if FileAccess.file_exists(settings_path):
		DirAccess.remove_absolute(settings_path)
	_cleanup()

func test_tap_prioritizes_visible_building_over_ground_tile() -> void:
	_cleanup()
	var settings_path := "user://test_lacomuna_world_tap_settings.cfg"
	if FileAccess.file_exists(settings_path):
		DirAccess.remove_absolute(settings_path)
	var scene: PackedScene = load("res://scenes/settlement/settlement_screen.tscn")
	var screen: Control = scene.instantiate()
	screen.set("save_path", TEST_SAVE_PATH)
	screen.set("settings_path", settings_path)
	screen.call("_ready")
	var session: GameSession = screen.get("_session")
	var world: SettlementWorld = screen.get("_world")
	assert_almost_eq(world._sprite_anchor_y("garden"), 0.554, 0.01,
		"garden sprite anchored at its painted ground centre")
	assert_almost_eq(world._sprite_anchor_y("housing"), 0.652, 0.01,
		"housing sprite anchored at its painted ground centre")
	assert_almost_eq(world._sprite_anchor_y("unknown_building"), SettlementWorld.SPRITE_ANCHOR_Y,
		0.0001, "unknown sprite uses shared fallback anchor")
	assert_almost_eq(world._sprite_vertical_scale("garden"), 0.718, 0.01,
		"garden ground edges flattened to tile-grid slope")
	assert_almost_eq(world._sprite_vertical_scale("unknown_building"), 1.0,
		0.0001, "unknown sprite keeps natural height")
	screen.call("_on_world_category_pressed", "production")
	screen.call("_on_world_build_button_pressed", "forestry")
	screen.call("_on_world_tile_tapped", Vector2i(4, 1))
	assert_eq(session.get_building_at_tile(4, 1), "forestry")
	# A point above the Forestry plot maps to a different ground tile, but hits
	# Forestry's body, so the visible building receives the tap.
	var forestry_tile := Vector2i(4, 1)
	var tap_pos := world.tile_to_screen(forestry_tile) + Vector2(0.0, -60.0)
	var ground_tile := world.screen_to_tile(tap_pos)
	assert_true(ground_tile != forestry_tile,
		"ground mapping alone lands on another tile")
	assert_true(session.get_building_at_tile(ground_tile.x, ground_tile.y).is_empty(),
		"mapped ground tile is empty")
	world._emit_tap(tap_pos)
	assert_eq(screen.get("_world_selected_tile"), forestry_tile,
		"visible building above the tile receives the tap")
	screen.free()
	if FileAccess.file_exists(settings_path):
		DirAccess.remove_absolute(settings_path)
	_cleanup()

func test_placement_mode_highlights_only_spaced_plots() -> void:
	_cleanup()
	var settings_path := "user://test_lacomuna_world_place_settings.cfg"
	if FileAccess.file_exists(settings_path):
		DirAccess.remove_absolute(settings_path)
	var scene: PackedScene = load("res://scenes/settlement/settlement_screen.tscn")
	var screen: Control = scene.instantiate()
	screen.set("save_path", TEST_SAVE_PATH)
	screen.set("settings_path", settings_path)
	screen.call("_ready")
	var session: GameSession = screen.get("_session")
	var world: SettlementWorld = screen.get("_world")
	screen.call("_on_world_category_pressed", "production")
	screen.call("_on_world_build_button_pressed", "forestry")
	assert_eq(str(screen.get("_placement_building_id")), "forestry")
	var placeable: Dictionary = world.get("_placeable_tiles")
	assert_true(placeable.has(Vector2i(4, 1)),
		"spaced free plot is highlighted for placement")
	assert_true(not placeable.has(Vector2i(4, 2)),
		"plot next to garden is not offered for placement")
	assert_true(not placeable.has(Vector2i(2, 2)),
		"occupied housing plot is not offered for placement")
	# Tapping a highlighted plot places the building.
	world._emit_tap(world.tile_to_screen(Vector2i(4, 1)))
	assert_true(session.has_construction("forestry"),
		"tap on highlighted plot starts construction")
	assert_eq(session.get_building_at_tile(4, 1), "forestry",
		"placement lands on the tapped plot")
	screen.free()
	if FileAccess.file_exists(settings_path):
		DirAccess.remove_absolute(settings_path)
	_cleanup()

func test_world_cycle_building_buttons_and_focus() -> void:
	_cleanup()
	var settings_path := "user://test_lacomuna_world_cycle_settings.cfg"
	if FileAccess.file_exists(settings_path):
		DirAccess.remove_absolute(settings_path)
	var scene: PackedScene = load("res://scenes/settlement/settlement_screen.tscn")
	var screen: Control = scene.instantiate()
	screen.set("save_path", TEST_SAVE_PATH)
	screen.set("settings_path", settings_path)
	screen.call("_ready")
	var session: GameSession = screen.get("_session")
	var world: SettlementWorld = screen.get("_world")
	var prev_button: Button = screen.get("_world_cycle_prev_button")
	var next_button: Button = screen.get("_world_cycle_next_button")
	var cycle_label: Label = screen.get("_world_cycle_label")
	assert_true(prev_button != null and next_button != null, "cycle buttons exist")
	assert_true(next_button.custom_minimum_size.y >= 96.0, "cycle buttons are touch sized")
	assert_true(next_button.get_theme_font_size("font_size") >= 30,
		"cycle button text readable")
	assert_eq(cycle_label.text, "0 / 2", "two starting buildings counted")
	assert_true(not next_button.disabled, "cycling enabled with two buildings")

	next_button.emit_signal("pressed")
	assert_eq(str(screen.get("_world_selected_tile")), str(session.get_building_tile("garden")),
		"next selects first building")
	assert_eq(cycle_label.text, "1 / 2")
	assert_true(screen.get("_world_context_panel").visible,
		"cycling opens building context panel")
	assert_true(str(screen.get("_world_context_title").text).contains("Community garden"),
		"context matches selected building")

	next_button.emit_signal("pressed")
	assert_eq(str(screen.get("_world_selected_tile")), str(session.get_building_tile("housing")),
		"next cycles to second building")
	assert_eq(cycle_label.text, "2 / 2")
	assert_true(str(screen.get("_world_context_title").text).contains("Housing"),
		"context follows cycle selection")

	next_button.emit_signal("pressed")
	assert_eq(str(screen.get("_world_selected_tile")), str(session.get_building_tile("garden")),
		"next wraps around")
	prev_button.emit_signal("pressed")
	assert_eq(str(screen.get("_world_selected_tile")), str(session.get_building_tile("housing")),
		"previous wraps backwards")

	# Cycling cancels placement mode and focuses an off-screen building.
	screen.call("_on_world_context_close")
	screen.call("_on_world_category_pressed", "production")
	screen.call("_on_world_build_button_pressed", "forestry")
	assert_eq(str(screen.get("_placement_building_id")), "forestry")
	next_button.emit_signal("pressed")
	assert_eq(str(screen.get("_placement_building_id")), "",
		"cycling cancels placement mode")
	world.pan_by(Vector2(4000.0, 4000.0))
	var target_tile: Vector2i = screen.get("_world_selected_tile")
	world.ensure_tile_visible(target_tile)
	var target_pos := world.tile_to_screen(target_tile)
	var base_center := world._base_center()
	assert_true(target_pos.distance_to(base_center) < 1.0,
		"ensure_tile_visible centers an off-screen building")
	screen.free()
	if FileAccess.file_exists(settings_path):
		DirAccess.remove_absolute(settings_path)
	_cleanup()

func test_mobile_playability_sizes_and_context_focus() -> void:
	_cleanup()
	var settings_path := "user://test_lacomuna_mobile_settings.cfg"
	if FileAccess.file_exists(settings_path):
		DirAccess.remove_absolute(settings_path)
	var scene: PackedScene = load("res://scenes/settlement/settlement_screen.tscn")
	var screen: Control = scene.instantiate()
	screen.set("save_path", TEST_SAVE_PATH)
	screen.set("settings_path", settings_path)
	screen.call("_ready")

	# World readability: bigger default zoom and readable map markers.
	assert_true(SettlementWorld.DEFAULT_ZOOM >= 1.3, "world starts zoomed for mobile")
	assert_true(SettlementWorld.MARKER_FONT_SIZE >= 32, "map marker text readable")
	assert_true(SettlementWorld.BUBBLE_RADIUS >= 24.0, "harvest bubble readable")
	assert_true(SettlementWorld.TAP_SLOP >= 24.0, "touch drag tolerance")

	# HUD, menu button, goal and build hammer use mobile text and touch sizes.
	var menu_button: Button = screen.get("_menu_button")
	assert_true(menu_button != null and menu_button.custom_minimum_size.y >= 96.0,
		"menu button touch height")
	assert_true(menu_button.get_theme_font_size("font_size") >= 30,
		"menu button readable")
	var stock_label: Label = screen.get("_hud_stock_labels")["food"]
	assert_true(stock_label.get_theme_font_size("font_size") >= 32,
		"HUD stock text readable")
	var stats_label: Label = screen.get("_world_stats_label")
	assert_true(stats_label.get_theme_font_size("font_size") >= 34,
		"HUD summary text readable")
	var claim_button: Button = screen.get("_goal_claim_button")
	assert_true(claim_button.custom_minimum_size.y >= 96.0, "goal claim touch height")
	assert_true(claim_button.get_theme_font_size("font_size") >= 30,
		"goal claim text readable")
	var goal_panel: PanelContainer = screen.get("_world_goal_panel")
	assert_true(goal_panel.custom_minimum_size.x >= 600.0, "goal card has room for text")

	screen.call("_on_world_category_pressed", "production")
	var tabs: Dictionary = screen.get("_world_category_buttons")
	for category_id in tabs:
		var tab: Button = tabs[category_id]
		assert_true(tab.custom_minimum_size.y >= 96.0, "category tab touch height")
		assert_true(tab.get_theme_font_size("font_size") >= 30,
			"category tab readable")
	var buttons: Dictionary = screen.get("_world_build_buttons")
	for building_id in buttons:
		var build_button: Button = buttons[building_id]
		assert_true(build_button.custom_minimum_size.y >= 140.0,
			"build card touch height")
		assert_true(build_button.get_theme_font_size("font_size") >= 30,
			"build card text readable")

	# Selection opens a focused bottom sheet and frees the bottom bar area.
	var bottom_bar: HBoxContainer = screen.get("_world_bottom_bar")
	var hammer_button: Button = screen.get("_world_build_button")
	var context_panel: PanelContainer = screen.get("_world_context_panel")
	assert_true(bottom_bar.visible, "build hammer visible by default")
	assert_true(hammer_button != null and hammer_button.custom_minimum_size.y >= 100,
		"hammer button is touch sized")
	assert_true(goal_panel.visible, "goal card visible by default")
	screen.call("_on_world_tile_tapped", Vector2i(0, 0))
	assert_true(context_panel.visible, "locked tile opens context panel")
	assert_true(not bottom_bar.visible, "context panel replaces build hammer")
	assert_true(not goal_panel.visible, "context panel hides goal card for focus")
	var primary: Button = screen.get("_world_context_primary_button")
	assert_true(primary.custom_minimum_size.y >= 104.0, "context primary touch height")
	assert_true(primary.get_theme_font_size("font_size") >= 34,
		"context primary text readable")
	var close_button: Button = screen.get("_world_context_close_button")
	assert_true(close_button.custom_minimum_size.y >= 96.0, "close touch height")
	var context_title: Label = screen.get("_world_context_title")
	assert_true(context_title.get_theme_font_size("font_size") >= 40,
		"context title readable")
	var context_body: Label = screen.get("_world_context_body")
	assert_true(context_body.get_theme_font_size("font_size") >= 32,
		"context body readable")
	screen.call("_on_world_context_close")
	assert_true(not context_panel.visible, "close hides context panel")
	assert_true(bottom_bar.visible, "build hammer returns after closing context")
	assert_true(goal_panel.visible, "goal card returns after closing context")

	screen.free()
	if FileAccess.file_exists(settings_path):
		DirAccess.remove_absolute(settings_path)
	_cleanup()

func test_tap_on_enlarged_harvest_bubble_collects_building() -> void:
	_cleanup()
	var settings_path := "user://test_lacomuna_world_bubble_settings.cfg"
	if FileAccess.file_exists(settings_path):
		DirAccess.remove_absolute(settings_path)
	var scene: PackedScene = load("res://scenes/settlement/settlement_screen.tscn")
	var screen: Control = scene.instantiate()
	screen.set("save_path", TEST_SAVE_PATH)
	screen.set("settings_path", settings_path)
	screen.call("_ready")
	var session: GameSession = screen.get("_session")
	var world: SettlementWorld = screen.get("_world")
	session.state.set_collection_ready("garden", 1)
	screen.call("_refresh_ui")
	var garden_tile := session.get_building_tile("garden")
	var garden_center := world.tile_to_screen(garden_tile)
	var anchor := world._building_anchor("garden", garden_center, 1)
	var bubble_center := world._building_bubble_center(anchor)
	assert_eq(world.building_at_screen(bubble_center), "garden",
		"bubble center hits garden building")
	var food_before: float = session.state.get_stock("food")
	world._emit_tap(bubble_center)
	assert_eq(session.get_collection_ready("garden"), 0,
		"tapping bubble harvests garden")
	assert_almost_eq(session.state.get_stock("food"), food_before + 0.8, 0.0001)
	assert_eq(screen.get("_world_selected_tile"), garden_tile)
	screen.free()
	if FileAccess.file_exists(settings_path):
		DirAccess.remove_absolute(settings_path)
	_cleanup()


func test_cycle_pans_selected_building_clear_of_context_sheet() -> void:
	_cleanup()
	var settings_path := "user://test_lacomuna_world_cycle_sheet_settings.cfg"
	if FileAccess.file_exists(settings_path):
		DirAccess.remove_absolute(settings_path)
	var tree := Engine.get_main_loop() as SceneTree
	var scene: PackedScene = load("res://scenes/settlement/settlement_screen.tscn")
	var screen: Control = scene.instantiate()
	screen.set("save_path", TEST_SAVE_PATH)
	screen.set("settings_path", settings_path)
	tree.root.add_child(screen)
	await tree.process_frame
	await tree.process_frame
	var session: GameSession = screen.get("_session")
	var world: SettlementWorld = screen.get("_world")
	session.state.set_level("workshop", 1)
	session.ensure_world_layout()
	screen.call("_refresh_ui")
	await tree.process_frame
	world.reset_camera()
	var garden_tile := session.get_building_tile("garden")
	var workshop_tile := session.get_building_tile("workshop")
	var context_panel: PanelContainer = screen.get("_world_context_panel")
	var world_origin := world.get_global_rect().position

	# Measure the laid-out workshop context sheet.
	screen.call("_on_world_tile_tapped", workshop_tile)
	await tree.process_frame
	var workshop_sheet_top := context_panel.get_global_rect().position.y - world_origin.y
	var world_height := world.size.y
	var old_rect_bottom := world_height * 0.78
	assert_true(workshop_sheet_top < old_rect_bottom - 40.0,
		"workshop sheet extends above the old fixed visibility limit")
	var target_y := (workshop_sheet_top + old_rect_bottom) * 0.5
	assert_true(target_y > workshop_sheet_top and target_y < old_rect_bottom,
		"target sits inside old visibility rect but under the sheet")

	screen.call("_on_world_context_close")
	screen.call("_on_world_tile_tapped", garden_tile)
	await tree.process_frame
	var workshop_current := world.tile_to_screen(workshop_tile)
	world.pan_by(Vector2(0.0, target_y - workshop_current.y))
	var before_cycle := world.tile_to_screen(workshop_tile)
	assert_almost_eq(before_cycle.y, target_y, 2.0,
		"workshop plot positioned near lower old-rect edge")

	var next_button: Button = screen.get("_world_cycle_next_button")
	next_button.emit_signal("pressed")
	assert_eq(str(screen.get("_world_selected_tile")), str(workshop_tile),
		"next selects workshop")
	await tree.process_frame
	await tree.process_frame
	var after_cycle := world.tile_to_screen(workshop_tile)
	var new_sheet_top := context_panel.get_global_rect().position.y - world_origin.y
	assert_true(after_cycle.y < new_sheet_top,
		"cycling pans covered building above the context sheet")
	assert_true(absf(after_cycle.y - before_cycle.y) > 20.0,
		"covered building view actually moved")
	screen.free()
	if FileAccess.file_exists(settings_path):
		DirAccess.remove_absolute(settings_path)
	_cleanup()
