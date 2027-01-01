extends "res://tests/test_case.gd"

const DATA_PATH := "res://data/economy.json"
const TEST_SAVE_PATH := "user://test_lacomuna_automation.json"


func _make_session() -> GameSession:
	var data := GameData.load_from_file(DATA_PATH)
	assert_true(data != null, "economy data must load")
	if data == null:
		return null
	return GameSession.new(data)


func _set_stocks(session: GameSession) -> void:
	session.state.stocks["food"] = 150.0
	session.state.stocks["wood"] = 250.0
	session.state.stocks["stone"] = 250.0
	session.state.stocks["energy"] = 150.0
	session.state.stocks["tools"] = 90.0
	session.state.stocks["construction_materials"] = 90.0
	session.state.stocks["knowledge"] = 350.0


func _cleanup() -> void:
	for suffix in ["", ".tmp", ".bak"]:
		var path: String = TEST_SAVE_PATH + str(suffix)
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


func _set_assembly(session: GameSession) -> void:
	_set_stocks(session)
	assert_true(bool(session.build("assembly_hall").get("ok", false)))


func test_automation_tech_unlocks_workshop_without_workers() -> void:
	var session := _make_session()
	if session == null:
		return
	_set_stocks(session)
	assert_true(not bool(session.build("automated_workshop").get("ok", true)),
		"automated workshop locked before research")
	assert_true(str(session.build("automated_workshop").get("message", "")).contains("Automation"))
	assert_true(bool(session.research_technology("public_education").get("ok", false)))
	assert_true(bool(session.research_technology("advanced_machinery").get("ok", false)))
	assert_true(bool(session.research_technology("automation").get("ok", false)))
	assert_true(session.is_building_unlocked("automated_workshop"))
	assert_true(bool(session.build("automated_workshop").get("ok", false)))
	assert_eq(session.get_worker_capacity("automated_workshop"), 0,
		"automated workshop needs no worker slots")
	assert_true(not bool(session.assign_worker("automated_workshop").get("ok", true)),
		"cannot assign workers to automated workshop")
	var rates := session.get_building_rates("automated_workshop")
	assert_almost_eq(
		float(rates.get("outputs", {}).get("tools", 0.0)),
		0.04 * 1.04,
		0.0001
	)
	assert_almost_eq(
		float(rates.get("outputs", {}).get("construction_materials", 0.0)),
		0.05 * 1.04,
		0.0001
	)
	assert_almost_eq(float(rates.get("inputs", {}).get("energy", 0.0)), 0.08, 0.0001)
	assert_eq(str(session.get_building_status("automated_workshop").get("state", "")),
		"producing")
	var energy_before := session.state.get_stock("energy")
	var tools_before := session.state.get_stock("tools")
	var mats_before := session.state.get_stock("construction_materials")
	session.advance(10.0)
	assert_almost_eq(session.state.get_stock("energy"), energy_before - 0.8, 0.0011)
	assert_almost_eq(session.state.get_stock("tools"), tools_before + 0.416, 0.0011)
	assert_almost_eq(
		session.state.get_stock("construction_materials"),
		mats_before + 0.52,
		0.0011
	)
	assert_eq(session.get_assigned("automated_workshop"), 0, "automation needs no labour")


func test_automation_frees_a_worker_while_keeping_output() -> void:
	var session := _make_session()
	if session == null:
		return
	_set_stocks(session)
	assert_true(bool(session.build("workshop").get("ok", false)))
	assert_true(bool(session.assign_worker("workshop").get("ok", false)))
	assert_eq(session.get_assigned_workers(), 2, "garden + workshop staffed")
	assert_true(bool(session.research_technology("public_education").get("ok", false)))
	assert_true(bool(session.research_technology("advanced_machinery").get("ok", false)))
	assert_true(bool(session.research_technology("automation").get("ok", false)))
	assert_true(bool(session.build("automated_workshop").get("ok", false)))
	assert_true(bool(session.unassign_worker("workshop").get("ok", false)))
	assert_eq(session.get_assigned_workers(), 1, "only garden worker remains assigned")
	var production := session.get_production_rates()
	assert_almost_eq(float(production.get("tools", 0.0)), 0.04 * 1.04, 0.0001)
	assert_almost_eq(
		float(production.get("construction_materials", 0.0)),
		0.05 * 1.04,
		0.0001
	)


