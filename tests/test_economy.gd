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
	assert_eq(data.data_version, 10, "data version")
	assert_eq(
		data.resource_ids,
		[
			"food",
			"wood",
			"stone",
			"energy",
			"tools",
			"construction_materials",
			"knowledge",
		],
		"resource order"
	)
	assert_eq(
		data.building_ids,
		[
			"garden",
			"forestry",
			"quarry",
			"energy",
			"workshop",
			"housing",
			"storehouse",
			"assembly_hall",
			"learning_centre",
			"library",
			"greenhouse",
			"clinic",
			"community_centre",
			"community_transport",
			"automated_workshop",
			"recycling_centre",
			"solar_array",
		],
		"building order"
	)
	assert_true(data.governance != null, "governance data loaded")
	assert_true(data.research != null, "research data loaded")
	assert_true(data.services != null, "service data loaded")
	assert_true(data.ecology != null, "ecology data loaded")
	assert_true(data.federation != null, "federation data loaded")
	for resource_id in data.resource_ids:
		var resource: ResourceDefinition = data.resources[resource_id]
		assert_true(resource.storage_capacity > 0.0, "resource storage capacity positive")
	for building_id in data.building_ids:
		var definition: BuildingDefinition = data.buildings[building_id]
		for resource_id in definition.base_cost:
			assert_true(data.resources.has(resource_id), "cost resource must exist")
		for resource_id in definition.outputs:
			assert_true(data.resources.has(resource_id), "output resource must exist")
	assert_true(data.workforce_ratio > 0.0, "workforce ratio must be positive")
	assert_true(data.growth_interval_seconds > 0.0, "growth interval must be positive")
	assert_true(data.wellbeing_food_weight + data.wellbeing_housing_weight > 0.0,
		"wellbeing weights must be positive")
	assert_true(data.food_cover_target_seconds > 0.0, "food cover target must be positive")
	assert_true(data.strained_threshold < data.stable_threshold, "thresholds ordered")
	assert_true(data.stable_threshold < data.thriving_threshold, "thresholds ordered")
	assert_true(data.offline_cap_seconds > 0.0, "offline cap must be positive")


func test_initial_state_matches_data() -> void:
	var session := _make_session()
	if session == null:
		return
	assert_almost_eq(session.state.get_stock("food"), 40.0)
	assert_almost_eq(session.state.get_stock("wood"), 35.0)
	assert_almost_eq(session.state.get_stock("stone"), 15.0)
	assert_almost_eq(session.state.get_stock("energy"), 0.0)
	assert_almost_eq(session.state.get_stock("tools"), 0.0)
	assert_almost_eq(session.state.get_stock("construction_materials"), 0.0)
	assert_almost_eq(session.state.get_stock("knowledge"), 0.0)
	assert_eq(session.get_level("garden"), 1, "garden starts built")
	assert_eq(session.get_level("housing"), 1, "housing starts built")
	assert_eq(session.get_level("forestry"), 0, "forestry starts unbuilt")
	assert_eq(session.get_population(), 4, "starting population")
	assert_eq(session.get_housing_capacity(), 4, "starting housing capacity")
	assert_eq(session.get_workforce(), 4, "starting workforce")
	assert_eq(session.get_assigned("garden"), 1, "starting garden worker")
	assert_eq(session.get_assigned_workers(), 1, "total assigned workers")
	assert_eq(session.get_unassigned_workers(), 3, "unassigned workers")

	var production := session.get_production_rates()
	assert_almost_eq(float(production["food"]), 0.20, 0.000001, "food production")
	assert_almost_eq(float(production["wood"]), 0.0, 0.000001)
	assert_almost_eq(float(production["stone"]), 0.0, 0.000001)
	assert_almost_eq(float(production["energy"]), 0.0, 0.000001)
	assert_almost_eq(float(production["tools"]), 0.0, 0.000001)
	assert_almost_eq(float(production["construction_materials"]), 0.0, 0.000001)

	var consumption := session.get_consumption_rates()
	assert_almost_eq(float(consumption["food"]), 0.04, 0.000001, "food consumption")
	var net_rates := session.get_rates()
	assert_almost_eq(float(net_rates["food"]), 0.16, 0.000001, "net food rate")

	var growth := session.get_growth_status()
	assert_true(not bool(growth["can_grow"]), "growth blocked at full housing")
	assert_eq(str(growth["reason"]), "Housing full", "growth reason")
	session.advance(25.0)
	assert_eq(session.get_population(), 4, "population cannot grow without housing")
	assert_almost_eq(session.state.growth_progress, 0.0, 0.000001)


