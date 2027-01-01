extends "res://tests/test_case.gd"

const DATA_PATH := "res://data/economy.json"


func _make_session() -> GameSession:
	var data := GameData.load_from_file(DATA_PATH)
	assert_true(data != null, "economy data must load")
	if data == null:
		return null
	return GameSession.new(data)


func _find_factor(report: Dictionary, factor_id: String) -> Dictionary:
	for factor in report.get("factors", []):
		if str(factor.get("id", "")) == factor_id:
			return factor
	return {}


func _find_warning(report: Dictionary, warning_id: String) -> Dictionary:
	for warning in report.get("warnings", []):
		if str(warning.get("id", "")) == warning_id:
			return warning
	return {}


func _has_severity(report: Dictionary, severity: String) -> bool:
	for warning in report.get("warnings", []):
		if str(warning.get("severity", "")) == severity:
			return true
	return false


func test_initial_wellbeing_is_thriving() -> void:
	var session := _make_session()
	if session == null:
		return
	var report := session.get_wellbeing_report()
	assert_eq(int(report.get("score", -1)), 100, "initial wellbeing score")
	assert_eq(str(report.get("level", "")), "Thriving", "initial wellbeing level")
	assert_almost_eq(session.get_food_security(), 1.0, 0.000001)
	assert_almost_eq(session.get_housing_access(), 1.0, 0.000001)

	var food := _find_factor(report, "food")
	assert_eq(str(food.get("status", "")), "positive", "food factor positive")
	assert_eq(int(food.get("percent", -1)), 100, "food factor percent")
	assert_true(not str(food.get("summary", "")).is_empty(), "food explanation present")
	var housing := _find_factor(report, "housing")
	assert_eq(str(housing.get("status", "")), "positive", "housing factor positive")
	assert_eq(int(housing.get("percent", -1)), 100, "housing factor percent")
	assert_true(not str(housing.get("summary", "")).is_empty(), "housing explanation present")

	assert_true(not _find_warning(report, "housing_full").is_empty(),
		"housing full info warning present")
	assert_true(not _find_warning(report, "unassigned_workers").is_empty(),
		"unassigned worker info present")
	assert_true(not _has_severity(report, "critical"), "no critical warning initially")
	assert_true(not _has_severity(report, "warning"), "no warning severity initially")


func test_food_shortage_warning_and_recovery() -> void:
	var session := _make_session()
	if session == null:
		return
	assert_true(bool(session.unassign_worker("garden").get("ok", false)))
	session.advance(1.0)
	var draining_report := session.get_wellbeing_report()
	assert_eq(int(draining_report.get("score", -1)), 75, "score drops while draining")
	assert_eq(str(draining_report.get("level", "")), "Stable", "level while draining")
	var food_factor := _find_factor(draining_report, "food")
	assert_eq(str(food_factor.get("status", "")), "warning", "food factor warning")
	assert_eq(int(food_factor.get("percent", -1)), 50, "food factor percent")
	var draining := _find_warning(draining_report, "food_draining")
	assert_true(not draining.is_empty(), "draining warning present")
	assert_eq(str(draining.get("severity", "")), "warning", "draining severity")
	assert_true(str(draining.get("message", "")).contains("Demand"), "cause shown")
	assert_true(
		str(draining.get("hint", "")).contains("upgrade Community garden then assign another worker"),
		"remedy explains upgrading alone is insufficient"
	)

	session.state.stocks["food"] = 0.2
	session.advance(10.0)
	assert_almost_eq(session.state.get_stock("food"), 0.0, 0.0001, "food drains to zero")
	var shortage_report := session.get_wellbeing_report()
	assert_eq(int(shortage_report.get("score", -1)), 50, "score drops on empty reserves")
	assert_eq(str(shortage_report.get("level", "")), "Strained", "level on empty reserves")
	var shortage_factor := _find_factor(shortage_report, "food")
	assert_eq(str(shortage_factor.get("status", "")), "critical", "food factor critical")
	var shortage := _find_warning(shortage_report, "food_shortage")
	assert_true(not shortage.is_empty(), "critical food warning present")
	assert_eq(str(shortage.get("severity", "")), "critical", "shortage severity")
	assert_true(not _find_warning(shortage_report, "unstaffed_buildings").is_empty(),
		"unstaffed building warning present")
	assert_eq(session.get_population(), 4, "no deaths from ordinary shortage")

	assert_true(bool(session.assign_worker("garden").get("ok", false)))
	session.advance(20.0)
	var recovered_report := session.get_wellbeing_report()
	assert_eq(int(recovered_report.get("score", -1)), 100, "wellbeing recovers")
	assert_eq(str(recovered_report.get("level", "")), "Thriving", "level recovers")
	var recovered_factor := _find_factor(recovered_report, "food")
	assert_eq(str(recovered_factor.get("status", "")), "positive", "food factor recovers")
	assert_true(_find_warning(recovered_report, "food_shortage").is_empty(),
		"shortage warning clears")
	assert_true(_find_warning(recovered_report, "food_draining").is_empty(),
		"draining warning clears")
	assert_true(_find_warning(recovered_report, "unstaffed_buildings").is_empty(),
		"unstaffed warning clears")


