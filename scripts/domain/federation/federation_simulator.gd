class_name FederationSimulator
extends RefCounted

const DEFAULT_MODIFIERS := {
	"production_multiplier": 1.0,
	"food_consumption_multiplier": 1.0,
	"storage_multiplier": 1.0,
	"service_capacity_multiplier": 1.0,
	"participation_bonus": 0.0,
	"coordination_bonus": 0.0,
	"leisure_bonus": 0.0,
}


static func create_initial_state(data: GameData) -> Dictionary:
	var federation: Dictionary = {"communities": {}, "projects": {}}
	if data.federation == null:
		return federation
	for community_id in data.federation.community_ids:
		var definition: Dictionary = data.federation.communities[community_id]
		var stocks: Dictionary = {}
		for resource_id in data.resource_ids:
			stocks[resource_id] = 0.0
		var starting: Dictionary = definition.get("starting_stocks", {})
		for resource_id in starting:
			if data.resources.has(resource_id):
				stocks[resource_id] = float(starting[resource_id])
		federation["communities"][community_id] = {"stocks": stocks}
	return federation


static func ensure_state(data: GameData, state: GameState) -> void:
	if data.federation == null:
		return
	if state.federation.is_empty():
		state.federation = create_initial_state(data)
		return
	if not state.federation.has("communities"):
		state.federation["communities"] = {}
	if not state.federation.has("projects"):
		state.federation["projects"] = {}
	for community_id in data.federation.community_ids:
		if not state.federation["communities"].has(community_id):
			state.federation["communities"][community_id] = {"stocks": {}}
		var community_state: Dictionary = state.federation["communities"][community_id]
		if not community_state.has("stocks"):
			community_state["stocks"] = {}
		for resource_id in data.resource_ids:
			if not community_state["stocks"].has(resource_id):
				community_state["stocks"][resource_id] = 0.0


static func advance(data: GameData, state: GameState, delta_seconds: float) -> void:
	if data.federation == null or delta_seconds <= 0.0:
		return
	ensure_state(data, state)
	var cap := data.federation.storage_capacity
	for community_id in data.federation.community_ids:
		var definition: Dictionary = data.federation.communities[community_id]
		var stocks: Dictionary = state.federation["communities"][community_id]["stocks"]
		var consumption: Dictionary = definition.get("consumption", {})
		var production: Dictionary = definition.get("production", {})
		var production_factor := 1.0
		for resource_id in production:
			var desired_output := float(production[resource_id]) * delta_seconds
			if desired_output <= 0.000001:
				continue
			var headroom := maxf(0.0, cap - float(stocks.get(resource_id, 0.0)))
			production_factor = minf(production_factor, headroom / desired_output)
		production_factor = clampf(production_factor, 0.0, 1.0)
		if production_factor <= 0.000001:
			continue
		var can_produce := true
		for resource_id in consumption:
			var need := float(consumption[resource_id]) * delta_seconds * production_factor
			if float(stocks.get(resource_id, 0.0)) + 0.000001 < need:
				can_produce = false
				break
		if not can_produce:
			continue
		for resource_id in consumption:
			var need := float(consumption[resource_id]) * delta_seconds * production_factor
			stocks[resource_id] = maxf(0.0, float(stocks.get(resource_id, 0.0)) - need)
		for resource_id in production:
			var amount := float(production[resource_id]) * delta_seconds * production_factor
			stocks[resource_id] = clampf(
				float(stocks.get(resource_id, 0.0)) + amount,
				0.0,
				cap
			)


static func get_active_modifiers(data: GameData, state: GameState) -> Dictionary:
	var modifiers: Dictionary = DEFAULT_MODIFIERS.duplicate()
	if data.federation == null:
		return modifiers
	var completed: Dictionary = state.federation.get("projects", {})
	for project_id in data.federation.project_ids:
		if not completed.has(project_id) or not bool(completed[project_id]):
			continue
		var project: Dictionary = data.federation.projects[project_id]
		var project_modifiers: Dictionary = project.get("modifiers", {})
		for key in project_modifiers:
			var value := float(project_modifiers[key])
			if key.ends_with("_multiplier"):
				modifiers[key] = float(modifiers.get(key, 1.0)) * value
			else:
				modifiers[key] = float(modifiers.get(key, 0.0)) + value
	return modifiers


static func is_project_completed(state: GameState, project_id: String) -> bool:
	var completed: Dictionary = state.federation.get("projects", {})
	return completed.has(project_id) and bool(completed[project_id])


static func get_community_stock(
	state: GameState,
	community_id: String,
	resource_id: String
) -> float:
	var communities: Dictionary = state.federation.get("communities", {})
	var community: Dictionary = communities.get(community_id, {})
	var stocks: Dictionary = community.get("stocks", {})
	return float(stocks.get(resource_id, 0.0))


static func compute_report(data: GameData, state: GameState) -> Dictionary:
	if data.federation == null:
		return {"communities": [], "projects": [], "governance": {}}
	ensure_state(data, state)
	var communities: Array[Dictionary] = []
	var cap := data.federation.storage_capacity
	for community_id in data.federation.community_ids:
		var definition: Dictionary = data.federation.communities[community_id]
		var stocks: Dictionary = state.federation["communities"][community_id]["stocks"]
		var consumption: Dictionary = definition.get("consumption", {})
		var producing := true
		for resource_id in consumption:
			if float(stocks.get(resource_id, 0.0)) + 0.000001 < float(consumption[resource_id]):
				producing = false
				break
		var stock_list: Array[Dictionary] = []
		for resource_id in data.resource_ids:
			var amount := float(stocks.get(resource_id, 0.0))
			if amount > 0.0001:
				stock_list.append({
					"id": resource_id,
					"display_name": str(data.resources[resource_id].display_name),
					"amount": amount,
				})
		communities.append({
			"id": community_id,
			"display_name": str(definition.get("display_name", community_id)),
			"role": str(definition.get("role", "")),
			"description": str(definition.get("description", "")),
			"specialization": str(definition.get("specialization", "")),
			"production": definition.get("production", {}),
			"consumption": consumption,
			"imports": definition.get("imports", []),
			"stocks": stocks,
			"stock_list": stock_list,
			"producing": producing,
			"storage_capacity": cap,
		})
	var projects: Array[Dictionary] = []
	for project_id in data.federation.project_ids:
		var project: Dictionary = data.federation.projects[project_id]
		var completed_flag := is_project_completed(state, project_id)
		var missing_prerequisites: Array[String] = []
		for prerequisite in project.get("prerequisites", []):
			if not is_project_completed(state, prerequisite):
				missing_prerequisites.append(prerequisite)
		var status := "available"
		if completed_flag:
			status = "completed"
		elif not missing_prerequisites.is_empty():
			status = "locked"
		projects.append({
			"id": project_id,
			"title": str(project.get("title", project_id)),
			"description": str(project.get("description", "")),
			"cost": project.get("cost", {}),
			"prerequisites": project.get("prerequisites", []),
			"missing_prerequisites": missing_prerequisites,
			"modifiers": project.get("modifiers", {}),
			"effects_summary": str(project.get("effects_summary", "")),
			"status": status,
		})
	return {
		"communities": communities,
		"projects": projects,
		"governance": data.federation.governance,
	}
