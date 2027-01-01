class_name GameSession
extends RefCounted

var data: GameData
var state: GameState
var last_offline_summary: Dictionary = {}
var last_save_failed: bool = false


func _init(game_data: GameData) -> void:
	data = game_data
	state = GameState.create_initial(data)


func advance(delta_seconds: float) -> void:
	EconomySimulator.advance(data, state, delta_seconds)


func get_rates() -> Dictionary:
	return EconomySimulator.compute_net_rates(data, state)


func get_production_rates() -> Dictionary:
	return EconomySimulator.compute_production_rates(data, state)


func get_consumption_rates() -> Dictionary:
	return EconomySimulator.compute_consumption_rates(data, state)


func get_input_rates() -> Dictionary:
	return EconomySimulator.compute_input_rates(data, state)


func get_storage_capacity(resource_id: String) -> float:
	return EconomySimulator.get_storage_capacity(data, state, resource_id)


func get_building_rates(building_id: String) -> Dictionary:
	return EconomySimulator.get_building_rates(data, state, building_id)


func get_building_status(building_id: String) -> Dictionary:
	return EconomySimulator.get_building_status(data, state, building_id)


func get_housing_capacity() -> int:
	return EconomySimulator.get_housing_capacity(data, state)


func get_population() -> int:
	return state.population


func get_workforce() -> int:
	return EconomySimulator.get_workforce(data, state)


func get_assigned_workers() -> int:
	return EconomySimulator.get_assigned_workers(data, state)


func get_unassigned_workers() -> int:
	return EconomySimulator.get_unassigned_workers(data, state)


func get_assigned(building_id: String) -> int:
	return state.get_assigned(building_id)


func get_worker_capacity(building_id: String) -> int:
	return EconomySimulator.get_worker_capacity(data, state, building_id)


func get_growth_status() -> Dictionary:
	var reason := EconomySimulator.get_growth_block_reason(data, state)
	return {
		"can_grow": reason.is_empty(),
		"reason": reason,
		"progress": state.growth_progress,
		"interval": data.growth_interval_seconds,
	}


func get_food_security() -> float:
	return EconomySimulator.compute_food_security(data, state)


func get_housing_access() -> float:
	return EconomySimulator.compute_housing_access(data, state)


func get_wellbeing_score() -> int:
	return EconomySimulator.compute_wellbeing_score(data, state)


func get_wellbeing_report() -> Dictionary:
	return EconomySimulator.get_wellbeing_report(data, state)


func get_warnings() -> Array:
	return EconomySimulator.get_wellbeing_report(data, state).get("warnings", [])


func get_level(building_id: String) -> int:
	return state.get_level(building_id)


func get_next_cost(building_id: String) -> Dictionary:
	if not data.buildings.has(building_id):
		return {}
	var level := state.get_level(building_id)
	if level <= 0:
		return EconomySimulator.get_cost(data, building_id, 0)
	return EconomySimulator.get_cost(data, building_id, level)


func get_missing_for_cost(cost: Dictionary) -> Dictionary:
	return EconomySimulator.get_missing(state, cost)


func build(building_id: String) -> Dictionary:
	if not data.buildings.has(building_id):
		return _failure("Unknown building.")
	var definition: BuildingDefinition = data.buildings[building_id]
	var level := state.get_level(building_id)
	if level > 0:
		return _failure("%s is already built." % definition.display_name)
	return _try_change_level(building_id, 0, 1, "%s built." % definition.display_name)


func upgrade(building_id: String) -> Dictionary:
	if not data.buildings.has(building_id):
		return _failure("Unknown building.")
	var definition: BuildingDefinition = data.buildings[building_id]
	var level := state.get_level(building_id)
	if level <= 0:
		return _failure("Build %s first." % definition.display_name)
	return _try_change_level(
		building_id,
		level,
		level + 1,
		"%s upgraded to level %d." % [definition.display_name, level + 1]
	)


