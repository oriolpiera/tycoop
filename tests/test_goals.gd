extends "res://tests/test_case.gd"

const DATA_PATH := "res://data/economy.json"
const TEST_SAVE_PATH := "user://test_lacomuna_goals.json"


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


func test_goals_data_loads_and_validates() -> void:
	var data := GameData.load_from_file(DATA_PATH)
	assert_true(data != null)
	if data == null:
		return
	assert_true(data.goals != null, "goals data embedded in game data")
	assert_true(data.goals != null and data.goals.goal_ids.size() == 8,
		"eight guided goals loaded")
	var bad := GoalsData.from_dict({
		"version": 1,
		"goals": [{
			"id": "bad",
			"title": "Bad",
			"description": "Unknown condition type",
			"condition": {"type": "mystery"},
			"reward": {},
		}],
	})
	assert_true(bad == null, "unknown condition type rejected")


func test_goal_progression_rewards_and_save_roundtrip() -> void:
	_cleanup()
	var session := _make_session()
	if session == null:
		return
	var first := session.get_active_goal()
	assert_eq(str(first.get("id", "")), "build_forestry")
	assert_eq(int(first.get("total", 0)), 8)
	assert_true(not bool(first.get("complete", true)))
	var premature := session.claim_goal("build_forestry")
	assert_true(not bool(premature.get("ok", true)), "cannot claim incomplete goal")

	session.state.stocks["wood"] = 100.0
	session.state.stocks["stone"] = 100.0
	session.state.stocks["tools"] = 20.0
	session.state.stocks["construction_materials"] = 20.0
	assert_true(bool(session.build("forestry").get("ok", false)))
	assert_true(bool(session.get_active_goal().get("complete", false)),
		"goal completes after building forestry")
	var skip := session.claim_goal("build_quarry")
	assert_true(not bool(skip.get("ok", true)), "cannot claim a future goal")
	var food_before: float = session.state.get_stock("food")
	var wood_before: float = session.state.get_stock("wood")
	var claimed := session.claim_goal("build_forestry")
	assert_true(bool(claimed.get("ok", false)), "goal reward claimed")
	assert_almost_eq(session.state.get_stock("food"), food_before + 10.0, 0.0001)
	assert_almost_eq(session.state.get_stock("wood"), wood_before + 20.0, 0.0001)
	assert_true(session.state.claimed_goals.has("build_forestry"))
	assert_eq(str(session.get_active_goal().get("id", "")), "build_quarry")
	var double_claim := session.claim_goal("build_forestry")
	assert_true(not bool(double_claim.get("ok", true)),
		"goal cannot be claimed twice")

	assert_true(session.save_to_file(TEST_SAVE_PATH, 1000.0))
	var restored := GameSession.new(session.data)
	assert_true(restored.load_from_file(TEST_SAVE_PATH, 1000.0))
	assert_true(restored.state.claimed_goals.has("build_forestry"))
	assert_eq(str(restored.get_active_goal().get("id", "")), "build_quarry")

	var v11_payload := SaveManager.serialize(session.state, session.data)
	var v10_payload := v11_payload.duplicate(true)
	v10_payload["schema_version"] = 10
	v10_payload.erase("claimed_goals")
	var migrated := SaveManager.deserialize(v10_payload, session.data)
	assert_true(migrated != null, "v10 save migrates")
	if migrated != null:
		assert_true(migrated.claimed_goals.is_empty())
	var bad_claims := v11_payload.duplicate(true)
	bad_claims["claimed_goals"] = {"build_forestry": "yes"}
	assert_true(SaveManager.deserialize(bad_claims, session.data) == null,
		"non-boolean claimed goal rejected")
	_cleanup()


