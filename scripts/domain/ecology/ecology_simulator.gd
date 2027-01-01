class_name EcologySimulator
extends RefCounted


static func get_starting_values(data: GameData) -> Dictionary:
	var values: Dictionary = {}
	if data.ecology == null:
		return values
	for metric_id in data.ecology.metric_ids:
		var metric: Dictionary = data.ecology.metrics[metric_id]
		values[metric_id] = float(metric.get("starting_value", 0.0))
	return values


static func ensure_state(data: GameData, state: GameState) -> void:
	if data.ecology == null:
		return
	for metric_id in data.ecology.metric_ids:
		if not state.ecology.has(metric_id):
			var metric: Dictionary = data.ecology.metrics[metric_id]
			state.ecology[metric_id] = float(metric.get("starting_value", 0.0))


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


static func advance(data: GameData, state: GameState, delta_seconds: float) -> void:
	if data.ecology == null or delta_seconds <= 0.0:
		return
	ensure_state(data, state)
	var totals: Dictionary = {}
	for metric_id in data.ecology.metric_ids:
		var metric: Dictionary = data.ecology.metrics[metric_id]
		var value := float(state.ecology.get(metric_id, metric.get("starting_value", 0.0)))
		totals[metric_id] = value \
			+ float(metric.get("regeneration_per_second", 0.0)) * delta_seconds

	for building_id in data.building_ids:
		if not data.ecology.building_impacts.has(building_id):
			continue
		var level := state.get_level(building_id)
		if level <= 0:
			continue
		var definition: BuildingDefinition = data.buildings[building_id]
		var impact_factor := float(level) * _staffing_factor(
			definition,
			state,
			building_id
		)
		if impact_factor <= 0.0:
			continue
		var impacts: Dictionary = data.ecology.building_impacts[building_id]
		for metric_id in impacts:
			if not data.ecology.metrics.has(metric_id):
				continue
			totals[metric_id] = float(totals.get(metric_id, 0.0)) \
				+ float(impacts[metric_id]) * impact_factor * delta_seconds

	for metric_id in data.ecology.metric_ids:
		state.ecology[metric_id] = clampf(float(totals.get(metric_id, 0.0)), 0.0, 1.0)


static func compute_report(data: GameData, state: GameState) -> Dictionary:
	if data.ecology == null:
		return {"metrics": [], "overall_percent": 0, "overall_status": "healthy"}
	ensure_state(data, state)
	var metrics: Array[Dictionary] = []
	var total := 0.0
	for metric_id in data.ecology.metric_ids:
		var metric: Dictionary = data.ecology.metrics[metric_id]
		var value := clampf(float(state.ecology.get(
			metric_id,
			metric.get("starting_value", 0.0)
		)), 0.0, 1.0)
		var status := "healthy"
		if value < 0.4:
			status = "critical"
		elif value < 0.7:
			status = "strained"
		total += value
		metrics.append({
			"id": metric_id,
			"display_name": str(metric.get("display_name", metric_id)),
			"description": str(metric.get("description", "")),
			"value": value,
			"percent": int(round(value * 100.0)),
			"status": status,
		})
	var count := metrics.size()
	var overall := total / float(count) if count > 0 else 1.0
	var overall_status := "healthy"
	if overall < 0.4:
		overall_status = "critical"
	elif overall < 0.7:
		overall_status = "strained"
	return {
		"metrics": metrics,
		"overall_percent": int(round(overall * 100.0)),
		"overall_status": overall_status,
	}


static func get_value(data: GameData, state: GameState, metric_id: String) -> float:
	if data.ecology == null:
		return 0.0
	ensure_state(data, state)
	return float(state.ecology.get(metric_id, 0.0))