func assign_worker(building_id: String) -> Dictionary:
	if not data.buildings.has(building_id):
		return _failure("Unknown building.")
	var definition: BuildingDefinition = data.buildings[building_id]
	var level := state.get_level(building_id)
	if level <= 0:
		return _failure("Build %s first." % definition.display_name)
	var capacity := EconomySimulator.get_worker_capacity(data, state, building_id)
	if capacity <= 0:
		return _failure("%s does not need workers." % definition.display_name)
	var assigned := state.get_assigned(building_id)
	if assigned >= capacity:
		return _failure("%s already has all its worker slots filled." % definition.display_name)
	if get_unassigned_workers() <= 0:
		return _failure("No unassigned workers available.")
	state.set_assigned(building_id, assigned + 1)
	return {
		"ok": true,
		"message": "Assigned a worker to %s." % definition.display_name,
		"missing": {},
	}


func unassign_worker(building_id: String) -> Dictionary:
	if not data.buildings.has(building_id):
		return _failure("Unknown building.")
	var definition: BuildingDefinition = data.buildings[building_id]
	var assigned := state.get_assigned(building_id)
	if assigned <= 0:
		return _failure("No workers assigned to %s." % definition.display_name)
	state.set_assigned(building_id, assigned - 1)
	return {
		"ok": true,
		"message": "Unassigned a worker from %s." % definition.display_name,
		"missing": {},
	}


func save_to_file(
	path: String = SaveManager.DEFAULT_PATH,
	now_unix: float = -1.0
) -> bool:
	var saved := SaveManager.save_to_file(path, state, data, now_unix)
	last_save_failed = not saved
	return saved


func load_from_file(
	path: String = SaveManager.DEFAULT_PATH,
	now_unix: float = -1.0
) -> bool:
	var now := _resolve_now(now_unix)
	var loaded_state: GameState = SaveManager.load_from_file(path, data)
	if loaded_state == null:
		last_offline_summary = {}
		last_save_failed = false
		return false
	state = loaded_state
	last_offline_summary = {}
	if state.last_saved_unix_time > 0.0:
		var elapsed := now - state.last_saved_unix_time
		last_offline_summary = EconomySimulator.apply_offline_progress(data, state, elapsed)
	state.last_saved_unix_time = now
	save_to_file(path, now)
	return true


func apply_offline_progress(now_unix: float = -1.0) -> Dictionary:
	var now := _resolve_now(now_unix)
	var elapsed := 0.0
	if state.last_saved_unix_time > 0.0:
		elapsed = now - state.last_saved_unix_time
	var summary := EconomySimulator.apply_offline_progress(data, state, elapsed)
	state.last_saved_unix_time = now
	last_offline_summary = summary
	return summary


func _resolve_now(now_unix: float) -> float:
	if now_unix >= 0.0:
		return now_unix
	return TimeService.now_unix()


func _try_change_level(
	building_id: String,
	current_level: int,
	new_level: int,
	success_message: String
) -> Dictionary:
	var cost := EconomySimulator.get_cost(data, building_id, current_level)
	var missing := EconomySimulator.get_missing(state, cost)
	if not missing.is_empty():
		return {
			"ok": false,
			"message": _missing_message(missing),
			"missing": missing,
		}
	EconomySimulator.deduct_cost(state, cost)
	state.set_level(building_id, new_level)
	return {"ok": true, "message": success_message, "missing": {}}


func _missing_message(missing: Dictionary) -> String:
	var parts: Array[String] = []
	for resource_id in data.resource_ids:
		if not missing.has(resource_id):
			continue
		var resource: ResourceDefinition = data.resources[resource_id]
		var amount := ceilf(float(missing[resource_id]))
		parts.append("%d %s" % [int(amount), resource.display_name.to_lower()])
	return "Not enough resources. Missing: %s." % ", ".join(parts)


func _failure(message: String) -> Dictionary:
	return {"ok": false, "message": message, "missing": {}}
