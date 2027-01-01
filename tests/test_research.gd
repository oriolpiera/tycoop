extends "res://tests/test_case.gd"

const DATA_PATH := "res://data/economy.json"
const TEST_SAVE_PATH := "user://test_lacomuna_research.json"


func _make_data() -> GameData:
	var data := GameData.load_from_file(DATA_PATH)
	assert_true(data != null, "economy data must load")
	return data


func _make_session() -> GameSession:
	var data := _make_data()
	if data == null:
		return null
	return GameSession.new(data)


func _set_research_stocks(session: GameSession) -> void:
	session.state.stocks["knowledge"] = 180.0
	session.state.stocks["tools"] = 20.0
	session.state.stocks["construction_materials"] = 20.0
	session.state.stocks["wood"] = 200.0
	session.state.stocks["stone"] = 200.0
	session.state.stocks["energy"] = 100.0
	session.state.stocks["food"] = 100.0


func _cleanup() -> void:
	for suffix in ["", ".tmp", ".bak"]:
		var path: String = TEST_SAVE_PATH + str(suffix)
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


func test_research_data_loads_and_building_locks() -> void:
	var data := _make_data()
	if data == null:
		return
	assert_true(data.research != null, "research data present")
	if data.research == null:
		return
	assert_eq(
		data.research.category_ids,
		["food_systems", "education", "organization", "automation", "ecology"],
		"research categories"
	)
	assert_eq(
		data.research.technology_ids,
		[
			"crop_rotation",
			"season_extension",
			"public_education",
			"shared_learning",
			"participatory_planning",
			"advanced_machinery",
			"automation",
			"circular_repair",
			"renewable_grid",
		],
		"research technologies"
	)
	assert_eq(data.buildings["learning_centre"].required_technology, "")
	assert_eq(data.buildings["library"].required_technology, "public_education")
	assert_eq(data.buildings["greenhouse"].required_technology, "season_extension")
	assert_eq(data.buildings["automated_workshop"].required_technology, "automation")
	assert_eq(data.buildings["recycling_centre"].required_technology, "circular_repair")
	assert_eq(data.buildings["solar_array"].required_technology, "renewable_grid")

	var session := _make_session()
	if session == null:
		return
	assert_true(session.is_building_unlocked("learning_centre"), "learning centre unlocked")
	assert_true(not session.is_building_unlocked("library"), "library locked initially")
	assert_true(not session.is_building_unlocked("greenhouse"), "greenhouse locked initially")
	assert_eq(session.get_required_technology_name("library"), "Public education")
	_set_research_stocks(session)
	var locked := session.build("library")
	assert_true(not bool(locked.get("ok", true)), "locked building cannot be built")
	assert_true(str(locked.get("message", "")).contains("Public education"),
		"lock message names technology")
	assert_eq(session.get_level("library"), 0)


func test_learning_centre_produces_knowledge() -> void:
	var session := _make_session()
	if session == null:
		return
	_set_research_stocks(session)
	assert_true(bool(session.build("learning_centre").get("ok", false)))
	assert_true(bool(session.assign_worker("learning_centre").get("ok", false)))
	session.state.stocks["knowledge"] = 0.0
	assert_almost_eq(float(session.get_production_rates().get("knowledge", 0.0)),
		0.06, 0.000001)
	session.advance(10.0)
	assert_almost_eq(session.state.get_stock("knowledge"), 0.6, 0.0011)
	assert_almost_eq(session.get_storage_capacity("knowledge"), 200.0, 0.0001)


