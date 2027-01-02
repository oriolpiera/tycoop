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


func get_active_modifiers() -> Dictionary:
	return GovernanceSimulator.get_active_modifiers(data, state)


func get_governance_report() -> Dictionary:
	var report := GovernanceSimulator.compute_indicators(data, state)
	report["modifiers"] = GovernanceSimulator.get_active_modifiers(data, state)
	report["pending_event_ids"] = GovernanceSimulator.get_pending_event_ids(data, state)
	return report


func get_policy_option(policy_id: String) -> String:
	return GovernanceSimulator.get_active_policy_option(data, state, policy_id)


func get_pending_event_ids() -> Array[String]:
	return GovernanceSimulator.get_pending_event_ids(data, state)


func set_policy_option(policy_id: String, option_id: String) -> Dictionary:
	if data.governance == null:
		return _failure("No governance data available.")
	var policy := data.governance.get_policy(policy_id)
	if policy.is_empty():
		return _failure("Unknown policy.")
	var options: Dictionary = policy.get("options", {})
	var option: Dictionary = options.get(option_id, {})
	if option.is_empty():
		return _failure("Unknown policy option.")
	var required_level := int(policy.get("required_hall_level", 0))
	if GovernanceSimulator.get_hall_level(data, state) < required_level:
		return _failure("Build %s first." % _assembly_building_name())
	if get_policy_option(policy_id) == option_id:
		return _failure("%s is already active." % str(option.get("display_name", option_id)))
	state.policies[policy_id] = option_id
	var message := "Policy set: %s — %s." % [
		str(policy.get("display_name", policy_id)),
		str(option.get("display_name", option_id)),
	]
	var over_capacity: Array[String] = []
	for resource_id in data.resource_ids:
		var capacity := EconomySimulator.get_storage_capacity(data, state, resource_id)
		if state.get_stock(resource_id) > capacity + EconomySimulator.EPSILON:
			var resource: ResourceDefinition = data.resources[resource_id]
			over_capacity.append(resource.display_name.to_lower())
	if not over_capacity.is_empty():
		message += " Existing stock above the new storage limit is preserved until used: %s." \
			% ", ".join(over_capacity)
	return {
		"ok": true,
		"message": message,
		"missing": {},
	}


func resolve_proposal(proposal_id: String, choice_id: String) -> Dictionary:
	if data.governance == null:
		return _failure("No governance data available.")
	var proposal := data.governance.get_proposal(proposal_id)
	if proposal.is_empty():
		return _failure("Unknown proposal.")
	if state.proposals.has(proposal_id):
		return _failure("This proposal has already been resolved.")
	var required_level := int(proposal.get("required_hall_level", 0))
	if GovernanceSimulator.get_hall_level(data, state) < required_level:
		return _failure("Build %s first." % _assembly_building_name())
	var choices: Dictionary = proposal.get("choices", {})
	var choice: Dictionary = choices.get(choice_id, {})
	if choice.is_empty():
		return _failure("Unknown proposal choice.")
	var applied := _apply_choice_costs_and_effects(choice)
	if not bool(applied.get("ok", false)):
		return applied
	state.proposals[proposal_id] = choice_id
	return {
		"ok": true,
		"message": "%s: %s." % [
			str(proposal.get("title", proposal_id)),
			str(choice.get("label", choice_id)),
		],
		"missing": {},
	}


func resolve_event(event_id: String, choice_id: String) -> Dictionary:
	if data.governance == null:
		return _failure("No governance data available.")
	var event := data.governance.get_event(event_id)
	if event.is_empty():
		return _failure("Unknown event.")
	if state.events.has(event_id):
		return _failure("This event has already been resolved.")
	if not GovernanceSimulator.is_event_triggered(data, state, event_id):
		return _failure("This event is not available.")
	var choices: Dictionary = event.get("choices", {})
	var choice: Dictionary = choices.get(choice_id, {})
	if choice.is_empty():
		return _failure("Unknown event choice.")
	var applied := _apply_choice_costs_and_effects(choice)
	if not bool(applied.get("ok", false)):
		return applied
	state.events[event_id] = choice_id
	return {
		"ok": true,
		"message": "%s: %s." % [
			str(event.get("title", event_id)),
			str(choice.get("label", choice_id)),
		],
		"missing": {},
	}


func is_approach_active(approach_id: String) -> bool:
	return state.approaches.has(approach_id) and bool(state.approaches[approach_id])


