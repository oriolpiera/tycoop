extends "res://tests/test_case.gd"

const DATA_PATH := "res://data/economy.json"
const TEST_SAVE_PATH := "user://test_lacomuna_world.json"


func _make_session() -> GameSession:
	var data := GameData.load_from_file(DATA_PATH)
	assert_true(data != null, "economy data must load")
	if data == null:
		return null
	return GameSession.new(data)


func _fund(session: GameSession) -> void:
	for resource_id in session.data.resource_ids:
		session.state.stocks[resource_id] = session.get_storage_capacity(resource_id)


func _cleanup() -> void:
	for suffix in ["", ".tmp", ".bak"]:
		var path: String = TEST_SAVE_PATH + str(suffix)
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


func test_automatic_build_checks_free_spaced_plot_before_charging() -> void:
	_cleanup()
	var session := _make_session()
	if session == null:
		return
	_fund(session)
	session.ensure_world_layout()
	var extra_placements := [
		["forestry", 4, 1],
		["quarry", 1, 4],
		["workshop", 3, 5],
		["storehouse", 5, 5],
	]
	for entry in extra_placements:
		var placed := session.start_build_at(str(entry[0]), int(entry[1]), int(entry[2]))
		assert_true(bool(placed.get("ok", false)),
			"spaced plot filled for %s" % str(entry[0]))
	assert_true(session.get_placeable_tiles().is_empty(),
		"initial unlocked land is full at minimum spacing")
	assert_true(session.is_building_unlocked("energy"), "energy unlocked at start")
	var before: Dictionary = {}
	for resource_id in session.data.resource_ids:
		before[resource_id] = session.state.get_stock(resource_id)
	var denied := session.start_build("energy")
	assert_true(not bool(denied.get("ok", true)),
		"automatic build rejected when no spaced plot is free")
	assert_true(str(denied.get("message", "")).contains("plot"),
		"rejection explains missing plot space")
	assert_true(str(denied.get("message", "")).contains("Unlock"),
		"rejection tells player to unlock land")
	assert_true(not session.has_construction("energy"),
		"denied build does not start construction")
	assert_true(not session.state.placements.has("energy"),
		"denied build does not reserve a plot")
	for resource_id in session.data.resource_ids:
		assert_almost_eq(
			session.state.get_stock(resource_id),
			float(before[resource_id]),
			0.0001,
			"denied build did not charge %s" % resource_id
		)

	var open_session := _make_session()
	if open_session == null:
		return
	_fund(open_session)
	open_session.ensure_world_layout()
	var started := open_session.start_build("forestry")
	assert_true(bool(started.get("ok", false)), "automatic build works with space")
	var forestry_tile := open_session.get_building_tile("forestry")
	assert_true(forestry_tile.x >= 0, "automatic build is placed on the map")
	assert_true(
		maxi(
			absi(forestry_tile.x - open_session.get_building_tile("garden").x),
			absi(forestry_tile.y - open_session.get_building_tile("garden").y)
		) >= open_session.data.world_building_min_distance,
		"automatic build respects spacing"
	)
	_cleanup()


func test_legacy_layout_fallback_keeps_all_existing_buildings_on_map() -> void:
	_cleanup()
	var session := _make_session()
	if session == null:
		return
	for building_id in session.data.building_ids:
		session.state.set_level(building_id, 1)
	session.ensure_world_layout()
	var occupied: Dictionary = {}
	for building_id in session.data.building_ids:
		var tile := session.get_building_tile(building_id)
		assert_true(tile.x >= 0 and tile.y >= 0,
			"legacy building %s placed on map" % building_id)
		assert_true(not occupied.has(tile), "legacy placements stay unique")
		occupied[tile] = building_id
		assert_true(session.is_tile_unlocked(tile.x, tile.y),
			"legacy placement on unlocked land")
		assert_eq(session.get_building_at_tile(tile.x, tile.y), building_id)
	assert_eq(occupied.size(), session.data.building_ids.size(),
		"no existing building vanishes from the map")
	_cleanup()
