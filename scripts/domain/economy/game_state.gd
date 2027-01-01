class_name GameState
extends RefCounted

var stocks: Dictionary = {}
var buildings: Dictionary = {}
var population: int = 0
var assignments: Dictionary = {}
var growth_progress: float = 0.0
var simulation_remainder: float = 0.0
var last_saved_unix_time: float = -1.0
var policies: Dictionary = {}
var proposals: Dictionary = {}
var events: Dictionary = {}
var approaches: Dictionary = {}
var researched: Dictionary = {}
var ecology: Dictionary = {}
var federation: Dictionary = {}
var community_spirit: float = 0.0
var claimed_goals: Dictionary = {}


static func create_initial(data: GameData) -> GameState:
	var state := GameState.new()
	for resource_id in data.resource_ids:
		state.stocks[resource_id] = float(data.starting_stocks.get(resource_id, 0.0))
	for building_id in data.building_ids:
		var level := int(data.starting_buildings.get(building_id, 0))
		if level > 0:
			state.buildings[building_id] = level
	state.population = data.starting_population
	for building_id in data.starting_assignments:
		var assigned := int(data.starting_assignments[building_id])
		if assigned > 0 and state.get_level(building_id) > 0:
			state.assignments[building_id] = assigned
	if data.ecology != null:
		for metric_id in data.ecology.metric_ids:
			var metric: Dictionary = data.ecology.metrics[metric_id]
			state.ecology[metric_id] = float(metric.get("starting_value", 0.0))
	if data.federation != null:
		state.federation = FederationSimulator.create_initial_state(data)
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


func get_assigned(building_id: String) -> int:
	return int(assignments.get(building_id, 0))


func set_assigned(building_id: String, count: int) -> void:
	if count <= 0:
		assignments.erase(building_id)
	else:
		assignments[building_id] = count