func set_approach_active(approach_id: String, active: bool) -> Dictionary:
	if data.governance == null:
		return _failure("No governance data available.")
	var approach := data.governance.get_approach(approach_id)
	if approach.is_empty():
		return _failure("Unknown organizational approach.")
	var display_name := str(approach.get("display_name", approach_id))
	var currently_active := is_approach_active(approach_id)
	if active:
		var required_level := int(approach.get("required_hall_level", 0))
		if GovernanceSimulator.get_hall_level(data, state) < required_level:
			return _failure("Build %s first." % _assembly_building_name())
		if currently_active:
			return _failure("%s is already active." % display_name)
		state.approaches[approach_id] = true
		var message := "Approach adopted: %s." % display_name
		var active_count := 0
		for id in state.approaches:
			if bool(state.approaches[id]) \
					and not data.governance.get_approach(str(id)).is_empty():
				active_count += 1
		if active_count > 1 and data.governance.approach_overhead_per_extra > 0.0:
			message += " Combining approaches adds %d%% coordination overhead." % int(round(
				data.governance.approach_overhead_per_extra * 100.0
			))
		return {"ok": true, "message": message, "missing": {}}
	if not currently_active:
		return _failure("%s is not active." % display_name)
	state.approaches.erase(approach_id)
	return {
		"ok": true,
		"message": "Approach withdrawn: %s." % display_name,
		"missing": {},
	}


func _apply_choice_costs_and_effects(choice: Dictionary) -> Dictionary:
	var costs: Dictionary = choice.get("costs", {})
	var missing := EconomySimulator.get_missing(state, costs)
	if not missing.is_empty():
		return {
			"ok": false,
			"message": _missing_message(missing),
			"missing": missing,
		}
	EconomySimulator.deduct_cost(state, costs)
	var effects: Dictionary = choice.get("effects", {})
	for resource_id in effects:
		var amount := state.get_stock(str(resource_id)) + float(effects[resource_id])
		var capacity := EconomySimulator.get_storage_capacity(data, state, str(resource_id))
		state.stocks[str(resource_id)] = clampf(amount, 0.0, capacity)
	return {"ok": true, "message": "", "missing": {}}


func _assembly_building_name() -> String:
	if data.governance == null:
		return "Assembly hall"
	var definition: BuildingDefinition = data.buildings.get(data.governance.assembly_building_id)
	if definition == null:
		return "Assembly hall"
	return definition.display_name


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


func get_service_report() -> Dictionary:
	return ServiceSimulator.compute_report(data, state)


func get_service_coverage(service_id: String) -> float:
	return ServiceSimulator.get_coverage(data, state, service_id)


func get_ecology_report() -> Dictionary:
	return EcologySimulator.compute_report(data, state)


func get_ecology_value(metric_id: String) -> float:
	return EcologySimulator.get_value(data, state, metric_id)


func get_federation_report() -> Dictionary:
	return FederationSimulator.compute_report(data, state)


func get_community_stock(community_id: String, resource_id: String) -> float:
	FederationSimulator.ensure_state(data, state)
	return FederationSimulator.get_community_stock(state, community_id, resource_id)


func transfer_to_community(
	community_id: String,
	resource_id: String,
	amount: float
) -> Dictionary:
	if data.federation == null:
		return _failure("No federation data available.")
	var community := data.federation.get_community(community_id)
	if community.is_empty():
		return _failure("Unknown community.")
	if not data.resources.has(resource_id):
		return _failure("Unknown resource.")
	if not is_finite(amount) or amount <= 0.0:
		return _failure("Transfer amount must be positive.")
	FederationSimulator.ensure_state(data, state)
	var available := state.get_stock(resource_id)
	if available + EconomySimulator.EPSILON < amount:
		return _failure("Not enough %s to send." % data.resources[resource_id].display_name.to_lower())
	var current := FederationSimulator.get_community_stock(state, community_id, resource_id)
	var cap := data.federation.storage_capacity
	if current + amount > cap + EconomySimulator.EPSILON:
		return _failure("%s cannot store that much %s." % [
			str(community.get("display_name", community_id)),
			data.resources[resource_id].display_name.to_lower(),
		])
	var actual_amount := minf(amount, maxf(0.0, cap - current))
	if actual_amount <= 0.0:
		return _failure("%s cannot store that much %s." % [
			str(community.get("display_name", community_id)),
			data.resources[resource_id].display_name.to_lower(),
		])
	state.stocks[resource_id] = maxf(0.0, available - actual_amount)
	state.federation["communities"][community_id]["stocks"][resource_id] = current + actual_amount
	return {
		"ok": true,
		"message": "Sent %s %s to %s." % [
			_format_quantity(actual_amount),
			data.resources[resource_id].display_name.to_lower(),
			str(community.get("display_name", community_id)),
		],
		"missing": {},
	}


