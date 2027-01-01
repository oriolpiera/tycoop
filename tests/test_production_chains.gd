extends "res://tests/test_case.gd"

const DATA_PATH := "res://data/economy.json"


func _make_session() -> GameSession:
	var data := GameData.load_from_file(DATA_PATH)
	assert_true(data != null, "economy data must load")
	if data == null:
		return null
	return GameSession.new(data)


func _set_near_cap_stocks(session: GameSession) -> void:
	# Keep stocks below storage caps while affording workshop and upgrades.
	session.state.stocks["wood"] = 250.0
	session.state.stocks["stone"] = 250.0
	session.state.stocks["energy"] = 150.0
	session.state.stocks["food"] = 250.0
	session.state.stocks["tools"] = 20.0
	session.state.stocks["construction_materials"] = 20.0


func test_workshop_inputs_and_outputs_are_data_driven() -> void:
	var data := GameData.load_from_file(DATA_PATH)
	assert_true(data != null)
	if data == null:
		return
	var workshop: BuildingDefinition = data.buildings.get("workshop")
	assert_true(workshop != null, "workshop definition exists")
	if workshop == null:
		return
	assert_eq(workshop.inputs.keys(), ["wood", "stone", "energy"], "workshop inputs")
	assert_eq(
		workshop.outputs.keys(),
		["tools", "construction_materials"],
		"workshop outputs"
	)
	assert_true(workshop.worker_capacity_per_level > 0, "workshop needs workers")
	var storehouse: BuildingDefinition = data.buildings.get("storehouse")
	assert_true(storehouse != null, "storehouse definition exists")
	if storehouse != null:
		assert_true(
			storehouse.storage_capacity_per_level.has("tools"),
			"storehouse increases storage"
		)


func test_workshop_converts_inputs_to_outputs() -> void:
	var session := _make_session()
	if session == null:
		return
	_set_near_cap_stocks(session)
	assert_true(bool(session.build("workshop").get("ok", false)))
	# workshop base cost wood 40, stone 25
	assert_almost_eq(session.state.get_stock("wood"), 210.0, 0.0001)
	assert_almost_eq(session.state.get_stock("stone"), 225.0, 0.0001)
	assert_true(bool(session.assign_worker("workshop").get("ok", false)))

	var production := session.get_production_rates()
	assert_almost_eq(float(production["tools"]), 0.04, 0.000001)
	assert_almost_eq(float(production["construction_materials"]), 0.05, 0.000001)
	var inputs := session.get_input_rates()
	assert_almost_eq(float(inputs["wood"]), 0.15, 0.000001)
	assert_almost_eq(float(inputs["stone"]), 0.10, 0.000001)
	assert_almost_eq(float(inputs["energy"]), 0.05, 0.000001)
	var status := session.get_building_status("workshop")
	assert_eq(str(status.get("state", "")), "producing", "workshop producing")
	assert_true((status.get("reasons", []) as Array).is_empty(), "no workshop bottleneck")

	var before_wood := session.state.get_stock("wood")
	var before_stone := session.state.get_stock("stone")
	var before_energy := session.state.get_stock("energy")
	session.advance(10.0)
	assert_almost_eq(session.state.get_stock("wood"), before_wood - 1.5, 0.0011)
	assert_almost_eq(session.state.get_stock("stone"), before_stone - 1.0, 0.0011)
	assert_almost_eq(session.state.get_stock("energy"), before_energy - 0.5, 0.0011)
	assert_almost_eq(session.state.get_stock("tools"), 20.0 + 0.4, 0.0011)
	assert_almost_eq(
		session.state.get_stock("construction_materials"),
		20.0 + 0.5,
		0.0011
	)


func test_missing_input_stops_workshop_and_recovers() -> void:
	var session := _make_session()
	if session == null:
		return
	_set_near_cap_stocks(session)
	assert_true(bool(session.build("workshop").get("ok", false)))
	assert_true(bool(session.assign_worker("workshop").get("ok", false)))
	session.state.stocks["wood"] = 1.0
	var before_stone := session.state.get_stock("stone")
	var before_energy := session.state.get_stock("energy")
	var before_tools := session.state.get_stock("tools")

	session.advance(10.0)
	# Inputs and outputs scale down proportionally when wood is insufficient.
	assert_almost_eq(session.state.get_stock("wood"), 0.0, 0.0001, "wood depleted")
	assert_almost_eq(
		session.state.get_stock("stone"),
		before_stone - (1.0 / 0.15) * 0.10,
		0.0011
	)
	assert_almost_eq(
		session.state.get_stock("energy"),
		before_energy - (1.0 / 0.15) * 0.05,
		0.0011
	)
	assert_almost_eq(
		session.state.get_stock("tools"),
		before_tools + (1.0 / 0.15) * 0.04,
		0.0011
	)
	var stopped := session.get_building_status("workshop")
	assert_eq(str(stopped.get("state", "")), "stopped", "workshop stopped")
	var reasons := stopped.get("reasons", []) as Array
	assert_true(not reasons.is_empty(), "bottleneck reason present")
	var joined := " ".join(reasons)
	assert_true(joined.contains("Missing input: wood"), "missing input named")
	assert_almost_eq(float(session.get_production_rates()["tools"]), 0.0, 0.000001)

	session.state.stocks["wood"] = 20.0
	var resumed := session.get_building_status("workshop")
	assert_eq(str(resumed.get("state", "")), "producing", "workshop recovers with wood")
	assert_almost_eq(float(session.get_production_rates()["tools"]), 0.04, 0.000001)


