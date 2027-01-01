class_name EconomySimulator
extends RefCounted

const EPSILON := 0.000001
const FIXED_STEP := 0.1
const OFFLINE_STEP := 1.0
const MAX_STEPS_PER_ADVANCE := 36000
const MAX_PLAN_ITERATIONS := 16


static func get_storage_capacity(
	data: GameData,
	state: GameState,
	resource_id: String
) -> float:
	var modifiers := GovernanceSimulator.get_active_modifiers(data, state)
	return _storage_capacity_with_multiplier(
		data,
		state,
		resource_id,
		float(modifiers.get("storage_multiplier", 1.0))
	)


static func _storage_capacity_with_multiplier(
	data: GameData,
	state: GameState,
	resource_id: String,
	storage_multiplier: float
) -> float:
	var resource: ResourceDefinition = data.resources.get(resource_id)
	if resource == null:
		return 0.0
	var total := resource.storage_capacity
	for building_id in data.building_ids:
		var level := state.get_level(building_id)
		if level <= 0:
			continue
		var definition: BuildingDefinition = data.buildings[building_id]
		if definition.storage_capacity_per_level.has(resource_id):
			total += float(definition.storage_capacity_per_level[resource_id]) * float(level)
	return maxf(0.0, total * storage_multiplier)


static func _staffing_factor(
	data: GameData,
	state: GameState,
	building_id: String
) -> float:
	var definition: BuildingDefinition = data.buildings.get(building_id)
	if definition == null:
		return 0.0
	var level := state.get_level(building_id)
	if level <= 0:
		return 0.0
	var capacity := definition.worker_capacity_per_level * level
	if capacity <= 0:
		return 1.0
	return clampf(float(state.get_assigned(building_id)) / float(capacity), 0.0, 1.0)


