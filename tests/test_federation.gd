extends "res://tests/test_case.gd"

const DATA_PATH := "res://data/economy.json"
const TEST_SAVE_PATH := "user://test_lacomuna_federation.json"


func _make_session() -> GameSession:
	var data := GameData.load_from_file(DATA_PATH)
	assert_true(data != null, "economy data must load")
	if data == null:
		return null
	return GameSession.new(data)


func _set_stocks(session: GameSession) -> void:
	for resource_id in session.data.resource_ids:
		session.state.stocks[resource_id] = 100.0


func _cleanup() -> void:
	for suffix in ["", ".tmp", ".bak"]:
		var path: String = TEST_SAVE_PATH + str(suffix)
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


func _community(report: Dictionary, community_id: String) -> Dictionary:
	for community in report.get("communities", []):
		if str(community.get("id", "")) == community_id:
			return community
	return {}


func _project(report: Dictionary, project_id: String) -> Dictionary:
	for project in report.get("projects", []):
		if str(project.get("id", "")) == project_id:
			return project
	return {}


func test_federation_data_and_distinct_roles() -> void:
	var data := GameData.load_from_file(DATA_PATH)
	assert_true(data != null and data.federation != null)
	if data == null or data.federation == null:
		return
	assert_eq(data.federation.community_ids, ["riverside", "forest_coop", "quarry_commune"])
	assert_eq(
		data.federation.project_ids,
		["federation_council", "intercommunity_tool_library", "shared_seed_bank"]
	)
	var roles: Dictionary = {}
	var specializations: Dictionary = {}
	for community_id in data.federation.community_ids:
		var community: Dictionary = data.federation.communities[community_id]
		roles[str(community.get("role", ""))] = true
		specializations[str(community.get("specialization", ""))] = true
	assert_eq(roles.size(), 3, "distinct community roles")
	assert_eq(specializations.size(), 3, "distinct specializations")
	assert_true(str(data.federation.governance.get("display_name", "")).contains("Federation"))


func test_member_production_needs_and_autonomy() -> void:
	var session := _make_session()
	if session == null:
		return
	var initial := session.get_federation_report()
	var riverside_before := float(initial["communities"][0]["stocks"].get("food", 0.0))
	var forest_wood_before := float(initial["communities"][1]["stocks"].get("wood", 0.0))
	var quarry_stone_before := float(initial["communities"][2]["stocks"].get("stone", 0.0))
	session.advance(100.0)
	var report := session.get_federation_report()
	var riverside := _community(report, "riverside")
	var forest := _community(report, "forest_coop")
	var quarry := _community(report, "quarry_commune")
	assert_almost_eq(float(riverside.stocks.food), riverside_before + 4.0, 0.0011)
	assert_almost_eq(float(riverside.stocks.tools),
		float(session.get_community_stock("riverside", "tools")), 0.0011)
	assert_true(float(riverside.stocks.tools) < 10.0, "tools consumed")
	assert_true(float(riverside.stocks.energy) < 6.0, "energy consumed")
	assert_almost_eq(float(forest.stocks.wood), forest_wood_before + 4.0, 0.0011)
	assert_almost_eq(float(quarry.stocks.stone), quarry_stone_before + 3.0, 0.0011)

	# Depriving one community's need only pauses that community.
	var tools_index := session.data.resource_ids.find("tools")
	assert_true(tools_index >= 0)
	session.state.federation["communities"]["riverside"]["stocks"]["tools"] = 0.0
	var food_before := session.get_community_stock("riverside", "food")
	var forest_before := session.get_community_stock("forest_coop", "wood")
	session.advance(10.0)
	assert_almost_eq(session.get_community_stock("riverside", "food"), food_before, 0.0001,
		"riverside pauses production without tools")
	assert_almost_eq(session.get_community_stock("forest_coop", "wood"),
		forest_before + 0.4, 0.0011, "other community keeps autonomy/production")
	var paused := _community(session.get_federation_report(), "riverside")
	assert_true(not bool(paused.get("producing", true)), "riverside shown paused")


