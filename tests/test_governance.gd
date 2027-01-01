extends "res://tests/test_case.gd"

const DATA_PATH := "res://data/economy.json"
const TEST_SAVE_PATH := "user://test_lacomuna_governance.json"


func _make_data() -> GameData:
	var data := GameData.load_from_file(DATA_PATH)
	assert_true(data != null, "economy data must load")
	return data


func _make_session() -> GameSession:
	var data := _make_data()
	if data == null:
		return null
	return GameSession.new(data)


func _stock_for_assembly(session: GameSession) -> void:
	session.state.stocks["food"] = 100.0
	session.state.stocks["wood"] = 120.0
	session.state.stocks["stone"] = 100.0
	session.state.stocks["energy"] = 80.0
	session.state.stocks["tools"] = 20.0
	session.state.stocks["construction_materials"] = 20.0


func _build_assembly(session: GameSession) -> void:
	_stock_for_assembly(session)
	assert_true(bool(session.build("assembly_hall").get("ok", false)), "assembly hall built")


func _cleanup() -> void:
	for suffix in ["", ".tmp", ".bak"]:
		var path: String = TEST_SAVE_PATH + str(suffix)
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


func test_governance_data_is_loaded() -> void:
	var data := _make_data()
	if data == null:
		return
	var governance := data.governance
	assert_true(governance != null, "governance data present")
	if governance == null:
		return
	assert_eq(governance.policy_ids, ["work_organization", "food_policy", "work_time"])
	assert_eq(
		governance.approach_ids,
		[
			"democratic_planning",
			"worker_cooperatives",
			"self_management",
			"representative_institutions",
		]
	)
	assert_eq(governance.proposal_ids, ["workshop_charter", "neighbour_solidarity"])
	assert_eq(governance.event_ids, ["first_harvest", "storm_damage"])
	assert_almost_eq(governance.approach_overhead_per_extra, 0.05, 0.0001)
	assert_true(data.buildings.has(governance.assembly_building_id),
		"assembly building exists")
	assert_eq(governance.get_policy_option("work_organization", "shared_tasks")
		.size() > 0, true)
	assert_true(governance.get_proposal_choice("workshop_charter", "worker_management")
		.size() > 0)
	assert_true(governance.get_event_choice("first_harvest", "store_surplus")
		.size() > 0)


func test_assembly_hall_unlocks_decisions_and_indicators() -> void:
	var session := _make_session()
	if session == null:
		return
	var initial := session.get_governance_report()
	assert_eq(int(initial.get("hall_level", -1)), 0)
	assert_eq(int(initial.get("participation_percent", -1)), 10)
	assert_eq(int(initial.get("coordination_percent", -1)), 10)
	assert_true(not bool(session.set_policy_option("food_policy", "needs_first")
		.get("ok", true)), "policies locked without hall")
	assert_true(not bool(session.resolve_proposal("workshop_charter", "worker_management")
		.get("ok", true)), "proposals locked without hall")
	assert_true(session.get_pending_event_ids().is_empty(),
		"events locked without hall")

	_build_assembly(session)
	session.state.stocks["food"] = 40.0
	var report := session.get_governance_report()
	assert_eq(int(report.get("hall_level", 0)), 1)
	assert_eq(int(report.get("participation_percent", -1)), 40)
	assert_eq(int(report.get("coordination_percent", -1)), 45)
	var pending := session.get_pending_event_ids()
	assert_true(pending.has("first_harvest"), "first harvest event triggered")
	assert_true(not pending.has("storm_damage"), "storm needs food >= 50")
	session.state.stocks["food"] = 60.0
	assert_true(session.get_pending_event_ids().has("storm_damage"),
		"storm triggers with food >= 50")