func transfer_from_community(
	community_id: String,
	resource_id: String,
	amount: float
) -> Dictionary:
	if data.federation == null:
		return _failure("No federation data available.")
	var community := data.federation.get_community(community_id)
	if community.is_empty():
		return _failure("Unknown community.")
	if not data.resources.has(resource_id):
		return _failure("Unknown resource.")
	if not is_finite(amount) or amount <= 0.0:
		return _failure("Transfer amount must be positive.")
	FederationSimulator.ensure_state(data, state)
	var current := FederationSimulator.get_community_stock(state, community_id, resource_id)
	if current + EconomySimulator.EPSILON < amount:
		return _failure("%s does not have enough %s to send." % [
			str(community.get("display_name", community_id)),
			data.resources[resource_id].display_name.to_lower(),
		])
	var home_stock := state.get_stock(resource_id)
	var home_cap := EconomySimulator.get_storage_capacity(data, state, resource_id)
	if home_stock + amount > home_cap + EconomySimulator.EPSILON:
		return _failure("Storage is full for %s." % data.resources[resource_id].display_name.to_lower())
	var actual_amount := minf(amount, maxf(0.0, home_cap - home_stock))
	if actual_amount <= 0.0:
		return _failure("Storage is full for %s." % data.resources[resource_id].display_name.to_lower())
	state.federation["communities"][community_id]["stocks"][resource_id] = maxf(
		0.0,
		current - actual_amount
	)
	state.stocks[resource_id] = home_stock + actual_amount
	return {
		"ok": true,
		"message": "Received %s %s from %s." % [
			_format_quantity(actual_amount),
			data.resources[resource_id].display_name.to_lower(),
			str(community.get("display_name", community_id)),
		],
		"missing": {},
	}


func is_federation_project_completed(project_id: String) -> bool:
	FederationSimulator.ensure_state(data, state)
	return FederationSimulator.is_project_completed(state, project_id)


func complete_federation_project(project_id: String) -> Dictionary:
	if data.federation == null:
		return _failure("No federation data available.")
	var project := data.federation.get_project(project_id)
	if project.is_empty():
		return _failure("Unknown federation project.")
	FederationSimulator.ensure_state(data, state)
	if FederationSimulator.is_project_completed(state, project_id):
		return _failure("This federation project is already completed.")
	var missing_prerequisites: Array[String] = []
	for prerequisite in project.get("prerequisites", []):
		if not FederationSimulator.is_project_completed(state, prerequisite):
			var prerequisite_project := data.federation.get_project(prerequisite)
			missing_prerequisites.append(
				str(prerequisite_project.get("title", prerequisite)).to_lower()
			)
	if not missing_prerequisites.is_empty():
		return _failure("Requires completed project: %s." % ", ".join(missing_prerequisites))
	var cost: Dictionary = project.get("cost", {})
	var missing := EconomySimulator.get_missing(state, cost)
	if not missing.is_empty():
		return {
			"ok": false,
			"message": _missing_message(missing),
			"missing": missing,
		}
	EconomySimulator.deduct_cost(state, cost)
	state.federation["projects"][project_id] = true
	var message := "Federation project completed: %s." % str(project.get("title", project_id))
	var effects_summary := str(project.get("effects_summary", ""))
	if not effects_summary.is_empty():
		message += " " + effects_summary
	return {"ok": true, "message": message, "missing": {}}


func _format_quantity(amount: float) -> String:
	if absf(amount - roundf(amount)) < 0.001:
		return "%d" % int(roundf(amount))
	return "%.1f" % amount


func get_quality_of_life_report() -> Dictionary:
	var wellbeing := EconomySimulator.get_wellbeing_report(data, state)
	var service_report := ServiceSimulator.compute_report(data, state)
	var dimensions: Array[Dictionary] = []
	for factor in wellbeing.get("factors", []):
		dimensions.append({
			"id": str(factor.get("id", "")),
			"label": str(factor.get("label", "")),
			"percent": int(factor.get("percent", 0)),
			"status": str(factor.get("status", "")),
		})
	for service in service_report.get("services", []):
		dimensions.append({
			"id": str(service.get("id", "")),
			"label": str(service.get("display_name", "")),
			"percent": int(service.get("percent", 0)),
			"status": str(service.get("status", "")),
		})
	var modifiers := GovernanceSimulator.get_active_modifiers(data, state)
	var time_base := 0.25
	if data.governance != null:
		time_base = data.governance.time_autonomy_base
	var time_autonomy := clampf(
		time_base + float(modifiers.get("leisure_bonus", 0.0)),
		0.0,
		1.0
	)
	dimensions.append({
		"id": "time_autonomy",
		"label": "Time autonomy",
		"percent": int(round(time_autonomy * 100.0)),
		"status": "positive" if time_autonomy >= 0.6 else "partial",
	})
	return {
		"wellbeing_score": int(wellbeing.get("score", 0)),
		"wellbeing_level": str(wellbeing.get("level", "")),
		"dimensions": dimensions,
		"services": service_report.get("services", []),
		"time_autonomy": time_autonomy,
	}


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
	var report := EconomySimulator.get_wellbeing_report(data, state)
	var service_report := ServiceSimulator.compute_report(data, state)
	report["service_needs"] = service_report.get("services", [])
	return report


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


func is_technology_researched(technology_id: String) -> bool:
	return ResearchSimulator.is_researched(state, technology_id)