func test_research_prerequisites_costs_and_greenhouse_unlock() -> void:
	var session := _make_session()
	if session == null:
		return
	var no_hall_or_prereq := session.research_technology("season_extension")
	assert_true(not bool(no_hall_or_prereq.get("ok", true)),
		"prerequisite missing must fail")
	assert_true(str(no_hall_or_prereq.get("message", "")).contains("Crop rotation"))

	var poor := session.research_technology("crop_rotation")
	assert_true(not bool(poor.get("ok", true)), "missing knowledge must fail")
	assert_almost_eq(session.state.get_stock("knowledge"), 0.0, 0.0001)
	assert_true(not session.is_technology_researched("crop_rotation"))

	_set_research_stocks(session)
	var knowledge_before := session.state.get_stock("knowledge")
	var crop_result := session.research_technology("crop_rotation")
	assert_true(bool(crop_result.get("ok", false)), "crop rotation researched")
	assert_almost_eq(session.state.get_stock("knowledge"), knowledge_before - 25.0, 0.0001)
	assert_true(session.is_technology_researched("crop_rotation"))
	var food_before := float(session.get_consumption_rates().get("food", 0.0))
	assert_almost_eq(food_before, 0.04 * 0.95, 0.000001,
		"crop rotation reduces food demand")
	assert_true(not bool(session.research_technology("crop_rotation").get("ok", true)),
		"already researched rejected")

	var tools_before := session.state.get_stock("tools")
	var mats_before := session.state.get_stock("construction_materials")
	var season_result := session.research_technology("season_extension")
	assert_true(bool(season_result.get("ok", false)), "season extension researched")
	assert_almost_eq(session.state.get_stock("knowledge"), 155.0 - 60.0, 0.0001)
	assert_almost_eq(session.state.get_stock("tools"), tools_before - 4.0, 0.0001)
	assert_almost_eq(
		session.state.get_stock("construction_materials"),
		mats_before - 8.0,
		0.0001
	)
	assert_true(session.is_building_unlocked("greenhouse"), "greenhouse unlocked")
	assert_true(bool(session.build("greenhouse").get("ok", false)))
	assert_true(bool(session.assign_worker("greenhouse").get("ok", false)))
	var greenhouse_rates := session.get_building_rates("greenhouse")
	assert_almost_eq(
		float(greenhouse_rates.get("outputs", {}).get("food", 0.0)),
		0.35,
		0.0001
	)
	assert_almost_eq(
		float(greenhouse_rates.get("inputs", {}).get("energy", 0.0)),
		0.04,
		0.0001
	)
	assert_eq(str(session.get_building_status("greenhouse").get("state", "")), "producing")


func test_public_education_unlocks_library_and_modifier() -> void:
	var session := _make_session()
	if session == null:
		return
	_set_research_stocks(session)
	assert_true(bool(session.build("assembly_hall").get("ok", false)))
	var result := session.research_technology("public_education")
	assert_true(bool(result.get("ok", false)), "public education researched")
	assert_true(session.is_building_unlocked("library"))
	var modifiers := session.get_active_modifiers()
	assert_almost_eq(float(modifiers.get("coordination_bonus", 0.0)), 0.05, 0.0001)
	var report := session.get_governance_report()
	assert_eq(int(report.get("coordination_percent", -1)), 50)

	assert_true(bool(session.build("library").get("ok", false)))
	assert_true(bool(session.assign_worker("library").get("ok", false)))
	assert_almost_eq(float(session.get_production_rates().get("knowledge", 0.0)),
		0.11, 0.000001)
	session.advance(10.0)
	# Knowledge stock was 140 after public education cost + 10s * 0.11 library output.
	assert_almost_eq(session.state.get_stock("knowledge"), 141.1, 0.0011)


func test_research_tree_has_no_dead_ends_and_valid_references() -> void:
	var data := _make_data()
	if data == null or data.research == null:
		return
	var research := data.research
	for technology_id in research.technology_ids:
		var technology: Dictionary = research.technologies[technology_id]
		assert_true(research.categories.has(technology.get("category", "")),
			"technology category exists")
		for resource_id in technology.get("cost", {}):
			assert_true(data.resources.has(resource_id), "tech cost resource exists")
		for building_id in technology.get("unlock_buildings", []):
			assert_true(data.buildings.has(building_id), "unlocked building exists")
			assert_eq(
				data.buildings[building_id].required_technology,
				technology_id,
				"building points back to unlocking technology"
			)
	# Simulate reachability from empty research state.
	var session := _make_session()
	if session == null:
		return
	_set_research_stocks(session)
	var researched_count := 0
	var progressed := true
	while progressed:
		progressed = false
		for technology_id in research.technology_ids:
			if session.is_technology_researched(technology_id):
				continue
			if ResearchSimulator.get_missing_prerequisites(
				data,
				session.state,
				technology_id
			).is_empty():
				var result := session.research_technology(technology_id)
				assert_true(bool(result.get("ok", false)),
					"reachable technology can be researched: %s" % technology_id)
				if bool(result.get("ok", false)):
					researched_count += 1
					progressed = true
				# Top up resources so reachability is not blocked by test stock.
				_set_research_stocks(session)
	assert_eq(researched_count, research.technology_ids.size(),
		"every technology is reachable from the start")
	for building_id in data.building_ids:
		var building: BuildingDefinition = data.buildings[building_id]
		if not building.required_technology.is_empty():
			assert_true(research.technologies.has(building.required_technology),
				"building required technology exists")


