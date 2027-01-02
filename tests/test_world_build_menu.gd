extends "res://tests/test_case.gd"

const DATA_PATH := "res://data/economy.json"
const TEST_SAVE_PATH := "user://test_lacomuna_build_menu_save.json"
const TEST_SETTINGS_PATH := "user://test_lacomuna_build_menu_settings.cfg"


func _cleanup() -> void:
	for suffix in ["", ".tmp", ".bak"]:
		var path: String = TEST_SAVE_PATH + str(suffix)
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	if FileAccess.file_exists(TEST_SETTINGS_PATH):
		DirAccess.remove_absolute(TEST_SETTINGS_PATH)


func _make_screen() -> Dictionary:
	_cleanup()
	var scene: PackedScene = load("res://scenes/settlement/settlement_screen.tscn")
	var screen: Control = scene.instantiate()
	screen.set("save_path", TEST_SAVE_PATH)
	screen.set("settings_path", TEST_SETTINGS_PATH)
	screen.call("_ready")
	return {
		"screen": screen,
		"session": screen.get("_session"),
		"world": screen.get("_world"),
	}


func test_hammer_button_and_construction_screen_layout() -> void:
	var setup := _make_screen()
	var screen: Control = setup["screen"]
	var world: SettlementWorld = setup["world"]
	var hammer: Button = screen.get("_world_build_button")
	var bottom_bar: HBoxContainer = screen.get("_world_bottom_bar")
	var construction: PanelContainer = screen.get("_world_construction_screen")
	var hud: Control = screen.get("_world_hud_panel")
	var goal: PanelContainer = screen.get("_world_goal_panel")
	assert_true(hammer != null, "hammer build button exists")
	assert_true(bottom_bar != null and bottom_bar.visible,
		"bottom bar visible by default")
	assert_true(hammer.custom_minimum_size.x >= 100.0
		and hammer.custom_minimum_size.y >= 100.0, "hammer is touch sized")
	assert_eq(hammer.size_flags_horizontal, Control.SIZE_SHRINK_END,
		"hammer sits at bottom-right")
	assert_eq(bottom_bar.get_child(bottom_bar.get_child_count() - 1), hammer,
		"hammer is the right-most bottom bar item")
	var hammer_icons := hammer.find_children("*", "TextureRect", true, false)
	assert_true(hammer_icons.size() > 0, "hammer has an icon")
	if hammer_icons.size() > 0:
		var hammer_icon: TextureRect = hammer_icons[0]
		assert_true(hammer_icon.texture != null, "hammer icon texture loads")
	assert_true(ResourceLoader.exists("res://assets/ui/hammer.svg"),
		"hammer svg asset exists")
	assert_true(construction != null and not construction.visible,
		"construction screen hidden by default")

	# Resources stay at top-left and remain visible while the menu is open.
	assert_eq(hud.size_flags_horizontal, Control.SIZE_SHRINK_BEGIN,
		"resource HUD anchored top-left")
	assert_true(hud.custom_minimum_size.x >= 700.0,
		"resource HUD keeps room for labelled stocks")

	hammer.emit_signal("pressed")
	assert_true(bool(screen.get("_world_construction_open")),
		"hammer opens construction screen")
	assert_true(construction.visible, "construction screen becomes visible")
	assert_true(hud.visible, "resource HUD stays visible in construction menu")
	assert_true(not bottom_bar.visible, "hammer bar hidden while menu open")
	assert_true(not goal.visible, "goal card hidden while menu open")
	var side_row: HBoxContainer = screen.get("_world_side_row")
	assert_true(not side_row.visible, "goal/cycle row hidden while menu open")
	assert_eq(world.mouse_filter, Control.MOUSE_FILTER_IGNORE,
		"map input blocked while menu open")

	var categories: Dictionary = screen.get("_world_category_buttons")
	for category_id in ["housing", "production", "services", "nature", "community"]:
		assert_true(categories.has(category_id),
			"left category list contains %s" % category_id)
		var category_button: Button = categories[category_id]
		assert_true(category_button.custom_minimum_size.y >= 96.0,
			"category button touch height %s" % category_id)
		assert_true(category_button.get_theme_font_size("font_size") >= 30,
			"category button readable %s" % category_id)
	var grid: GridContainer = screen.get("_world_build_buttons_container")
	assert_eq(grid.columns, 2, "right building grid uses two columns")

	var close_button: Button = screen.get("_world_construction_close_button")
	assert_true(close_button != null and close_button.custom_minimum_size.y >= 96.0,
		"construction close button touch height")
	close_button.emit_signal("pressed")
	assert_true(not bool(screen.get("_world_construction_open")),
		"close button closes construction screen")
	assert_true(not construction.visible)
	assert_true(bottom_bar.visible, "hammer returns after closing menu")
	assert_true(goal.visible, "goal card returns after closing menu")
	assert_true(side_row.visible)
	assert_eq(world.mouse_filter, Control.MOUSE_FILTER_STOP,
		"map input restored after closing menu")
	screen.free()
	_cleanup()


