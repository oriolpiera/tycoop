extends "res://tests/test_case.gd"

const DATA_PATH := "res://data/economy.json"
const TEST_SAVE_PATH := "user://test_lacomuna_active.json"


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


func _fund(session: GameSession) -> void:
	for resource_id in session.data.resource_ids:
		var capacity := session.get_storage_capacity(resource_id)
		session.state.stocks[resource_id] = capacity


func test_timed_build_and_upgrade_complete_with_advance() -> void:
	var session := _make_session()
	if session == null:
		return
	_fund(session)
	var food_before: float = session.state.get_stock("food")
	var stone_before: float = session.state.get_stock("stone")
	var started := session.start_build("forestry")
	assert_true(bool(started.get("ok", false)), "start_build succeeds")
	assert_eq(session.get_level("forestry"), 0)
	assert_true(session.has_construction("forestry"))
	var info := session.get_construction_info("forestry")
	assert_eq(int(info.get("target_level", 0)), 1)
	var duration := float(info.get("total", 0.0))
	assert_almost_eq(duration, 10.0, 0.0001)
	assert_almost_eq(session.state.get_stock("food"), food_before - 15.0, 0.0001)
	assert_almost_eq(session.state.get_stock("stone"), stone_before - 5.0, 0.0001)
	assert_true(not bool(session.start_build("forestry").get("ok", true)),
		"cannot start duplicate construction")
	session.advance(duration - 0.2)
	assert_eq(session.get_level("forestry"), 0, "not finished before timer")
	assert_true(session.has_construction("forestry"))
	session.advance(0.3)
	assert_eq(session.get_level("forestry"), 1, "finished after timer")
	assert_true(not session.has_construction("forestry"))

	var started_upgrade := session.start_upgrade("garden")
	assert_true(bool(started_upgrade.get("ok", false)))
	assert_eq(session.get_level("garden"), 1, "old level stays while upgrading")
	assert_almost_eq(
		float(session.get_construction_info("garden").get("total", 0.0)),
		12.0,
		0.0001
	)
	assert_true(session.get_building_rates("garden").get("outputs", {}).size() > 0,
		"building keeps operating during upgrade")
	session.advance(12.1)
	assert_eq(session.get_level("garden"), 2)
	assert_true(not session.has_construction("garden"))


func test_construction_requires_resources_and_completes_offline() -> void:
	var session := _make_session()
	if session == null:
		return
	session.state.stocks["food"] = 0.0
	session.state.stocks["stone"] = 0.0
	assert_true(not bool(session.start_build("forestry").get("ok", true)),
		"cannot build without cost")
	assert_true(not session.has_construction("forestry"))
	session.state.stocks["food"] = 100.0
	session.state.stocks["stone"] = 100.0
	assert_true(bool(session.start_build("forestry").get("ok", false)))
	var summary := EconomySimulator.apply_offline_progress(
		session.data,
		session.state,
		120.0
	)
	assert_true(bool(summary.get("applied", false)))
	assert_eq(session.get_level("forestry"), 1, "construction finishes offline")


func test_collection_baskets_accrue_only_when_staffed_and_cap() -> void:
	var session := _make_session()
	if session == null:
		return
	var info := session.get_collection_info("garden")
	assert_true(bool(info.get("eligible", false)))
	assert_eq(int(info.get("ready", -1)), 0)
	assert_almost_eq(float(info.get("interval", 0.0)), 25.0, 0.0001)
	var bonus: Dictionary = info.get("bonus", {})
	assert_almost_eq(float(bonus.get("food", 0.0)), 0.8, 0.0001)
	# No workers -> no baskets and UI explains harvesting is paused.
	session.state.set_assigned("garden", 0)
	var paused_info := session.get_collection_info("garden")
	assert_true(bool(paused_info.get("paused", false)))
	assert_eq(str(paused_info.get("paused_reason", "")), "Needs workers")
	session.advance(60.0)
	assert_eq(session.get_collection_ready("garden"), 0,
		"unstaffed building does not accrue harvest")
	# Staffed garden accrues up to max baskets and stops.
	session.state.set_assigned("garden", 1)
	session.advance(24.8)
	assert_eq(session.get_collection_ready("garden"), 0)
	session.advance(0.4)
	assert_eq(session.get_collection_ready("garden"), 1)
	session.advance(25.0)
	assert_eq(session.get_collection_ready("garden"), 2)
	session.advance(60.0)
	assert_eq(session.get_collection_ready("garden"), 2,
		"basket count is capped")


