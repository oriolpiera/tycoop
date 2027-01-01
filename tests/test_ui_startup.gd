extends "res://tests/test_case.gd"

const DATA_PATH := "res://data/economy.json"
const TEST_SAVE_PATH := "user://test_ui_startup_save.json"
const FAIL_DIR := "user://test_ui_save_failure_dir"
const FAIL_SAVE_PATH := "user://test_ui_save_failure_dir/save.json"


func _make_data() -> GameData:
	var data := GameData.load_from_file(DATA_PATH)
	assert_true(data != null, "economy data must load")
	return data


func _cleanup() -> void:
	for suffix in ["", ".tmp", ".bak"]:
		var path: String = TEST_SAVE_PATH + str(suffix)
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


func _cleanup_failure_paths() -> void:
	var tmp_dir: String = FAIL_SAVE_PATH + ".tmp"
	if DirAccess.dir_exists_absolute(tmp_dir):
		DirAccess.remove_absolute(tmp_dir)
	for suffix in ["", ".tmp", ".bak"]:
		var path: String = FAIL_SAVE_PATH + str(suffix)
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	if DirAccess.dir_exists_absolute(FAIL_DIR):
		DirAccess.remove_absolute(FAIL_DIR)


func _prepare_blocked_save(food_stock: float) -> float:
	_cleanup_failure_paths()
	var data := _make_data()
	if data == null:
		return -1.0
	var dir_error := DirAccess.make_dir_recursive_absolute(FAIL_DIR)
	assert_true(dir_error == OK or dir_error == ERR_ALREADY_EXISTS, "save dir created")
	var seed_session := GameSession.new(data)
	seed_session.state.stocks["food"] = food_stock
	var now := TimeService.now_unix()
	assert_true(seed_session.save_to_file(FAIL_SAVE_PATH, now))
	var blocker_error := DirAccess.make_dir_recursive_absolute(FAIL_SAVE_PATH + ".tmp")
	assert_true(
		blocker_error == OK or blocker_error == ERR_ALREADY_EXISTS,
		"blocking directory created at temp path"
	)
	return now


func test_session_keeps_loaded_state_and_exposes_save_failure() -> void:
	var now := _prepare_blocked_save(55.0)
	if now < 0.0:
		return
	var data := _make_data()
	var loader := GameSession.new(data)
	assert_true(loader.load_from_file(FAIL_SAVE_PATH, now),
		"load succeeds even when immediate save fails")
	assert_almost_eq(loader.state.get_stock("food"), 55.0, 0.0001, "loaded state kept")
	assert_true(loader.last_save_failed, "save failure exposed separately")

	var blocker: String = FAIL_SAVE_PATH + ".tmp"
	if DirAccess.dir_exists_absolute(blocker):
		DirAccess.remove_absolute(blocker)
	assert_true(loader.save_to_file(FAIL_SAVE_PATH, now), "save works after blocker removed")
	assert_true(not loader.last_save_failed, "failure flag clears on successful save")
	_cleanup_failure_paths()


func test_screen_surfaces_save_failure_warning() -> void:
	var now := _prepare_blocked_save(55.0)
	if now < 0.0:
		return
	var scene: PackedScene = load("res://scenes/settlement/settlement_screen.tscn")
	var screen: Control = scene.instantiate()
	screen.set("save_path", FAIL_SAVE_PATH)
	screen.call("_ready")
	var session = screen.get("_session")
	assert_true(session != null, "screen creates a session")
	if session != null:
		assert_almost_eq(session.state.get_stock("food"), 55.0, 0.0001, "state kept")
		assert_true(session.last_save_failed, "save failure exposed")

	var labels: Array[Node] = screen.find_children("*", "Label", true, false)
	var joined := "\n".join(labels.map(func(label: Node) -> String: return (label as Label).text))
	assert_true(joined.contains("saving failed"), "startup warning shown")

	screen.set("_message_time", 0.001)
	screen.call("_process", 0.016)
	var labels_after: Array[Node] = screen.find_children("*", "Label", true, false)
	var joined_after := "\n".join(
		labels_after.map(func(label: Node) -> String: return (label as Label).text)
	)
	assert_true(joined_after.contains("Saving failed"), "persistent save warning remains")

	screen.free()
	_cleanup_failure_paths()