func test_construction_cards_show_comfyui_images_and_grey_unavailable() -> void:
	var setup := _make_screen()
	var screen: Control = setup["screen"]
	var session: GameSession = setup["session"]
	var hammer_button: Button = screen.get("_world_build_button")
	hammer_button.emit_signal("pressed")

	# Default housing category: built housing is disabled and greyscale.
	var buttons: Dictionary = screen.get("_world_build_buttons")
	assert_true(buttons.has("housing"), "housing card present")
	var housing_button: Button = buttons["housing"]
	assert_true(housing_button.disabled, "built housing card disabled")
	assert_true(housing_button.custom_minimum_size.y >= 140.0,
		"building card touch height")
	assert_true(housing_button.get_theme_font_size("font_size") >= 30,
		"building card readable")
	var labels: Dictionary = screen.get("_world_build_card_labels")["housing"]
	var housing_icon: TextureRect = labels["icon"]
	assert_true(housing_icon.texture != null
		and housing_icon.texture is Texture2D, "card shows ComfyUI sprite")
	var housing_material: ShaderMaterial = labels["icon_material"]
	assert_true(housing_material != null
		and housing_material.shader != null, "card icon has greyscale material")
	assert_true(housing_icon.modulate.a < 0.99, "disabled card icon dimmed")
	assert_almost_eq(
		float(housing_material.get_shader_parameter("amount")),
		1.0,
		0.001,
		"built card icon is greyscale"
	)

	# Available forestry is coloured; locked technology is greyed with reason.
	var all_textured: Dictionary = {}
	for category in ["housing", "production", "services", "nature", "community"]:
		var category_id := str(category)
		if category_id != str(screen.get("_world_build_category")):
			screen.call("_on_world_category_pressed", category_id)
		buttons = screen.get("_world_build_buttons")
		var card_labels: Dictionary = screen.get("_world_build_card_labels")
		for building_id in buttons:
			var card: Button = buttons[building_id]
			var card_data: Dictionary = card_labels[building_id]
			var icon: TextureRect = card_data["icon"]
			assert_true(icon.texture != null and icon.texture is Texture2D,
				"sprite texture shown for %s" % building_id)
			var texture_path := (
				"res://assets/world/buildings/%s.png" % str(building_id)
			)
			assert_true(ResourceLoader.exists(texture_path),
				"ComfyUI sprite exists for %s" % building_id)
			all_textured[str(building_id)] = true
			if not card.disabled:
				var material: ShaderMaterial = card_data["icon_material"]
				if material != null:
					assert_almost_eq(
						float(material.get_shader_parameter("amount")),
						0.0,
						0.001,
						"available card icon is in colour (%s)" % str(building_id)
					)
	assert_eq(all_textured.size(), session.data.building_ids.size(),
		"all 17 building sprites appear in construction categories")

	screen.call("_on_world_category_pressed", "production")
	buttons = screen.get("_world_build_buttons")
	var forestry_button: Button = buttons["forestry"]
	assert_true(not forestry_button.disabled, "affordable forestry available")
	var forestry_labels: Dictionary = screen.get("_world_build_card_labels")["forestry"]
	assert_almost_eq(
		float(forestry_labels["icon_material"].get_shader_parameter("amount")),
		0.0,
		0.001,
		"affordable forestry icon coloured"
	)
	assert_true(str(forestry_labels["detail"].text).contains("15 food"),
		"available card shows cost")
	var workshop_button: Button = buttons["automated_workshop"]
	assert_true(workshop_button.disabled, "locked automated workshop disabled")
	var workshop_labels: Dictionary = screen.get("_world_build_card_labels")["automated_workshop"]
	assert_true(str(workshop_labels["detail"].text).contains("Locked"),
		"locked card explains lock")
	assert_almost_eq(
		float(workshop_labels["icon_material"].get_shader_parameter("amount")),
		1.0,
		0.001,
		"locked card icon greyscale"
	)

	# Unaffordable buildings are greyed and explain why.
	for resource_id in session.data.resource_ids:
		session.state.stocks[resource_id] = 0.0
	screen.call("_refresh_ui")
	var quarry_button: Button = buttons["quarry"]
	assert_true(quarry_button.disabled, "unaffordable quarry disabled")
	var quarry_labels: Dictionary = screen.get("_world_build_card_labels")["quarry"]
	assert_true(str(quarry_labels["detail"].text).contains("Not enough resources"),
		"unaffordable card shows reason")
	assert_almost_eq(
		float(quarry_labels["icon_material"].get_shader_parameter("amount")),
		1.0,
		0.001,
		"unaffordable card icon greyscale"
	)
	assert_true(quarry_button.tooltip_text.contains("Missing:"),
		"unaffordable tooltip lists missing resources")
	screen.free()
	_cleanup()