func test_combined_input_limits_use_tightest_limit() -> void:
	var session := _make_session()
	if session == null:
		return
	_set_near_cap_stocks(session)
	assert_true(bool(session.build("workshop").get("ok", false)))
	assert_true(bool(session.assign_worker("workshop").get("ok", false)))
	# Over a 0.1s step, full staff needs 0.015 wood, 0.010 stone, 0.005 energy.
	# 0.0075 wood and 0.005 stone each allow exactly half production.
	session.state.stocks["wood"] = 0.0075
	session.state.stocks["stone"] = 0.005
	session.state.stocks["energy"] = 100.0
	var rates := session.get_building_rates("workshop")
	var outputs: Dictionary = rates.get("outputs", {})
	var inputs: Dictionary = rates.get("inputs", {})
	assert_almost_eq(float(outputs.get("tools", 0.0)), 0.02, 0.000001,
		"half production, not quarter")
	assert_almost_eq(
		float(outputs.get("construction_materials", 0.0)),
		0.025,
		0.000001,
		"half construction materials"
	)
	assert_almost_eq(float(inputs.get("wood", 0.0)), 0.075, 0.000001)
	assert_almost_eq(float(inputs.get("stone", 0.0)), 0.05, 0.000001)
	assert_almost_eq(float(inputs.get("energy", 0.0)), 0.025, 0.000001)


func test_combined_output_limits_use_tightest_limit() -> void:
	var session := _make_session()
	if session == null:
		return
	_set_near_cap_stocks(session)
	assert_true(bool(session.build("workshop").get("ok", false)))
	assert_true(bool(session.assign_worker("workshop").get("ok", false)))
	var tools_cap := session.get_storage_capacity("tools")
	var mats_cap := session.get_storage_capacity("construction_materials")
	# Full staff outputs 0.004 tools and 0.005 materials over 0.1s.
	# Leave room for exactly half of each in the next step.
	session.state.stocks["tools"] = tools_cap - 0.002
	session.state.stocks["construction_materials"] = mats_cap - 0.0025
	session.state.stocks["wood"] = 100.0
	session.state.stocks["stone"] = 100.0
	session.state.stocks["energy"] = 100.0
	var rates := session.get_building_rates("workshop")
	var outputs: Dictionary = rates.get("outputs", {})
	assert_almost_eq(float(outputs.get("tools", 0.0)), 0.02, 0.000001,
		"combined storage limits use tightest half limit")
	assert_almost_eq(float(outputs.get("construction_materials", 0.0)), 0.025, 0.000001)
	var status := session.get_building_status("workshop")
	assert_eq(str(status.get("state", "")), "reduced")


func test_unstaffed_workshop_status_and_input_bottlenecks() -> void:
	var session := _make_session()
	if session == null:
		return
	_set_near_cap_stocks(session)
	assert_true(bool(session.build("workshop").get("ok", false)))
	var status := session.get_building_status("workshop")
	assert_eq(str(status.get("state", "")), "stopped", "unstaffed workshop stopped")
	var reasons := status.get("reasons", []) as Array
	assert_true(" ".join(reasons).contains("No workers assigned"), "worker bottleneck named")

	assert_true(bool(session.assign_worker("workshop").get("ok", false)))
	session.state.stocks["energy"] = 0.0
	var no_energy := session.get_building_status("workshop")
	assert_eq(str(no_energy.get("state", "")), "stopped")
	assert_true(
		" ".join(no_energy.get("reasons", []) as Array).contains("Missing input: energy"),
		"energy bottleneck named"
	)


