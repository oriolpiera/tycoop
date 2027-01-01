extends "res://tests/test_case.gd"

const DATA_PATH := "res://data/economy.json"
const TEST_SAVE_PATH := "user://test_lacomuna_services.json"


func _make_session() -> GameSession:
	var data := GameData.load_from_file(DATA_PATH)
	assert_true(data != null, "economy data must load")
	if data == null:
		return null
	return GameSession.new(data)


func _set_service_stocks(session: GameSession) -> void:
	for resource_id in session.data.resource_ids:
		session.state.stocks[resource_id] = 200.0


func _cleanup() -> void:
	for suffix in ["", ".tmp", ".bak"]:
		var path: String = TEST_SAVE_PATH + str(suffix)
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


func _service_by_id(report: Dictionary, service_id: String) -> Dictionary:
	for service in report.get("services", []):
		if str(service.get("id", "")) == service_id:
			return service
	return {}


func test_service_data_and_building_definitions() -> void:
	var data := GameData.load_from_file(DATA_PATH)
	assert_true(data != null)
	if data == null:
		return
	assert_true(data.services != null, "service data loaded")
	if data.services == null:
		return
	assert_eq(
		data.services.service_ids,
		["healthcare", "education", "culture", "mobility"],
		"service order"
	)
	assert_eq(data.buildings["learning_centre"].service_type, "education")
	assert_eq(data.buildings["learning_centre"].service_capacity_per_level, 6.0)
	assert_eq(data.buildings["library"].service_type, "education")
	assert_eq(data.buildings["library"].service_capacity_per_level, 10.0)
	assert_eq(data.buildings["clinic"].service_type, "healthcare")
	assert_eq(data.buildings["clinic"].service_capacity_per_level, 6.0)
	assert_eq(data.buildings["community_centre"].service_type, "culture")
	assert_eq(data.buildings["community_transport"].service_type, "mobility")


func test_initial_services_unmet_and_quality_of_life_dimensions() -> void:
	var session := _make_session()
	if session == null:
		return
	var report := session.get_service_report()
	var services: Array = report.get("services", [])
	assert_eq(services.size(), 4, "four service needs")
	for service in services:
		assert_eq(str(service.get("percent", -1)), "0")
		assert_eq(str(service.get("status", "")), "unmet")
	var quality := session.get_quality_of_life_report()
	var dimensions: Array = quality.get("dimensions", [])
	assert_eq(dimensions.size(), 7, "food/housing + four services + time autonomy dimensions")
	assert_eq(str(dimensions[0].get("id", "")), "food")
	assert_eq(str(dimensions[1].get("id", "")), "housing")
	assert_eq(str(dimensions[2].get("id", "")), "healthcare")
	assert_eq(str(dimensions[5].get("id", "")), "mobility")
	assert_eq(str(dimensions[6].get("id", "")), "time_autonomy")
	assert_eq(int(dimensions[6].get("percent", -1)), 25)
	var wellbeing := session.get_wellbeing_report()
	assert_eq((wellbeing.get("service_needs", []) as Array).size(), 4)