func is_building_unlocked(building_id: String) -> bool:
	var definition: BuildingDefinition = data.buildings.get(building_id)
	if definition == null:
		return false
	if definition.required_technology.is_empty():
		return true
	return is_technology_researched(definition.required_technology)


func get_required_technology_name(building_id: String) -> String:
	var definition: BuildingDefinition = data.buildings.get(building_id)
	if definition == null or definition.required_technology.is_empty():
		return ""
	if data.research == null:
		return definition.required_technology
	var technology := data.research.get_technology(definition.required_technology)
	if technology.is_empty():
		return definition.required_technology
	return str(technology.get("display_name", definition.required_technology))


func get_research_cost(technology_id: String) -> Dictionary:
	if data.research == null:
		return {}
	var technology := data.research.get_technology(technology_id)
	if technology.is_empty():
		return {}
	var cost: Dictionary = technology.get("cost", {})
	return cost.duplicate()


func research_technology(technology_id: String) -> Dictionary:
	if data.research == null:
		return _failure("No research data available.")
	var technology := data.research.get_technology(technology_id)
	if technology.is_empty():
		return _failure("Unknown technology.")
	var display_name := str(technology.get("display_name", technology_id))
	if is_technology_researched(technology_id):
		return _failure("%s is already researched." % display_name)
	var missing_prerequisites := ResearchSimulator.get_missing_prerequisites(
		data,
		state,
		technology_id
	)
	if not missing_prerequisites.is_empty():
		var prerequisite_names: Array[String] = []
		for prerequisite_id in missing_prerequisites:
			var prerequisite := data.research.get_technology(prerequisite_id)
			prerequisite_names.append(str(prerequisite.get("display_name", prerequisite_id)))
		return _failure("Requires research: %s." % ", ".join(prerequisite_names))
	var cost: Dictionary = technology.get("cost", {})
	var missing := EconomySimulator.get_missing(state, cost)
	if not missing.is_empty():
		return {
			"ok": false,
			"message": _missing_message(missing),
			"missing": missing,
		}
	EconomySimulator.deduct_cost(state, cost)
	state.researched[technology_id] = true
	var message := "Researched %s." % display_name
	var effects_summary := str(technology.get("effects_summary", ""))
	if not effects_summary.is_empty():
		message += " " + effects_summary
	return {"ok": true, "message": message, "missing": {}}


func get_world_grid_size() -> int:
	return data.world_grid_size


func _tile_key(x: int, y: int) -> String:
	return "%d,%d" % [x, y]


func get_building_min_distance() -> int:
	return data.world_building_min_distance


func _is_far_enough_from_buildings(tile: Vector2i, occupied: Dictionary) -> bool:
	var min_distance := maxi(1, data.world_building_min_distance)
	for key in occupied:
		var other: Vector2i = key
		if maxi(absi(tile.x - other.x), absi(tile.y - other.y)) < min_distance:
			return false
	return true


func _collect_occupied_tiles() -> Dictionary:
	var occupied: Dictionary = {}
	for building_id in data.building_ids:
		if not state.placements.has(building_id):
			continue
		if state.get_level(building_id) <= 0 and not state.has_construction(building_id):
			continue
		var raw_value: Variant = state.placements[building_id]
		if not raw_value is Dictionary:
			continue
		var raw: Dictionary = raw_value
		var tile := Vector2i(int(raw.get("x", -1)), int(raw.get("y", -1)))
		occupied[tile] = building_id
	return occupied


func is_tile_available_for_building(x: int, y: int) -> bool:
	if not is_tile_in_bounds(x, y) or not is_tile_unlocked(x, y):
		return false
	ensure_world_layout()
	var tile := Vector2i(x, y)
	var occupied := _collect_occupied_tiles()
	if occupied.has(tile):
		return false
	return _is_far_enough_from_buildings(tile, occupied)


func get_placeable_tiles() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	ensure_world_layout()
	var occupied := _collect_occupied_tiles()
	var grid := data.world_grid_size
	for y in range(grid):
		for x in range(grid):
			var tile := Vector2i(x, y)
			if not is_tile_unlocked(x, y) or occupied.has(tile):
				continue
			if _is_far_enough_from_buildings(tile, occupied):
				result.append(tile)
	return result


func is_tile_in_bounds(x: int, y: int) -> bool:
	var grid := data.world_grid_size
	return x >= 0 and y >= 0 and x < grid and y < grid


func is_tile_unlocked(x: int, y: int) -> bool:
	if not is_tile_in_bounds(x, y):
		return false
	if x >= data.world_initial_min and x <= data.world_initial_max \
			and y >= data.world_initial_min and y <= data.world_initial_max:
		return true
	return state.unlocked_plots.has(_tile_key(x, y))


func get_extra_unlocked_count() -> int:
	return state.unlocked_plots.size()