func test_first_research_reachable_from_initial_economy() -> void:
	var session := _make_session()
	if session == null:
		return
	# Starting economy only: build a stone source and forestry to afford a
	# learning centre, staff everything, produce knowledge, then research.
	assert_true(bool(session.build("quarry").get("ok", false)), "quarry built")
	assert_true(bool(session.build("forestry").get("ok", false)), "forestry built")
	assert_true(bool(session.assign_worker("quarry").get("ok", false)))
	assert_true(bool(session.assign_worker("forestry").get("ok", false)))

	var setup_seconds := 0
	while (session.state.get_stock("wood") < 30.0 \
			or session.state.get_stock("stone") < 20.0) \
			and setup_seconds < 300:
		session.advance(1.0)
		setup_seconds += 1
	assert_true(setup_seconds < 300, "resources gathered in reasonable time")
	assert_true(bool(session.build("learning_centre").get("ok", false)),
		"learning centre built from gathered resources")
	assert_true(bool(session.assign_worker("learning_centre").get("ok", false)),
		"learning centre staffed")
	assert_almost_eq(float(session.get_production_rates().get("knowledge", 0.0)),
		0.06, 0.000001)

	var knowledge_seconds := 0
	while session.state.get_stock("knowledge") < 25.0 and knowledge_seconds < 1000:
		session.advance(1.0)
		knowledge_seconds += 1
	assert_true(knowledge_seconds < 1000, "first research stock reached in reasonable time")
	var result := session.research_technology("crop_rotation")
	assert_true(bool(result.get("ok", false)),
		"first research reachable from initial economy: %s" % str(result.get("message", "")))
	assert_true(session.is_technology_researched("crop_rotation"))


func test_research_state_save_round_trip_migration_and_validation() -> void:
	_cleanup()
	var data := _make_data()
	if data == null:
		return
	var session := GameSession.new(data)
	_set_research_stocks(session)
	assert_true(bool(session.research_technology("public_education").get("ok", false)))
	assert_true(bool(session.research_technology("crop_rotation").get("ok", false)))
	assert_true(session.save_to_file(TEST_SAVE_PATH, 1000.0))

	var restored := GameSession.new(data)
	assert_true(restored.load_from_file(TEST_SAVE_PATH, 1000.0))
	assert_true(restored.is_technology_researched("public_education"))
	assert_true(restored.is_technology_researched("crop_rotation"))
	assert_true(restored.is_building_unlocked("library"))
	assert_almost_eq(
		float(restored.get_active_modifiers().get("food_consumption_multiplier", 0.0)),
		0.95,
		0.0001
	)

	var v7_payload := SaveManager.serialize(session.state, data)
	var v6_payload := v7_payload.duplicate(true)
	v6_payload["schema_version"] = 6
	v6_payload.erase("researched")
	v6_payload["stocks"].erase("knowledge")
	assert_true(not v6_payload["stocks"].has("knowledge"),
		"v6 fixture has no knowledge stock")
	var migrated := SaveManager.deserialize(v6_payload, data)
	assert_true(migrated != null, "v6 save migrates")
	if migrated != null:
		assert_true(migrated.researched.is_empty(),
			"v6 migration starts with no researched techs")
		assert_almost_eq(migrated.get_stock("knowledge"), 0.0, 0.0001,
			"missing knowledge stock defaults to zero")
		assert_almost_eq(
			migrated.get_stock("wood"),
			session.state.get_stock("wood"),
			0.0001,
			"legacy stocks preserved during migration"
		)
		assert_almost_eq(
			migrated.get_stock("food"),
			session.state.get_stock("food"),
			0.0001,
			"legacy food stock preserved during migration"
		)

	var bad_value := v7_payload.duplicate(true)
	bad_value["researched"] = {"crop_rotation": "yes"}
	assert_true(SaveManager.deserialize(bad_value, data) == null,
		"non-boolean researched value rejected")
	var bad_type := v7_payload.duplicate(true)
	bad_type["researched"] = []
	assert_true(SaveManager.deserialize(bad_type, data) == null,
		"non-dictionary researched state rejected")
	var unknown_tech := v7_payload.duplicate(true)
	unknown_tech["researched"] = {"future_technology": true}
	var unknown_state := SaveManager.deserialize(unknown_tech, data)
	assert_true(unknown_state != null, "unknown technology id ignored safely")
	if unknown_state != null:
		assert_true(unknown_state.researched.is_empty())
	_cleanup()
