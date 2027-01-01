class_name SaveManager
extends RefCounted

const DEFAULT_PATH := "user://savegame.json"
const SCHEMA_VERSION := 1


static func serialize(state: GameState, data: GameData) -> Dictionary:
	var stocks: Dictionary = {}
	for resource_id in data.resource_ids:
		stocks[resource_id] = state.get_stock(resource_id)
	var buildings: Dictionary = {}
	for building_id in data.building_ids:
		var level := state.get_level(building_id)
		if level > 0:
			buildings[building_id] = level
	return {
		"schema_version": SCHEMA_VERSION,
		"stocks": stocks,
		"buildings": buildings,
	}


static func deserialize(payload: Variant, data: GameData) -> GameState:
	if not payload is Dictionary:
		return null
	var raw: Dictionary = payload

	var version_value: Variant = raw.get("schema_version")
	if not (version_value is int or version_value is float):
		return null
	var version_number := float(version_value)
	if not is_finite(version_number):
		return null
	if version_number != float(SCHEMA_VERSION):
		return null

	var stocks_value: Variant = raw.get("stocks")
	if not stocks_value is Dictionary:
		return null
	var stocks_raw: Dictionary = stocks_value
	var state := GameState.new()
	for resource_id in data.resource_ids:
		if not stocks_raw.has(resource_id):
			return null
		var amount: Variant = stocks_raw[resource_id]
		if not (amount is int or amount is float):
			return null
		var amount_number := float(amount)
		if amount_number < 0.0 or not is_finite(amount_number):
			return null
		state.stocks[resource_id] = amount_number

	var buildings_value: Variant = raw.get("buildings")
	if not buildings_value is Dictionary:
		return null
	var buildings_raw: Dictionary = buildings_value
	for building_id in buildings_raw:
		if not building_id is String:
			continue
		if not data.buildings.has(building_id):
			continue
		var level_value: Variant = buildings_raw[building_id]
		if not (level_value is int or level_value is float):
			return null
		var level_number := float(level_value)
		if level_number < 1.0 or not is_finite(level_number):
			return null
		if level_number != floorf(level_number):
			return null
		state.buildings[building_id] = int(level_number)

	return state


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