func test_construction_cards_support_keyboard_focus() -> void:
	var setup := _make_screen()
	var screen: Control = setup["screen"]
	var hammer: Button = screen.get("_world_build_button")
	hammer.emit_signal("pressed")
	screen.call("_on_world_category_pressed", "production")
	var buttons: Dictionary = screen.get("_world_build_buttons")
	var forestry_button: Button = buttons["forestry"]
	assert_eq(forestry_button.focus_mode, Control.FOCUS_ALL,
		"building card remains keyboard focusable")
	var focus_style := forestry_button.get_theme_stylebox("focus")
	assert_true(focus_style is StyleBoxFlat,
		"building card has a visible focus style")
	if focus_style is StyleBoxFlat:
		var flat := focus_style as StyleBoxFlat
		assert_true(flat.border_width_left >= 3,
			"focus outline is thick enough to see")
		assert_true(flat.border_color.a > 0.5,
			"focus outline is visible")
	var scroll: ScrollContainer = screen.get("_world_build_scroll")
	assert_true(scroll != null and scroll.follow_focus,
		"card list scrolls focused cards into view")
	screen.free()
	_cleanup()


func test_grayscale_shader_uses_incoming_color() -> void:
	var shader: Shader = load("res://assets/shaders/grayscale.gdshader")
	assert_true(shader != null, "grayscale shader loads")
	if shader == null:
		return
	assert_true(shader.code.contains("COLOR.rgb"),
		"shader reads incoming texture colour from COLOR")
	assert_true(shader.code.contains("COLOR.a"),
		"shader keeps incoming alpha unchanged")
	assert_true(not shader.code.contains("texture("),
		"shader does not sample/multiply the texture twice")