func test_collect_building_adds_bonus_and_respects_storage() -> void:
	var session := _make_session()
	if session == null:
		return
	session.advance(25.1)
	assert_eq(session.get_collection_ready("garden"), 1)
	var food_before: float = session.state.get_stock("food")
	var result := session.collect_building("garden")
	assert_true(bool(result.get("ok", false)))
	assert_almost_eq(session.state.get_stock("food"), food_before + 0.8, 0.0001)
	assert_eq(session.get_collection_ready("garden"), 0)
	assert_true(not bool(session.collect_building("garden").get("ok", true)),
		"nothing left to collect")

	session.advance(50.2)
	assert_eq(session.get_collection_ready("garden"), 2)
	var capacity := session.get_storage_capacity("food")
	session.state.stocks["food"] = capacity
	var full := session.collect_building("garden")
	assert_true(not bool(full.get("ok", true)), "full storage blocks collection")
	assert_eq(session.get_collection_ready("garden"), 2,
		"baskets stay ready when storage is full")
	session.state.stocks["food"] = capacity - 0.5
	var partial := session.collect_building("garden")
	assert_true(bool(partial.get("ok", false)))
	assert_almost_eq(session.state.get_stock("food"), capacity, 0.0001)
	assert_true(str(partial.get("message", "")).contains("Storage full, lost"),
		"partial collection reports lost overflow")
	assert_eq(session.get_collection_ready("garden"), 0)

	assert_true(not bool(session.collect_building("housing").get("ok", true)),
		"non-producing building has no harvest")
	assert_true(not bool(session.collect_building("nonexistent").get("ok", true)))


func test_unfuelled_workshop_does_not_accrue_baskets() -> void:
	var session := _make_session()
	if session == null:
		return
	_fund(session)
	session.state.stocks["energy"] = 0.0
	session.state.stocks["tools"] = 0.0
	session.state.stocks["construction_materials"] = 0.0
	assert_true(bool(session.build("workshop").get("ok", false)))
	assert_true(bool(session.assign_worker("workshop").get("ok", false)))
	var paused := session.get_collection_info("workshop")
	assert_true(bool(paused.get("paused", false)))
	assert_eq(str(paused.get("paused_reason", "")), "Missing inputs")
	session.advance(30.0)
	assert_eq(session.get_collection_ready("workshop"), 0,
		"stopped workshop must not accrue harvest baskets")
	assert_true(not bool(session.collect_building("workshop").get("ok", true)))
	session.state.stocks["energy"] = 100.0
	session.advance(26.0)
	assert_eq(session.get_collection_ready("workshop"), 1,
		"fuelled workshop accrues baskets")
	var result := session.collect_building("workshop")
	assert_true(bool(result.get("ok", false)))
	var collected: Dictionary = result.get("collected", {})
	assert_true(collected.has("tools") and collected.has("construction_materials"))


func test_active_state_save_roundtrip_and_migrations() -> void:
	_cleanup()
	var session := _make_session()
	if session == null:
		return
	_fund(session)
	session.state.stocks["food"] = session.get_storage_capacity("food") - 20.0
	# Fill 1 basket, keep some progress, and start a construction.
	session.advance(27.0)
	assert_eq(session.get_collection_ready("garden"), 1)
	assert_true(float(session.state.get_collection_progress("garden")) > 0.0)
	assert_true(bool(session.start_build("forestry").get("ok", false)))
	assert_true(session.save_to_file(TEST_SAVE_PATH, 1000.0))
	var restored := GameSession.new(session.data)
	assert_true(restored.load_from_file(TEST_SAVE_PATH, 1000.0))
	assert_true(restored.has_construction("forestry"))
	assert_almost_eq(
		float(restored.get_construction_info("forestry").get("remaining", 0.0)),
		10.0,
		0.5
	)
	assert_eq(restored.get_collection_ready("garden"), 1)
	assert_true(restored.state.get_collection_progress("garden") > 0.0)
	restored.advance(60.0)
	assert_eq(restored.get_level("forestry"), 1, "saved construction completes")

	var payload := SaveManager.serialize(session.state, session.data)
	var v11_payload := payload.duplicate(true)
	v11_payload["schema_version"] = 11
	v11_payload.erase("constructions")
	v11_payload.erase("collectables")
	var migrated := SaveManager.deserialize(v11_payload, session.data)
	assert_true(migrated != null, "v11 save migrates")
	if migrated != null:
		assert_true(migrated.constructions.is_empty())
		assert_true(migrated.collection_ready.is_empty())

	var missing_constructions := payload.duplicate(true)
	missing_constructions.erase("constructions")
	assert_true(SaveManager.deserialize(missing_constructions, session.data) == null,
		"v12 missing constructions rejected")
	var missing_collectables := payload.duplicate(true)
	missing_collectables.erase("collectables")
	assert_true(SaveManager.deserialize(missing_collectables, session.data) == null,
		"v12 missing collectables rejected")
	var negative_remaining := payload.duplicate(true)
	negative_remaining["constructions"]["forestry"]["remaining"] = -1.0
	assert_true(SaveManager.deserialize(negative_remaining, session.data) == null,
		"negative remaining rejected")
	var too_many_baskets := payload.duplicate(true)
	too_many_baskets["collectables"]["garden"]["ready"] = 9
	assert_true(SaveManager.deserialize(too_many_baskets, session.data) == null,
		"excessive ready baskets rejected")
	_cleanup()