func test_work_time_policy_options_tradeoffs() -> void:
	var session := _make_session()
	if session == null:
		return
	_set_assembly(session)
	# Standard workday baseline.
	var quality := session.get_quality_of_life_report()
	assert_eq(int(quality.get("time_autonomy", 0.0) * 100.0), 25)
	var production_mult := float(session.get_active_modifiers().get("production_multiplier", 0.0))
	assert_almost_eq(production_mult, 1.0, 0.0001)

	# More production boosts output but reduces time autonomy/participation.
	assert_true(bool(session.set_policy_option("work_time", "more_production")
		.get("ok", false)))
	var mods_prod := session.get_active_modifiers()
	assert_almost_eq(float(mods_prod.get("production_multiplier", 0.0)), 1.10, 0.0001)
	assert_almost_eq(float(mods_prod.get("leisure_bonus", 0.0)), -0.10, 0.0001)
	assert_almost_eq(float(mods_prod.get("participation_bonus", 0.0)), -0.05, 0.0001)
	assert_almost_eq(float(session.get_production_rates().get("food", 0.0)), 0.22, 0.000001)
	quality = session.get_quality_of_life_report()
	assert_eq(int(quality.get("time_autonomy", 0.0) * 100.0), 15)
	assert_eq(int(session.get_governance_report().get("participation_percent", -1)), 35)

	# More leisure lowers production but raises time autonomy and participation.
	assert_true(bool(session.set_policy_option("work_time", "more_leisure").get("ok", false)))
	var mods_leisure := session.get_active_modifiers()
	assert_almost_eq(float(mods_leisure.get("production_multiplier", 0.0)), 0.90, 0.0001)
	assert_almost_eq(float(mods_leisure.get("leisure_bonus", 0.0)), 0.30, 0.0001)
	assert_almost_eq(float(session.get_production_rates().get("food", 0.0)), 0.18, 0.000001)
	quality = session.get_quality_of_life_report()
	assert_eq(int(quality.get("time_autonomy", 0.0) * 100.0), 55)
	assert_eq(int(session.get_governance_report().get("participation_percent", -1)), 45)

	# Care and community increases service capacity.
	assert_true(bool(session.set_policy_option("work_time", "care_and_community")
		.get("ok", false)))
	var mods_care := session.get_active_modifiers()
	assert_almost_eq(float(mods_care.get("production_multiplier", 0.0)), 0.93, 0.0001)
	assert_almost_eq(
		float(mods_care.get("service_capacity_multiplier", 0.0)),
		1.20,
		0.0001
	)
	session.state.population = 8
	assert_true(bool(session.build("clinic").get("ok", false)))
	assert_true(bool(session.assign_worker("clinic").get("ok", false)))
	var clinic = null
	for service in session.get_service_report().get("services", []):
		if str(service.get("id", "")) == "healthcare":
			clinic = service
	assert_true(clinic != null)
	if clinic != null:
		# Base capacity 6/8 = 75%, boosted by 1.20 -> 7.2/8 = 90%.
		assert_eq(int(clinic.get("percent", -1)), 90)

	# Culture and learning combines small service/leisure gains.
	assert_true(bool(session.set_policy_option("work_time", "culture_and_learning")
		.get("ok", false)))
	var mods_culture := session.get_active_modifiers()
	assert_almost_eq(float(mods_culture.get("production_multiplier", 0.0)), 0.95, 0.0001)
	assert_almost_eq(
		float(mods_culture.get("service_capacity_multiplier", 0.0)),
		1.10,
		0.0001
	)
	assert_almost_eq(float(mods_culture.get("leisure_bonus", 0.0)), 0.15, 0.0001)
	quality = session.get_quality_of_life_report()
	assert_eq(int(quality.get("time_autonomy", 0.0) * 100.0), 40)


func test_work_time_and_automation_persist() -> void:
	_cleanup()
	var data := GameData.load_from_file(DATA_PATH)
	if data == null:
		return
	var session := GameSession.new(data)
	_set_assembly(session)
	assert_true(bool(session.research_technology("public_education").get("ok", false)))
	assert_true(bool(session.research_technology("advanced_machinery").get("ok", false)))
	assert_true(bool(session.research_technology("automation").get("ok", false)))
	assert_true(bool(session.build("automated_workshop").get("ok", false)))
	assert_true(bool(session.set_policy_option("work_time", "more_leisure")
		.get("ok", false)))
	assert_true(session.save_to_file(TEST_SAVE_PATH, 1000.0))
	var restored := GameSession.new(data)
	assert_true(restored.load_from_file(TEST_SAVE_PATH, 1000.0))
	assert_eq(restored.get_level("automated_workshop"), 1)
	assert_eq(restored.get_policy_option("work_time"), "more_leisure")
	assert_eq(restored.get_assigned("automated_workshop"), 0)
	var quality := restored.get_quality_of_life_report()
	assert_eq(int(quality.get("time_autonomy", 0.0) * 100.0), 55)
	_cleanup()
