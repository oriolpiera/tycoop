class_name EconomySimulator
extends RefCounted

const EPSILON := 0.000001
const FIXED_STEP := 0.1
const MAX_STEPS_PER_ADVANCE := 36000


static func compute_production_rates(data: GameData, state: GameState) -> Dictionary:
	var rates: Dictionary = {}
	for resource_id in data.resource_ids:
		rates[resource_id] = 0.0
	for building_id in data.building_ids:
		var level := state.get_level(building_id)
		if level <= 0:
			continue
		var definition: BuildingDefinition = data.buildings[building_id]
		if definition.outputs.is_empty():
			continue
		var capacity := definition.worker_capacity_per_level * level
		var staffing := 1.0
		if capacity > 0:
			staffing = clampf(
				float(state.get_assigned(building_id)) / float(capacity),
				0.0,
				1.0
			)
		for resource_id in definition.outputs:
			rates[resource_id] = float(rates.get(resource_id, 0.0)) \
				+ float(definition.outputs[resource_id]) * float(level) * staffing
	return rates


static func compute_consumption_rates(data: GameData, state: GameState) -> Dictionary:
	var rates: Dictionary = {}
	for resource_id in data.resource_ids:
		rates[resource_id] = 0.0
	if rates.has("food"):
		rates["food"] = float(state.population) * data.food_consumption_per_person
	return rates


static func compute_net_rates(data: GameData, state: GameState) -> Dictionary:
	var production := compute_production_rates(data, state)
	var consumption := compute_consumption_rates(data, state)
	var net: Dictionary = {}
	for resource_id in data.resource_ids:
		net[resource_id] = float(production.get(resource_id, 0.0)) \
			- float(consumption.get(resource_id, 0.0))
	return net


static func compute_rates(data: GameData, state: GameState) -> Dictionary:
	return compute_net_rates(data, state)


static func get_workforce(data: GameData, state: GameState) -> int:
	if state.population <= 0:
		return 0
	return int(floor(float(state.population) * data.workforce_ratio + 0.000001))


static func get_assigned_workers(data: GameData, state: GameState) -> int:
	var total := 0
	for building_id in data.building_ids:
		total += state.get_assigned(building_id)
	return total


static func get_unassigned_workers(data: GameData, state: GameState) -> int:
	return maxi(0, get_workforce(data, state) - get_assigned_workers(data, state))


static func get_worker_capacity(
	data: GameData,
	state: GameState,
	building_id: String
) -> int:
	var definition: BuildingDefinition = data.buildings.get(building_id)
	if definition == null:
		return 0
	var level := state.get_level(building_id)
	if level <= 0:
		return 0
	return definition.worker_capacity_per_level * level


static func get_growth_block_reason(data: GameData, state: GameState) -> String:
	if state.population >= get_housing_capacity(data, state):
		return "Housing full"
	if state.get_stock("food") <= 0.0:
		return "No food"
	var net_rates := compute_net_rates(data, state)
	if float(net_rates.get("food", 0.0)) < -EPSILON:
		return "Food shortage"
	return ""


static func can_population_grow(data: GameData, state: GameState) -> bool:
	return get_growth_block_reason(data, state).is_empty()


static func advance(data: GameData, state: GameState, delta_seconds: float) -> void:
	if delta_seconds <= 0.0 or not is_finite(delta_seconds):
		return
	state.simulation_remainder += delta_seconds
	var steps := 0
	while state.simulation_remainder + 0.000000001 >= FIXED_STEP \
			and steps < MAX_STEPS_PER_ADVANCE:
		state.simulation_remainder = maxf(
			0.0,
			state.simulation_remainder - FIXED_STEP
		)
		_step(data, state, FIXED_STEP)
		steps += 1
	if steps >= MAX_STEPS_PER_ADVANCE:
		state.simulation_remainder = 0.0


static func _step(data: GameData, state: GameState, delta_seconds: float) -> void:
	var net_rates := compute_net_rates(data, state)
	for resource_id in net_rates:
		var amount := state.get_stock(resource_id) \
			+ float(net_rates[resource_id]) * delta_seconds
		state.stocks[resource_id] = maxf(0.0, amount)

	if can_population_grow(data, state):
		state.growth_progress += delta_seconds
		if state.growth_progress + EPSILON >= data.growth_interval_seconds:
			state.population += 1
			state.growth_progress = maxf(
				0.0,
				state.growth_progress - data.growth_interval_seconds
			)
	else:
		state.growth_progress = 0.0


static func get_cost(data: GameData, building_id: String, current_level: int) -> Dictionary:
	var definition: BuildingDefinition = data.buildings.get(building_id)
	if definition == null:
		return {}
	var growth_factor := pow(definition.cost_growth, float(current_level))
	var cost: Dictionary = {}
	for resource_id in definition.base_cost:
		var amount := ceilf(float(definition.base_cost[resource_id]) * growth_factor)
		if amount > 0.0:
			cost[resource_id] = amount
	return cost


static func get_missing(state: GameState, cost: Dictionary) -> Dictionary:
	var missing: Dictionary = {}
	for resource_id in cost:
		var shortage := float(cost[resource_id]) - state.get_stock(resource_id)
		if shortage > EPSILON:
			missing[resource_id] = shortage
	return missing


static func can_afford(state: GameState, cost: Dictionary) -> bool:
	return get_missing(state, cost).is_empty()


static func deduct_cost(state: GameState, cost: Dictionary) -> void:
	for resource_id in cost:
		state.stocks[resource_id] = maxf(
			0.0,
			state.get_stock(resource_id) - float(cost[resource_id])
		)


static func get_housing_capacity(data: GameData, state: GameState) -> int:
	var total := 0
	for building_id in data.building_ids:
		var level := state.get_level(building_id)
		if level <= 0:
			continue
		var definition: BuildingDefinition = data.buildings[building_id]
		total += definition.housing_capacity_per_level * level
	return total