func test_map_ui_starts_construction_and_collects_on_tap() -> void:
	_cleanup()
	var settings_path := "user://test_lacomuna_active_settings.cfg"
	if FileAccess.file_exists(settings_path):
		DirAccess.remove_absolute(settings_path)
	var scene: PackedScene = load("res://scenes/settlement/settlement_screen.tscn")
	var screen: Control = scene.instantiate()
	screen.set("save_path", TEST_SAVE_PATH)
	screen.set("settings_path", settings_path)
	screen.call("_ready")
	var session: GameSession = screen.get("_session")
	session.state.stocks["food"] = 100.0
	session.state.stocks["stone"] = 100.0
	# Select Forestry in the Production build bar and place it on a free plot.
	screen.call("_on_world_category_pressed", "production")
	var forestry_button: Button = screen.get("_world_build_buttons")["forestry"]
	assert_true(not forestry_button.disabled, "forestry build button enabled")
	forestry_button.emit_signal("pressed")
	assert_eq(str(screen.get("_placement_building_id")), "forestry")
	screen.call("_on_world_tile_tapped", Vector2i(4, 1))
	assert_true(session.has_construction("forestry"), "tap places construction site")
	assert_eq(str(screen.get("_placement_building_id")), "")
	assert_eq(session.get_building_at_tile(4, 1), "forestry")
	var primary_button: Button = screen.get("_world_context_primary_button")
	assert_true(primary_button.disabled and primary_button.text == "Constructing...")
	session.advance(10.2)
	screen.call("_refresh_ui")
	assert_eq(session.get_level("forestry"), 1, "placed construction completes")
	assert_true(str(screen.get("_notification_label").text).contains("Forestry built"),
		"completion feedback shown")
	var context_body: Label = screen.get("_world_context_body")
	assert_true(context_body.text.contains("Harvest paused: Needs workers"),
		"unstaffed harvest shows paused explanation instead of countdown")

	# Garden harvest can be collected by tapping its building on the map.
	session.advance(25.1)
	assert_eq(session.get_collection_ready("garden"), 1)
	var garden_tile := session.get_building_tile("garden")
	var food_before: float = session.state.get_stock("food")
	screen.call("_on_world_tile_tapped", garden_tile)
	assert_almost_eq(session.state.get_stock("food"), food_before + 0.8, 0.0001)
	assert_eq(session.get_collection_ready("garden"), 0)
	var collect_button: Button = screen.get("_world_context_collect_button")
	assert_true(not collect_button.visible, "no harvest button when empty")

	# Upgrading from the contextual panel starts a timed upgrade.
	screen.call("_on_world_tile_tapped", Vector2i(4, 1))
	primary_button.emit_signal("pressed")
	assert_true(session.has_construction("forestry"))
	assert_eq(int(session.get_construction_info("forestry").get("target_level", 0)), 2)
	session.advance(15.2)
	screen.call("_refresh_ui")
	assert_eq(session.get_level("forestry"), 2, "contextual upgrade completes")

	# Locked wild land can be unlocked from its contextual panel.
	session.state.stocks["wood"] = 100.0
	session.state.stocks["stone"] = 100.0
	screen.call("_on_world_tile_tapped", Vector2i(0, 0))
	assert_true(screen.get("_world_context_panel").visible)
	assert_true(str(screen.get("_world_context_title").text).contains("Wild land"))
	primary_button.emit_signal("pressed")
	assert_true(session.is_tile_unlocked(0, 0), "locked plot unlocked from panel")

	screen.free()
	if FileAccess.file_exists(settings_path):
		DirAccess.remove_absolute(settings_path)
	_cleanup()
