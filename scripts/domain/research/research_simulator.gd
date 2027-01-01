class_name ResearchSimulator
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


static func is_researched(state: GameState, technology_id: String) -> bool:
	return state.researched.has(technology_id) and bool(state.researched[technology_id])


static func get_active_modifiers(data: GameData, state: GameState) -> Dictionary:
	var modifiers: Dictionary = DEFAULT_MODIFIERS.duplicate()
	var research := data.research
	if research == null:
		return modifiers
	for technology_id in research.technology_ids:
		if not is_researched(state, technology_id):
			continue
		var technology: Dictionary = research.technologies[technology_id]
		var tech_modifiers: Dictionary = technology.get("modifiers", {})
		for key in tech_modifiers:
			var value := float(tech_modifiers[key])
			if key.ends_with("_multiplier"):
				modifiers[key] = float(modifiers.get(key, 1.0)) * value
			else:
				modifiers[key] = float(modifiers.get(key, 0.0)) + value
	return modifiers


static func get_missing_prerequisites(
	data: GameData,
	state: GameState,
	technology_id: String
) -> Array[String]:
	var missing: Array[String] = []
	var research := data.research
	if research == null:
		return missing
	var technology := research.get_technology(technology_id)
	if technology.is_empty():
		return missing
	for prerequisite in technology.get("prerequisites", []):
		if not is_researched(state, prerequisite):
			missing.append(prerequisite)
	return missing