static func _compute_plan(
	data: GameData,
	state: GameState,
	delta_seconds: float
) -> Dictionary:
	var production_rates: Dictionary = {}
	var input_rates: Dictionary = {}
	var modifiers := GovernanceSimulator.get_active_modifiers(data, state)
	var production_multiplier := float(modifiers.get("production_multiplier", 1.0))
	var storage_multiplier := float(modifiers.get("storage_multiplier", 1.0))
	var consumption_rates: Dictionary = {}
	for resource_id in data.resource_ids:
		consumption_rates[resource_id] = 0.0
	if consumption_rates.has("food"):
		var food_multiplier := float(modifiers.get("food_consumption_multiplier", 1.0))
		consumption_rates["food"] = float(state.population) \
			* data.food_consumption_per_person * food_multiplier
	var net_rates: Dictionary = {}
	for resource_id in data.resource_ids:
		production_rates[resource_id] = 0.0
		input_rates[resource_id] = 0.0
		net_rates[resource_id] = 0.0

	var building_staffing: Dictionary = {}
	var factors: Dictionary = {}
	var desired_outputs: Dictionary = {}
	var desired_inputs: Dictionary = {}
	for building_id in data.building_ids:
		var level := state.get_level(building_id)
		if level <= 0:
			continue
		var definition: BuildingDefinition = data.buildings[building_id]
		if definition.outputs.is_empty() and definition.inputs.is_empty():
			continue
		var staffing := _staffing_factor(data, state, building_id)
		building_staffing[building_id] = staffing
		var out_rates: Dictionary = {}
		for resource_id in definition.outputs:
			out_rates[resource_id] = float(definition.outputs[resource_id]) \
				* float(level) * production_multiplier
		var in_rates: Dictionary = {}
		for resource_id in definition.inputs:
			in_rates[resource_id] = float(definition.inputs[resource_id]) * float(level)
		desired_outputs[building_id] = out_rates
		desired_inputs[building_id] = in_rates
		factors[building_id] = staffing

	if delta_seconds > EPSILON:
		for iteration in range(MAX_PLAN_ITERATIONS):
			var changed := false
			for resource_id in data.resource_ids:
				var total_input := 0.0
				for building_id in factors:
					var in_rates: Dictionary = desired_inputs.get(building_id, {})
					if in_rates.has(resource_id):
						total_input += float(in_rates[resource_id]) \
							* float(factors[building_id])
				if total_input <= EPSILON:
					continue
				var required := total_input * delta_seconds
				var available := state.get_stock(resource_id)
				if required <= available + EPSILON:
					continue
				var ratio := clampf(available / required, 0.0, 1.0)
				if ratio < 1.0 - EPSILON:
					for building_id in factors:
						var in_rates: Dictionary = desired_inputs.get(building_id, {})
						if in_rates.has(resource_id):
							factors[building_id] = float(factors[building_id]) * ratio
					changed = true

			for resource_id in data.resource_ids:
				var total_output := 0.0
				var total_input := 0.0
				for building_id in factors:
					var factor := float(factors[building_id])
					var out_rates: Dictionary = desired_outputs.get(building_id, {})
					if out_rates.has(resource_id):
						total_output += float(out_rates[resource_id]) * factor
					var in_rates: Dictionary = desired_inputs.get(building_id, {})
					if in_rates.has(resource_id):
						total_input += float(in_rates[resource_id]) * factor
				if total_output <= EPSILON:
					continue
				var capacity := _storage_capacity_with_multiplier(
					data,
					state,
					resource_id,
					storage_multiplier
				)
				var stock := state.get_stock(resource_id)
				var consumption := float(consumption_rates.get(resource_id, 0.0))
				var max_output_rate := total_input + consumption \
					+ (capacity - stock) / delta_seconds
				max_output_rate = maxf(0.0, max_output_rate)
				if total_output <= max_output_rate + EPSILON:
					continue
				var ratio := clampf(max_output_rate / total_output, 0.0, 1.0)
				if ratio < 1.0 - EPSILON:
					for building_id in factors:
						var out_rates: Dictionary = desired_outputs.get(building_id, {})
						if out_rates.has(resource_id):
							factors[building_id] = float(factors[building_id]) * ratio
					changed = true
			if not changed:
				break

	for building_id in factors:
		var factor := float(factors[building_id])
		var out_rates: Dictionary = desired_outputs.get(building_id, {})
		for resource_id in out_rates:
			production_rates[resource_id] = \
				float(production_rates.get(resource_id, 0.0)) \
				+ float(out_rates[resource_id]) * factor
		var in_rates: Dictionary = desired_inputs.get(building_id, {})
		for resource_id in in_rates:
			input_rates[resource_id] = float(input_rates.get(resource_id, 0.0)) \
				+ float(in_rates[resource_id]) * factor

	for resource_id in data.resource_ids:
		net_rates[resource_id] = float(production_rates.get(resource_id, 0.0)) \
			- float(input_rates.get(resource_id, 0.0)) \
			- float(consumption_rates.get(resource_id, 0.0))

	return {
		"building_factors": factors,
		"building_staffing": building_staffing,
		"production_multiplier": production_multiplier,
		"storage_multiplier": storage_multiplier,
		"production_rates": production_rates,
		"input_rates": input_rates,
		"consumption_rates": consumption_rates,
		"net_rates": net_rates,
	}


static func compute_production_rates(data: GameData, state: GameState) -> Dictionary:
	var plan := _compute_plan(data, state, FIXED_STEP)
	return plan.get("production_rates", {})


static func compute_input_rates(data: GameData, state: GameState) -> Dictionary:
	var plan := _compute_plan(data, state, FIXED_STEP)
	return plan.get("input_rates", {})


static func compute_consumption_rates(data: GameData, state: GameState) -> Dictionary:
	var rates: Dictionary = {}
	for resource_id in data.resource_ids:
		rates[resource_id] = 0.0
	if rates.has("food"):
		var modifiers := GovernanceSimulator.get_active_modifiers(data, state)
		var food_multiplier := float(modifiers.get("food_consumption_multiplier", 1.0))
		rates["food"] = float(state.population) \
			* data.food_consumption_per_person * food_multiplier
	return rates


static func compute_net_rates(data: GameData, state: GameState) -> Dictionary:
	var plan := _compute_plan(data, state, FIXED_STEP)
	return plan.get("net_rates", {})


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


