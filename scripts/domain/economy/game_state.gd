class_name GameState
extends RefCounted

var stocks: Dictionary = {}
var buildings: Dictionary = {}


static func create_initial(data: GameData) -> GameState:
	var state := GameState.new()
	for resource_id in data.resource_ids:
		state.stocks[resource_id] = float(data.starting_stocks.get(resource_id, 0.0))
	for building_id in data.building_ids:
		var level := int(data.starting_buildings.get(building_id, 0))
		if level > 0:
			state.buildings[building_id] = level
	return state


func get_stock(resource_id: String) -> float:
	return float(stocks.get(resource_id, 0.0))


func get_level(building_id: String) -> int:
	return int(buildings.get(building_id, 0))


func set_level(building_id: String, level: int) -> void:
	if level <= 0:
		buildings.erase(building_id)
	else:
		buildings[building_id] = level