func test_explicit_transfers_and_autonomy() -> void:
	var session := _make_session()
	if session == null:
		return
	_set_stocks(session)
	session.state.federation["communities"]["riverside"]["stocks"]["tools"] = 10.0
	session.state.federation["communities"]["forest_coop"]["stocks"]["tools"] = 7.0
	var river_food_before := session.get_community_stock("riverside", "food")
	var forest_food_before := session.get_community_stock("forest_coop", "food")
	var home_tools := session.state.get_stock("tools")
	var sent := session.transfer_to_community("riverside", "tools", 5.0)
	assert_true(bool(sent.get("ok", false)), "send transfer succeeds")
	assert_almost_eq(session.state.get_stock("tools"), home_tools - 5.0, 0.0001)
	assert_almost_eq(session.get_community_stock("riverside", "tools"), 15.0, 0.0001)
	assert_almost_eq(session.get_community_stock("forest_coop", "tools"), 7.0, 0.0001,
		"other community stocks unchanged")

	var home_food := session.state.get_stock("food")
	var received := session.transfer_from_community("riverside", "food", 10.0)
	assert_true(bool(received.get("ok", false)), "request transfer succeeds")
	assert_almost_eq(session.state.get_stock("food"), home_food + 10.0, 0.0001)
	assert_almost_eq(session.get_community_stock("riverside", "food"),
		river_food_before - 10.0, 0.0001)
	assert_almost_eq(session.get_community_stock("forest_coop", "food"),
		forest_food_before, 0.0001)

	var too_much := session.transfer_from_community("riverside", "food", 1000.0)
	assert_true(not bool(too_much.get("ok", true)), "cannot take more than partner owns")
	assert_almost_eq(session.get_community_stock("riverside", "food"),
		river_food_before - 10.0, 0.0001)
	session.state.federation["communities"]["riverside"]["stocks"]["food"] = 98.0
	var overflow := session.transfer_to_community("riverside", "food", 5.0)
	assert_true(not bool(overflow.get("ok", true)), "partner capacity enforced")
	assert_almost_eq(session.get_community_stock("riverside", "food"), 98.0, 0.0001)
	assert_true(not bool(session.transfer_to_community("riverside", "food", 0.0)
		.get("ok", true)), "non-positive transfer rejected")
	assert_true(not bool(session.transfer_to_community("unknown", "food", 1.0)
		.get("ok", true)), "unknown community rejected")


func test_shared_projects_governance_costs_and_modifiers() -> void:
	var session := _make_session()
	if session == null:
		return
	_set_stocks(session)
	var locked := session.complete_federation_project("intercommunity_tool_library")
	assert_true(not bool(locked.get("ok", true)), "project locked before council")
	assert_true(str(locked.get("message", "")).contains("federation council"))

	var council := session.complete_federation_project("federation_council")
	assert_true(bool(council.get("ok", false)), "federation council completed")
	assert_almost_eq(session.state.get_stock("knowledge"), 80.0, 0.0001)
	assert_almost_eq(session.state.get_stock("construction_materials"), 92.0, 0.0001)
	assert_true(session.is_federation_project_completed("federation_council"))
	assert_almost_eq(
		float(session.get_active_modifiers().get("coordination_bonus", 0.0)),
		0.05,
		0.0001
	)
	assert_true(not bool(session.complete_federation_project("federation_council")
		.get("ok", true)), "project once only")

	var tools_before := session.state.get_stock("tools")
	var mats_before := session.state.get_stock("construction_materials")
	var library := session.complete_federation_project("intercommunity_tool_library")
	assert_true(bool(library.get("ok", false)), "tool library completed")
	assert_almost_eq(session.state.get_stock("tools"), tools_before - 10.0, 0.0001)
	assert_almost_eq(session.state.get_stock("construction_materials"),
		mats_before - 8.0, 0.0001)
	assert_almost_eq(
		float(session.get_active_modifiers().get("production_multiplier", 0.0)),
		1.03,
		0.0001
	)
	assert_almost_eq(float(session.get_production_rates().get("food", 0.0)),
		0.20 * 1.03, 0.000001)

	var seed_bank := session.complete_federation_project("shared_seed_bank")
	assert_true(bool(seed_bank.get("ok", false)), "seed bank completed")
	assert_almost_eq(
		float(session.get_active_modifiers().get("food_consumption_multiplier", 0.0)),
		0.97,
		0.0001
	)
	assert_almost_eq(float(session.get_consumption_rates().get("food", 0.0)),
		0.04 * 0.97, 0.000001)

	var poor := _make_session()
	if poor != null:
		_set_stocks(poor)
		poor.state.stocks["knowledge"] = 5.0
		var poor_knowledge_before := poor.state.get_stock("knowledge")
		var poor_mats_before := poor.state.get_stock("construction_materials")
		var failed := poor.complete_federation_project("federation_council")
		assert_true(not bool(failed.get("ok", true)), "missing project resources rejected")
		assert_almost_eq(poor.state.get_stock("knowledge"), poor_knowledge_before, 0.0001,
			"failed project does not spend knowledge")
		assert_almost_eq(poor.state.get_stock("construction_materials"), poor_mats_before, 0.0001,
			"failed project does not spend construction materials")
		assert_true(not poor.is_federation_project_completed("federation_council"))
	assert_true(not bool(session.complete_federation_project("unknown").get("ok", true)))