static func _growth_block_reason_from_net(
	data: GameData,
	state: GameState,
	net_rates: Dictionary
) -> String:
	if state.population >= get_housing_capacity(data, state):
		return "Housing full"
	if state.get_stock("food") <= 0.0:
		return "No food"
	if float(net_rates.get("food", 0.0)) < -EPSILON:
		return "Food shortage"
	return ""


static func get_growth_block_reason(data: GameData, state: GameState) -> String:
	return _growth_block_reason_from_net(data, state, compute_net_rates(data, state))


static func can_population_grow(data: GameData, state: GameState) -> bool:
	return get_growth_block_reason(data, state).is_empty()


static func compute_food_security(data: GameData, state: GameState) -> float:
	var consumption_per_second := float(
		compute_consumption_rates(data, state).get("food", 0.0)
	)
	if consumption_per_second <= 0.0:
		return 1.0
	var stock := state.get_stock("food")
	var target_stock := consumption_per_second * data.food_cover_target_seconds
	var coverage := 0.0
	if target_stock > 0.0:
		coverage = clampf(stock / target_stock, 0.0, 1.0)
	var net_rates := compute_net_rates(data, state)
	var net_food := float(net_rates.get("food", 0.0))
	var sustainable := 1.0 if net_food >= -EPSILON else 0.0
	return 0.5 * coverage + 0.5 * sustainable


static func compute_housing_access(data: GameData, state: GameState) -> float:
	var capacity := get_housing_capacity(data, state)
	if state.population <= 0:
		return 1.0
	if capacity >= state.population:
		return 1.0
	return clampf(float(capacity) / float(state.population), 0.0, 1.0)


static func compute_wellbeing_score(data: GameData, state: GameState) -> int:
	var food_security := compute_food_security(data, state)
	var housing_access := compute_housing_access(data, state)
	var total_weight := data.wellbeing_food_weight + data.wellbeing_housing_weight
	if total_weight <= 0.0:
		return 0
	var weighted := food_security * data.wellbeing_food_weight \
		+ housing_access * data.wellbeing_housing_weight
	return int(round(weighted / total_weight * 100.0))


static func get_wellbeing_level(data: GameData, score: int) -> String:
	if score >= data.thriving_threshold:
		return "Thriving"
	if score >= data.stable_threshold:
		return "Stable"
	if score >= data.strained_threshold:
		return "Strained"
	return "Critical"