func test_full_stocks_with_stopped_consumer_report_no_false_gains() -> void:
	var session := _make_session()
	if session == null:
		return
	_set_near_cap_stocks(session)
	assert_true(bool(session.build("forestry").get("ok", false)))
	assert_true(bool(session.build("workshop").get("ok", false)))
	assert_true(bool(session.assign_worker("forestry").get("ok", false)))
	assert_true(bool(session.assign_worker("workshop").get("ok", false)))
	var wood_cap := session.get_storage_capacity("wood")
	var tools_cap := session.get_storage_capacity("tools")
	session.state.stocks["wood"] = wood_cap
	session.state.stocks["tools"] = tools_cap
	session.state.stocks["stone"] = 100.0
	session.state.stocks["energy"] = 100.0

	# Tools storage is full -> workshop stops -> wood consumption stops -> forestry
	# must not report output that would be discarded at the full wood cap.
	var production := session.get_production_rates()
	var inputs := session.get_input_rates()
	var net_rates := session.get_rates()
	assert_almost_eq(float(production.get("wood", 0.0)), 0.0, 0.000001,
		"no false wood production at full storage")
	assert_almost_eq(float(production.get("tools", 0.0)), 0.0, 0.000001)
	assert_almost_eq(float(inputs.get("wood", 0.0)), 0.0, 0.000001)
	assert_almost_eq(float(net_rates.get("wood", 0.0)), 0.0, 0.000001)
	assert_eq(str(session.get_building_status("forestry").get("state", "")), "stopped")
	var wood_before := session.state.get_stock("wood")
	session.advance(1.0)
	assert_almost_eq(session.state.get_stock("wood"), wood_before, 0.0001,
		"wood stock unchanged at cap")


func test_storage_full_stops_workshop_and_storehouse_fixes_it() -> void:
	var session := _make_session()
	if session == null:
		return
	_set_near_cap_stocks(session)
	assert_true(bool(session.build("workshop").get("ok", false)))
	assert_true(bool(session.assign_worker("workshop").get("ok", false)))

	var tools_cap := session.get_storage_capacity("tools")
	assert_almost_eq(tools_cap, 100.0, 0.0001, "base tools storage cap")
	session.state.stocks["tools"] = tools_cap
	session.state.stocks["construction_materials"] = 20.0
	var before_wood := session.state.get_stock("wood")
	var before_mats := session.state.get_stock("construction_materials")

	session.advance(5.0)
	var full_status := session.get_building_status("workshop")
	assert_eq(str(full_status.get("state", "")), "stopped", "workshop stopped when tools full")
	assert_true(
		" ".join(full_status.get("reasons", []) as Array).contains("Storage full: tools"),
		"storage bottleneck named"
	)
	assert_almost_eq(session.state.get_stock("wood"), before_wood, 0.0011,
		"no inputs wasted while output storage full")
	assert_almost_eq(session.state.get_stock("construction_materials"), before_mats, 0.0011)
	assert_almost_eq(session.state.get_stock("tools"), tools_cap, 0.0011)

	# Build a storehouse to expand storage and resume the workshop.
	assert_true(bool(session.build("storehouse").get("ok", false)))
	assert_almost_eq(session.get_storage_capacity("tools"), 150.0, 0.0001)
	var expanded_status := session.get_building_status("workshop")
	assert_eq(str(expanded_status.get("state", "")), "producing",
		"workshop resumes after storage expansion")
	var tools_after_build := session.state.get_stock("tools")
	session.advance(1.0)
	assert_true(session.state.get_stock("tools") > tools_after_build,
		"tools now accumulate")


func test_storage_capacity_clamps_resource_growth() -> void:
	var session := _make_session()
	if session == null:
		return
	var food_cap := session.get_storage_capacity("food")
	session.state.stocks["food"] = food_cap - 0.1
	session.advance(10.0)
	assert_almost_eq(session.state.get_stock("food"), food_cap, 0.0001,
		"food growth clamped at storage capacity")
	var status := session.get_building_status("garden")
	assert_eq(str(status.get("state", "")), "reduced",
		"garden throttled to match consumption at full storage")
	var reason_text := " ".join(status.get("reasons", []) as Array)
	assert_true(
		reason_text.contains("Storage") and reason_text.contains("food"),
		"food storage bottleneck named"
	)


func test_storehouse_upgrade_expands_storage_and_is_passive() -> void:
	var session := _make_session()
	if session == null:
		return
	_set_near_cap_stocks(session)
	assert_eq(str(session.get_building_status("storehouse").get("state", "")), "unbuilt")
	assert_true(bool(session.build("storehouse").get("ok", false)))
	assert_eq(str(session.get_building_status("storehouse").get("state", "")), "passive")
	assert_almost_eq(session.get_storage_capacity("food"), 400.0, 0.0001)
	assert_almost_eq(session.get_storage_capacity("tools"), 150.0, 0.0001)
	session.state.stocks["wood"] = 100.0
	session.state.stocks["stone"] = 100.0
	session.state.stocks["tools"] = 50.0
	session.state.stocks["construction_materials"] = 50.0
	assert_true(bool(session.upgrade("storehouse").get("ok", false)))
	assert_almost_eq(session.get_storage_capacity("food"), 500.0, 0.0001)
	assert_almost_eq(session.get_storage_capacity("tools"), 200.0, 0.0001)