func test_low_food_reserves_warning_and_recovery() -> void:
	var session := _make_session()
	if session == null:
		return
	session.state.stocks["food"] = 0.5
	var low_report := session.get_wellbeing_report()
	assert_eq(int(low_report.get("score", -1)), 80, "score reduced by low reserves")
	assert_eq(str(low_report.get("level", "")), "Stable", "level with low reserves")
	var food_factor := _find_factor(low_report, "food")
	assert_eq(str(food_factor.get("status", "")), "warning", "food factor warning")
	var low_warning := _find_warning(low_report, "low_food_reserves")
	assert_true(not low_warning.is_empty(), "low reserves warning present")
	assert_eq(str(low_warning.get("severity", "")), "warning")
	assert_true(
		str(low_warning.get("hint", "")).contains("Keep food production staffed"),
		"surplus production hint rebuilds reserves"
	)

	session.advance(15.0)
	var recovered := session.get_wellbeing_report()
	assert_eq(int(recovered.get("score", -1)), 100, "wellbeing recovers as reserves rebuild")
	assert_true(_find_warning(recovered, "low_food_reserves").is_empty(),
		"low reserves warning clears")


func test_balanced_food_production_hint_requires_surplus() -> void:
	var session := _make_session()
	if session == null:
		return
	session.state.population = 20
	session.state.stocks["food"] = 0.0
	var empty_report := session.get_wellbeing_report()
	var empty_warning := _find_warning(empty_report, "food_empty")
	assert_true(not empty_warning.is_empty(), "empty reserves warning with balanced production")
	assert_true(
		str(empty_warning.get("message", "")).contains("matches demand"),
		"balanced production message"
	)
	assert_true(
		str(empty_warning.get("hint", "")).contains("above demand"),
		"balanced production hint asks for surplus"
	)

	session.state.stocks["food"] = 1.0
	var low_report := session.get_wellbeing_report()
	var low_warning := _find_warning(low_report, "low_food_reserves")
	assert_true(not low_warning.is_empty(), "low reserves warning with balanced production")
	assert_true(
		str(low_warning.get("hint", "")).contains("above demand"),
		"balanced low reserves hint asks for surplus"
	)
	assert_true(
		str(_find_factor(low_report, "food").get("summary", "")).contains("matches demand"),
		"balanced production summary"
	)


func test_housing_overcrowding_warning_and_recovery() -> void:
	var session := _make_session()
	if session == null:
		return
	session.state.population = 8
	var crowded_report := session.get_wellbeing_report()
	assert_eq(int(crowded_report.get("score", -1)), 75, "score drops when overcrowded")
	assert_eq(str(crowded_report.get("level", "")), "Stable", "level when overcrowded")
	assert_almost_eq(session.get_housing_access(), 0.5, 0.000001)
	var housing_factor := _find_factor(crowded_report, "housing")
	assert_eq(str(housing_factor.get("status", "")), "warning", "housing factor warning")
	assert_eq(int(housing_factor.get("percent", -1)), 50, "housing factor percent")
	var crowded := _find_warning(crowded_report, "overcrowded_housing")
	assert_true(not crowded.is_empty(), "overcrowding warning present")
	assert_eq(str(crowded.get("severity", "")), "warning", "overcrowding severity")
	assert_true(str(crowded.get("message", "")).contains("8 people share 4"), "cause shown")
	assert_true(not str(crowded.get("hint", "")).is_empty(), "remedy shown")
	assert_true(_find_warning(crowded_report, "housing_full").is_empty(),
		"housing full info replaced by overcrowding warning")

	session.state.stocks["wood"] = 100.0
	session.state.stocks["stone"] = 100.0
	assert_true(bool(session.upgrade("housing").get("ok", false)))
	assert_eq(session.get_housing_capacity(), 8)
	var recovered_report := session.get_wellbeing_report()
	assert_eq(int(recovered_report.get("score", -1)), 100, "wellbeing recovers with housing")
	assert_eq(str(recovered_report.get("level", "")), "Thriving")
	assert_true(_find_warning(recovered_report, "overcrowded_housing").is_empty(),
		"overcrowding warning clears")
	assert_almost_eq(session.get_housing_access(), 1.0, 0.000001)