func test_storehouse_ui_describes_storage_bonuses() -> void:
	_cleanup()
	var data := _make_data()
	if data == null:
		return
	var scene: PackedScene = load("res://scenes/settlement/settlement_screen.tscn")
	var screen: Control = scene.instantiate()
	screen.set("save_path", TEST_SAVE_PATH)
	screen.call("_ready")
	var labels: Array[Node] = screen.find_children("*", "Label", true, false)
	var joined := "\n".join(labels.map(func(label: Node) -> String: return (label as Label).text))
	assert_true(joined.contains("Storage per level:"), "storehouse per-level storage shown")
	assert_true(joined.contains("+100 food"), "storehouse food bonus shown")
	assert_true(joined.contains("+50 tools"), "storehouse tools bonus shown")
	var contribution := str(screen.call(
		"_describe_contribution",
		data.buildings["storehouse"],
		2,
		{}
	))
	assert_true(contribution.contains("storage:"), "built storehouse contribution shown")
	assert_true(contribution.contains("+200 food"), "doubled food storage bonus shown")
	assert_true(contribution.contains("+100 tools"), "doubled tools storage bonus shown")
	screen.free()
	_cleanup()


func test_assembly_view_elements_exist() -> void:
	_cleanup()
	var data := _make_data()
	if data == null:
		return
	var scene: PackedScene = load("res://scenes/settlement/settlement_screen.tscn")
	var screen: Control = scene.instantiate()
	screen.set("save_path", TEST_SAVE_PATH)
	screen.call("_ready")
	var labels: Array[Node] = screen.find_children("*", "Label", true, false)
	var joined := "\n".join(labels.map(func(label: Node) -> String: return (label as Label).text))
	for needle in [
		"Governance indicators",
		"Policy settings",
		"Organizational approaches",
		"Democratic planning",
		"Worker cooperatives",
		"Self-management and federation",
		"Representative institutions",
		"Locked",
		"Proposals",
		"Events",
		"Participation: 10%",
		"Coordination: 10%",
		"Active effects: none",
		"Build an Assembly hall",
	]:
		assert_true(joined.contains(needle), "assembly UI contains: %s" % needle)
	var effect := str(screen.call("_describe_effect", data.buildings["assembly_hall"]))
	assert_true(effect.contains("+30% participation"), "assembly effect participation")
	assert_true(effect.contains("+35% coordination"), "assembly effect coordination")
	var contribution := str(screen.call(
		"_describe_contribution",
		data.buildings["assembly_hall"],
		2,
		{}
	))
	assert_true(contribution.contains("+60% participation"), "level 2 participation")
	assert_true(contribution.contains("+70% coordination"), "level 2 coordination")
	screen.free()
	_cleanup()


func test_active_effects_include_approach_overhead() -> void:
	_cleanup()
	var scene: PackedScene = load("res://scenes/settlement/settlement_screen.tscn")
	var screen: Control = scene.instantiate()
	screen.set("save_path", TEST_SAVE_PATH)
	screen.call("_ready")
	var session = screen.get("_session")
	assert_true(session != null, "screen creates a session")
	if session == null:
		screen.free()
		return
	for resource_id in session.data.resource_ids:
		session.state.stocks[resource_id] = 120.0
	assert_true(bool(session.build("assembly_hall").get("ok", false)))
	for approach_id in session.data.governance.approach_ids:
		assert_true(bool(session.set_approach_active(approach_id, true).get("ok", false)))
	screen.call("_refresh_ui")
	var labels: Array[Node] = screen.find_children("*", "Label", true, false)
	var joined := "\n".join(labels.map(func(label: Node) -> String: return (label as Label).text))
	assert_true(joined.contains("Coordination: 41%"), "indicator includes overhead")
	assert_true(
		joined.contains(
			"Active effects: Production +5%, Food use -8%, Storage +10%, Participation +12%, Coordination -4% (including 15% combination overhead)"
		),
		"active effects show net coordination including overhead: %s" % joined
	)
	screen.free()
	_cleanup()