static func get_wellbeing_report(data: GameData, state: GameState) -> Dictionary:
	var score := compute_wellbeing_score(data, state)
	var food_security := compute_food_security(data, state)
	var housing_access := compute_housing_access(data, state)

	var consumption := float(compute_consumption_rates(data, state).get("food", 0.0))
	var production := float(compute_production_rates(data, state).get("food", 0.0))
	var net_food := production - consumption
	var food_stock := state.get_stock("food")
	var food_status := "positive"
	var food_summary := ""
	if consumption <= 0.0:
		food_summary = "No food is needed right now."
	elif food_stock <= 0.0 and net_food < -EPSILON:
		food_status = "critical"
		food_summary = "There are no food reserves and production is below demand."
	elif food_stock <= 0.0:
		food_status = "warning"
		if net_food > EPSILON:
			food_summary = "Food reserves are empty, but production exceeds demand."
		else:
			food_summary = "Food reserves are empty and production only matches demand."
	elif net_food < -EPSILON:
		food_status = "warning"
		food_summary = "Reserves are shrinking: demand is %s but production is %s." % [
			_format_per_minute(consumption),
			_format_per_minute(production),
		]
	elif food_security < 0.99:
		food_status = "warning"
		if net_food > EPSILON:
			food_summary = "Production exceeds demand, but food reserves are still low."
		else:
			food_summary = "Production only matches demand, and food reserves are still low."
	else:
		food_summary = "Production covers demand and food reserves are healthy."

	var population := state.population
	var housing_capacity := get_housing_capacity(data, state)
	var housing_status := "positive"
	var housing_summary := ""
	if population <= 0:
		housing_summary = "No residents yet."
	elif housing_capacity >= population:
		housing_summary = "Everyone has a home (%d people, %d housing places)." % [
			population,
			housing_capacity,
		]
	else:
		var ratio := float(housing_capacity) / float(population)
		housing_status = "critical" if ratio < 0.5 else "warning"
		housing_summary = "Overcrowded: %d people share %d housing places." % [
			population,
			housing_capacity,
		]

	var factors: Array[Dictionary] = [
		{
			"id": "food",
			"label": "Food security",
			"score": food_security,
			"percent": int(round(food_security * 100.0)),
			"weight": data.wellbeing_food_weight,
			"status": food_status,
			"summary": food_summary,
		},
		{
			"id": "housing",
			"label": "Housing access",
			"score": housing_access,
			"percent": int(round(housing_access * 100.0)),
			"weight": data.wellbeing_housing_weight,
			"status": housing_status,
			"summary": housing_summary,
		},
	]

	var warnings: Array[Dictionary] = []
	if consumption > 0.0:
		if food_stock <= 0.0 and net_food < -EPSILON:
			warnings.append({
				"id": "food_shortage",
				"severity": "critical",
				"title": "No food reserves",
				"message": "Demand is %s and production is %s." % [
					_format_per_minute(consumption),
					_format_per_minute(production),
				],
				"hint": "Assign workers to food production; if none are free, move one or upgrade Community garden then assign another worker.",
			})
		elif food_stock <= 0.0:
			if net_food > EPSILON:
				warnings.append({
					"id": "food_empty",
					"severity": "warning",
					"title": "Food reserves empty",
					"message": "Production exceeds demand, but there is no reserve.",
					"hint": "Keep food production staffed so reserves can rebuild.",
				})
			else:
				warnings.append({
					"id": "food_empty",
					"severity": "warning",
					"title": "Food reserves empty",
					"message": "Production only matches demand, so reserves cannot rebuild.",
					"hint": "Increase food production above demand to rebuild reserves.",
				})
		elif net_food < -EPSILON:
			warnings.append({
				"id": "food_draining",
				"severity": "warning",
				"title": "Food reserves shrinking",
				"message": "Demand is %s but production is only %s." % [
					_format_per_minute(consumption),
					_format_per_minute(production),
				],
				"hint": "Assign workers to food production; if none are free, move one or upgrade Community garden then assign another worker.",
			})
		elif food_security < 0.99:
			var cover_seconds := int(floor(food_stock / consumption))
			var reserve_hint := "Increase food production above demand to rebuild reserves."
			if net_food > EPSILON:
				reserve_hint = "Keep food production staffed so reserves can rebuild."
			warnings.append({
				"id": "low_food_reserves",
				"severity": "warning",
				"title": "Food reserves low",
				"message": "Reserves cover about %ds of demand (target %ds)." % [
					cover_seconds,
					int(round(data.food_cover_target_seconds)),
				],
				"hint": reserve_hint,
			})

	if population > housing_capacity:
		var ratio := float(housing_capacity) / float(population) if population > 0 else 1.0
		warnings.append({
			"id": "overcrowded_housing",
			"severity": "critical" if ratio < 0.5 else "warning",
			"title": "Overcrowded housing",
			"message": "%d people share %d housing places." % [population, housing_capacity],
			"hint": "Upgrade Housing to give everyone a home.",
		})

	var unstaffed: Array[String] = []
	for building_id in data.building_ids:
		var level := state.get_level(building_id)
		if level <= 0:
			continue
		var definition: BuildingDefinition = data.buildings[building_id]
		if definition.outputs.is_empty() and definition.inputs.is_empty():
			continue
		if definition.worker_capacity_per_level <= 0:
			continue
		if state.get_assigned(building_id) <= 0:
			unstaffed.append(definition.display_name)
	if not unstaffed.is_empty():
		warnings.append({
			"id": "unstaffed_buildings",
			"severity": "warning",
			"title": "Unstaffed buildings",
			"message": "No workers are assigned to: %s." % ", ".join(unstaffed),
			"hint": "Assign available workers using the + controls.",
		})

	if population > 0 and population == housing_capacity:
		warnings.append({
			"id": "housing_full",
			"severity": "info",
			"title": "Housing full",
			"message": "Population has reached housing capacity (%d)." % housing_capacity,
			"hint": "Upgrade Housing to allow further growth.",
		})

	var unassigned := get_unassigned_workers(data, state)
	if unassigned > 0:
		var verb := "is" if unassigned == 1 else "are"
		var worker_word := "worker" if unassigned == 1 else "workers"
		warnings.append({
			"id": "unassigned_workers",
			"severity": "info",
			"title": "Unassigned workers",
			"message": "%d %s %s not assigned." % [unassigned, worker_word, verb],
			"hint": "Assign them to a building to raise production.",
		})

	return {
		"score": score,
		"level": get_wellbeing_level(data, score),
		"factors": factors,
		"warnings": warnings,
	}