func test_build_deducts_cost_and_worker_assignment_adds_production() -> void:
	var session := _make_session()
	if session == null:
		return
	var result := session.build("forestry")
	assert_true(bool(result.get("ok", false)), "forestry build must succeed")
	assert_eq(session.get_level("forestry"), 1, "forestry level")
	assert_almost_eq(session.state.get_stock("food"), 25.0, 0.000001)
	assert_almost_eq(session.state.get_stock("stone"), 10.0, 0.000001)
	assert_almost_eq(session.state.get_stock("wood"), 35.0, 0.000001)
	assert_almost_eq(float(session.get_production_rates()["wood"]), 0.0, 0.000001,
		"unstaffed building produces nothing")

	var assigned := session.assign_worker("forestry")
	assert_true(bool(assigned.get("ok", false)), "worker assignment must succeed")
	assert_eq(session.get_assigned("forestry"), 1, "forestry worker count")
	assert_eq(session.get_assigned_workers(), 2, "total assigned")
	assert_eq(session.get_unassigned_workers(), 2, "unassigned after assignment")
	assert_almost_eq(float(session.get_production_rates()["wood"]), 0.20, 0.000001)
	assert_almost_eq(float(session.get_rates()["food"]), 0.16, 0.000001)

	var over_assign := session.assign_worker("forestry")
	assert_true(not bool(over_assign.get("ok", true)), "over-assignment must fail")
	assert_eq(session.get_assigned("forestry"), 1, "worker count unchanged")


func test_energy_building_and_housing_upgrade() -> void:
	var session := _make_session()
	if session == null:
		return
	var energy_result := session.build("energy")
	assert_true(bool(energy_result.get("ok", false)), "energy build must succeed")
	assert_almost_eq(session.state.get_stock("wood"), 10.0, 0.000001)
	assert_almost_eq(session.state.get_stock("stone"), 0.0, 0.000001)
	assert_true(bool(session.assign_worker("energy").get("ok", false)))
	assert_almost_eq(float(session.get_production_rates()["energy"]), 0.15, 0.000001)

	assert_true(not bool(session.build("housing").get("ok", true)),
		"housing already built at start")
	session.state.stocks["wood"] = 100.0
	session.state.stocks["stone"] = 100.0
	assert_eq(session.get_housing_capacity(), 4, "level 1 housing capacity")
	var upgrade_result := session.upgrade("housing")
	assert_true(bool(upgrade_result.get("ok", false)), "housing upgrade must succeed")
	assert_eq(session.get_level("housing"), 2, "housing level after upgrade")
	assert_eq(session.get_housing_capacity(), 8, "level 2 housing capacity")
	assert_almost_eq(session.state.get_stock("wood"), 68.0, 0.000001)
	assert_almost_eq(session.state.get_stock("stone"), 84.0, 0.000001)