func test_research_view_elements_exist() -> void:
	_cleanup()
	var scene: PackedScene = load("res://scenes/settlement/settlement_screen.tscn")
	var screen: Control = scene.instantiate()
	screen.set("save_path", TEST_SAVE_PATH)
	screen.call("_ready")
	var labels: Array[Node] = screen.find_children("*", "Label", true, false)
	var joined := "\n".join(labels.map(func(label: Node) -> String: return (label as Label).text))
	for needle in [
		"Research",
		"Completed research: 0 / 9",
		"Food systems",
		"Education and knowledge",
		"Organization and coordination",
		"Automation and work",
		"Ecology and circularity",
		"Crop rotation",
		"Public education",
		"Season extension",
		"Shared learning",
		"Participatory planning",
		"Advanced machinery",
		"Automation",
		"Circular repair",
		"Renewable grid",
		"Learning centre",
		"Community library",
		"Greenhouse",
		"Requires research: Public education",
		"Requires research: Season extension",
		"Missing: 25 more knowledge",
	]:
		assert_true(joined.contains(needle), "research UI contains: %s" % needle)
	screen.free()
	_cleanup()


func test_services_ui_and_effect_text() -> void:
	_cleanup()
	var data := _make_data()
	if data == null:
		return
	var scene: PackedScene = load("res://scenes/settlement/settlement_screen.tscn")
	var screen: Control = scene.instantiate()
	screen.set("save_path", TEST_SAVE_PATH)
	screen.call("_ready")
	var labels: Array[Node] = screen.find_children("*", "Label", true, false)
	var joined := "\n".join(labels.map(func(label: Node) -> String: return (label as Label).text))
	for needle in [
		"Public services",
		"Covered: 0 / 4",
		"Healthcare: 0% (Unmet)",
		"Education: 0% (Unmet)",
		"Culture: 0% (Unmet)",
		"Shared mobility: 0% (Unmet)",
		"Time autonomy: 25%",
	]:
		assert_true(joined.contains(needle), "services UI contains: %s" % needle)
	var effect := str(screen.call("_describe_effect", data.buildings["clinic"]))
	assert_true(effect.contains("healthcare coverage for 6 people per level"),
		"clinic effect describes coverage")
	var session = screen.get("_session")
	session.state.set_level("clinic", 2)
	var unstaffed := str(screen.call(
		"_describe_contribution",
		data.buildings["clinic"],
		2,
		{}
	))
	assert_true(unstaffed.contains("healthcare coverage: 0 people"),
		"unstaffed clinic contributes no coverage")
	session.state.set_assigned("clinic", 1)
	var half_staffed := str(screen.call(
		"_describe_contribution",
		data.buildings["clinic"],
		2,
		{}
	))
	assert_true(half_staffed.contains("healthcare coverage: 6 people"),
		"one worker on two slots gives half coverage")
	session.state.set_assigned("clinic", 2)
	var fully_staffed := str(screen.call(
		"_describe_contribution",
		data.buildings["clinic"],
		2,
		{}
	))
	assert_true(fully_staffed.contains("healthcare coverage: 12 people"),
		"fully staffed clinic scales coverage with level")
	screen.free()
	_cleanup()


func test_service_card_applies_service_capacity_multiplier() -> void:
	_cleanup()
	var data := _make_data()
	if data == null:
		return
	var scene: PackedScene = load("res://scenes/settlement/settlement_screen.tscn")
	var screen: Control = scene.instantiate()
	screen.set("save_path", TEST_SAVE_PATH)
	screen.call("_ready")
	var session = screen.get("_session")
	session.state.policies["work_time"] = "care_and_community"
	session.state.set_level("clinic", 1)
	session.state.set_assigned("clinic", 1)
	session.state.population = 8
	var contribution := str(screen.call(
		"_describe_contribution",
		data.buildings["clinic"],
		1,
		{}
	))
	assert_true(contribution.contains("healthcare coverage: 7.2 people"),
		"building contribution includes service capacity multiplier: %s" % contribution)
	var healthcare := {}
	for service in session.get_service_report().get("services", []):
		if str(service.get("id", "")) == "healthcare":
			healthcare = service
	assert_eq(int(healthcare.get("percent", -1)), 90,
		"service coverage report also uses multiplier")
	screen.free()
	_cleanup()


