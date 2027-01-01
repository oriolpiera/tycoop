extends "res://tests/test_case.gd"

const DATA_PATH := "res://data/economy.json"
const TEST_SAVE_PATH := "user://test_lacomuna_ecology.json"


func _make_session() -> GameSession:
	var data := GameData.load_from_file(DATA_PATH)
	assert_true(data != null, "economy data must load")
	if data == null:
		return null
	return GameSession.new(data)


func _set_stocks(session: GameSession) -> void:
	for resource_id in session.data.resource_ids:
		session.state.stocks[resource_id] = 200.0


func _cleanup() -> void:
	for suffix in ["", ".tmp", ".bak"]:
		var path: String = TEST_SAVE_PATH + str(suffix)
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


func _metric_by_id(report: Dictionary, metric_id: String) -> Dictionary:
	for metric in report.get("metrics", []):
		if str(metric.get("id", "")) == metric_id:
			return metric
	return {}


func test_ecology_data_and_initial_report() -> void:
	var data := GameData.load_from_file(DATA_PATH)
	assert_true(data != null and data.ecology != null)
	if data == null or data.ecology == null:
		return
	assert_eq(
		data.ecology.metric_ids,
		["forest_health", "soil_health", "air_quality", "biodiversity"]
	)
	assert_true(data.ecology.building_impacts.has("forestry"))
	assert_true(data.ecology.building_impacts.has("recycling_centre"))
	var session := _make_session()
	if session == null:
		return
	var report := session.get_ecology_report()
	assert_eq(int(report.get("overall_percent", -1)), 75)
	assert_almost_eq(session.get_ecology_value("forest_health"), 0.75, 0.0001)
	assert_almost_eq(session.get_ecology_value("soil_health"), 0.75, 0.0001)
	assert_almost_eq(session.get_ecology_value("air_quality"), 0.80, 0.0001)
	assert_almost_eq(session.get_ecology_value("biodiversity"), 0.70, 0.0001)
	for metric_id in data.ecology.metric_ids:
		assert_eq(str(_metric_by_id(report, metric_id).get("status", "")), "healthy")


func test_regeneration_and_staffed_extraction_depletion_recovery() -> void:
	var session := _make_session()
	if session == null:
		return
	_set_stocks(session)
	assert_true(bool(session.build("forestry").get("ok", false)))
	assert_true(bool(session.assign_worker("forestry").get("ok", false)))
	session.advance(100.0)
	var depleted_forest := session.get_ecology_value("forest_health")
	var depleted_bio := session.get_ecology_value("biodiversity")
	assert_almost_eq(depleted_forest, 0.75 - 0.00065 * 100.0, 0.0011)
	assert_almost_eq(depleted_bio, 0.70 - 0.00018 * 100.0, 0.0011)
	var depleted_report := session.get_ecology_report()
	assert_eq(str(_metric_by_id(depleted_report, "forest_health").get("status", "")), "strained")

	assert_true(bool(session.unassign_worker("forestry").get("ok", false)))
	session.advance(100.0)
	assert_almost_eq(
		session.get_ecology_value("forest_health"),
		depleted_forest + 0.00025 * 100.0,
		0.0011,
		"unstaffed forestry allows forest regeneration"
	)
	assert_true(session.get_ecology_value("forest_health") > depleted_forest,
		"forest recovers when extraction stops")


func test_recycling_transport_and_solar_improve_ecosystem() -> void:
	var session := _make_session()
	if session == null:
		return
	_set_stocks(session)
	session.state.researched["circular_repair"] = true
	session.state.researched["renewable_grid"] = true
	assert_true(bool(session.build("recycling_centre").get("ok", false)))
	assert_true(bool(session.assign_worker("recycling_centre").get("ok", false)))
	assert_true(bool(session.build("solar_array").get("ok", false)))
	assert_true(bool(session.assign_worker("solar_array").get("ok", false)))
	assert_true(bool(session.build("community_transport").get("ok", false)))
	assert_true(bool(session.assign_worker("community_transport").get("ok", false)))
	session.state.stocks["energy"] = 50.0
	assert_almost_eq(
		float(session.get_production_rates().get("energy", 0.0)),
		0.30,
		0.0001,
		"solar array is a strong renewable energy source"
	)
	session.advance(100.0)
	assert_true(session.get_ecology_value("air_quality") > 0.80,
		"clean transport/solar/recycling improve air")
	assert_true(session.get_ecology_value("soil_health") > 0.75,
		"recycling improves soil while garden impact is small")
	assert_true(session.get_ecology_value("biodiversity") > 0.70,
		"recycling/solar/transport improve biodiversity")


func test_ecology_state_save_roundtrip_migration_validation() -> void:
	_cleanup()
	var data := GameData.load_from_file(DATA_PATH)
	if data == null:
		return
	var session := GameSession.new(data)
	_set_stocks(session)
	assert_true(bool(session.build("forestry").get("ok", false)))
	assert_true(bool(session.assign_worker("forestry").get("ok", false)))
	session.advance(50.0)
	var expected_forest := session.get_ecology_value("forest_health")
	assert_true(session.save_to_file(TEST_SAVE_PATH, 1000.0))
	var restored := GameSession.new(data)
	assert_true(restored.load_from_file(TEST_SAVE_PATH, 1000.0))
	assert_almost_eq(restored.get_ecology_value("forest_health"), expected_forest, 0.0001)
	assert_almost_eq(restored.get_ecology_value("air_quality"),
		session.get_ecology_value("air_quality"), 0.0001)

	var v8_payload := SaveManager.serialize(session.state, data)
	var v7_payload := v8_payload.duplicate(true)
	v7_payload["schema_version"] = 7
	v7_payload.erase("ecology")
	var migrated := SaveManager.deserialize(v7_payload, data)
	assert_true(migrated != null, "v7 save migrates")
	if migrated != null:
		assert_almost_eq(migrated.ecology.get("forest_health", 0.0), 0.75, 0.0001,
			"legacy save gets starting ecology defaults")

	var missing := v8_payload.duplicate(true)
	missing.erase("ecology")
	assert_true(SaveManager.deserialize(missing, data) == null,
		"v8 missing ecology rejected")
	var out_of_range := v8_payload.duplicate(true)
	out_of_range["ecology"]["forest_health"] = 1.5
	assert_true(SaveManager.deserialize(out_of_range, data) == null,
		"v8 out-of-range ecology rejected")
	var bad_type := v8_payload.duplicate(true)
	bad_type["ecology"]["air_quality"] = "clean"
	assert_true(SaveManager.deserialize(bad_type, data) == null,
		"v8 non-numeric ecology rejected")
	_cleanup()