func get_unlock_cost() -> Dictionary:
	var cost: Dictionary = {}
	var factor := pow(
		data.world_unlock_cost_growth,
		float(state.unlocked_plots.size())
	)
	for resource_id in data.world_unlock_base_cost:
		var amount := ceilf(float(data.world_unlock_base_cost[resource_id]) * factor)
		if amount > 0.0:
			cost[str(resource_id)] = amount
	return cost


func unlock_tile(x: int, y: int) -> Dictionary:
	if not is_tile_in_bounds(x, y):
		return _failure("That land is outside the settlement.")
	if is_tile_unlocked(x, y):
		return _failure("This land is already part of the settlement.")
	var cost := get_unlock_cost()
	var missing := EconomySimulator.get_missing(state, cost)
	if not missing.is_empty():
		return {
			"ok": false,
			"message": _missing_message(missing),
			"missing": missing,
		}
	EconomySimulator.deduct_cost(state, cost)
	state.unlocked_plots.append(_tile_key(x, y))
	return {
		"ok": true,
		"message": "New land unlocked and cleared for the community!",
		"missing": {},
	}


func _preferred_tile(building_id: String) -> Vector2i:
	match building_id:
		"housing":
			return Vector2i(2, 2)
		"garden":
			return Vector2i(4, 3)
		"forestry":
			return Vector2i(4, 1)
		"quarry":
			return Vector2i(1, 4)
		"workshop":
			return Vector2i(5, 5)
		"storehouse":
			return Vector2i(6, 3)
		"energy":
			return Vector2i(3, 5)
		"assembly_hall":
			return Vector2i(0, 2)
		"learning_centre":
			return Vector2i(2, 0)
		"library":
			return Vector2i(1, 6)
		"greenhouse":
			return Vector2i(6, 1)
		"clinic":
			return Vector2i(0, 0)
		"community_centre":
			return Vector2i(3, 7)
		"community_transport":
			return Vector2i(5, 7)
		"automated_workshop":
			return Vector2i(7, 5)
		"recycling_centre":
			return Vector2i(7, 7)
		"solar_array":
			return Vector2i(8, 3)
	return Vector2i(-1, -1)


func _find_free_unlocked_tile(occupied: Dictionary) -> Vector2i:
	var grid := data.world_grid_size
	var center_coord := (data.world_initial_min + data.world_initial_max) / 2
	var center := Vector2i(center_coord, center_coord)
	for radius in range(1, grid):
		for y in range(0, grid):
			for x in range(0, grid):
				var tile := Vector2i(x, y)
				if not is_tile_unlocked(x, y) or occupied.has(tile):
					continue
				if not _is_far_enough_from_buildings(tile, occupied):
					continue
				# Prefer tiles near the initial centre.
				if absi(x - center.x) + absi(y - center.y) > radius + 2:
					continue
				return tile
	for y in range(0, grid):
		for x in range(0, grid):
			var tile := Vector2i(x, y)
			if not is_tile_unlocked(x, y) or occupied.has(tile):
				continue
			if _is_far_enough_from_buildings(tile, occupied):
				return tile
	return Vector2i(-1, -1)


func _find_auto_build_tile(building_id: String, occupied: Dictionary) -> Vector2i:
	var preferred := _preferred_tile(building_id)
	if is_tile_unlocked(preferred.x, preferred.y) and not occupied.has(preferred) \
			and _is_far_enough_from_buildings(preferred, occupied):
		return preferred
	return _find_free_unlocked_tile(occupied)


func _find_any_free_unlocked_tile(occupied: Dictionary) -> Vector2i:
	var grid := data.world_grid_size
	for y in range(0, grid):
		for x in range(0, grid):
			var tile := Vector2i(x, y)
			if is_tile_unlocked(x, y) and not occupied.has(tile):
				return tile
	return Vector2i(-1, -1)


func ensure_world_layout() -> void:
	var occupied: Dictionary = {}
	for building_id in data.building_ids:
		if not state.placements.has(building_id):
			continue
		var exists := state.get_level(building_id) > 0 or state.has_construction(building_id)
		var raw_value: Variant = state.placements[building_id]
		if not raw_value is Dictionary:
			state.placements.erase(building_id)
			continue
		var raw: Dictionary = raw_value
		var x_value: Variant = raw.get("x")
		var y_value: Variant = raw.get("y")
		if not (x_value is int or x_value is float) \
				or not (y_value is int or y_value is float):
			state.placements.erase(building_id)
			continue
		var tile := Vector2i(int(x_value), int(y_value))
		if not is_tile_in_bounds(tile.x, tile.y) or occupied.has(tile):
			state.placements.erase(building_id)
			continue
		if not exists:
			state.placements.erase(building_id)
			continue
		occupied[tile] = building_id
	for building_id in data.building_ids:
		if state.get_level(building_id) <= 0 and not state.has_construction(building_id):
			continue
		if state.placements.has(building_id):
			continue
		var tile := _preferred_tile(building_id)
		if not is_tile_unlocked(tile.x, tile.y) or occupied.has(tile) \
				or not _is_far_enough_from_buildings(tile, occupied):
			tile = _find_free_unlocked_tile(occupied)
		if tile.x < 0:
			# Migrated/legacy buildings must always appear on the map even when
			# the spaced unlocked plots are full: fall back to any free plot.
			tile = _find_any_free_unlocked_tile(occupied)
		if tile.x < 0:
			continue
		state.placements[building_id] = {"x": tile.x, "y": tile.y}
		occupied[tile] = building_id