func test_policy_settings_change_simulation_and_indicators() -> void:
	var session := _make_session()
	if session == null:
		return
	_build_assembly(session)

	var result := session.set_policy_option("food_policy", "needs_first")
	assert_true(bool(result.get("ok", false)), "food policy set")
	assert_eq(session.get_policy_option("food_policy"), "needs_first")
	var modifiers := session.get_active_modifiers()
	assert_almost_eq(float(modifiers.get("food_consumption_multiplier", 0.0)), 0.9, 0.0001)
	assert_almost_eq(float(session.get_consumption_rates().get("food", 0.0)), 0.036, 0.000001)
	var report := session.get_governance_report()
	assert_eq(int(report.get("coordination_percent", -1)), 40)
	assert_eq(int(report.get("participation_percent", -1)), 40)
	assert_true(not bool(session.set_policy_option("food_policy", "needs_first")
		.get("ok", true)), "already active rejected")

	assert_true(bool(session.set_policy_option("work_organization", "specialized_roles")
		.get("ok", false)))
	var production := session.get_production_rates()
	assert_almost_eq(float(production.get("food", 0.0)), 0.216, 0.000001)
	report = session.get_governance_report()
	assert_eq(int(report.get("participation_percent", -1)), 30)
	assert_eq(int(report.get("coordination_percent", -1)), 40)

	assert_true(bool(session.set_policy_option("food_policy", "reserve_priority")
		.get("ok", false)))
	var reserve_modifiers := session.get_active_modifiers()
	assert_almost_eq(
		float(reserve_modifiers.get("food_consumption_multiplier", 0.0)),
		1.0,
		0.0001
	)
	assert_almost_eq(float(reserve_modifiers.get("storage_multiplier", 0.0)), 1.1, 0.0001)
	assert_almost_eq(session.get_storage_capacity("food"), 330.0, 0.0001)
	report = session.get_governance_report()
	assert_eq(int(report.get("participation_percent", -1)), 25)
	assert_true(not bool(session.set_policy_option("unknown", "x").get("ok", true)))
	assert_true(not bool(session.set_policy_option("food_policy", "unknown")
		.get("ok", true)))


func test_policy_switch_preserves_stock_above_new_storage_cap() -> void:
	var session := _make_session()
	if session == null:
		return
	_build_assembly(session)
	assert_true(bool(session.set_policy_option("food_policy", "reserve_priority")
		.get("ok", false)))
	assert_almost_eq(session.get_storage_capacity("food"), 330.0, 0.0001)
	session.state.stocks["food"] = 330.0

	var result := session.set_policy_option("food_policy", "needs_first")
	assert_true(bool(result.get("ok", false)), "policy switched to lower storage cap")
	assert_almost_eq(session.get_storage_capacity("food"), 300.0, 0.0001)
	assert_true(
		str(result.get("message", "")).contains("preserved"),
		"message explains existing stock is preserved"
	)
	assert_almost_eq(session.state.get_stock("food"), 330.0, 0.0001,
		"switching policy does not instantly discard stock")
	session.advance(1.0)
	assert_true(session.state.get_stock("food") > 329.0,
		"excess stock is preserved and only decreases through consumption")
	assert_true(session.state.get_stock("food") < 330.0,
		"consumption draws down preserved excess stock")


func test_food_wellbeing_uses_policy_adjusted_consumption() -> void:
	var session := _make_session()
	if session == null:
		return
	_build_assembly(session)
	assert_true(bool(session.set_policy_option("food_policy", "needs_first")
		.get("ok", false)))
	session.state.population = 21
	session.state.stocks["food"] = 100.0
	# Production 0.20/s; adjusted consumption 21 * 0.01 * 0.9 = 0.189/s.
	assert_almost_eq(
		float(session.get_consumption_rates().get("food", 0.0)),
		0.189,
		0.000001
	)
	assert_almost_eq(float(session.get_rates().get("food", 0.0)), 0.011, 0.000001)
	assert_almost_eq(session.get_food_security(), 1.0, 0.000001,
		"food security uses adjusted demand")
	var report := session.get_wellbeing_report()
	var food_factor := {}
	for factor in report.get("factors", []):
		if str(factor.get("id", "")) == "food":
			food_factor = factor
	assert_eq(str(food_factor.get("status", "")), "positive",
		"food factor positive with adjusted demand")
	var food_warning_found := false
	for warning in report.get("warnings", []):
		if str(warning.get("id", "")) in ["food_draining", "food_shortage", "food_empty"]:
			food_warning_found = true
	assert_true(not food_warning_found,
		"no shrinking/shortage warning when adjusted production covers demand")
	assert_almost_eq(float(food_factor.get("score", 0.0)), 1.0, 0.000001)