func test_clinic_coverage_staffing_costs_and_population_scaling() -> void:
	var session := _make_session()
	if session == null:
		return
	_set_service_stocks(session)
	var wood_before := session.state.get_stock("wood")
	var tools_before := session.state.get_stock("tools")
	assert_true(bool(session.build("clinic").get("ok", false)))
	assert_almost_eq(session.state.get_stock("wood"), wood_before - 45.0, 0.0001)
	assert_almost_eq(session.state.get_stock("tools"), tools_before - 6.0, 0.0001)
	var unstaffed := _service_by_id(session.get_service_report(), "healthcare")
	assert_eq(str(unstaffed.get("status", "")), "unmet", "unstaffed clinic gives no care")
	assert_true(bool(session.assign_worker("clinic").get("ok", false)))
	var staffed := _service_by_id(session.get_service_report(), "healthcare")
	assert_eq(str(staffed.get("status", "")), "covered")
	assert_eq(int(staffed.get("percent", 0)), 100)

	session.state.population = 8
	var partial := _service_by_id(session.get_service_report(), "healthcare")
	# Capacity 6 / population 8 = 75%.
	assert_eq(int(partial.get("percent", 0)), 75)
	assert_eq(str(partial.get("status", "")), "partial")

	session.state.stocks["wood"] = 200.0
	session.state.stocks["stone"] = 200.0
	session.state.stocks["tools"] = 100.0
	session.state.stocks["construction_materials"] = 100.0
	assert_true(bool(session.upgrade("clinic").get("ok", false)))
	assert_almost_eq(session.get_service_coverage("healthcare"), 0.75, 0.0001,
		"level 2 needs a second worker for full capacity")
	assert_true(bool(session.assign_worker("clinic").get("ok", false)))
	assert_almost_eq(session.get_service_coverage("healthcare"), 1.0, 0.0001)

	while session.get_assigned("clinic") > 0:
		assert_true(bool(session.unassign_worker("clinic").get("ok", false)))
	assert_almost_eq(session.get_service_coverage("healthcare"), 0.0, 0.0001)
	assert_eq(
		str(_service_by_id(session.get_service_report(), "healthcare").get("status", "")),
		"unmet"
	)


func test_education_culture_and_mobility_services() -> void:
	var session := _make_session()
	if session == null:
		return
	_set_service_stocks(session)
	assert_true(bool(session.build("learning_centre").get("ok", false)))
	assert_true(bool(session.assign_worker("learning_centre").get("ok", false)))
	assert_eq(session.get_service_coverage("education"), 1.0)
	assert_almost_eq(session.get_service_coverage("education"), 1.0, 0.0001)

	assert_true(bool(session.build("community_centre").get("ok", false)))
	assert_true(bool(session.assign_worker("community_centre").get("ok", false)))
	assert_almost_eq(session.get_service_coverage("culture"), 1.0, 0.0001)

	assert_true(bool(session.build("community_transport").get("ok", false)))
	assert_true(bool(session.assign_worker("community_transport").get("ok", false)))
	assert_almost_eq(session.get_service_coverage("mobility"), 1.0, 0.0001)

	# Upgrading education capacity via library after research increases capacity.
	session.state.population = 20
	session.state.stocks["knowledge"] = 100.0
	assert_true(bool(session.research_technology("public_education").get("ok", false)))
	assert_true(bool(session.build("library").get("ok", false)))
	assert_true(bool(session.assign_worker("library").get("ok", false)))
	var quality := session.get_quality_of_life_report()
	var healthcare := {}
	var culture := {}
	var mobility := {}
	for dimension in quality.get("dimensions", []):
		match str(dimension.get("id", "")):
			"healthcare":
				healthcare = dimension
			"culture":
				culture = dimension
			"mobility":
				mobility = dimension
	assert_eq(int(healthcare.get("percent", -1)), 0, "no clinic yet")
	assert_eq(str(culture.get("status", "")), "partial", "culture 6/20")
	assert_eq(str(mobility.get("status", "")), "partial", "mobility 8/20")


func test_service_state_persists_via_building_levels_and_assignments() -> void:
	_cleanup()
	var data := GameData.load_from_file(DATA_PATH)
	if data == null:
		return
	var session := GameSession.new(data)
	_set_service_stocks(session)
	assert_true(bool(session.build("clinic").get("ok", false)))
	assert_true(bool(session.assign_worker("clinic").get("ok", false)))
	assert_true(session.save_to_file(TEST_SAVE_PATH, 1000.0))
	var restored := GameSession.new(data)
	assert_true(restored.load_from_file(TEST_SAVE_PATH, 1000.0))
	assert_almost_eq(restored.get_service_coverage("healthcare"), 1.0, 0.0001)
	assert_eq(
		str(_service_by_id(restored.get_service_report(), "healthcare").get("status", "")),
		"covered"
	)
	_cleanup()