func test_goal_and_hud_ui_in_settlement_view() -> void:
	_cleanup()
	var settings_path := "user://test_lacomuna_goals_settings.cfg"
	if FileAccess.file_exists(settings_path):
		DirAccess.remove_absolute(settings_path)
	var scene: PackedScene = load("res://scenes/settlement/settlement_screen.tscn")
	var screen: Control = scene.instantiate()
	screen.set("save_path", TEST_SAVE_PATH)
	screen.set("settings_path", settings_path)
	screen.call("_ready")
	var labels: Array[Node] = screen.find_children("*", "Label", true, false)
	var joined := "\n".join(labels.map(func(label: Node) -> String: return (label as Label).text))
	assert_true(joined.contains("Build a Forestry"), "active goal title visible")
	assert_true(joined.contains("Goal 1 / 8"), "goal progress visible")
	assert_true(joined.contains("/ 100"), "resource HUD shows stock and capacity")
	var claim_button: Button = screen.get("_goal_claim_button")
	assert_true(claim_button != null and claim_button.disabled
		and claim_button.text == "In progress",
		"claim button disabled before goal is complete")
	var session = screen.get("_session")
	session.state.set_level("forestry", 1)
	screen.call("_refresh_ui")
	assert_true(claim_button.visible and not claim_button.disabled
		and claim_button.text == "Claim reward",
		"claim button enabled when goal complete")
	claim_button.emit_signal("pressed")
	assert_true(session.state.claimed_goals.has("build_forestry"))
	assert_true(screen.get("_goal_title_label").text == "Build a Quarry",
		"UI advances to next goal")
	screen.free()
	if FileAccess.file_exists(settings_path):
		DirAccess.remove_absolute(settings_path)
	_cleanup()

func test_all_goals_advance_to_completion() -> void:
	var session := _make_session()
	if session == null:
		return
	var expected_ids: Array[String] = [
		"build_forestry",
		"build_quarry",
		"staff_sources",
		"build_workshop",
		"upgrade_garden",
		"first_research",
		"build_assembly",
		"federation_council",
	]
	for index in range(expected_ids.size()):
		var goal_id := expected_ids[index]
		var active := session.get_active_goal()
		assert_eq(str(active.get("id", "")), goal_id)
		assert_eq(int(active.get("index", 0)), index + 1)
		assert_true(not bool(active.get("complete", true)),
			"goal starts incomplete: %s" % goal_id)
		match goal_id:
			"build_forestry":
				session.state.set_level("forestry", 1)
			"build_quarry":
				session.state.set_level("quarry", 1)
			"staff_sources":
				session.state.set_assigned("forestry", 1)
				assert_true(not session.is_goal_complete(goal_id),
					"staff_sources needs both buildings")
				session.state.set_assigned("quarry", 1)
			"build_workshop":
				session.state.set_level("workshop", 1)
			"upgrade_garden":
				session.state.set_level("garden", 1)
				assert_true(not session.is_goal_complete(goal_id),
					"garden level 1 is not enough")
				session.state.set_level("garden", 2)
			"first_research":
				session.state.set_level("learning_centre", 1)
				assert_true(not session.is_goal_complete(goal_id),
					"research goal requires technology")
				session.state.researched["crop_rotation"] = true
			"build_assembly":
				session.state.set_level("assembly_hall", 1)
			"federation_council":
				FederationSimulator.ensure_state(session.data, session.state)
				assert_true(not session.is_goal_complete(goal_id),
					"federation goal requires project")
				session.state.federation["projects"]["federation_council"] = true
		assert_true(session.is_goal_complete(goal_id),
			"goal complete after condition: %s" % goal_id)
		var claimed := session.claim_goal(goal_id)
		assert_true(bool(claimed.get("ok", false)),
			"goal claimed: %s" % goal_id)
		assert_true(session.state.claimed_goals.has(goal_id))
	var done := session.get_active_goal()
	assert_true(bool(done.get("all_complete", false)),
		"all goals complete after final claim")
	assert_eq(str(done.get("id", "x")), "")


func test_goal_reward_preserves_excess_stock_and_reports_loss() -> void:
	var session := _make_session()
	if session == null:
		return
	session.state.set_level("forestry", 1)
	var wood_capacity := session.get_storage_capacity("wood")
	var food_capacity := session.get_storage_capacity("food")
	session.state.stocks["wood"] = wood_capacity + 5.0
	session.state.stocks["food"] = food_capacity - 4.0
	var result := session.claim_goal("build_forestry")
	assert_true(bool(result.get("ok", false)))
	assert_almost_eq(session.state.get_stock("wood"), wood_capacity + 5.0, 0.0001)
	assert_almost_eq(session.state.get_stock("food"), food_capacity, 0.0001)
	var message := str(result.get("message", ""))
	assert_true(message.contains("Storage full, lost"),
		"claim message reports lost overflow reward")
	assert_true(message.contains("+4 food"), "claim message reports actual gains")
	assert_true(message.contains("20 wood"), "claim message reports lost reward")