func test_wellbeing_weights_are_applied() -> void:
	var data_food_heavy := GameData.load_from_file(DATA_PATH)
	assert_true(data_food_heavy != null, "data must load")
	if data_food_heavy == null:
		return
	data_food_heavy.wellbeing_food_weight = 0.8
	data_food_heavy.wellbeing_housing_weight = 0.2
	var food_heavy := GameSession.new(data_food_heavy)
	food_heavy.state.population = 8
	assert_eq(food_heavy.get_wellbeing_score(), 90, "80/20 weights favor food security")
	assert_almost_eq(food_heavy.get_food_security(), 1.0, 0.000001)
	assert_almost_eq(food_heavy.get_housing_access(), 0.5, 0.000001)

	var data_housing_heavy := GameData.load_from_file(DATA_PATH)
	assert_true(data_housing_heavy != null, "data must load")
	if data_housing_heavy == null:
		return
	data_housing_heavy.wellbeing_food_weight = 0.2
	data_housing_heavy.wellbeing_housing_weight = 0.8
	var housing_heavy := GameSession.new(data_housing_heavy)
	housing_heavy.state.population = 8
	assert_eq(housing_heavy.get_wellbeing_score(), 60, "20/80 weights favor housing access")

	var report := food_heavy.get_wellbeing_report()
	assert_almost_eq(float(_find_factor(report, "food").get("weight", 0.0)), 0.8, 0.000001)
	assert_almost_eq(float(_find_factor(report, "housing").get("weight", 0.0)), 0.2, 0.000001)


func test_wellbeing_level_threshold_boundaries() -> void:
	var data := GameData.load_from_file(DATA_PATH)
	assert_true(data != null, "data must load")
	if data == null:
		return
	assert_eq(
		EconomySimulator.get_wellbeing_level(data, data.thriving_threshold),
		"Thriving",
		"at thriving threshold"
	)
	assert_eq(
		EconomySimulator.get_wellbeing_level(data, data.thriving_threshold - 1),
		"Stable",
		"just below thriving threshold"
	)
	assert_eq(
		EconomySimulator.get_wellbeing_level(data, data.stable_threshold),
		"Stable",
		"at stable threshold"
	)
	assert_eq(
		EconomySimulator.get_wellbeing_level(data, data.stable_threshold - 1),
		"Strained",
		"just below stable threshold"
	)
	assert_eq(
		EconomySimulator.get_wellbeing_level(data, data.strained_threshold),
		"Strained",
		"at strained threshold"
	)
	assert_eq(
		EconomySimulator.get_wellbeing_level(data, data.strained_threshold - 1),
		"Critical",
		"just below strained threshold"
	)
	assert_eq(EconomySimulator.get_wellbeing_level(data, 100), "Thriving", "maximum score")
	assert_eq(EconomySimulator.get_wellbeing_level(data, 0), "Critical", "minimum score")

	data.thriving_threshold = 85
	data.stable_threshold = 65
	data.strained_threshold = 40
	assert_eq(EconomySimulator.get_wellbeing_level(data, 85), "Thriving", "custom thriving")
	assert_eq(EconomySimulator.get_wellbeing_level(data, 84), "Stable", "below custom thriving")
	assert_eq(EconomySimulator.get_wellbeing_level(data, 65), "Stable", "custom stable")
	assert_eq(EconomySimulator.get_wellbeing_level(data, 64), "Strained", "below custom stable")
	assert_eq(EconomySimulator.get_wellbeing_level(data, 40), "Strained", "custom strained")
	assert_eq(EconomySimulator.get_wellbeing_level(data, 39), "Critical", "below custom strained")


func test_warnings_explain_causes_and_remedies() -> void:
	var session := _make_session()
	if session == null:
		return
	var initial_report := session.get_wellbeing_report()
	for warning in initial_report.get("warnings", []):
		assert_true(not str(warning.get("title", "")).is_empty(), "warning title")
		assert_true(not str(warning.get("message", "")).is_empty(), "warning message")
		assert_true(not str(warning.get("hint", "")).is_empty(), "warning hint")

	assert_true(bool(session.build("forestry").get("ok", false)))
	var unstaffed_report := session.get_wellbeing_report()
	var unstaffed := _find_warning(unstaffed_report, "unstaffed_buildings")
	assert_true(not unstaffed.is_empty(), "unstaffed warning after building")
	assert_eq(str(unstaffed.get("severity", "")), "warning")
	assert_true(str(unstaffed.get("message", "")).contains("Forestry"), "names building")
	assert_true(not str(unstaffed.get("hint", "")).is_empty(), "gives remedy")

	assert_true(bool(session.assign_worker("forestry").get("ok", false)))
	var staffed_report := session.get_wellbeing_report()
	assert_true(_find_warning(staffed_report, "unstaffed_buildings").is_empty(),
		"unstaffed warning clears when staffed")
	var workers_info := _find_warning(staffed_report, "unassigned_workers")
	assert_true(not workers_info.is_empty(), "unassigned workers info remains")
	assert_eq(str(workers_info.get("severity", "")), "info")