func get_building_at_tile(x: int, y: int) -> String:
	ensure_world_layout()
	for building_id in data.building_ids:
		if not state.placements.has(building_id):
			continue
		var raw: Dictionary = state.placements[building_id]
		if int(raw.get("x", -1)) != x or int(raw.get("y", -1)) != y:
			continue
		if state.get_level(building_id) <= 0 and not state.has_construction(building_id):
			continue
		return building_id
	return ""


func get_building_tile(building_id: String) -> Vector2i:
	if not data.buildings.has(building_id):
		return Vector2i(-1, -1)
	if state.get_level(building_id) <= 0 and not state.has_construction(building_id):
		return Vector2i(-1, -1)
	if state.placements.has(building_id):
		var raw: Dictionary = state.placements[building_id]
		return Vector2i(int(raw.get("x", -1)), int(raw.get("y", -1)))
	ensure_world_layout()
	if state.placements.has(building_id):
		var raw: Dictionary = state.placements[building_id]
		return Vector2i(int(raw.get("x", -1)), int(raw.get("y", -1)))
	return Vector2i(-1, -1)


func is_building_upgradable(building_id: String) -> bool:
	if not data.buildings.has(building_id):
		return false
	return state.get_level(building_id) > 0 and not state.has_construction(building_id)


func start_build_at(building_id: String, x: int, y: int) -> Dictionary:
	if not data.buildings.has(building_id):
		return _failure("Unknown building.")
	var definition: BuildingDefinition = data.buildings[building_id]
	if state.get_level(building_id) > 0:
		return _failure("%s is already built." % definition.display_name)
	if state.has_construction(building_id):
		return _failure("%s is already under construction." % definition.display_name)
	if not is_tile_in_bounds(x, y):
		return _failure("That plot is outside the settlement.")
	if not is_tile_unlocked(x, y):
		return _failure("This land is locked. Unlock it first.")
	if not get_building_at_tile(x, y).is_empty():
		return _failure("That plot already has a building on it.")
	var occupied := _collect_occupied_tiles()
	if not _is_far_enough_from_buildings(Vector2i(x, y), occupied):
		return _failure("Too close to another building. Leave an empty plot between buildings.")
	if not is_building_unlocked(building_id):
		return _failure("Research %s first." % get_required_technology_name(building_id))
	var result := _start_construction(building_id, 1, 0, "building")
	if bool(result.get("ok", false)):
		state.placements[building_id] = {"x": x, "y": y}
	return result


func start_build(building_id: String) -> Dictionary:
	if not data.buildings.has(building_id):
		return _failure("Unknown building.")
	var definition: BuildingDefinition = data.buildings[building_id]
	if state.has_construction(building_id):
		return _failure("%s is already under construction." % definition.display_name)
	if state.get_level(building_id) > 0:
		return _failure("%s is already built." % definition.display_name)
	if not is_building_unlocked(building_id):
		return _failure("Research %s first." % get_required_technology_name(building_id))
	ensure_world_layout()
	var occupied := _collect_occupied_tiles()
	var tile := _find_auto_build_tile(building_id, occupied)
	if tile.x < 0:
		return _failure(
			"No free spaced plot for a new building. Unlock more land or place it from the Settlement map."
		)
	var result := _start_construction(building_id, 1, 0, "building")
	if bool(result.get("ok", false)):
		state.placements[building_id] = {"x": tile.x, "y": tile.y}
	return result


func start_upgrade(building_id: String) -> Dictionary:
	if not data.buildings.has(building_id):
		return _failure("Unknown building.")
	var definition: BuildingDefinition = data.buildings[building_id]
	if state.has_construction(building_id):
		return _failure("%s is already under construction." % definition.display_name)
	var level := state.get_level(building_id)
	if level <= 0:
		return _failure("Build %s first." % definition.display_name)
	if not is_building_unlocked(building_id):
		return _failure("Research %s first." % get_required_technology_name(building_id))
	return _start_construction(building_id, level + 1, level, "upgrading")


func has_construction(building_id: String) -> bool:
	return state.has_construction(building_id)