static func get_building_rates(data: GameData, state: GameState, building_id: String) -> Dictionary:
	var definition: BuildingDefinition = data.buildings.get(building_id)
	var outputs: Dictionary = {}
	var inputs: Dictionary = {}
	if definition == null:
		return {"outputs": outputs, "inputs": inputs}
	var level := state.get_level(building_id)
	if level <= 0:
		return {"outputs": outputs, "inputs": inputs}
	var plan := _compute_plan(data, state, FIXED_STEP)
	var factor := float(plan.get("building_factors", {}).get(building_id, 0.0))
	var production_multiplier := float(plan.get("production_multiplier", 1.0))
	for resource_id in definition.outputs:
		outputs[resource_id] = float(definition.outputs[resource_id]) \
			* float(level) * factor * production_multiplier
	for resource_id in definition.inputs:
		inputs[resource_id] = float(definition.inputs[resource_id]) * float(level) * factor
	return {"outputs": outputs, "inputs": inputs}


static func get_building_status(
	data: GameData,
	state: GameState,
	building_id: String
) -> Dictionary:
	var definition: BuildingDefinition = data.buildings.get(building_id)
	if definition == null:
		return {"state": "unbuilt", "reasons": []}
	var level := state.get_level(building_id)
	if level <= 0:
		return {"state": "unbuilt", "reasons": []}
	if definition.outputs.is_empty() and definition.inputs.is_empty():
		return {"state": "passive", "reasons": []}

	var plan := _compute_plan(data, state, FIXED_STEP)
	var factor := float(plan.get("building_factors", {}).get(building_id, 0.0))
	var staffing := float(plan.get("building_staffing", {}).get(building_id, 1.0))
	var production_multiplier := float(plan.get("production_multiplier", 1.0))
	var reasons: Array[String] = []

	var capacity := definition.worker_capacity_per_level * level
	var assigned := state.get_assigned(building_id)
	if capacity > 0 and assigned <= 0:
		reasons.append("No workers assigned (needs %d)." % capacity)
	elif capacity > 0 and assigned < capacity:
		reasons.append("Understaffed: %d of %d worker slots filled." % [assigned, capacity])

	for resource_id in definition.inputs:
		var desired_rate := float(definition.inputs[resource_id]) * float(level) * staffing
		if desired_rate <= EPSILON:
			continue
		var resource_name := _resource_name(data, resource_id)
		var stock := state.get_stock(resource_id)
		if stock <= EPSILON:
			reasons.append("Missing input: %s." % resource_name)
		elif stock + EPSILON < desired_rate * FIXED_STEP:
			reasons.append("Low input: %s (production reduced)." % resource_name)

	for resource_id in definition.outputs:
		var desired_rate := float(definition.outputs[resource_id]) \
			* float(level) * staffing * production_multiplier
		if desired_rate <= EPSILON:
			continue
		var resource_name := _resource_name(data, resource_id)
		var storage := _storage_capacity_with_multiplier(
			data,
			state,
			resource_id,
			float(plan.get("storage_multiplier", 1.0))
		)
		var headroom := storage - state.get_stock(resource_id)
		if headroom <= EPSILON:
			reasons.append("Storage full: %s." % resource_name)
		elif headroom + EPSILON < desired_rate * FIXED_STEP:
			reasons.append("Storage nearly full: %s (production reduced)." % resource_name)

	var status_state := "producing"
	if factor <= EPSILON:
		status_state = "stopped"
	elif factor < 0.999:
		status_state = "reduced"
	return {"state": status_state, "reasons": reasons, "factor": factor}