func test_upgrade_cost_growth_and_staffing_production() -> void:
	var session := _make_session()
	if session == null:
		return
	var result := session.upgrade("garden")
	assert_true(bool(result.get("ok", false)), "garden upgrade must succeed")
	assert_eq(session.get_level("garden"), 2, "garden level")
	assert_eq(session.get_worker_capacity("garden"), 2, "garden capacity after upgrade")
	assert_almost_eq(session.state.get_stock("wood"), 11.0, 0.000001, "24 wood spent")
	assert_almost_eq(session.state.get_stock("stone"), 7.0, 0.000001, "8 stone spent")
	assert_almost_eq(float(session.get_production_rates()["food"]), 0.20, 0.000001,
		"one worker on two slots yields half output")
	assert_true(bool(session.assign_worker("garden").get("ok", false)))
	assert_eq(session.get_assigned("garden"), 2, "second garden worker assigned")
	assert_almost_eq(float(session.get_production_rates()["food"]), 0.40, 0.000001)
	assert_almost_eq(float(session.get_rates()["food"]), 0.36, 0.000001)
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


func test_worker_assignment_pool_and_capacity_rules() -> void:
	var session := _make_session()
	if session == null:
		return
	assert_true(not bool(session.assign_worker("forestry").get("ok", true)),
		"cannot assign worker to unbuilt building")
	assert_true(not bool(session.assign_worker("housing").get("ok", true)),
		"housing does not need workers")
	assert_true(not bool(session.assign_worker("unknown").get("ok", true)),
		"unknown building assignment must fail")

	session.state.stocks["food"] = 1000.0
	session.state.stocks["wood"] = 1000.0
	session.state.stocks["stone"] = 1000.0
	assert_true(bool(session.build("forestry").get("ok", false)))
	assert_true(bool(session.build("quarry").get("ok", false)))
	assert_true(bool(session.build("energy").get("ok", false)))
	assert_true(bool(session.upgrade("garden").get("ok", false)))

	assert_true(bool(session.assign_worker("garden").get("ok", false)))
	assert_true(bool(session.assign_worker("forestry").get("ok", false)))
	assert_true(bool(session.assign_worker("quarry").get("ok", false)))
	assert_eq(session.get_assigned_workers(), 4, "all workers assigned")
	assert_eq(session.get_unassigned_workers(), 0, "no unassigned workers")
	var no_worker := session.assign_worker("energy")
	assert_true(not bool(no_worker.get("ok", true)),
		"workers cannot be assigned twice beyond the pool")
	assert_eq(session.get_assigned("energy"), 0, "energy remains unstaffed")
	assert_eq(session.get_assigned_workers(), 4, "total assignments unchanged")

	assert_true(bool(session.unassign_worker("garden").get("ok", false)))
	assert_eq(session.get_assigned("garden"), 1, "garden loses one worker")
	assert_eq(session.get_unassigned_workers(), 1, "one unassigned worker available")
	assert_true(bool(session.assign_worker("energy").get("ok", false)))
	assert_eq(session.get_assigned("energy"), 1, "energy gets the freed worker")
	assert_eq(session.get_unassigned_workers(), 0, "pool exhausted again")
	assert_true(bool(session.unassign_worker("energy").get("ok", false)))
	assert_eq(session.get_assigned("energy"), 0, "energy worker removed")
	assert_eq(session.get_unassigned_workers(), 1, "worker returned to pool")


func test_growth_requires_housing_and_food_security() -> void:
	var session := _make_session()
	if session == null:
		return
	session.state.stocks["wood"] = 1000.0
	session.state.stocks["stone"] = 1000.0
	assert_true(bool(session.upgrade("housing").get("ok", false)))
	assert_eq(session.get_housing_capacity(), 8)
	var growth := session.get_growth_status()
	assert_true(bool(growth["can_grow"]), "growth can start with housing and food")
	session.advance(19.9)
	assert_eq(session.get_population(), 4, "no growth before interval")
	session.advance(0.1)
	assert_eq(session.get_population(), 5, "growth after 20 seconds")
	assert_almost_eq(session.state.growth_progress, 0.0, 0.0001)
	assert_almost_eq(float(session.get_consumption_rates()["food"]), 0.05, 0.000001,
		"food demand scales with population")
	assert_almost_eq(float(session.get_rates()["food"]), 0.15, 0.000001,
		"net food after population growth")

	assert_true(bool(session.unassign_worker("garden").get("ok", false)))
	var blocked := session.get_growth_status()
	assert_true(not bool(blocked["can_grow"]))
	assert_eq(str(blocked["reason"]), "Food shortage", "food shortage blocks growth")
	session.advance(25.0)
	assert_eq(session.get_population(), 5, "no growth during food shortage")
	assert_almost_eq(session.state.growth_progress, 0.0, 0.0001)

	session.state.stocks["food"] = 0.0
	var starving := session.get_growth_status()
	assert_true(not bool(starving["can_grow"]))
	assert_eq(str(starving["reason"]), "No food", "empty food blocks growth")


