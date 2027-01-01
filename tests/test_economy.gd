extends "res://tests/test_case.gd"

const DATA_PATH := "res://data/economy.json"


func _make_session() -> GameSession:
	var data := GameData.load_from_file(DATA_PATH)
	assert_true(data != null, "economy data must load")
	if data == null:
		return null
	return GameSession.new(data)


func test_data_definitions_are_valid() -> void:
	var data := GameData.load_from_file(DATA_PATH)
	assert_true(data != null, "economy data must load")
	if data == null:
		return
	assert_eq(data.resource_ids, ["food", "wood", "stone", "energy"], "resource order")
	assert_eq(
		data.building_ids,
		["garden", "forestry", "quarry", "energy", "housing"],
		"building order"
	)
	for building_id in data.building_ids:
		var definition: BuildingDefinition = data.buildings[building_id]
		for resource_id in definition.base_cost:
			assert_true(data.resources.has(resource_id), "cost resource must exist")
		for resource_id in definition.outputs:
			assert_true(data.resources.has(resource_id), "output resource must exist")


func test_initial_state_matches_data() -> void:
	var session := _make_session()
	if session == null:
		return
	assert_almost_eq(session.state.get_stock("food"), 40.0)
	assert_almost_eq(session.state.get_stock("wood"), 35.0)
	assert_almost_eq(session.state.get_stock("stone"), 15.0)
	assert_almost_eq(session.state.get_stock("energy"), 0.0)
	assert_eq(session.get_level("garden"), 1, "garden starts built")
	assert_eq(session.get_level("forestry"), 0, "forestry starts unbuilt")
	var rates := session.get_rates()
	assert_almost_eq(float(rates["food"]), 0.20, 0.000001, "initial food rate")
	assert_almost_eq(float(rates["wood"]), 0.0, 0.000001, "initial wood rate")
	assert_almost_eq(float(rates["stone"]), 0.0, 0.000001, "initial stone rate")
	assert_almost_eq(float(rates["energy"]), 0.0, 0.000001, "initial energy rate")


func test_build_deducts_cost_and_adds_production() -> void:
	var session := _make_session()
	if session == null:
		return
	var result := session.build("forestry")
	assert_true(bool(result.get("ok", false)), "forestry build must succeed")
	assert_eq(session.get_level("forestry"), 1, "forestry level")
	assert_almost_eq(session.state.get_stock("food"), 25.0, 0.000001)
	assert_almost_eq(session.state.get_stock("stone"), 10.0, 0.000001)
	assert_almost_eq(session.state.get_stock("wood"), 35.0, 0.000001)
	var rates := session.get_rates()
	assert_almost_eq(float(rates["wood"]), 0.20, 0.000001, "wood rate after build")
	assert_almost_eq(float(rates["food"]), 0.20, 0.000001, "food rate unchanged")


func test_build_energy_and_housing() -> void:
	var session := _make_session()
	if session == null:
		return
	var energy_result := session.build("energy")
	assert_true(bool(energy_result.get("ok", false)), "energy build must succeed")
	assert_almost_eq(session.state.get_stock("wood"), 10.0, 0.000001)
	assert_almost_eq(session.state.get_stock("stone"), 0.0, 0.000001)
	assert_almost_eq(float(session.get_rates()["energy"]), 0.15, 0.000001)

	session.state.stocks["wood"] = 100.0
	session.state.stocks["stone"] = 100.0
	var housing_result := session.build("housing")
	assert_true(bool(housing_result.get("ok", false)), "housing build must succeed")
	assert_eq(session.get_housing_capacity(), 4, "level 1 housing capacity")
	assert_almost_eq(session.state.get_stock("wood"), 80.0, 0.000001)
	assert_almost_eq(session.state.get_stock("stone"), 90.0, 0.000001)

	var upgrade_result := session.upgrade("housing")
	assert_true(bool(upgrade_result.get("ok", false)), "housing upgrade must succeed")
	assert_eq(session.get_level("housing"), 2, "housing level after upgrade")
	assert_eq(session.get_housing_capacity(), 8, "level 2 housing capacity")
	assert_almost_eq(session.state.get_stock("wood"), 48.0, 0.000001)
	assert_almost_eq(session.state.get_stock("stone"), 74.0, 0.000001)


func test_upgrade_cost_growth_and_production() -> void:
	var session := _make_session()
	if session == null:
		return
	var result := session.upgrade("garden")
	assert_true(bool(result.get("ok", false)), "garden upgrade must succeed")
	assert_eq(session.get_level("garden"), 2, "garden level")
	assert_almost_eq(session.state.get_stock("wood"), 11.0, 0.000001, "24 wood spent")
	assert_almost_eq(session.state.get_stock("stone"), 7.0, 0.000001, "8 stone spent")
	assert_almost_eq(float(session.get_rates()["food"]), 0.40, 0.000001)
	var next_cost := session.get_next_cost("garden")
	assert_almost_eq(float(next_cost["wood"]), 39.0, 0.000001, "ceil(15*1.6^2)")
	assert_almost_eq(float(next_cost["stone"]), 13.0, 0.000001, "ceil(5*1.6^2)")


func test_unaffordable_build_is_rejected_without_mutation() -> void:
	var session := _make_session()
	if session == null:
		return
	session.state.stocks["food"] = 0.0
	session.state.stocks["stone"] = 0.0
	var result := session.build("forestry")
	assert_true(not bool(result.get("ok", true)), "unaffordable build must fail")
	assert_true(str(result.get("message", "")).contains("Missing"), "reason must be clear")
	assert_eq(session.get_level("forestry"), 0, "level must stay 0")
	assert_almost_eq(session.state.get_stock("food"), 0.0)
	assert_almost_eq(session.state.get_stock("stone"), 0.0)


func test_duplicate_build_and_unbuilt_upgrade_are_rejected() -> void:
	var session := _make_session()
	if session == null:
		return
	var duplicate := session.build("garden")
	assert_true(not bool(duplicate.get("ok", true)), "duplicate build must fail")
	assert_eq(session.get_level("garden"), 1, "garden level unchanged")
	var unbuilt := session.upgrade("forestry")
	assert_true(not bool(unbuilt.get("ok", true)), "upgrading unbuilt must fail")
	assert_eq(session.get_level("forestry"), 0, "unbuilt level unchanged")


func test_advance_is_independent_of_step_size() -> void:
	var one_step := _make_session()
	var many_steps := _make_session()
	if one_step == null or many_steps == null:
		return
	assert_true(bool(one_step.build("forestry").get("ok", false)))
	assert_true(bool(many_steps.build("forestry").get("ok", false)))

	one_step.advance(10.0)
	for index in range(600):
		many_steps.advance(1.0 / 60.0)

	for resource_id in one_step.data.resource_ids:
		assert_almost_eq(
			one_step.state.get_stock(resource_id),
			many_steps.state.get_stock(resource_id),
			0.0001,
			"step independence for %s" % resource_id
		)
	assert_almost_eq(one_step.state.get_stock("food"), 27.0, 0.0001, "food after 10s")
	assert_almost_eq(one_step.state.get_stock("wood"), 37.0, 0.0001, "wood after 10s")


func test_non_positive_delta_is_ignored() -> void:
	var session := _make_session()
	if session == null:
		return
	var before := session.state.get_stock("food")
	session.advance(-5.0)
	session.advance(0.0)
	assert_almost_eq(session.state.get_stock("food"), before, 0.000001)