static func _resource_name(data: GameData, resource_id: String) -> String:
	var resource: ResourceDefinition = data.resources.get(resource_id)
	if resource == null:
		return resource_id
	return resource.display_name.to_lower()


static func _format_per_minute(per_second: float) -> String:
	var per_minute := per_second * 60.0
	if absf(per_minute - roundf(per_minute)) < 0.05:
		return "%d/min" % int(roundf(per_minute))
	return "%.1f/min" % per_minute


static func get_construction_duration(
	data: GameData,
	building_id: String,
	current_level: int
) -> float:
	var definition: BuildingDefinition = data.buildings.get(building_id)
	if definition == null:
		return 0.0
	return definition.construction_seconds * (1.0 + 0.5 * float(maxi(0, current_level)))


static func get_collection_bonus(
	data: GameData,
	state: GameState,
	building_id: String
) -> Dictionary:
	var bonus: Dictionary = {}
	var definition: BuildingDefinition = data.buildings.get(building_id)
	if definition == null or definition.outputs.is_empty():
		return bonus
	var level := state.get_level(building_id)
	if level <= 0:
		return bonus
	for resource_id in definition.outputs:
		var amount := float(definition.outputs[resource_id]) \
			* float(level) * data.collect_bonus_seconds
		if amount > EPSILON:
			bonus[resource_id] = amount
	return bonus


static func get_collection_info(
	data: GameData,
	state: GameState,
	building_id: String
) -> Dictionary:
	var definition: BuildingDefinition = data.buildings.get(building_id)
	var interval := maxf(0.001, data.collect_interval_seconds)
	if definition == null or state.get_level(building_id) <= 0 \
			or definition.outputs.is_empty():
		return {
			"eligible": false,
			"ready": 0,
			"progress": 0.0,
			"interval": interval,
			"seconds_remaining": 0.0,
			"paused": false,
			"paused_reason": "",
			"bonus": {},
		}
	var ready := state.get_collection_ready(building_id)
	var progress := clampf(state.get_collection_progress(building_id), 0.0, interval)
	var seconds_remaining := 0.0 if ready >= data.max_collect_baskets \
		else maxf(0.0, interval - progress)
	var paused_reason := ""
	if definition.worker_capacity_per_level > 0 \
			and state.get_assigned(building_id) <= 0:
		paused_reason = "Needs workers"
	else:
		for resource_id in definition.inputs:
			if state.get_stock(str(resource_id)) <= EPSILON:
				paused_reason = "Missing inputs"
				break
	return {
		"eligible": true,
		"ready": ready,
		"progress": progress,
		"interval": interval,
		"seconds_remaining": seconds_remaining,
		"paused": not paused_reason.is_empty(),
		"paused_reason": paused_reason,
		"bonus": get_collection_bonus(data, state, building_id),
	}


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


static func apply_offline_progress(
	data: GameData,
	state: GameState,
	elapsed_seconds: float
) -> Dictionary:
	if not is_finite(elapsed_seconds):
		elapsed_seconds = 0.0
	var cap_seconds := data.offline_cap_seconds
	var before_population := state.population
	var before_stocks: Dictionary = {}
	for resource_id in data.resource_ids:
		before_stocks[resource_id] = state.get_stock(resource_id)

	var summary: Dictionary = {
		"applied": false,
		"raw_elapsed_seconds": elapsed_seconds,
		"applied_seconds": 0.0,
		"cap_seconds": cap_seconds,
		"capped": false,
		"clock_moved_backwards": elapsed_seconds < 0.0,
		"population_before": before_population,
		"population_after": before_population,
		"population_gained": 0,
		"resource_changes": {},
	}
	if elapsed_seconds <= 0.0:
		var no_changes: Dictionary = {}
		for resource_id in data.resource_ids:
			no_changes[resource_id] = 0.0
		summary["resource_changes"] = no_changes
		return summary

	var applied_seconds := minf(elapsed_seconds, cap_seconds)
	var remaining := applied_seconds
	var coarse_steps := int(floor(remaining / OFFLINE_STEP + EPSILON))
	for index in range(coarse_steps):
		_step(data, state, OFFLINE_STEP)
	remaining -= float(coarse_steps) * OFFLINE_STEP
	if remaining > EPSILON:
		advance(data, state, remaining)

	var changes: Dictionary = {}
	for resource_id in data.resource_ids:
		changes[resource_id] = state.get_stock(resource_id) \
			- float(before_stocks.get(resource_id, 0.0))
	summary["applied"] = applied_seconds > 0.0
	summary["applied_seconds"] = applied_seconds
	summary["capped"] = elapsed_seconds > cap_seconds
	summary["population_after"] = state.population
	summary["population_gained"] = state.population - before_population
	summary["resource_changes"] = changes
	return summary