func get_construction_info(building_id: String) -> Dictionary:
	var entry := state.get_construction(building_id)
	if entry.is_empty():
		return {}
	var total := float(entry.get("total", 0.0))
	var remaining := float(entry.get("remaining", 0.0))
	var fraction := 1.0
	if total > 0.0:
		fraction = clampf(1.0 - remaining / total, 0.0, 1.0)
	return {
		"target_level": int(entry.get("target_level", 1)),
		"remaining": maxf(0.0, remaining),
		"total": total,
		"fraction": fraction,
	}


func get_collection_info(building_id: String) -> Dictionary:
	return EconomySimulator.get_collection_info(data, state, building_id)


func get_collection_ready(building_id: String) -> int:
	return state.get_collection_ready(building_id)


func collect_building(building_id: String) -> Dictionary:
	if not data.buildings.has(building_id):
		return _failure("Unknown building.")
	var definition: BuildingDefinition = data.buildings[building_id]
	if state.get_level(building_id) <= 0:
		return _failure("Build %s first." % definition.display_name)
	var ready := state.get_collection_ready(building_id)
	if ready <= 0:
		return _failure("No harvest ready at %s yet." % definition.display_name)
	var info := EconomySimulator.get_collection_info(data, state, building_id)
	var bonus: Dictionary = info.get("bonus", {})
	var collected: Dictionary = {}
	var reward_parts: Array[String] = []
	var lost_parts: Array[String] = []
	for resource_id in bonus:
		var resource_id_string := str(resource_id)
		var amount := float(bonus[resource_id]) * float(ready)
		var capacity := EconomySimulator.get_storage_capacity(
			data,
			state,
			resource_id_string
		)
		var current := state.get_stock(resource_id_string)
		var added := minf(amount, maxf(0.0, capacity - current))
		var lost := amount - added
		if added > 0.0:
			state.stocks[resource_id_string] = current + added
			collected[resource_id_string] = added
			var resource: ResourceDefinition = data.resources[resource_id_string]
			reward_parts.append("+%s %s" % [
				_format_quantity(added),
				resource.display_name.to_lower(),
			])
		if lost > 0.0:
			var lost_resource: ResourceDefinition = data.resources[resource_id_string]
			lost_parts.append("%s %s" % [
				_format_quantity(lost),
				lost_resource.display_name.to_lower(),
			])
	if collected.is_empty():
		return _failure("Storage is full for %s's harvest." % definition.display_name)
	state.set_collection_ready(building_id, 0)
	state.set_collection_progress(building_id, 0.0)
	var message := "Collected %s from %s." % [
		", ".join(reward_parts),
		definition.display_name,
	]
	if not lost_parts.is_empty():
		message += " Storage full, lost: %s." % ", ".join(lost_parts)
	return {
		"ok": true,
		"message": message,
		"missing": {},
		"collected": collected,
	}


# Immediate build helper used by legacy tests/tools. The settlement UI uses
# start_build/start_upgrade so construction takes time on the map.
func build(building_id: String) -> Dictionary:
	if not data.buildings.has(building_id):
		return _failure("Unknown building.")
	var definition: BuildingDefinition = data.buildings[building_id]
	var level := state.get_level(building_id)
	if level > 0:
		return _failure("%s is already built." % definition.display_name)
	if not is_building_unlocked(building_id):
		return _failure("Research %s first." % get_required_technology_name(building_id))
	return _try_change_level(building_id, 0, 1, "%s built." % definition.display_name)


# Immediate upgrade helper used by legacy tests/tools. See start_upgrade.
func upgrade(building_id: String) -> Dictionary:
	if not data.buildings.has(building_id):
		return _failure("Unknown building.")
	var definition: BuildingDefinition = data.buildings[building_id]
	var level := state.get_level(building_id)
	if level <= 0:
		return _failure("Build %s first." % definition.display_name)
	if not is_building_unlocked(building_id):
		return _failure("Research %s first." % get_required_technology_name(building_id))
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


func is_goal_complete(goal_id: String) -> bool:
	if data.goals == null or not data.goals.goals.has(goal_id):
		return false
	var goal: Dictionary = data.goals.goals[goal_id]
	return _check_goal_condition(goal.get("condition", {}))


func _check_goal_condition(condition: Dictionary) -> bool:
	match str(condition.get("type", "")):
		"building_level":
			return state.get_level(str(condition.get("building_id", ""))) \
				>= int(condition.get("level", 1))
		"assigned_workers":
			return state.get_assigned(str(condition.get("building_id", ""))) \
				>= int(condition.get("count", 1))
		"researched":
			return is_technology_researched(str(condition.get("technology_id", "")))
		"project_completed":
			return is_federation_project_completed(str(condition.get("project_id", "")))
		"all":
			for sub_condition in condition.get("conditions", []):
				if not _check_goal_condition(sub_condition):
					return false
			return true
	return false


