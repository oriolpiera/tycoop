class_name GameData
extends RefCounted

const SUPPORTED_DATA_VERSION := 1

var data_version: int = 0
var resource_ids: Array[String] = []
var resources: Dictionary = {}
var building_ids: Array[String] = []
var buildings: Dictionary = {}
var starting_stocks: Dictionary = {}
var starting_buildings: Dictionary = {}


static func load_from_file(path: String) -> GameData:
	if not FileAccess.file_exists(path):
		push_error("Game data file does not exist: %s" % path)
		return null
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		push_error("Game data file is empty: %s" % path)
		return null
	var parser := JSON.new()
	if parser.parse(text) != OK:
		push_error("Invalid JSON in game data %s: %s" % [path, parser.get_error_message()])
		return null
	return from_dict(parser.data)


static func from_dict(raw: Variant) -> GameData:
	if not raw is Dictionary:
		return null
	var payload: Dictionary = raw
	var data := GameData.new()

	var version_value: Variant = payload.get("version")
	if not (version_value is int or version_value is float):
		return null
	var version_number := float(version_value)
	if version_number != floorf(version_number) or int(version_number) != SUPPORTED_DATA_VERSION:
		return null
	data.data_version = int(version_number)

	var resources_value: Variant = payload.get("resources")
	if not resources_value is Array:
		return null
	for item in resources_value:
		var definition := ResourceDefinition.from_dict(item)
		if definition == null or data.resources.has(definition.id):
			return null
		data.resources[definition.id] = definition
		data.resource_ids.append(definition.id)
	if data.resource_ids.is_empty():
		return null

	var buildings_value: Variant = payload.get("buildings")
	if not buildings_value is Array:
		return null
	for item in buildings_value:
		var definition := BuildingDefinition.from_dict(item)
		if definition == null or data.buildings.has(definition.id):
			return null
		for resource_id in definition.base_cost:
			if not data.resources.has(resource_id):
				return null
		for resource_id in definition.outputs:
			if not data.resources.has(resource_id):
				return null
		data.buildings[definition.id] = definition
		data.building_ids.append(definition.id)
	if data.building_ids.is_empty():
		return null

	var stocks_value: Variant = payload.get("starting_stocks", {})
	if not stocks_value is Dictionary:
		return null
	for resource_id in data.resource_ids:
		data.starting_stocks[resource_id] = 0.0
	for resource_id in stocks_value:
		if not resource_id is String or not data.resources.has(resource_id):
			return null
		var amount: Variant = stocks_value[resource_id]
		if not (amount is int or amount is float):
			return null
		var amount_number := float(amount)
		if amount_number < 0.0 or not is_finite(amount_number):
			return null
		data.starting_stocks[resource_id] = amount_number

	var buildings_start_value: Variant = payload.get("starting_buildings", {})
	if not buildings_start_value is Dictionary:
		return null
	for building_id in buildings_start_value:
		if not building_id is String or not data.buildings.has(building_id):
			return null
		var level_value: Variant = buildings_start_value[building_id]
		if not (level_value is int or level_value is float):
			return null
		var level_number := float(level_value)
		if level_number < 1.0 or level_number != floorf(level_number):
			return null
		data.starting_buildings[building_id] = int(level_number)

	return data
