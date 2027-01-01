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
var constructions: Dictionary = {}
var collection_progress: Dictionary = {}
var collection_ready: Dictionary = {}
var placements: Dictionary = {}
var unlocked_plots: Array = []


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


func has_construction(building_id: String) -> bool:
	return constructions.has(building_id)


func get_construction(building_id: String) -> Dictionary:
	var value: Variant = constructions.get(building_id)
	if value is Dictionary:
		return value
	return {}


func get_collection_progress(building_id: String) -> float:
	return float(collection_progress.get(building_id, 0.0))


func set_collection_progress(building_id: String, progress: float) -> void:
	if progress <= 0.0:
		collection_progress.erase(building_id)
	else:
		collection_progress[building_id] = progress


func get_collection_ready(building_id: String) -> int:
	return int(collection_ready.get(building_id, 0))


func set_collection_ready(building_id: String, count: int) -> void:
	if count <= 0:
		collection_ready.erase(building_id)
	else:
		collection_ready[building_id] = count