func test_upgrade_arrow_shows_only_on_upgradable_buildings() -> void:
	var setup := _make_screen()
	var screen: Control = setup["screen"]
	var session: GameSession = setup["session"]
	var world: SettlementWorld = setup["world"]
	assert_true(world.get("_upgrade_badge_texture") != null,
		"map upgrade arrow texture loads")
	assert_true(session.is_building_upgradable("garden"),
		"built garden is upgradable")
	assert_true(not session.is_building_upgradable("forestry"),
		"unbuilt forestry is not upgradable")
	var hammer: Button = screen.get("_world_build_button")
	hammer.emit_signal("pressed")
	var housing_labels: Dictionary = screen.get("_world_build_card_labels")["housing"]
	var housing_badge: TextureRect = housing_labels["upgrade_badge"]
	assert_true(housing_badge != null and housing_badge.texture != null,
		"housing card has an upgrade arrow")
	assert_true(housing_badge.visible, "upgradable housing shows up arrow")
	screen.call("_on_world_category_pressed", "production")
	var garden_labels: Dictionary = screen.get("_world_build_card_labels")["garden"]
	assert_true((garden_labels["upgrade_badge"] as TextureRect).visible,
		"built garden card shows up arrow")
	var forestry_labels: Dictionary = screen.get("_world_build_card_labels")["forestry"]
	assert_true(not (forestry_labels["upgrade_badge"] as TextureRect).visible,
		"unbuilt forestry card has no up arrow")

	for resource_id in session.data.resource_ids:
		session.state.stocks[resource_id] = session.get_storage_capacity(resource_id)
	assert_true(bool(session.start_build_at("forestry", 4, 1).get("ok", false)))
	screen.call("_refresh_ui")
	assert_true(not session.is_building_upgradable("forestry"),
		"building under construction is not upgradable")
	var constructing_labels: Dictionary = screen.get("_world_build_card_labels")["forestry"]
	assert_true(not (constructing_labels["upgrade_badge"] as TextureRect).visible,
		"construction card hides up arrow")
	session.advance(10.2)
	screen.call("_refresh_ui")
	assert_true(session.is_building_upgradable("forestry"),
		"completed forestry becomes upgradable")
	var built_labels: Dictionary = screen.get("_world_build_card_labels")["forestry"]
	assert_true((built_labels["upgrade_badge"] as TextureRect).visible,
		"completed forestry card shows up arrow")
	assert_true(bool(session.start_upgrade("garden").get("ok", false)))
	screen.call("_on_world_category_pressed", "housing")
	screen.call("_on_world_category_pressed", "production")
	var upgrading_labels: Dictionary = screen.get("_world_build_card_labels")["garden"]
	assert_true(not session.is_building_upgradable("garden"),
		"upgrading building is not upgradable")
	assert_true(not (upgrading_labels["upgrade_badge"] as TextureRect).visible,
		"upgrading card hides up arrow")
	screen.free()
	_cleanup()


func test_selecting_card_closes_menu_and_enters_placement() -> void:
	var setup := _make_screen()
	var screen: Control = setup["screen"]
	var world: SettlementWorld = setup["world"]
	var hammer: Button = screen.get("_world_build_button")
	var construction: PanelContainer = screen.get("_world_construction_screen")
	var hint: Label = screen.get("_world_placement_hint")
	hammer.emit_signal("pressed")
	screen.call("_on_world_category_pressed", "production")
	var buttons: Dictionary = screen.get("_world_build_buttons")
	var forestry_button: Button = buttons["forestry"]
	assert_true(not forestry_button.disabled)
	forestry_button.emit_signal("pressed")
	assert_eq(str(screen.get("_placement_building_id")), "forestry")
	assert_true(not bool(screen.get("_world_construction_open")),
		"selecting a building closes construction screen")
	assert_true(not construction.visible)
	assert_true(hint.visible, "placement hint shown on map")
	var placeable: Dictionary = world.get("_placeable_tiles")
	assert_true(placeable.has(Vector2i(4, 1)),
		"map highlights legal plots after choosing building")

	# Reopening the hammer marks the selected card; pressing it cancels placement.
	hammer.emit_signal("pressed")
	assert_true(construction.visible)
	var selected_labels: Dictionary = screen.get("_world_build_card_labels")["forestry"]
	assert_true(str(selected_labels["detail"].text).contains("Selected"),
		"selected card is marked in menu")
	buttons = screen.get("_world_build_buttons")
	buttons["forestry"].emit_signal("pressed")
	assert_eq(str(screen.get("_placement_building_id")), "",
		"pressing selected card cancels placement")
	assert_true(not construction.visible, "cancelling closes menu")
	assert_true(not hint.visible, "placement hint hidden after cancel")

	# Pressing one category then closing keeps placement active.
	hammer.emit_signal("pressed")
	buttons = screen.get("_world_build_buttons")
	buttons["forestry"].emit_signal("pressed")
	assert_eq(str(screen.get("_placement_building_id")), "forestry")
	hammer.emit_signal("pressed")
	var close_button: Button = screen.get("_world_construction_close_button")
	close_button.emit_signal("pressed")
	assert_eq(str(screen.get("_placement_building_id")), "forestry",
		"closing menu keeps pending placement")
	assert_true(hint.visible)
	screen.free()
	_cleanup()