static func _step(data: GameData, state: GameState, delta_seconds: float) -> void:
	var plan := _compute_plan(data, state, delta_seconds)
	var net_rates: Dictionary = plan.get("net_rates", {})
	var storage_multiplier := float(plan.get("storage_multiplier", 1.0))
	for resource_id in data.resource_ids:
		var capacity := _storage_capacity_with_multiplier(
			data,
			state,
			resource_id,
			storage_multiplier
		)
		var current_stock := state.get_stock(resource_id)
		var amount := current_stock \
			+ float(net_rates.get(resource_id, 0.0)) * delta_seconds
		# Preserve existing stock if capacity dropped below current stock;
		# stop further accumulation until consumption brings it back under cap.
		var upper_bound := maxf(capacity, current_stock)
		state.stocks[resource_id] = clampf(amount, 0.0, upper_bound)

	var block_reason := _growth_block_reason_from_net(data, state, net_rates)
	if block_reason.is_empty():
		state.growth_progress += delta_seconds
		if state.growth_progress + EPSILON >= data.growth_interval_seconds:
			state.population += 1
			state.growth_progress = maxf(
				0.0,
				state.growth_progress - data.growth_interval_seconds
			)
	else:
		state.growth_progress = 0.0
	EcologySimulator.advance(data, state, delta_seconds)
	FederationSimulator.advance(data, state, delta_seconds)
	state.community_spirit = maxf(0.0, state.community_spirit - 0.0015 * delta_seconds)
	_advance_constructions(state, delta_seconds)
	_advance_collection(
		data,
		state,
		delta_seconds,
		plan.get("building_factors", {})
	)


static func _advance_constructions(state: GameState, delta_seconds: float) -> void:
	var completed: Array[String] = []
	for building_id in state.constructions.keys():
		var entry: Dictionary = state.get_construction(str(building_id))
		if entry.is_empty():
			continue
		var remaining := float(entry.get("remaining", 0.0)) - delta_seconds
		if remaining <= EPSILON:
			completed.append(str(building_id))
		else:
			entry["remaining"] = remaining
			state.constructions[building_id] = entry
	for building_id in completed:
		var entry: Dictionary = state.get_construction(building_id)
		state.set_level(building_id, int(entry.get("target_level", 1)))
		state.constructions.erase(building_id)


static func _advance_collection(
	data: GameData,
	state: GameState,
	delta_seconds: float,
	building_factors: Dictionary
) -> void:
	var interval := maxf(0.001, data.collect_interval_seconds)
	for building_id in data.building_ids:
		var level := state.get_level(building_id)
		if level <= 0:
			continue
		var definition: BuildingDefinition = data.buildings.get(building_id)
		if definition.outputs.is_empty():
			continue
		# Only accrue while the building is actually producing: unstaffed
		# buildings and buildings missing inputs have factor 0.
		var factor := float(building_factors.get(building_id, 0.0))
		if factor <= EPSILON:
			continue
		var ready := state.get_collection_ready(building_id)
		if ready >= data.max_collect_baskets:
			continue
		var progress := state.get_collection_progress(building_id) \
			+ delta_seconds * factor
		while progress + EPSILON >= interval and ready < data.max_collect_baskets:
			progress = maxf(0.0, progress - interval)
			ready += 1
		if ready >= data.max_collect_baskets:
			progress = 0.0
		state.set_collection_ready(building_id, ready)
		state.set_collection_progress(building_id, progress)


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
