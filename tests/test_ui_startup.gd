extends "res://tests/test_case.gd"

const DATA_PATH := "res://data/economy.json"
const TEST_SAVE_PATH := "user://test_ui_startup_save.json"


func _make_data() -> GameData:
	var data := GameData.load_from_file(DATA_PATH)
	assert_true(data != null, "economy data must load")
	return data


func _cleanup() -> void:
	for suffix in ["", ".tmp", ".bak"]:
		var path: String = TEST_SAVE_PATH + str(suffix)
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


func test_screen_loads_backup_when_main_save_is_missing() -> void:
	_cleanup()
	var data := _make_data()
	if data == null:
		return
	var seed_session := GameSession.new(data)
	seed_session.state.stocks["food"] = 50.0
	var now := TimeService.now_unix()
	assert_true(seed_session.save_to_file(TEST_SAVE_PATH, now))
	assert_eq(
		DirAccess.rename_absolute(TEST_SAVE_PATH, TEST_SAVE_PATH + ".bak"),
		OK,
		"simulate interrupted replace with only backup present"
	)

	var scene: PackedScene = load("res://scenes/settlement/settlement_screen.tscn")
	var screen: Control = scene.instantiate()
	screen.set("save_path", TEST_SAVE_PATH)
	screen.call("_ready")

	var session = screen.get("_session")
	assert_true(session != null, "screen creates a session")
	if session != null:
		assert_almost_eq(
			session.state.get_stock("food"),
			50.0,
			0.0001,
			"backup settlement loaded instead of a fresh one"
		)
	assert_true(FileAccess.file_exists(TEST_SAVE_PATH),
		"main save recreated from backup on load")
	var labels: Array[Node] = screen.find_children("*", "Label", true, false)
	var joined := "\n".join(labels.map(func(label: Node) -> String: return (label as Label).text))
	assert_true(joined.contains("Saved settlement loaded."), "load feedback shown")

	screen.free()
	_cleanup()