func test_transfer_clamps_tolerated_overflow_and_save_remains_valid() -> void:
	_cleanup()
	var data := GameData.load_from_file(DATA_PATH)
	if data == null:
		return
	var session := GameSession.new(data)
	_set_stocks(session)
	session.state.stocks["wood"] = 150.0
	session.state.federation["communities"]["riverside"]["stocks"]["wood"] = 0.0
	# Within EPSILON tolerance of capacity: must clamp stored amount and remove
	# exactly the same amount from home so save validation stays valid.
	var sent := session.transfer_to_community("riverside", "wood", 100.0000005)
	assert_true(bool(sent.get("ok", false)), "tolerated near-full transfer handled")
	assert_almost_eq(session.get_community_stock("riverside", "wood"), 100.0, 0.0001)
	assert_almost_eq(session.state.get_stock("wood"), 50.0, 0.0001)
	assert_true(session.save_to_file(TEST_SAVE_PATH, 1000.0))
	var restored := GameSession.new(data)
	assert_true(restored.load_from_file(TEST_SAVE_PATH, 1000.0),
		"clamped transfer state reloads safely")
	assert_almost_eq(restored.get_community_stock("riverside", "wood"), 100.0, 0.0001)
	_cleanup()


func test_full_partner_does_not_waste_inputs() -> void:
	var session := _make_session()
	if session == null:
		return
	session.state.federation["communities"]["riverside"]["stocks"]["food"] = 99.9
	session.state.federation["communities"]["riverside"]["stocks"]["tools"] = 10.0
	session.state.federation["communities"]["riverside"]["stocks"]["energy"] = 6.0
	session.advance(100.0)
	# Only 0.1 food fits, so production factor is 0.1/4.0 = 0.025 and inputs
	# scale by the same factor (tools -0.005, energy -0.0025).
	assert_almost_eq(session.get_community_stock("riverside", "food"), 100.0, 0.0001)
	assert_almost_eq(session.get_community_stock("riverside", "tools"), 9.995, 0.0001)
	assert_almost_eq(session.get_community_stock("riverside", "energy"), 5.9975, 0.0001)
	# Once full, further time consumes no inputs and produces no output.
	session.advance(100.0)
	assert_almost_eq(session.get_community_stock("riverside", "food"), 100.0, 0.0001)
	assert_almost_eq(session.get_community_stock("riverside", "tools"), 9.995, 0.0001)
	assert_almost_eq(session.get_community_stock("riverside", "energy"), 5.9975, 0.0001)


func test_federation_save_roundtrip_migration_validation() -> void:
	_cleanup()
	var data := GameData.load_from_file(DATA_PATH)
	if data == null:
		return
	var session := GameSession.new(data)
	_set_stocks(session)
	assert_true(bool(session.transfer_to_community("riverside", "tools", 3.0).get("ok", false)))
	assert_true(bool(session.complete_federation_project("federation_council").get("ok", false)))
	assert_true(session.save_to_file(TEST_SAVE_PATH, 1000.0))
	var restored := GameSession.new(data)
	assert_true(restored.load_from_file(TEST_SAVE_PATH, 1000.0))
	assert_almost_eq(restored.get_community_stock("riverside", "tools"), 13.0, 0.0001)
	assert_true(restored.is_federation_project_completed("federation_council"))
	assert_almost_eq(
		float(restored.get_active_modifiers().get("coordination_bonus", 0.0)),
		0.05,
		0.0001
	)

	var v9_payload := SaveManager.serialize(session.state, data)
	var v8_payload := v9_payload.duplicate(true)
	v8_payload["schema_version"] = 8
	v8_payload.erase("federation")
	var migrated := SaveManager.deserialize(v8_payload, data)
	assert_true(migrated != null, "v8 save migrates")
	if migrated != null:
		assert_almost_eq(migrated.federation["communities"]["riverside"]["stocks"]["food"],
			40.0, 0.0001, "v8 migration gets initial partner stocks")
		assert_true(migrated.federation["projects"].is_empty())

	var missing := v9_payload.duplicate(true)
	missing.erase("federation")
	assert_true(SaveManager.deserialize(missing, data) == null,
		"v9 missing federation rejected")
	var bad_stock := v9_payload.duplicate(true)
	bad_stock["federation"]["communities"]["riverside"]["stocks"]["food"] = "lots"
	assert_true(SaveManager.deserialize(bad_stock, data) == null,
		"v9 non-numeric community stock rejected")
	var overflow := v9_payload.duplicate(true)
	overflow["federation"]["communities"]["riverside"]["stocks"]["food"] = 150.0
	assert_true(SaveManager.deserialize(overflow, data) == null,
		"v9 over-capacity community stock rejected")
	var bad_project := v9_payload.duplicate(true)
	bad_project["federation"]["projects"]["federation_council"] = "yes"
	assert_true(SaveManager.deserialize(bad_project, data) == null,
		"v9 non-boolean project state rejected")
	var unknown_project := v9_payload.duplicate(true)
	unknown_project["federation"]["projects"]["future_project"] = true
	var unknown_state := SaveManager.deserialize(unknown_project, data)
	assert_true(unknown_state != null, "unknown project ignored safely")
	_cleanup()