func test_proposal_costs_modifiers_and_once_only() -> void:
	var session := _make_session()
	if session == null:
		return
	_build_assembly(session)
	var wood_before := session.state.get_stock("wood")
	var tools_before := session.state.get_stock("tools")
	var result := session.resolve_proposal("neighbour_solidarity", "send_support")
	assert_true(bool(result.get("ok", false)), "proposal resolved")
	assert_almost_eq(session.state.get_stock("wood"), wood_before - 20.0, 0.0001)
	assert_almost_eq(session.state.get_stock("tools"), tools_before - 2.0, 0.0001)
	assert_eq(str(session.state.proposals.get("neighbour_solidarity", "")), "send_support")
	var modifiers := session.get_active_modifiers()
	assert_almost_eq(float(modifiers.get("participation_bonus", 0.0)), 0.10, 0.0001)
	assert_almost_eq(float(modifiers.get("coordination_bonus", 0.0)), 0.05, 0.0001)
	var report := session.get_governance_report()
	assert_eq(int(report.get("participation_percent", -1)), 50)
	assert_eq(int(report.get("coordination_percent", -1)), 50)
	assert_true(not bool(session.resolve_proposal("neighbour_solidarity", "send_support")
		.get("ok", true)), "proposal cannot be repeated")

	assert_true(bool(session.resolve_proposal("workshop_charter", "worker_management")
		.get("ok", false)))
	modifiers = session.get_active_modifiers()
	assert_almost_eq(float(modifiers.get("production_multiplier", 0.0)), 1.05, 0.0001)
	assert_almost_eq(float(session.get_production_rates().get("food", 0.0)), 0.21, 0.000001)
	report = session.get_governance_report()
	assert_eq(int(report.get("participation_percent", -1)), 55)

	var fresh := _make_session()
	if fresh != null:
		_build_assembly(fresh)
		fresh.state.stocks["tools"] = 1.0
		var wood := fresh.state.get_stock("wood")
		var tools := fresh.state.get_stock("tools")
		assert_true(not bool(fresh.resolve_proposal("neighbour_solidarity", "send_support")
			.get("ok", true)), "unaffordable proposal rejected")
		assert_almost_eq(fresh.state.get_stock("wood"), wood, 0.0001)
		assert_almost_eq(fresh.state.get_stock("tools"), tools, 0.0001)
		assert_true(fresh.state.proposals.is_empty())


func test_events_trigger_require_hall_costs_and_resolve_once() -> void:
	var session := _make_session()
	if session == null:
		return
	assert_true(not bool(session.resolve_event("first_harvest", "store_surplus")
		.get("ok", true)), "event unavailable before hall")
	_build_assembly(session)
	session.state.stocks["food"] = 60.0
	var pending := session.get_pending_event_ids()
	assert_true(pending.has("first_harvest") and pending.has("storm_damage"),
		"both first events triggered")

	var result := session.resolve_event("first_harvest", "hold_festival")
	assert_true(bool(result.get("ok", false)), "festival chosen")
	assert_almost_eq(session.state.get_stock("food"), 50.0, 0.0001)
	assert_eq(str(session.state.events.get("first_harvest", "")), "hold_festival")
	assert_almost_eq(float(session.get_active_modifiers().get("participation_bonus", 0.0)),
		0.05, 0.0001)
	pending = session.get_pending_event_ids()
	assert_true(not pending.has("first_harvest"), "resolved event not pending")
	assert_true(pending.has("storm_damage"), "other event still pending")
	assert_true(not bool(session.resolve_event("first_harvest", "store_surplus")
		.get("ok", true)), "resolved event cannot repeat")

	result = session.resolve_event("storm_damage", "accept_loss")
	assert_true(bool(result.get("ok", false)), "storm loss accepted")
	assert_almost_eq(session.state.get_stock("food"), 40.0, 0.0001)
	assert_true(session.get_pending_event_ids().is_empty())

	var poor := _make_session()
	if poor != null:
		_build_assembly(poor)
		poor.state.stocks["food"] = 5.0
		assert_true(not bool(poor.resolve_event("first_harvest", "hold_festival")
			.get("ok", true)), "unaffordable event choice rejected")
		assert_true(poor.state.events.is_empty())


func test_indicators_population_penalty_and_clamping() -> void:
	var session := _make_session()
	if session == null:
		return
	_build_assembly(session)
	session.state.population = 20
	var report := session.get_governance_report()
	assert_eq(int(report.get("participation_percent", -1)), 40)
	assert_eq(int(report.get("coordination_percent", -1)), 35)
	session.state.population = 200
	report = session.get_governance_report()
	assert_eq(int(report.get("coordination_percent", -1)), 0)


