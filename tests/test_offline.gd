extends "res://tests/test_case.gd"

const DATA_PATH := "res://data/economy.json"
const TEST_SAVE_PATH := "user://test_lacomuna_offline.json"


func _make_data() -> GameData:
	var data := GameData.load_from_file(DATA_PATH)
	assert_true(data != null, "economy data must load")
	return data


func _make_session(data: GameData) -> GameSession:
	if data == null:
		return null
	return GameSession.new(data)


func _cleanup() -> void:
	if FileAccess.file_exists(TEST_SAVE_PATH):
		DirAccess.remove_absolute(TEST_SAVE_PATH)
	if FileAccess.file_exists(TEST_SAVE_PATH + ".tmp"):
		DirAccess.remove_absolute(TEST_SAVE_PATH + ".tmp")
	if FileAccess.file_exists(TEST_SAVE_PATH + ".bak"):
		DirAccess.remove_absolute(TEST_SAVE_PATH + ".bak")


func _write_text(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		fail("could not write test file %s" % path)
		return
	file.store_string(text)
	file.close()


func test_offline_progress_is_applied_once() -> void:
	_cleanup()
	var data := _make_data()
	var original := _make_session(data)
	if original == null:
		return
	assert_true(original.save_to_file(TEST_SAVE_PATH, 1000.0))

	var loaded := _make_session(data)
	assert_true(loaded.load_from_file(TEST_SAVE_PATH, 1060.0), "load must succeed")
	var summary := loaded.last_offline_summary
	assert_true(bool(summary.get("applied", false)), "offline progress applied")
	assert_almost_eq(float(summary.get("raw_elapsed_seconds", 0.0)), 60.0, 0.0001)
	assert_almost_eq(float(summary.get("applied_seconds", 0.0)), 60.0, 0.0001)
	assert_true(not bool(summary.get("capped", true)), "not capped")
	assert_true(not bool(summary.get("clock_moved_backwards", true)))
	assert_eq(int(summary.get("population_before", 0)), 4)
	assert_eq(int(summary.get("population_after", 0)), 4)
	var changes: Dictionary = summary.get("resource_changes", {})
	assert_almost_eq(float(changes.get("food", 0.0)), 9.6, 0.0011, "food gained offline")
	assert_almost_eq(float(changes.get("wood", 0.0)), 0.0, 0.001)
	assert_almost_eq(float(changes.get("stone", 0.0)), 0.0, 0.001)
	assert_almost_eq(loaded.state.get_stock("food"), 49.6, 0.0011)

	var reloaded := _make_session(data)
	assert_true(reloaded.load_from_file(TEST_SAVE_PATH, 1060.0))
	var second_summary := reloaded.last_offline_summary
	assert_true(not bool(second_summary.get("applied", true)),
		"same timestamp applies no offline twice")
	assert_almost_eq(float(second_summary.get("raw_elapsed_seconds", -1.0)), 0.0, 0.0001)
	assert_almost_eq(reloaded.state.get_stock("food"), 49.6, 0.0011)

	var later := _make_session(data)
	assert_true(later.load_from_file(TEST_SAVE_PATH, 1120.0))
	assert_true(bool(later.last_offline_summary.get("applied", false)))
	assert_almost_eq(float(later.last_offline_summary.get("applied_seconds", 0.0)), 60.0, 0.0001)
	assert_almost_eq(later.state.get_stock("food"), 59.2, 0.0011)
	_cleanup()


func test_offline_cap_works_and_is_configurable() -> void:
	_cleanup()
	var data := _make_data()
	if data == null:
		return
	data.offline_cap_seconds = 120.0
	var original := _make_session(data)
	assert_true(original.save_to_file(TEST_SAVE_PATH, 1000.0))

	var capped := _make_session(data)
	assert_true(capped.load_from_file(TEST_SAVE_PATH, 1600.0))
	var summary := capped.last_offline_summary
	assert_true(bool(summary.get("applied", false)))
	assert_almost_eq(float(summary.get("raw_elapsed_seconds", 0.0)), 600.0, 0.0001)
	assert_almost_eq(float(summary.get("applied_seconds", 0.0)), 120.0, 0.0001)
	assert_almost_eq(float(summary.get("cap_seconds", 0.0)), 120.0, 0.0001)
	assert_true(bool(summary.get("capped", false)), "capped flag set")
	assert_almost_eq(capped.state.get_stock("food"), 59.2, 0.0011,
		"only cap duration applied")
	_cleanup()


func test_offline_cap_boundary_exact_is_not_capped() -> void:
	_cleanup()
	var data := _make_data()
	if data == null:
		return
	data.offline_cap_seconds = 120.0
	var original := _make_session(data)
	assert_true(original.save_to_file(TEST_SAVE_PATH, 2000.0))
	var boundary := _make_session(data)
	assert_true(boundary.load_from_file(TEST_SAVE_PATH, 2120.0))
	var summary := boundary.last_offline_summary
	assert_true(bool(summary.get("applied", false)))
	assert_almost_eq(float(summary.get("applied_seconds", 0.0)), 120.0, 0.0001)
	assert_true(not bool(summary.get("capped", true)),
		"elapsed equal to cap is not flagged as capped")
	_cleanup()


func test_offline_growth_and_population_summary() -> void:
	_cleanup()
	var data := _make_data()
	if data == null:
		return
	var original := _make_session(data)
	original.state.stocks["wood"] = 1000.0
	original.state.stocks["stone"] = 1000.0
	assert_true(bool(original.upgrade("housing").get("ok", false)))
	assert_eq(original.get_housing_capacity(), 8)
	assert_true(original.save_to_file(TEST_SAVE_PATH, 5000.0))

	var loaded := _make_session(data)
	assert_true(loaded.load_from_file(TEST_SAVE_PATH, 5100.0))
	var summary := loaded.last_offline_summary
	assert_true(bool(summary.get("applied", false)))
	assert_almost_eq(float(summary.get("applied_seconds", 0.0)), 100.0, 0.0001)
	assert_eq(int(summary.get("population_before", 0)), 4)
	assert_eq(int(summary.get("population_after", 0)), 8, "growth capped by housing")
	assert_eq(int(summary.get("population_gained", 0)), 4)
	assert_true(float(summary.get("resource_changes", {}).get("food", 0.0)) > 0.0,
		"food gained while growing")

	var again := _make_session(data)
	assert_true(again.load_from_file(TEST_SAVE_PATH, 5100.0))
	assert_true(not bool(again.last_offline_summary.get("applied", true)),
		"offline growth not applied twice")
	assert_eq(again.get_population(), 8)
	_cleanup()


func test_clock_moved_backwards_and_zero_elapsed() -> void:
	_cleanup()
	var data := _make_data()
	var original := _make_session(data)
	if original == null:
		return
	assert_true(original.save_to_file(TEST_SAVE_PATH, 2000.0))

	var backwards := _make_session(data)
	assert_true(backwards.load_from_file(TEST_SAVE_PATH, 1500.0))
	var summary := backwards.last_offline_summary
	assert_true(not bool(summary.get("applied", true)),
		"negative elapsed applies nothing")
	assert_true(bool(summary.get("clock_moved_backwards", false)),
		"clock backwards flagged")
	assert_almost_eq(float(summary.get("raw_elapsed_seconds", 0.0)), -500.0, 0.0001)
	assert_almost_eq(float(summary.get("applied_seconds", 1.0)), 0.0, 0.0001)
	assert_almost_eq(backwards.state.get_stock("food"), 40.0, 0.0001)

	var zero := _make_session(data)
	assert_true(zero.load_from_file(TEST_SAVE_PATH, 1500.0))
	var zero_summary := zero.last_offline_summary
	assert_true(not bool(zero_summary.get("applied", true)), "zero elapsed applies nothing")
	assert_true(not bool(zero_summary.get("clock_moved_backwards", true)))
	assert_almost_eq(float(zero_summary.get("raw_elapsed_seconds", -1.0)), 0.0, 0.0001)

	var forward := _make_session(data)
	assert_true(forward.load_from_file(TEST_SAVE_PATH, 1560.0))
	assert_true(bool(forward.last_offline_summary.get("applied", false)),
		"timestamp was reset to current time after clock rollback")
	assert_almost_eq(float(forward.last_offline_summary.get("applied_seconds", 0.0)), 60.0, 0.0001)
	_cleanup()


func test_old_save_without_timestamp_gets_no_bogus_offline() -> void:
	_cleanup()
	var data := _make_data()
	if data == null:
		return
	var payload := {
		"schema_version": 2,
		"stocks": {"food": 10.0, "wood": 20.0, "stone": 30.0, "energy": 40.0},
		"buildings": {"garden": 2, "housing": 1},
		"population": 4,
		"assignments": {"garden": 1},
		"growth_progress": 0.0,
		"simulation_remainder": 0.0,
	}
	_write_text(TEST_SAVE_PATH, JSON.stringify(payload))

	var migrated := _make_session(data)
	assert_true(migrated.load_from_file(TEST_SAVE_PATH, 5000.0))
	assert_true(migrated.last_offline_summary.is_empty(),
		"old save without timestamp gets no offline progress")
	assert_almost_eq(migrated.state.get_stock("food"), 10.0, 0.0001)
	assert_almost_eq(migrated.state.last_saved_unix_time, 5000.0, 0.0001)

	var next := _make_session(data)
	assert_true(next.load_from_file(TEST_SAVE_PATH, 5060.0))
	assert_true(bool(next.last_offline_summary.get("applied", false)))
	assert_almost_eq(float(next.last_offline_summary.get("applied_seconds", 0.0)), 60.0, 0.0001)
	assert_almost_eq(next.state.get_stock("food"), 19.6, 0.0011)
	_cleanup()


func test_resume_offline_application_once() -> void:
	var data := _make_data()
	var session := _make_session(data)
	if session == null:
		return
	session.state.last_saved_unix_time = 3000.0
	var resumed := session.apply_offline_progress(3060.0)
	assert_true(bool(resumed.get("applied", false)))
	assert_almost_eq(float(resumed.get("applied_seconds", 0.0)), 60.0, 0.0001)
	assert_almost_eq(session.state.get_stock("food"), 49.6, 0.0011)
	var repeated := session.apply_offline_progress(3060.0)
	assert_true(not bool(repeated.get("applied", true)),
		"resume progress not applied twice at same timestamp")
	assert_almost_eq(session.state.get_stock("food"), 49.6, 0.0011)


func test_non_finite_elapsed_is_safe() -> void:
	var data := _make_data()
	var session := _make_session(data)
	if session == null:
		return
	var summary := EconomySimulator.apply_offline_progress(data, session.state, NAN)
	assert_true(not bool(summary.get("applied", true)))
	assert_almost_eq(session.state.get_stock("food"), 40.0, 0.0001)
