extends "res://tests/test_case.gd"

const DATA_PATH := "res://data/economy.json"
const TEST_SAVE_PATH := "user://test_lacomuna_reset_save.json"
const TEST_SETTINGS_PATH := "user://test_lacomuna_reset_settings.cfg"


func _cleanup() -> void:
	for suffix in ["", ".tmp", ".bak"]:
		var path: String = TEST_SAVE_PATH + str(suffix)
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	if FileAccess.file_exists(TEST_SETTINGS_PATH):
		DirAccess.remove_absolute(TEST_SETTINGS_PATH)


func test_delete_save_files_removes_save_backup_and_temp() -> void:
	_cleanup()
	for suffix in ["", ".bak", ".tmp"]:
		var file := FileAccess.open(TEST_SAVE_PATH + suffix, FileAccess.WRITE)
		assert_true(file != null)
		if file != null:
			file.store_string("test")
			file.close()
	assert_true(SaveManager.delete_save_files(TEST_SAVE_PATH))
	for suffix in ["", ".bak", ".tmp"]:
		assert_true(not FileAccess.file_exists(TEST_SAVE_PATH + suffix),
			"deleted %s" % suffix)
	assert_true(SaveManager.delete_save_files(TEST_SAVE_PATH),
		"deleting absent files is fine")
	_cleanup()


func test_new_settlement_requires_confirmation_and_resets_state() -> void:
	_cleanup()
	var scene: PackedScene = load("res://scenes/settlement/settlement_screen.tscn")
	var screen: Control = scene.instantiate()
	screen.set("save_path", TEST_SAVE_PATH)
	screen.set("settings_path", TEST_SETTINGS_PATH)
	screen.call("_ready")
	var session: GameSession = screen.get("_session")
	# Dirty the settlement and persist old save + backup.
	session.state.stocks["food"] = 99.0
	session.state.community_spirit = 0.5
	session.state.claimed_goals["build_forestry"] = true
	session.state.set_level("forestry", 2)
	session.state.set_assigned("forestry", 1)
	session.state.set_collection_ready("garden", 2)
	session.state.constructions["quarry"] = {
		"target_level": 1,
		"remaining": 5.0,
		"total": 12.0,
	}
	session.state.placements["quarry"] = {"x": 4, "y": 4}
	session.state.unlocked_plots.append("0,0")
	screen.call("_on_save_pressed")
	assert_true(FileAccess.file_exists(TEST_SAVE_PATH))
	var backup := FileAccess.open(TEST_SAVE_PATH + ".bak", FileAccess.WRITE)
	if backup != null:
		backup.store_string("old backup")
		backup.close()

	var new_game_button: Button = screen.get("_new_game_button")
	var confirm_row: HBoxContainer = screen.get("_new_game_confirm_row")
	var confirm_button: Button = screen.get("_new_game_confirm_button")
	var cancel_button: Button = screen.get("_new_game_cancel_button")
	assert_true(new_game_button != null and not new_game_button.disabled)
	assert_true(not confirm_row.visible, "confirmation hidden initially")
	new_game_button.emit_signal("pressed")
	assert_true(confirm_row.visible, "first press asks for confirmation")
	assert_true(new_game_button.disabled)
	assert_eq(session.state.get_stock("food"), 99.0, "nothing reset before confirm")
	assert_true(FileAccess.file_exists(TEST_SAVE_PATH), "save kept before confirm")
	cancel_button.emit_signal("pressed")
	assert_true(not confirm_row.visible)
	assert_true(not new_game_button.disabled)
	assert_eq(session.state.get_stock("food"), 99.0)

	new_game_button.emit_signal("pressed")
	confirm_button.emit_signal("pressed")
	var fresh: GameSession = screen.get("_session")
	assert_true(fresh != null and fresh != session, "new session created")
	assert_almost_eq(fresh.state.get_stock("food"), 40.0, 0.0001)
	assert_almost_eq(fresh.state.get_stock("wood"), 35.0, 0.0001)
	assert_almost_eq(fresh.state.community_spirit, 0.0, 0.0001)
	assert_true(fresh.state.claimed_goals.is_empty())
	assert_eq(fresh.get_level("forestry"), 0)
	assert_eq(fresh.get_level("garden"), 1)
	assert_true(fresh.state.constructions.is_empty())
	assert_true(fresh.state.unlocked_plots.is_empty())
	assert_true(not fresh.state.placements.has("quarry"))
	assert_true(fresh.state.placements.has("garden"), "starting buildings auto-placed")
	assert_true(FileAccess.file_exists(TEST_SAVE_PATH),
		"fresh save written immediately")
	assert_true(not FileAccess.file_exists(TEST_SAVE_PATH + ".bak"),
		"old backup removed")
	var loaded := GameSession.new(fresh.data)
	assert_true(loaded.load_from_file(TEST_SAVE_PATH, TimeService.now_unix()))
	assert_almost_eq(loaded.state.get_stock("food"), 40.0, 0.0001,
		"restarting app loads fresh settlement, not old save")
	var world: SettlementWorld = screen.get("_world")
	assert_eq(world.get_zoom(), SettlementWorld.DEFAULT_ZOOM, "camera reset")
	assert_true(str(screen.get("_notification_label").text).contains("New settlement started"))
	screen.free()
	_cleanup()

func test_reset_save_failure_warning_is_not_overwritten() -> void:
	_cleanup()
	var blocked_path := "user://test_lacomuna_reset_blocked/save.json"
	var blocked_tmp := blocked_path + ".tmp"
	var blocked_dir := "user://test_lacomuna_reset_blocked"
	if FileAccess.file_exists(blocked_tmp + "/keep"):
		DirAccess.remove_absolute(blocked_tmp + "/keep")
	if DirAccess.dir_exists_absolute(blocked_tmp):
		DirAccess.remove_absolute(blocked_tmp)
	if DirAccess.dir_exists_absolute(blocked_dir):
		DirAccess.remove_absolute(blocked_dir)
	DirAccess.make_dir_recursive_absolute(blocked_tmp)
	var keep := FileAccess.open(blocked_tmp + "/keep", FileAccess.WRITE)
	if keep != null:
		keep.store_string("block")
		keep.close()
	var scene: PackedScene = load("res://scenes/settlement/settlement_screen.tscn")
	var screen: Control = scene.instantiate()
	screen.set("save_path", blocked_path)
	screen.set("settings_path", TEST_SETTINGS_PATH)
	screen.call("_ready")
	var new_game_button: Button = screen.get("_new_game_button")
	var confirm_button: Button = screen.get("_new_game_confirm_button")
	new_game_button.emit_signal("pressed")
	confirm_button.emit_signal("pressed")
	var message := str(screen.get("_notification_label").text)
	assert_true(message.contains("Could not save"),
		"save failure warning stays visible: %s" % message)
	assert_true(not message.contains("New settlement started"),
		"success message does not mask save failure")
	screen.free()
	if FileAccess.file_exists(blocked_tmp + "/keep"):
		DirAccess.remove_absolute(blocked_tmp + "/keep")
	if DirAccess.dir_exists_absolute(blocked_tmp):
		DirAccess.remove_absolute(blocked_tmp)
	if DirAccess.dir_exists_absolute(blocked_dir):
		DirAccess.remove_absolute(blocked_dir)
	if FileAccess.file_exists(TEST_SETTINGS_PATH):
		DirAccess.remove_absolute(TEST_SETTINGS_PATH)
	_cleanup()