func test_approaches_require_hall_and_toggle_modifiers() -> void:
	var session := _make_session()
	if session == null:
		return
	assert_true(not bool(session.set_approach_active("democratic_planning", true)
		.get("ok", true)), "approaches locked without hall")
	_build_assembly(session)
	var adopt := session.set_approach_active("democratic_planning", true)
	assert_true(bool(adopt.get("ok", false)), "planning adopted")
	assert_true(session.is_approach_active("democratic_planning"))
	var modifiers := session.get_active_modifiers()
	assert_almost_eq(float(modifiers.get("production_multiplier", 0.0)), 1.04, 0.0001)
	assert_almost_eq(float(modifiers.get("storage_multiplier", 0.0)), 1.06, 0.0001)
	assert_almost_eq(float(modifiers.get("participation_bonus", 0.0)), -0.08, 0.0001)
	assert_almost_eq(float(modifiers.get("coordination_bonus", 0.0)), 0.15, 0.0001)
	var report := session.get_governance_report()
	assert_eq(int(report.get("participation_percent", -1)), 32)
	assert_eq(int(report.get("coordination_percent", -1)), 60)
	assert_eq(int(report.get("active_approach_count", -1)), 1)
	assert_almost_eq(float(report.get("approach_overhead", -1.0)), 0.0, 0.0001)
	assert_true(not bool(session.set_approach_active("democratic_planning", true)
		.get("ok", true)), "already active rejected")
	assert_true(not bool(session.set_approach_active("unknown", true)
		.get("ok", true)), "unknown approach rejected")

	var withdraw := session.set_approach_active("democratic_planning", false)
	assert_true(bool(withdraw.get("ok", false)), "approach withdrawn")
	assert_true(not session.is_approach_active("democratic_planning"))
	report = session.get_governance_report()
	assert_eq(int(report.get("participation_percent", -1)), 40)
	assert_eq(int(report.get("coordination_percent", -1)), 45)
	assert_true(not bool(session.set_approach_active("democratic_planning", false)
		.get("ok", true)), "inactive withdraw rejected")


func test_no_single_approach_is_universally_dominant() -> void:
	var data := _make_data()
	if data == null or data.governance == null:
		return
	var governance := data.governance
	var metrics: Dictionary = {}
	for approach_id in governance.approach_ids:
		var approach := governance.get_approach(approach_id)
		var mods: Dictionary = approach.get("modifiers", {})
		metrics[approach_id] = {
			"production_multiplier": float(mods.get("production_multiplier", 1.0)),
			"food_efficiency": -float(mods.get("food_consumption_multiplier", 1.0)),
			"storage_multiplier": float(mods.get("storage_multiplier", 1.0)),
			"participation_bonus": float(mods.get("participation_bonus", 0.0)),
			"coordination_bonus": float(mods.get("coordination_bonus", 0.0)),
		}
		var has_downside := false
		for key in metrics[approach_id]:
			var value: float = metrics[approach_id][key]
			if (key.ends_with("_multiplier") and value < 1.0) \
					or (key.ends_with("_bonus") and value < 0.0):
				has_downside = true
		assert_true(has_downside, "%s has an explicit trade-off" % approach_id)

	var keys := [
		"production_multiplier",
		"food_efficiency",
		"storage_multiplier",
		"participation_bonus",
		"coordination_bonus",
	]
	for i in range(governance.approach_ids.size()):
		for j in range(i + 1, governance.approach_ids.size()):
			var id_a: String = governance.approach_ids[i]
			var id_b: String = governance.approach_ids[j]
			var a_dominates := true
			var b_dominates := true
			for key in keys:
				var a_val: float = metrics[id_a][key]
				var b_val: float = metrics[id_b][key]
				if a_val + 0.000001 < b_val:
					a_dominates = false
				if b_val + 0.000001 < a_val:
					b_dominates = false
			assert_true(not a_dominates, "%s does not dominate %s" % [id_a, id_b])
			assert_true(not b_dominates, "%s does not dominate %s" % [id_b, id_a])