func get_active_goal() -> Dictionary:
	if data.goals == null:
		return {}
	var total := data.goals.goal_ids.size()
	var active_index := 0
	for goal_id in data.goals.goal_ids:
		if state.claimed_goals.has(goal_id):
			active_index += 1
			continue
		var goal: Dictionary = data.goals.goals[goal_id]
		return {
			"id": goal_id,
			"title": str(goal.get("title", goal_id)),
			"description": str(goal.get("description", "")),
			"reward": goal.get("reward", {}),
			"complete": is_goal_complete(goal_id),
			"index": active_index + 1,
			"total": total,
		}
	return {"id": "", "all_complete": true, "index": total, "total": total}


func claim_goal(goal_id: String) -> Dictionary:
	if data.goals == null or not data.goals.goals.has(goal_id):
		return _failure("Unknown goal.")
	var active := get_active_goal()
	if str(active.get("id", "")) != goal_id:
		return _failure("Complete the current goal first.")
	if not is_goal_complete(goal_id):
		return _failure("Goal is not complete yet.")
	var goal: Dictionary = data.goals.goals[goal_id]
	var reward: Dictionary = goal.get("reward", {})
	var reward_parts: Array[String] = []
	var lost_parts: Array[String] = []
	for resource_id in reward:
		var amount := float(reward[resource_id])
		if amount <= 0.0:
			continue
		var resource_id_string := str(resource_id)
		var capacity := EconomySimulator.get_storage_capacity(data, state, resource_id_string)
		var current := state.get_stock(resource_id_string)
		var added := minf(amount, maxf(0.0, capacity - current))
		var lost := amount - added
		state.stocks[resource_id_string] = current + added
		var resource: ResourceDefinition = data.resources[resource_id_string]
		if added > 0.0:
			reward_parts.append("+%s %s" % [
				_format_quantity(added),
				resource.display_name.to_lower(),
			])
		if lost > 0.0:
			lost_parts.append("%s %s" % [
				_format_quantity(lost),
				resource.display_name.to_lower(),
			])
	state.claimed_goals[goal_id] = true
	var message := "Goal claimed: %s!" % str(goal.get("title", goal_id))
	if not reward_parts.is_empty():
		message += " Rewards: %s." % ", ".join(reward_parts)
	if not lost_parts.is_empty():
		message += " Storage full, lost: %s." % ", ".join(lost_parts)
	return {
		"ok": true,
		"message": message,
		"missing": {},
	}


func share_meal() -> Dictionary:
	if state.population <= 0:
		return _failure("No residents to share a meal with.")
	var cost := {"food": 5.0}
	var missing := EconomySimulator.get_missing(state, cost)
	if not missing.is_empty():
		return {
			"ok": false,
			"message": _missing_message(missing),
			"missing": missing,
		}
	EconomySimulator.deduct_cost(state, cost)
	state.community_spirit = clampf(state.community_spirit + 0.30, 0.0, 1.0)
	return {
		"ok": true,
		"message": "Community meal shared! Spirit is now %d%%." % int(round(
			state.community_spirit * 100.0
		)),
		"missing": {},
	}


func assign_idle_workers() -> Dictionary:
	var assigned_count := 0
	while EconomySimulator.get_unassigned_workers(data, state) > 0:
		var assigned_any := false
		for building_id in data.building_ids:
			var capacity := EconomySimulator.get_worker_capacity(data, state, building_id)
			if capacity <= 0:
				continue
			var current := state.get_assigned(building_id)
			if current >= capacity:
				continue
			state.set_assigned(building_id, current + 1)
			assigned_count += 1
			assigned_any = true
			if EconomySimulator.get_unassigned_workers(data, state) <= 0:
				break
		if not assigned_any:
			break
	if assigned_count <= 0:
		return _failure("No idle workers or free worker slots.")
	return {
		"ok": true,
		"message": "Assigned %d idle worker%s to open roles." % [
			assigned_count,
			"" if assigned_count == 1 else "s",
		],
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


func _start_construction(
	building_id: String,
	target_level: int,
	current_level: int,
	verb: String
) -> Dictionary:
	var definition: BuildingDefinition = data.buildings[building_id]
	var cost := EconomySimulator.get_cost(data, building_id, current_level)
	var missing := EconomySimulator.get_missing(state, cost)
	if not missing.is_empty():
		return {
			"ok": false,
			"message": _missing_message(missing),
			"missing": missing,
		}
	var duration := EconomySimulator.get_construction_duration(
		data,
		building_id,
		current_level
	)
	EconomySimulator.deduct_cost(state, cost)
	state.constructions[building_id] = {
		"target_level": target_level,
		"remaining": duration,
		"total": duration,
	}
	var seconds := int(ceilf(duration))
	var message := ""
	if current_level <= 0:
		message = "Started %s %s (%ds)." % [
			verb,
			definition.display_name,
			seconds,
		]
	else:
		message = "Started %s %s to level %d (%ds)." % [
			verb,
			definition.display_name,
			target_level,
			seconds,
		]
	return {"ok": true, "message": message, "missing": {}}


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
