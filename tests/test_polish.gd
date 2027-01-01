extends "res://tests/test_case.gd"

const TEST_SETTINGS_PATH := "user://test_lacomuna_settings.cfg"
const TEST_SAVE_PATH := "user://test_lacomuna_polish_save.json"
const DATA_PATH := "res://data/economy.json"


func _cleanup() -> void:
	for path in [TEST_SETTINGS_PATH, TEST_SAVE_PATH]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	for suffix in [".tmp", ".bak"]:
		var save_path: String = TEST_SAVE_PATH + str(suffix)
		if FileAccess.file_exists(save_path):
			DirAccess.remove_absolute(save_path)


func test_settings_store_defaults_and_round_trip() -> void:
	_cleanup()
	var store := SettingsStore.new()
	assert_eq(store.ui_scale, 1.0)
	assert_true(store.sound_enabled)
	assert_true(store.haptics_enabled)
	assert_true(store.tutorial_enabled)
	assert_true(not store.load_from_file(TEST_SETTINGS_PATH), "missing settings file")
	store.ui_scale = 1.25
	store.sound_enabled = false
	store.haptics_enabled = false
	store.tutorial_enabled = false
	assert_true(store.save_to_file(TEST_SETTINGS_PATH), "settings saved")
	var loaded := SettingsStore.new()
	assert_true(loaded.load_from_file(TEST_SETTINGS_PATH), "settings loaded")
	assert_almost_eq(loaded.ui_scale, 1.25, 0.0001)
	assert_true(not loaded.sound_enabled)
	assert_true(not loaded.haptics_enabled)
	assert_true(not loaded.tutorial_enabled)
	_cleanup()


func test_settings_and_tutorial_ui_progress_and_persistence() -> void:
	_cleanup()
	var scene: PackedScene = load("res://scenes/settlement/settlement_screen.tscn")
	var screen: Control = scene.instantiate()
	screen.set("save_path", TEST_SAVE_PATH)
	screen.set("settings_path", TEST_SETTINGS_PATH)
	screen.call("_ready")
	var labels: Array[Node] = screen.find_children("*", "Label", true, false)
	var joined := "\n".join(labels.map(func(label: Node) -> String: return (label as Label).text))
	for needle in [
		"Getting started",
		"[ ] Build Forestry or Quarry",
		"Settings",
		"Text size",
		"Sound effects",
		"Haptics",
		"Getting started checklist",
		"Privacy: LA COMUNA stores saves and settings locally",
	]:
		assert_true(joined.contains(needle), "polish UI contains: %s" % needle)

	var session = screen.get("_session")
	session.state.set_level("forestry", 1)
	screen.call("_refresh_ui")
	labels = screen.find_children("*", "Label", true, false)
	joined = "\n".join(labels.map(func(label: Node) -> String: return (label as Label).text))
	assert_true(joined.contains("[x] Build Forestry or Quarry"),
		"tutorial step checked after building forestry")

	var settlement_view = screen.get("_settlement_view")
	assert_true(settlement_view.get_child(0) is Control,
		"settlement view hosts the isometric world")
	assert_true(screen.get("_world") != null, "world control exists")
	var community_view = screen.get("_community_view")
	assert_true(community_view.get_child(0) is ScrollContainer,
		"community content lives in a shared scroll area")
	var outer_scroll = community_view.get_child(0)
	assert_true(outer_scroll.is_ancestor_of(screen.get("_tutorial_panel")),
		"tutorial and community panels share the scroll area")
	screen.call("_on_ui_scale_pressed")
	screen.call("_on_sound_pressed")
	screen.call("_on_haptics_pressed")
	screen.call("_on_tutorial_pressed")
	var stored := SettingsStore.new()
	assert_true(stored.load_from_file(TEST_SETTINGS_PATH))
	assert_almost_eq(stored.ui_scale, 1.25, 0.0001)
	assert_true(not stored.sound_enabled)
	assert_true(not stored.haptics_enabled)
	assert_true(not stored.tutorial_enabled)
	var tutorial_panel = screen.get("_tutorial_panel")
	assert_true(tutorial_panel != null and not tutorial_panel.visible,
		"tutorial hidden when disabled")

	# Complete all onboarding steps and verify completion title.
	screen.call("_on_tutorial_pressed")
	session.state.set_level("workshop", 1)
	session.state.set_level("learning_centre", 1)
	session.state.researched["crop_rotation"] = true
	session.state.set_level("assembly_hall", 1)
	session.state.federation["projects"]["federation_council"] = true
	screen.call("_refresh_ui")
	labels = screen.find_children("*", "Label", true, false)
	joined = "\n".join(labels.map(func(label: Node) -> String: return (label as Label).text))
	assert_true(joined.contains("Getting started — all complete!"),
		"all onboarding steps complete")
	screen.free()
	_cleanup()


func test_failed_settings_save_shows_warning_and_android_vibrate_permission() -> void:
	_cleanup()
	var scene: PackedScene = load("res://scenes/settlement/settlement_screen.tscn")
	var screen: Control = scene.instantiate()
	screen.set("save_path", TEST_SAVE_PATH)
	screen.set("settings_path", "user://missing_polish_settings_dir/settings.cfg")
	screen.call("_ready")
	screen.call("_on_sound_pressed")
	var labels: Array[Node] = screen.find_children("*", "Label", true, false)
	var joined := "\n".join(labels.map(func(label: Node) -> String: return (label as Label).text))
	assert_true(joined.contains("Could not save settings"),
		"failed settings save warns the player")
	var preset_text := FileAccess.get_file_as_string("res://export_presets.cfg")
	assert_true(preset_text.contains("permissions/vibrate=true"),
		"Android export preset requests vibrate permission")
	screen.free()
	_cleanup()
