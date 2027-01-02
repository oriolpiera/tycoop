extends "res://tests/test_case.gd"

const TEST_SAVE_PATH := "user://test_lacomuna_orientation_menu_save.json"
const TEST_SETTINGS_PATH := "user://test_lacomuna_orientation_menu_settings.cfg"


func _cleanup() -> void:
	for suffix in ["", ".tmp", ".bak"]:
		var path: String = TEST_SAVE_PATH + str(suffix)
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	if FileAccess.file_exists(TEST_SETTINGS_PATH):
		DirAccess.remove_absolute(TEST_SETTINGS_PATH)


func _make_screen() -> Control:
	_cleanup()
	var scene: PackedScene = load("res://scenes/settlement/settlement_screen.tscn")
	var screen: Control = scene.instantiate()
	screen.set("save_path", TEST_SAVE_PATH)
	screen.set("settings_path", TEST_SETTINGS_PATH)
	screen.call("_ready")
	return screen


func test_project_allows_sensor_rotation() -> void:
	var preset_text := FileAccess.get_file_as_string("res://project.godot")
	assert_true(preset_text.contains("window/handheld/orientation=6"),
		"project allows sensor rotation (portrait and landscape)")
	var screen := _make_screen()
	assert_almost_eq(
		float(screen.call("_display_scale_for_window", Vector2(1080, 1920), 1.0)),
		1.0,
		0.0001,
		"portrait keeps base scale"
	)
	assert_almost_eq(
		float(screen.call("_display_scale_for_window", Vector2(2400, 1080), 1.0)),
		1920.0 / 1080.0,
		0.0001,
		"landscape compensates logical scale for rotation"
	)
	assert_almost_eq(
		float(screen.call("_display_scale_for_window", Vector2(2400, 1080), 1.25)),
		(1920.0 / 1080.0) * 1.25,
		0.0001,
		"landscape combines rotation compensation and text size"
	)
	assert_almost_eq(
		float(screen.call("_display_scale_for_window", Vector2(1080, 1004), 1.0)),
		1.0,
		0.0001,
		"near-square desktop windows keep portrait scale"
	)
	assert_true(bool(screen.call("_is_landscape_window_size", Vector2(1920, 1080))),
		"16:9 landscape detected")
	assert_true(not bool(screen.call("_is_landscape_window_size", Vector2(1080, 1920))),
		"portrait not detected as landscape")
	screen.free()
	_cleanup()


func test_sections_menu_button_replaces_top_tabs() -> void:
	var screen := _make_screen()
	var menu_button: Button = screen.get("_menu_button")
	var menu_view: VBoxContainer = screen.get("_menu_view")
	assert_true(menu_button != null, "menu button exists in header")
	assert_true(menu_button.custom_minimum_size.y >= 96.0,
		"menu button touch height")
	var icons := menu_button.find_children("*", "TextureRect", true, false)
	assert_true(icons.size() > 0 and (icons[0] as TextureRect).texture != null,
		"menu button has an icon")
	assert_true(screen.get("_nav_settlement_button") == null,
		"old top tab buttons were removed")
	assert_true(menu_view != null and not menu_view.visible,
		"sections menu hidden by default")
	assert_eq(str(screen.get("_active_view")), "settlement")

	menu_button.emit_signal("pressed")
	assert_eq(str(screen.get("_active_view")), "menu",
		"menu button opens sections screen")
	assert_true(menu_view.visible, "sections screen visible")
	var sections: Dictionary = screen.get("_section_buttons")
	for section_id in [
		"settlement", "community", "assembly", "research", "federation", "settings"
	]:
		assert_true(sections.has(section_id), "sections menu lists %s" % section_id)
		var section_button: Button = sections[section_id]
		assert_true(section_button.custom_minimum_size.y >= 96.0,
			"section button touch height %s" % section_id)
		assert_true(section_button.get_theme_font_size("font_size") >= 30,
			"section button readable %s" % section_id)

	sections["community"].emit_signal("pressed")
	assert_eq(str(screen.get("_active_view")), "community",
		"section button opens Community")
	assert_true((screen.get("_community_view") as Control).visible)
	assert_true(not menu_view.visible, "sections screen closes after choosing")

	menu_button.emit_signal("pressed")
	assert_eq(str(screen.get("_active_view")), "menu",
		"menu button reopens sections screen")
	assert_true((sections["community"] as Button).disabled,
		"current section highlighted in menu")
	sections["research"].emit_signal("pressed")
	assert_eq(str(screen.get("_active_view")), "research",
		"section button switches to Research")
	assert_true((screen.get("_research_view") as Control).visible)

	menu_button.emit_signal("pressed")
	menu_button.emit_signal("pressed")
	assert_eq(str(screen.get("_active_view")), "research",
		"pressing menu button again returns to previous screen")
	screen.free()
	_cleanup()


func test_responsive_landscape_layout_helpers() -> void:
	var screen := _make_screen()
	assert_eq(int(screen.call("_build_grid_columns_for_width", 1040.0)), 2,
		"portrait construction grid uses two columns")
	assert_eq(int(screen.call("_build_grid_columns_for_width", 1880.0)), 4,
		"landscape construction grid uses four columns")
	assert_eq(int(screen.call("_build_grid_columns_for_width", 2400.0)), 5,
		"wide landscape construction grid uses five columns")
	assert_eq(int(screen.call("_build_grid_columns_for_width", 500.0)), 2,
		"narrow grid keeps minimum two columns")
	var grid: GridContainer = screen.get("_world_build_buttons_container")
	var world: SettlementWorld = screen.get("_world")
	world.size = Vector2(1880.0, 900.0)
	screen.call("_update_responsive_layout")
	assert_eq(grid.columns, 4, "responsive refresh updates construction columns")
	var top_area: GridContainer = screen.get("_world_top_area")
	assert_eq(top_area.columns, 1, "off-tree default stays portrait stack")

	# 1.25x text in 16:9 landscape leaves ~1480 logical px: two columns fit
	# only after narrowing the goal card to 576 (HUD 760 + gap + goal + cycle).
	var narrow_landscape: Dictionary = screen.call(
		"_compute_top_area_layout", 1480.0, true, 120.0
	)
	assert_eq(int(narrow_landscape.get("columns", 0)), 2,
		"landscape 1.25x top area uses two columns when goal can shrink")
	assert_true(float(narrow_landscape.get("goal_width", 0.0)) <= 576.0,
		"goal card shrinks to stay inside narrow landscape width")
	assert_true(
		760.0 + 8.0 + float(narrow_landscape.get("goal_width", 0.0)) + 120.0 + 16.0
			<= 1480.0,
		"computed landscape widths do not overflow"
	)
	var very_narrow: Dictionary = screen.call(
		"_compute_top_area_layout", 1300.0, true, 120.0
	)
	assert_eq(int(very_narrow.get("columns", 0)), 1,
		"landscape falls back to stacked layout when columns cannot fit")
	var portrait_narrow: Dictionary = screen.call(
		"_compute_top_area_layout", 808.0, false, 120.0
	)
	assert_eq(int(portrait_narrow.get("columns", 0)), 1)
	assert_true(float(portrait_narrow.get("goal_width", 0.0)) <= 672.0,
		"portrait 1.25x goal width shrinks to fit cycle buttons")
	screen.free()
	_cleanup()