func test_growth_stops_at_housing_capacity() -> void:
	var session := _make_session()
	if session == null:
		return
	session.state.stocks["wood"] = 1000.0
	session.state.stocks["stone"] = 1000.0
	assert_true(bool(session.upgrade("housing").get("ok", false)))
	session.advance(100.0)
	assert_eq(session.get_population(), 8, "growth capped at housing capacity")
	assert_eq(session.get_housing_capacity(), 8)
	var growth := session.get_growth_status()
	assert_true(not bool(growth["can_grow"]))
	assert_eq(str(growth["reason"]), "Housing full")
	assert_almost_eq(float(session.get_consumption_rates()["food"]), 0.08, 0.000001)


func test_food_consumption_clamps_stock_at_zero() -> void:
	var session := _make_session()
	if session == null:
		return
	assert_true(bool(session.unassign_worker("garden").get("ok", false)))
	session.advance(10.0)
	assert_almost_eq(session.state.get_stock("food"), 39.6, 0.0001)
	session.state.stocks["food"] = 0.2
	session.advance(10.0)
	assert_almost_eq(session.state.get_stock("food"), 0.0, 0.0001)
	assert_eq(session.get_population(), 4, "no starvation deaths in M2")


func test_advance_is_independent_of_step_size() -> void:
	var one_step := _make_session()
	var many_steps := _make_session()
	if one_step == null or many_steps == null:
		return
	assert_true(bool(one_step.build("forestry").get("ok", false)))
	assert_true(bool(many_steps.build("forestry").get("ok", false)))
	assert_true(bool(one_step.assign_worker("forestry").get("ok", false)))
	assert_true(bool(many_steps.assign_worker("forestry").get("ok", false)))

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
	assert_eq(one_step.get_population(), many_steps.get_population())
	assert_almost_eq(one_step.state.get_stock("food"), 26.6, 0.0001, "food after 10s")
	assert_almost_eq(one_step.state.get_stock("wood"), 37.0, 0.0001, "wood after 10s")


func test_growth_is_independent_of_step_size() -> void:
	var one_step := _make_session()
	var many_steps := _make_session()
	if one_step == null or many_steps == null:
		return
	for session in [one_step, many_steps]:
		session.state.stocks["wood"] = 1000.0
		session.state.stocks["stone"] = 1000.0
		assert_true(bool(session.upgrade("housing").get("ok", false)))

	one_step.advance(25.0)
	for index in range(1500):
		many_steps.advance(1.0 / 60.0)

	assert_eq(one_step.get_population(), many_steps.get_population())
	assert_eq(one_step.get_population(), 5, "one growth event in 25s")
	assert_almost_eq(
		one_step.state.growth_progress,
		many_steps.state.growth_progress,
		0.0001,
		"growth progress step independence"
	)
	assert_almost_eq(
		one_step.state.get_stock("food"),
		many_steps.state.get_stock("food"),
		0.0001,
		"food stock step independence with growth"
	)


func test_non_positive_delta_is_ignored() -> void:
	var session := _make_session()
	if session == null:
		return
	var before := session.state.get_stock("food")
	session.advance(-5.0)
	session.advance(0.0)
	assert_almost_eq(session.state.get_stock("food"), before, 0.000001)
