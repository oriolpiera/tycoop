class_name ServiceSimulator
extends RefCounted


static func _staffing_factor(
	definition: BuildingDefinition,
	state: GameState,
	building_id: String
) -> float:
	var level := state.get_level(building_id)
	if level <= 0:
		return 0.0
	var capacity := definition.worker_capacity_per_level * level
	if capacity <= 0:
		return 1.0
	return clampf(float(state.get_assigned(building_id)) / float(capacity), 0.0, 1.0)


static func compute_report(data: GameData, state: GameState) -> Dictionary:
	if data.services == null:
		return {"services": [], "coverage_by_id": {}}
	var modifiers := GovernanceSimulator.get_active_modifiers(data, state)
	var service_multiplier := float(modifiers.get("service_capacity_multiplier", 1.0))
	var services: Array[Dictionary] = []
	var coverage_by_id: Dictionary = {}
	for service_id in data.services.service_ids:
		var service: Dictionary = data.services.get_service(service_id)
		var total_capacity := 0.0
		for building_id in data.building_ids:
			var definition: BuildingDefinition = data.buildings[building_id]
			if definition.service_type != service_id:
				continue
			var level := state.get_level(building_id)
			if level <= 0:
				continue
			var staffing := _staffing_factor(definition, state, building_id)
			total_capacity += definition.service_capacity_per_level * float(level) * staffing
		total_capacity *= service_multiplier
		var coverage := 1.0
		if state.population > 0:
			coverage = clampf(total_capacity / float(state.population), 0.0, 1.0)
		var status := "covered"
		if coverage < 0.999:
			status = "partial" if coverage > 0.0 else "unmet"
		coverage_by_id[service_id] = coverage
		services.append({
			"id": service_id,
			"display_name": str(service.get("display_name", service_id)),
			"description": str(service.get("description", "")),
			"hint": str(service.get("hint", "")),
			"coverage": coverage,
			"percent": int(round(coverage * 100.0)),
			"status": status,
			"total_capacity": total_capacity,
			"population": state.population,
		})
	return {"services": services, "coverage_by_id": coverage_by_id}


static func get_coverage(data: GameData, state: GameState, service_id: String) -> float:
	var report := compute_report(data, state)
	var coverage: Dictionary = report.get("coverage_by_id", {})
	return float(coverage.get(service_id, 0.0))