func test_multiple_viable_approach_combinations() -> void:
	var session := _make_session()
	if session == null:
		return
	_build_assembly(session)
	# Combination A: planning + representative institutions (coordination-heavy).
	assert_true(bool(session.set_approach_active("democratic_planning", true)
		.get("ok", false)))
	var second := session.set_approach_active("representative_institutions", true)
	assert_true(bool(second.get("ok", false)))
	assert_true(str(second.get("message", "")).contains("coordination overhead"),
		"combining message explains overhead")
	var mods_a := session.get_active_modifiers()
	assert_almost_eq(float(mods_a.get("production_multiplier", 0.0)), 1.04, 0.0001)
	assert_almost_eq(float(mods_a.get("food_consumption_multiplier", 0.0)), 0.97, 0.0001)
	assert_almost_eq(float(mods_a.get("storage_multiplier", 0.0)), 1.06 * 1.04, 0.0001)
	assert_almost_eq(float(mods_a.get("participation_bonus", 0.0)), -0.14, 0.0001)
	assert_almost_eq(float(mods_a.get("coordination_bonus", 0.0)), 0.27, 0.0001)
	var report_a := session.get_governance_report()
	assert_eq(int(report_a.get("participation_percent", -1)), 26)
	assert_eq(int(report_a.get("coordination_percent", -1)), 67)
	assert_eq(int(report_a.get("active_approach_count", -1)), 2)
	assert_almost_eq(float(report_a.get("approach_overhead", -1.0)), 0.05, 0.0001)
	assert_true(float(mods_a.get("production_multiplier", 0.0)) > 1.0,
		"combination A economically viable")

	# Combination B: worker cooperatives + self-management (participation-heavy).
	assert_true(bool(session.set_approach_active("democratic_planning", false)
		.get("ok", false)))
	assert_true(bool(session.set_approach_active("representative_institutions", false)
		.get("ok", false)))
	assert_true(bool(session.set_approach_active("worker_cooperatives", true)
		.get("ok", false)))
	assert_true(bool(session.set_approach_active("self_management", true)
		.get("ok", false)))
	var mods_b := session.get_active_modifiers()
	assert_almost_eq(
		float(mods_b.get("production_multiplier", 0.0)),
		1.07 * 0.94,
		0.0001
	)
	assert_almost_eq(float(mods_b.get("food_consumption_multiplier", 0.0)), 0.95, 0.0001)
	assert_almost_eq(float(mods_b.get("participation_bonus", 0.0)), 0.26, 0.0001)
	assert_almost_eq(float(mods_b.get("coordination_bonus", 0.0)), -0.16, 0.0001)
	var report_b := session.get_governance_report()
	assert_eq(int(report_b.get("participation_percent", -1)), 66)
	assert_eq(int(report_b.get("coordination_percent", -1)), 24)
	assert_true(float(mods_b.get("production_multiplier", 0.0)) > 1.0,
		"combination B economically viable")
	assert_true(float(mods_b.get("food_consumption_multiplier", 1.0)) < 1.0,
		"combination B reduces food demand")
	assert_true(
		int(report_a.get("coordination_percent", 0)) \
			> int(report_b.get("coordination_percent", 0)),
		"coordination-heavy combination leads coordination"
	)
	assert_true(
		int(report_b.get("participation_percent", 0)) \
			> int(report_a.get("participation_percent", 0)),
		"participation-heavy combination leads participation"
	)


func test_all_approaches_combination_overhead() -> void:
	var session := _make_session()
	if session == null:
		return
	_build_assembly(session)
	for approach_id in session.data.governance.approach_ids:
		assert_true(bool(session.set_approach_active(approach_id, true)
			.get("ok", false)))
	var modifiers := session.get_active_modifiers()
	assert_almost_eq(
		float(modifiers.get("production_multiplier", 0.0)),
		1.04 * 1.07 * 0.94,
		0.0001
	)
	assert_almost_eq(float(modifiers.get("food_consumption_multiplier", 0.0)),
		0.95 * 0.97, 0.0001)
	assert_almost_eq(float(modifiers.get("storage_multiplier", 0.0)),
		1.06 * 1.04, 0.0001)
	assert_almost_eq(float(modifiers.get("participation_bonus", 0.0)), 0.12, 0.0001)
	assert_almost_eq(float(modifiers.get("coordination_bonus", 0.0)), 0.11, 0.0001)
	var report := session.get_governance_report()
	assert_eq(int(report.get("active_approach_count", -1)), 4)
	assert_almost_eq(float(report.get("approach_overhead", -1.0)), 0.15, 0.0001)
	assert_eq(int(report.get("participation_percent", -1)), 52)
	assert_eq(int(report.get("coordination_percent", -1)), 41)


