class_name SaveManager
extends RefCounted

const DEFAULT_PATH := "user://savegame.json"
const SCHEMA_VERSION := 2


static func serialize(state: GameState, data: GameData) -> Dictionary:
	var stocks: Dictionary = {}
	for resource_id in data.resource_ids:
		stocks[resource_id] = state.get_stock(resource_id)
	var buildings: Dictionary = {}
	for building_id in data.building_ids:
		var level := state.get_level(building_id)
		if level > 0:
			buildings[building_id] = level
	var assignments: Dictionary = {}
	for building_id in data.building_ids:
		var assigned := state.get_assigned(building_id)
		if assigned > 0:
			assignments[building_id] = assigned
	return {
		"schema_version": SCHEMA_VERSION,
		"stocks": stocks,
		"buildings": buildings,
		"population": state.population,
		"assignments": assignments,
		"growth_progress": state.growth_progress,
		"simulation_remainder": state.simulation_remainder,
	}


static func deserialize(payload: Variant, data: GameData) -> GameState:
	if not payload is Dictionary:
		return null
	var raw: Dictionary = payload

	var version_value: Variant = raw.get("schema_version")
	if not (version_value is int or version_value is float):
		return null
	var version_number := float(version_value)
	if not is_finite(version_number) or version_number != floorf(version_number):
		return null
	var version := int(version_number)
	if version == 1:
		return _migrate_v1(raw, data)
	if version != SCHEMA_VERSION:
		return null
	return _deserialize_v2(raw, data)


static func _deserialize_v2(raw: Dictionary, data: GameData) -> GameState:
	var stocks_value: Variant = _parse_stocks(raw.get("stocks"), data)
	if not stocks_value is Dictionary:
		return null
	var buildings_value: Variant = _parse_buildings(raw.get("buildings"), data)
	if not buildings_value is Dictionary:
		return null

	var state := GameState.new()
	state.stocks = stocks_value
	state.buildings = buildings_value

	var population_value: Variant = raw.get("population")
	if not (population_value is int or population_value is float):
		return null
	var population_number := float(population_value)
	if population_number < 0.0 or not is_finite(population_number):
		return null
	if population_number != floorf(population_number):
		return null
	state.population = int(population_number)

	var assignments_value: Variant = raw.get("assignments")
	if not assignments_value is Dictionary:
		return null
	var assignments_raw: Dictionary = assignments_value
	for building_id in assignments_raw:
		if not building_id is String:
			continue
		if not data.buildings.has(building_id):
			continue
		var assigned_value: Variant = assignments_raw[building_id]
		if not (assigned_value is int or assigned_value is float):
			return null
		var assigned_number := float(assigned_value)
		if not is_finite(assigned_number) or assigned_number != floorf(assigned_number):
			return null
		if assigned_number < 0.0:
			return null
		var assigned := int(assigned_number)
		if assigned == 0:
			continue
		if state.get_level(building_id) <= 0:
			return null
		var capacity := EconomySimulator.get_worker_capacity(data, state, building_id)
		if assigned > capacity:
			return null
		state.assignments[building_id] = assigned
	if EconomySimulator.get_assigned_workers(data, state) \
			> EconomySimulator.get_workforce(data, state):
		return null

	var growth_value: Variant = raw.get("growth_progress", 0.0)
	if not (growth_value is int or growth_value is float):
		return null
	var growth_number := float(growth_value)
	if growth_number < 0.0 or not is_finite(growth_number):
		return null
	state.growth_progress = growth_number

	var remainder_value: Variant = raw.get("simulation_remainder", 0.0)
	if not (remainder_value is int or remainder_value is float):
		return null
	var remainder_number := float(remainder_value)
	if remainder_number < 0.0 or not is_finite(remainder_number):
		return null
	if remainder_number >= EconomySimulator.FIXED_STEP + 0.0001:
		return null
	state.simulation_remainder = remainder_number

	return state


static func _migrate_v1(raw: Dictionary, data: GameData) -> GameState:
	var stocks_value: Variant = _parse_stocks(raw.get("stocks"), data)
	if not stocks_value is Dictionary:
		return null
	var buildings_value: Variant = _parse_buildings(raw.get("buildings"), data)
	if not buildings_value is Dictionary:
		return null

	var state := GameState.create_initial(data)
	state.stocks = stocks_value
	var merged_buildings: Dictionary = {}
	var old_buildings: Dictionary = buildings_value
	for building_id in old_buildings:
		merged_buildings[building_id] = int(old_buildings[building_id])
	for building_id in data.starting_buildings:
		var starting_level := int(data.starting_buildings[building_id])
		if int(merged_buildings.get(building_id, 0)) < starting_level:
			merged_buildings[building_id] = starting_level
	state.buildings = merged_buildings

	var initial_assignments := state.assignments.duplicate()
	state.assignments = {}
	for building_id in initial_assignments:
		var assigned := int(initial_assignments[building_id])
		if state.get_level(building_id) <= 0:
			continue
		var capacity := EconomySimulator.get_worker_capacity(data, state, building_id)
		if assigned > 0 and assigned <= capacity:
			state.assignments[building_id] = assigned
	if EconomySimulator.get_assigned_workers(data, state) \
			> EconomySimulator.get_workforce(data, state):
		state.assignments = {}
	state.growth_progress = 0.0
	state.simulation_remainder = 0.0
	return state


static func _parse_stocks(raw_value: Variant, data: GameData) -> Variant:
	if not raw_value is Dictionary:
		return null
	var source: Dictionary = raw_value
	var stocks: Dictionary = {}
	for resource_id in data.resource_ids:
		if not source.has(resource_id):
			return null
		var value: Variant = source[resource_id]
		if not (value is int or value is float):
			return null
		var number := float(value)
		if number < 0.0 or not is_finite(number):
			return null
		stocks[resource_id] = number
	return stocks


static func _parse_buildings(raw_value: Variant, data: GameData) -> Variant:
	if not raw_value is Dictionary:
		return null
	var source: Dictionary = raw_value
	var buildings: Dictionary = {}
	for building_id in source:
		if not building_id is String:
			continue
		if not data.buildings.has(building_id):
			continue
		var value: Variant = source[building_id]
		if not (value is int or value is float):
			return null
		var number := float(value)
		if number < 1.0 or not is_finite(number) or number != floorf(number):
			return null
		buildings[building_id] = int(number)
	return buildings


static func save_to_file(path: String, state: GameState, data: GameData) -> bool:
	var payload := serialize(state, data)
	var tmp_path := path + ".tmp"
	if not path.begins_with("user://") and not path.begins_with("res://"):
		var directory := path.get_base_dir()
		if not directory.is_empty():
			var dir_error := DirAccess.make_dir_recursive_absolute(directory)
			if dir_error != OK and dir_error != ERR_ALREADY_EXISTS:
				return false

	var file := FileAccess.open(tmp_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()

	if FileAccess.file_exists(path):
		var remove_error := DirAccess.remove_absolute(path)
		if remove_error != OK:
			DirAccess.remove_absolute(tmp_path)
			return false
	var rename_error := DirAccess.rename_absolute(tmp_path, path)
	if rename_error != OK:
		DirAccess.remove_absolute(tmp_path)
		return false
	return true


static func load_from_file(path: String, data: GameData) -> GameState:
	if not FileAccess.file_exists(path):
		return null
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		return null
	var parser := JSON.new()
	if parser.parse(text) != OK:
		return null
	return deserialize(parser.data, data)