func test_ecology_ui_and_effect_text() -> void:
	_cleanup()
	var data := _make_data()
	if data == null:
		return
	var scene: PackedScene = load("res://scenes/settlement/settlement_screen.tscn")
	var screen: Control = scene.instantiate()
	screen.set("save_path", TEST_SAVE_PATH)
	screen.call("_ready")
	var labels: Array[Node] = screen.find_children("*", "Label", true, false)
	var joined := "\n".join(labels.map(func(label: Node) -> String: return (label as Label).text))
	for needle in [
		"Ecology",
		"Ecosystem health: 75% (Healthy)",
		"Forest health: 75% (Healthy)",
		"Soil health: 75% (Healthy)",
		"Air quality: 80% (Healthy)",
		"Biodiversity: 70% (Healthy)",
	]:
		assert_true(joined.contains(needle), "ecology UI contains: %s" % needle)
	var effect := str(screen.call("_describe_effect", data.buildings["forestry"]))
	assert_true(effect.contains("Ecology:"), "forestry effect lists ecology")
	assert_true(effect.contains("forest health -"), "forestry effect lists forest impact")
	screen.free()
	_cleanup()


func test_federation_view_elements_exist() -> void:
	_cleanup()
	var scene: PackedScene = load("res://scenes/settlement/settlement_screen.tscn")
	var screen: Control = scene.instantiate()
	screen.set("save_path", TEST_SAVE_PATH)
	screen.call("_ready")
	var labels: Array[Node] = screen.find_children("*", "Label", true, false)
	var joined := "\n".join(labels.map(func(label: Node) -> String: return (label as Label).text))
	for needle in [
		"Federation",
		"Federation council",
		"Member communities",
		"Riverside growers",
		"Food growers",
		"Forest cooperative",
		"Woodland stewards",
		"Quarry commune",
		"Stone workers",
		"Shared projects",
		"Inter-community tool library",
		"Shared seed bank",
	]:
		assert_true(joined.contains(needle), "federation UI contains: %s" % needle)
	var buttons: Array[Node] = screen.find_children("*", "Button", true, false)
	var button_texts: Array[String] = []
	for button in buttons:
		button_texts.append((button as Button).text)
	assert_true(button_texts.has("Send 5 tools"), "send transfer button present")
	assert_true(button_texts.has("Request 5 food"), "request transfer button present")
	assert_true(button_texts.has("Need resources"), "project action state present")
	screen.free()
	_cleanup()


func test_screen_loads_backup_when_main_save_is_missing() -> void:
	_cleanup()
	var data := _make_data()
	if data == null:
		return
	var seed_session := GameSession.new(data)
	seed_session.state.stocks["food"] = 50.0
	var now := TimeService.now_unix()
	assert_true(seed_session.save_to_file(TEST_SAVE_PATH, now))
	assert_eq(
		DirAccess.rename_absolute(TEST_SAVE_PATH, TEST_SAVE_PATH + ".bak"),
		OK,
		"simulate interrupted replace with only backup present"
	)

	var scene: PackedScene = load("res://scenes/settlement/settlement_screen.tscn")
	var screen: Control = scene.instantiate()
	screen.set("save_path", TEST_SAVE_PATH)
	screen.call("_ready")

	var session = screen.get("_session")
	assert_true(session != null, "screen creates a session")
	if session != null:
		assert_almost_eq(
			session.state.get_stock("food"),
			50.0,
			0.0001,
			"backup settlement loaded instead of a fresh one"
		)
	assert_true(FileAccess.file_exists(TEST_SAVE_PATH),
		"main save recreated from backup on load")
	var labels: Array[Node] = screen.find_children("*", "Label", true, false)
	var joined := "\n".join(labels.map(func(label: Node) -> String: return (label as Label).text))
	assert_true(joined.contains("Saved settlement loaded."), "load feedback shown")

	screen.free()
	_cleanup()