func test_approach_save_round_trip_and_validation() -> void:
	_cleanup()
	var data := _make_data()
	if data == null:
		return
	var session := GameSession.new(data)
	_build_assembly(session)
	assert_true(bool(session.set_approach_active("worker_cooperatives", true)
		.get("ok", false)))
	assert_true(bool(session.set_approach_active("self_management", true)
		.get("ok", false)))
	assert_true(bool(session.set_policy_option("food_policy", "needs_first")
		.get("ok", false)))
	assert_true(session.save_to_file(TEST_SAVE_PATH, 1000.0))

	var restored := GameSession.new(data)
	assert_true(restored.load_from_file(TEST_SAVE_PATH, 1000.0))
	assert_true(restored.is_approach_active("worker_cooperatives"))
	assert_true(restored.is_approach_active("self_management"))
	assert_eq(restored.get_policy_option("food_policy"), "needs_first")
	assert_almost_eq(
		float(restored.get_active_modifiers().get("production_multiplier", 0.0)),
		float(session.get_active_modifiers().get("production_multiplier", 0.0)),
		0.0001
	)
	assert_eq(
		int(restored.get_governance_report().get("participation_percent", -1)),
		int(session.get_governance_report().get("participation_percent", -1))
	)

	# v5 saves migrate with empty approaches.
	var v6_payload := SaveManager.serialize(session.state, data)
	var v5_payload := v6_payload.duplicate(true)
	v5_payload["schema_version"] = 5
	v5_payload.erase("approaches")
	var migrated := SaveManager.deserialize(v5_payload, data)
	assert_true(migrated != null, "v5 save migrates")
	if migrated != null:
		assert_true(migrated.approaches.is_empty(), "v5 migration has no approaches")
		assert_eq(str(migrated.policies.get("food_policy", "")), "needs_first")

	var bad_value := v6_payload.duplicate(true)
	bad_value["approaches"] = {"worker_cooperatives": "yes"}
	assert_true(SaveManager.deserialize(bad_value, data) == null,
		"non-boolean approach value rejected")
	var bad_type := v6_payload.duplicate(true)
	bad_type["approaches"] = []
	assert_true(SaveManager.deserialize(bad_type, data) == null,
		"non-dictionary approaches rejected")
	var unknown_approach := v6_payload.duplicate(true)
	unknown_approach["approaches"] = {"future_approach": true}
	var unknown_state := SaveManager.deserialize(unknown_approach, data)
	assert_true(unknown_state != null, "unknown approach id ignored safely")
	if unknown_state != null:
		assert_true(unknown_state.approaches.is_empty())
	_cleanup()


func test_governance_state_save_round_trip_and_validation() -> void:
	_cleanup()
	var data := _make_data()
	if data == null:
		return
	var session := GameSession.new(data)
	_stock_for_assembly(session)
	assert_true(bool(session.build("assembly_hall").get("ok", false)))
	assert_true(bool(session.set_policy_option("work_organization", "rotating_duties")
		.get("ok", false)))
	assert_true(bool(session.resolve_proposal("workshop_charter", "community_planning")
		.get("ok", false)))
	session.state.stocks["food"] = 60.0
	assert_true(bool(session.resolve_event("first_harvest", "store_surplus")
		.get("ok", false)))
	assert_true(session.save_to_file(TEST_SAVE_PATH, 1000.0))

	var restored := GameSession.new(data)
	assert_true(restored.load_from_file(TEST_SAVE_PATH, 1000.0))
	assert_eq(restored.get_policy_option("work_organization"), "rotating_duties")
	assert_eq(str(restored.state.proposals.get("workshop_charter", "")), "community_planning")
	assert_eq(str(restored.state.events.get("first_harvest", "")), "store_surplus")
	assert_almost_eq(
		float(restored.get_active_modifiers().get("production_multiplier", 0.0)),
		float(session.get_active_modifiers().get("production_multiplier", 0.0)),
		0.0001
	)
	assert_eq(
		int(restored.get_governance_report().get("participation_percent", -1)),
		int(session.get_governance_report().get("participation_percent", -1))
	)

	var valid_v5 := SaveManager.serialize(session.state, data)
	assert_true(SaveManager.deserialize(valid_v5, data) != null, "v5 valid payload")
	var bad_policy := valid_v5.duplicate(true)
	bad_policy["policies"] = {"work_organization": "bogus"}
	assert_true(SaveManager.deserialize(bad_policy, data) == null,
		"invalid policy option rejected")
	var bad_proposal := valid_v5.duplicate(true)
	bad_proposal["proposals"] = {"workshop_charter": "bogus"}
	assert_true(SaveManager.deserialize(bad_proposal, data) == null,
		"invalid proposal choice rejected")
	var bad_event := valid_v5.duplicate(true)
	bad_event["events"] = {"first_harvest": "bogus"}
	assert_true(SaveManager.deserialize(bad_event, data) == null,
		"invalid event choice rejected")
	_cleanup()
