class_name EconomySimulator
extends RefCounted

const EPSILON := 0.000001


static func compute_rates(data: GameData, state: GameState) -> Dictionary:
	var rates: Dictionary = {}
	for resource_id in data.resource_ids:
		rates[resource_id] = 0.0
	for building_id in data.building_ids:
		var level := state.get_level(building_id)
		if level <= 0:
			continue
		var definition: BuildingDefinition = data.buildings[building_id]
		for resource_id in definition.outputs:
			rates[resource_id] = float(rates.get(resource_id, 0.0)) \
				+ float(definition.outputs[resource_id]) * float(level)
	return rates


static func advance(data: GameData, state: GameState, delta_seconds: float) -> void:
	if delta_seconds <= 0.0 or not is_finite(delta_seconds):
		return
	var rates := compute_rates(data, state)
	for resource_id in rates:
		var amount := state.get_stock(resource_id) + float(rates[resource_id]) * delta_seconds
		state.stocks[resource_id] = maxf(0.0, amount)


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
