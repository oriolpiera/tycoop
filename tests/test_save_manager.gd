extends "res://tests/test_case.gd"

const DATA_PATH := "res://data/economy.json"
const TEST_SAVE_PATH := "user://test_lacomuna_save.json"


func _make_data() -> GameData:
	var data := GameData.load_from_file(DATA_PATH)
	assert_true(data != null, "economy data must load")
	return data


func _cleanup(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	if FileAccess.file_exists(path + ".tmp"):
		DirAccess.remove_absolute(path + ".tmp")
	if FileAccess.file_exists(path + ".bak"):
		DirAccess.remove_absolute(path + ".bak")


func _write_text(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		fail("could not write test file %s" % path)
		return
	file.store_string(text)
	file.close()


func _valid_payload() -> Dictionary:
	return {
		"schema_version": 2,
		"stocks": {"food": 10.0, "wood": 20.0, "stone": 30.0, "energy": 40.0},
		"buildings": {"garden": 2, "forestry": 1},
		"population": 4,
		"assignments": {"garden": 2, "forestry": 1},
		"growth_progress": 5.0,
		"simulation_remainder": 0.05,
	}


func test_save_load_round_trip() -> void:
	_cleanup(TEST_SAVE_PATH)
	var data := _make_data()
	if data == null:
		return
	var original := GameSession.new(data)
	assert_true(bool(original.build("forestry").get("ok", false)))
	assert_true(bool(original.assign_worker("forestry").get("ok", false)))
	original.advance(12.55)

	assert_true(original.save_to_file(TEST_SAVE_PATH, 1000.0), "save must succeed")
	assert_true(not FileAccess.file_exists(TEST_SAVE_PATH + ".tmp"), "temp file cleaned")

	var restored := GameSession.new(data)
	assert_true(restored.load_from_file(TEST_SAVE_PATH, 1000.0), "load must succeed")
	assert_eq(restored.get_level("garden"), original.get_level("garden"))
	assert_eq(restored.get_level("forestry"), original.get_level("forestry"))
	assert_eq(restored.get_population(), original.get_population())
	assert_eq(restored.get_assigned("garden"), original.get_assigned("garden"))
	assert_eq(restored.get_assigned("forestry"), original.get_assigned("forestry"))
	assert_almost_eq(
		restored.state.growth_progress,
		original.state.growth_progress,
		0.000001,
		"growth progress round trip"
	)
	assert_almost_eq(
		restored.state.simulation_remainder,
		original.state.simulation_remainder,
		0.000001,
		"simulation remainder round trip"
	)
	for resource_id in data.resource_ids:
		assert_almost_eq(
			restored.state.get_stock(resource_id),
			original.state.get_stock(resource_id),
			0.000001,
			"stock round trip for %s" % resource_id
		)
	_cleanup(TEST_SAVE_PATH)


func test_missing_and_corrupt_saves_are_rejected_safely() -> void:
	_cleanup(TEST_SAVE_PATH)
	var data := _make_data()
	if data == null:
		return
	var session := GameSession.new(data)
	assert_true(not session.load_from_file(TEST_SAVE_PATH), "missing save must fail")
	_write_text(TEST_SAVE_PATH, "{not valid json")
	assert_true(not session.load_from_file(TEST_SAVE_PATH), "corrupt save must fail")
	assert_eq(session.get_level("garden"), 1, "state stays initial after failed load")
	assert_eq(session.get_population(), 4, "population unchanged after failed load")
	_cleanup(TEST_SAVE_PATH)


func test_invalid_schema_version_is_rejected() -> void:
	var data := _make_data()
	if data == null:
		return
	var payload := _valid_payload()
	payload["schema_version"] = 99
	assert_true(SaveManager.deserialize(payload, data) == null, "unsupported version rejected")
	var missing_version := _valid_payload()
	missing_version.erase("schema_version")
	assert_true(SaveManager.deserialize(missing_version, data) == null, "missing version rejected")


func test_v1_save_migrates_to_v2_defaults() -> void:
	var data := _make_data()
	if data == null:
		return
	var payload := {
		"schema_version": 1,
		"stocks": {"food": 10.0, "wood": 20.0, "stone": 30.0, "energy": 40.0},
		"buildings": {"garden": 2},
	}
	var state := SaveManager.deserialize(payload, data)
	assert_true(state != null, "v1 save should migrate")
	if state == null:
		return
	assert_eq(state.get_stock("food"), 10.0, "stocks preserved")
	assert_eq(state.get_level("garden"), 2, "building level preserved")
	assert_eq(state.get_level("housing"), 1, "starting housing added for population")
	assert_eq(state.population, 4, "starting population applied")
	assert_eq(state.get_assigned("garden"), 1, "starting assignment applied")
	assert_almost_eq(state.growth_progress, 0.0, 0.000001)
	assert_almost_eq(state.simulation_remainder, 0.0, 0.000001)


func test_invalid_stock_values_are_rejected() -> void:
	var data := _make_data()
	if data == null:
		return
	var negative := _valid_payload()
	negative["stocks"]["food"] = -1.0
	assert_true(SaveManager.deserialize(negative, data) == null, "negative stock rejected")

	var non_numeric := _valid_payload()
	non_numeric["stocks"]["wood"] = "many"
	assert_true(SaveManager.deserialize(non_numeric, data) == null, "non-number rejected")

	var missing_stock := _valid_payload()
	missing_stock["stocks"].erase("energy")
	assert_true(SaveManager.deserialize(missing_stock, data) == null, "missing stock rejected")


func test_invalid_building_levels_are_rejected_or_ignored() -> void:
	var data := _make_data()
	if data == null:
		return
	var zero_level := _valid_payload()
	zero_level["buildings"] = {"garden": 0}
	assert_true(SaveManager.deserialize(zero_level, data) == null, "zero level rejected")

	var fractional := _valid_payload()
	fractional["buildings"] = {"garden": 1.5}
	assert_true(SaveManager.deserialize(fractional, data) == null, "fractional level rejected")

	var unknown := _valid_payload()
	unknown["buildings"]["future_building"] = 4
	var state := SaveManager.deserialize(unknown, data)
	assert_true(state != null, "unknown building id should be ignored safely")
	if state != null:
		assert_eq(state.get_level("garden"), 2)
		assert_eq(state.get_level("future_building"), 0)


func test_invalid_population_and_assignments_are_rejected() -> void:
	var data := _make_data()
	if data == null:
		return
	var negative_population := _valid_payload()
	negative_population["population"] = -1
	assert_true(SaveManager.deserialize(negative_population, data) == null)

	var fractional_population := _valid_payload()
	fractional_population["population"] = 2.5
	assert_true(SaveManager.deserialize(fractional_population, data) == null)

	var unbuilt_assignment := _valid_payload()
	unbuilt_assignment["assignments"] = {"quarry": 1}
	assert_true(SaveManager.deserialize(unbuilt_assignment, data) == null)

	var over_capacity := _valid_payload()
	over_capacity["assignments"] = {"garden": 3}
	assert_true(SaveManager.deserialize(over_capacity, data) == null)

	var over_workforce := _valid_payload()
	over_workforce["population"] = 1
	over_workforce["assignments"] = {"garden": 2}
	assert_true(SaveManager.deserialize(over_workforce, data) == null)

	var missing_assignments := _valid_payload()
	missing_assignments.erase("assignments")
	assert_true(SaveManager.deserialize(missing_assignments, data) == null)

	var negative_growth := _valid_payload()
	negative_growth["growth_progress"] = -0.5
	assert_true(SaveManager.deserialize(negative_growth, data) == null)

	var bad_remainder := _valid_payload()
	bad_remainder["simulation_remainder"] = 0.5
	assert_true(SaveManager.deserialize(bad_remainder, data) == null)


func test_v3_timestamp_is_validated() -> void:
	var data := _make_data()
	if data == null:
		return
	var payload := _valid_payload()
	payload["schema_version"] = 3
	payload["last_saved_unix_time"] = 1234.5
	var state := SaveManager.deserialize(payload, data)
	assert_true(state != null, "v3 payload with timestamp accepted")
	if state != null:
		assert_almost_eq(state.last_saved_unix_time, 1234.5, 0.000001)
		assert_almost_eq(state.get_stock("tools"), 0.0, 0.000001,
			"legacy save gets new resource default")
		assert_almost_eq(state.get_stock("construction_materials"), 0.0, 0.000001)

	var missing_timestamp := payload.duplicate(true)
	missing_timestamp.erase("last_saved_unix_time")
	assert_true(SaveManager.deserialize(missing_timestamp, data) == null,
		"v3 missing timestamp rejected")

	var negative_timestamp := payload.duplicate(true)
	negative_timestamp["last_saved_unix_time"] = -1.0
	assert_true(SaveManager.deserialize(negative_timestamp, data) == null,
		"v3 negative timestamp rejected")

	var text_timestamp := payload.duplicate(true)
	text_timestamp["last_saved_unix_time"] = "now"
	assert_true(SaveManager.deserialize(text_timestamp, data) == null,
		"v3 non-numeric timestamp rejected")


func test_v4_requires_all_resources_and_timestamp() -> void:
	var data := _make_data()
	if data == null:
		return
	var payload := _valid_payload()
	payload["schema_version"] = 4
	payload["last_saved_unix_time"] = 2222.0
	payload["stocks"]["tools"] = 3.0
	payload["stocks"]["construction_materials"] = 4.0
	var valid_state := SaveManager.deserialize(payload, data)
	assert_true(valid_state != null, "v4 payload with all resources accepted")
	if valid_state != null:
		assert_almost_eq(valid_state.get_stock("tools"), 3.0, 0.000001)
		assert_almost_eq(valid_state.last_saved_unix_time, 2222.0, 0.000001)

	var missing_resource := payload.duplicate(true)
	missing_resource["stocks"].erase("tools")
	assert_true(SaveManager.deserialize(missing_resource, data) == null,
		"v4 save missing a current resource rejected")

	var missing_timestamp := payload.duplicate(true)
	missing_timestamp.erase("last_saved_unix_time")
	assert_true(SaveManager.deserialize(missing_timestamp, data) == null,
		"v4 save missing timestamp rejected")


func test_backup_recovery_preserves_previous_valid_save() -> void:
	_cleanup(TEST_SAVE_PATH)
	var data := _make_data()
	if data == null:
		return
	var session := GameSession.new(data)
	session.state.stocks["food"] = 50.0
	assert_true(session.save_to_file(TEST_SAVE_PATH, 1000.0))
	session.state.stocks["food"] = 60.0
	assert_true(session.save_to_file(TEST_SAVE_PATH, 1010.0))
	assert_true(FileAccess.file_exists(TEST_SAVE_PATH + ".bak"), "backup created")

	_write_text(TEST_SAVE_PATH, "{corrupted")
	var recovered := SaveManager.load_from_file(TEST_SAVE_PATH, data)
	assert_true(recovered != null, "backup used when main save is corrupt")
	if recovered != null:
		assert_almost_eq(recovered.get_stock("food"), 50.0, 0.000001)
		assert_almost_eq(recovered.last_saved_unix_time, 1000.0, 0.000001)

	session.state.stocks["food"] = 70.0
	assert_true(session.save_to_file(TEST_SAVE_PATH, 1020.0))
	var main_state := SaveManager.load_from_file(TEST_SAVE_PATH, data)
	assert_true(main_state != null, "new main save valid")
	if main_state != null:
		assert_almost_eq(main_state.get_stock("food"), 70.0, 0.000001)
	var backup_state := SaveManager._read_state(TEST_SAVE_PATH + ".bak", data)
	assert_true(backup_state != null, "good backup not overwritten by corrupt main")
	if backup_state != null:
		assert_almost_eq(backup_state.get_stock("food"), 50.0, 0.000001)
	_cleanup(TEST_SAVE_PATH)


func test_file_load_handles_invalid_payload() -> void:
	_cleanup(TEST_SAVE_PATH)
	var data := _make_data()
	if data == null:
		return
	var payload := _valid_payload()
	payload["schema_version"] = 99
	_write_text(TEST_SAVE_PATH, JSON.stringify(payload))
	assert_true(SaveManager.load_from_file(TEST_SAVE_PATH, data) == null)
	_cleanup(TEST_SAVE_PATH)
