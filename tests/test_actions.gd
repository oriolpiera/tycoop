extends "res://tests/test_case.gd"

const DATA_PATH := "res://data/economy.json"
const TEST_SAVE_PATH := "user://test_lacomuna_actions.json"


func _make_session() -> GameSession:
	var data := GameData.load_from_file(DATA_PATH)
	assert_true(data != null, "economy data must load")
	if data == null:
		return null
	return GameSession.new(data)


func _cleanup() -> void:
	for suffix in ["", ".tmp", ".bak"]:
		var path: String = TEST_SAVE_PATH + str(suffix)
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


func test_share_meal_spirit_bonus_decay_and_failure() -> void:
	var session := _make_session()
	if session == null:
		return
	session.state.stocks["wood"] = 100.0
	session.state.stocks["stone"] = 100.0
	session.state.stocks["tools"] = 20.0
	session.state.stocks["construction_materials"] = 20.0
	assert_true(bool(session.build("assembly_hall").get("ok", false)))
	var baseline_participation := int(
		session.get_governance_report().get("participation_percent", 0)
	)
	var food_before := session.state.get_stock("food")
	var result := session.share_meal()
	assert_true(bool(result.get("ok", false)), "share meal succeeds")
	assert_almost_eq(session.state.get_stock("food"), food_before - 5.0, 0.0001)
	assert_almost_eq(session.state.community_spirit, 0.30, 0.0001)
	var modifiers := session.get_active_modifiers()
	assert_almost_eq(float(modifiers.get("participation_bonus", 0.0)), 0.075, 0.0001)
	assert_almost_eq(float(modifiers.get("coordination_bonus", 0.0)), 0.03, 0.0001)
	assert_almost_eq(float(modifiers.get("leisure_bonus", 0.0)), 0.03, 0.0001)
	assert_true(
		int(session.get_governance_report().get("participation_percent", 0)) > baseline_participation,
		"shared meal boosts participation"
	)
	session.advance(100.0)
	assert_almost_eq(session.state.community_spirit, 0.15, 0.001)
	session.state.stocks["food"] = 2.0
	var poor := session.share_meal()
	assert_true(not bool(poor.get("ok", true)), "meal needs 5 food")
	assert_almost_eq(session.state.get_stock("food"), 2.0, 0.0001)


func test_assign_idle_workers_helper() -> void:
	var session := _make_session()
	if session == null:
		return
	var no_slots := session.assign_idle_workers()
	assert_true(not bool(no_slots.get("ok", true)),
		"no free worker slots initially")
	session.state.stocks["food"] = 100.0
	session.state.stocks["stone"] = 100.0
	assert_true(bool(session.build("forestry").get("ok", false)))
	var result := session.assign_idle_workers()
	assert_true(bool(result.get("ok", false)), "assigns idle worker to forestry")
	assert_eq(session.get_assigned("forestry"), 1)
	assert_eq(session.get_unassigned_workers(), 2)
	# Assign all remaining capacity if buildings exist.
	assert_true(bool(session.assign_idle_workers().get("ok", false)) == false,
		"only one free slot existed")
	assert_eq(session.get_unassigned_workers(), 2)


func test_spirit_save_roundtrip_and_v9_migration_validation() -> void:
	_cleanup()
	var data := GameData.load_from_file(DATA_PATH)
	if data == null:
		return
	var session := GameSession.new(data)
	assert_true(bool(session.share_meal().get("ok", false)))
	assert_true(session.save_to_file(TEST_SAVE_PATH, 1000.0))
	var restored := GameSession.new(data)
	assert_true(restored.load_from_file(TEST_SAVE_PATH, 1000.0))
	assert_almost_eq(restored.state.community_spirit, 0.30, 0.0001)

	var v10_payload := SaveManager.serialize(session.state, data)
	var v9_payload := v10_payload.duplicate(true)
	v9_payload["schema_version"] = 9
	v9_payload.erase("community_spirit")
	var migrated := SaveManager.deserialize(v9_payload, data)
	assert_true(migrated != null, "v9 save migrates")
	if migrated != null:
		assert_almost_eq(migrated.community_spirit, 0.0, 0.0001)

	var missing := v10_payload.duplicate(true)
	missing.erase("community_spirit")
	assert_true(SaveManager.deserialize(missing, data) == null,
		"v10 missing spirit rejected")
	var out_of_range := v10_payload.duplicate(true)
	out_of_range["community_spirit"] = 1.5
	assert_true(SaveManager.deserialize(out_of_range, data) == null,
		"v10 invalid spirit rejected")
	var bad_type := v10_payload.duplicate(true)
	bad_type["community_spirit"] = "happy"
	assert_true(SaveManager.deserialize(bad_type, data) == null,
		"v10 non-numeric spirit rejected")
	_cleanup()


func test_map_panel_and_action_buttons_ui() -> void:
	_cleanup()
	var settings_path := "user://test_lacomuna_actions_settings.cfg"
	if FileAccess.file_exists(settings_path):
		DirAccess.remove_absolute(settings_path)
	var scene: PackedScene = load("res://scenes/settlement/settlement_screen.tscn")
	var screen: Control = scene.instantiate()
	screen.set("save_path", TEST_SAVE_PATH)
	screen.set("settings_path", settings_path)
	screen.call("_ready")
	var world = screen.get("_world")
	assert_true(world != null, "isometric settlement world control created")
	var buttons: Array[Node] = screen.find_children("*", "Button", true, false)
	var meal_button: Button = null
	var auto_button: Button = null
	for button in buttons:
		if (button as Button).text == "Share meal (5 food)":
			meal_button = button as Button
		elif (button as Button).text == "Assign idle workers":
			auto_button = button as Button
	assert_true(meal_button != null, "share meal action button exists")
	assert_true(auto_button != null, "assign idle workers button exists")
	assert_true(not meal_button.disabled, "meal enabled with starting food")
	var session = screen.get("_session")
	var food_before: float = session.state.get_stock("food")
	meal_button.emit_signal("pressed")
	await_noop()
	assert_almost_eq(session.state.get_stock("food"), food_before - 5.0, 0.0001)
	var labels: Array[Node] = screen.find_children("*", "Label", true, false)
	var joined := "\n".join(labels.map(func(label: Node) -> String: return (label as Label).text))
	assert_true(joined.contains("Spirit: 30%"), "spirit shown in HUD")
	assert_true(joined.contains("Community garden"), "building detail shown in community tab")
	session.state.stocks["food"] = 2.0
	screen.call("_refresh_ui")
	assert_true(meal_button.disabled, "meal disabled with fewer than 5 food")
	session.state.set_assigned("garden", 4)
	screen.call("_refresh_ui")
	assert_true(auto_button.disabled, "auto-assign disabled when no worker is idle")
	screen.free()
	if FileAccess.file_exists(settings_path):
		DirAccess.remove_absolute(settings_path)
	_cleanup()


func await_noop() -> void:
	pass
