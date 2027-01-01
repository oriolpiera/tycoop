class_name ResearchData
extends RefCounted

const SUPPORTED_VERSION := 3
const MODIFIER_KEYS := [
	"production_multiplier",
	"food_consumption_multiplier",
	"storage_multiplier",
	"service_capacity_multiplier",
	"participation_bonus",
	"coordination_bonus",
	"leisure_bonus",
]

var version: int = 0
var category_ids: Array[String] = []
var categories: Dictionary = {}
var technology_ids: Array[String] = []
var technologies: Dictionary = {}


static func load_from_file(path: String) -> ResearchData:
	if not FileAccess.file_exists(path):
		push_error("Research data file does not exist: %s" % path)
		return null
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		push_error("Research data file is empty: %s" % path)
		return null
	var parser := JSON.new()
	if parser.parse(text) != OK:
		push_error("Invalid JSON in research data %s: %s" % [path, parser.get_error_message()])
		return null
	return from_dict(parser.data)


static func from_dict(raw: Variant) -> ResearchData:
	if not raw is Dictionary:
		return null
	var payload: Dictionary = raw
	var data := ResearchData.new()
	var version_value: Variant = payload.get("version")
	if not (version_value is int or version_value is float):
		return null
	var version_number := float(version_value)
	if version_number != floorf(version_number) or int(version_number) != SUPPORTED_VERSION:
		return null
	data.version = int(version_number)

	var categories_value: Variant = payload.get("categories")
	if not categories_value is Array or categories_value.is_empty():
		return null
	for item in categories_value:
		if not item is Dictionary:
			return null
		var category_raw: Dictionary = item
		var category_id: Variant = category_raw.get("id")
		var display_name: Variant = category_raw.get("display_name")
		var description: Variant = category_raw.get("description")
		if not category_id is String or category_id.is_empty():
			return null
		if not display_name is String or not description is String:
			return null
		if data.categories.has(category_id):
			return null
		data.categories[category_id] = {
			"id": category_id,
			"display_name": display_name,
			"description": description,
		}
		data.category_ids.append(category_id)

	var technologies_value: Variant = payload.get("technologies")
	if not technologies_value is Array or technologies_value.is_empty():
		return null
	for item in technologies_value:
		var technology := _parse_technology(item, data)
		if technology.is_empty() or data.technologies.has(technology.id):
			return null
		data.technologies[technology.id] = technology
		data.technology_ids.append(technology.id)

	if not _prerequisites_are_valid(data):
		return null
	return data


static func _parse_technology(raw: Variant, data: ResearchData) -> Dictionary:
	if not raw is Dictionary:
		return {}
	var payload: Dictionary = raw
	var tech_id: Variant = payload.get("id")
	var display_name: Variant = payload.get("display_name")
	var description: Variant = payload.get("description")
	var category: Variant = payload.get("category")
	var effects_summary: Variant = payload.get("effects_summary", "")
	if not tech_id is String or tech_id.is_empty():
		return {}
	if not display_name is String or not description is String:
		return {}
	if not category is String or not data.categories.has(category):
		return {}
	if not effects_summary is String:
		return {}

	var cost_value: Variant = payload.get("cost", {})
	if not cost_value is Dictionary:
		return {}
	var cost: Dictionary = {}
	for resource_id in cost_value:
		if not resource_id is String:
			return {}
		var amount: Variant = cost_value[resource_id]
		if not (amount is int or amount is float):
			return {}
		var number := float(amount)
		if not is_finite(number) or number < 0.0:
			return {}
		cost[resource_id] = number

	var prerequisites: Array[String] = []
	var prerequisites_value: Variant = payload.get("prerequisites", [])
	if not prerequisites_value is Array:
		return {}
	for prerequisite in prerequisites_value:
		if not prerequisite is String or prerequisite.is_empty():
			return {}
		prerequisites.append(prerequisite)

	var unlocks: Array[String] = []
	var unlocks_value: Variant = payload.get("unlock_buildings", [])
	if not unlocks_value is Array:
		return {}
	for building_id in unlocks_value:
		if not building_id is String or building_id.is_empty():
			return {}
		unlocks.append(building_id)

	var modifiers: Variant = _parse_modifiers(payload.get("modifiers", {}))
	if modifiers == null:
		return {}
	return {
		"id": tech_id,
		"display_name": display_name,
		"description": description,
		"category": category,
		"cost": cost,
		"prerequisites": prerequisites,
		"unlock_buildings": unlocks,
		"modifiers": modifiers,
		"effects_summary": effects_summary,
	}


static func _parse_modifiers(raw: Variant) -> Variant:
	if not raw is Dictionary:
		return null
	var source: Dictionary = raw
	var modifiers: Dictionary = {}
	for key in source:
		if not key is String or not MODIFIER_KEYS.has(key):
			return null
		var value: Variant = source[key]
		if not (value is int or value is float):
			return null
		var number := float(value)
		if not is_finite(number):
			return null
		if key.ends_with("_multiplier") and number <= 0.0:
			return null
		modifiers[key] = number
	return modifiers


static func _prerequisites_are_valid(data: ResearchData) -> bool:
	for tech_id in data.technology_ids:
		var technology: Dictionary = data.technologies[tech_id]
		for prerequisite in technology.get("prerequisites", []):
			if not data.technologies.has(prerequisite):
				return false
	var resolved: Dictionary = {}
	var remaining: Array[String] = data.technology_ids.duplicate()
	var progressed := true
	while progressed and not remaining.is_empty():
		progressed = false
		var still_remaining: Array[String] = []
		for tech_id in remaining:
			var technology: Dictionary = data.technologies[tech_id]
			var ready := true
			for prerequisite in technology.get("prerequisites", []):
				if not resolved.has(prerequisite):
					ready = false
					break
			if ready:
				resolved[tech_id] = true
				progressed = true
			else:
				still_remaining.append(tech_id)
		remaining = still_remaining
	return remaining.is_empty()


func get_category(category_id: String) -> Dictionary:
	return categories.get(category_id, {})


func get_technology(technology_id: String) -> Dictionary:
	return technologies.get(technology_id, {})
