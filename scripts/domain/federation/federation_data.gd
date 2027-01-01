class_name FederationData
extends RefCounted

const SUPPORTED_VERSION := 1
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
var governance: Dictionary = {}
var storage_capacity: float = 100.0
var community_ids: Array[String] = []
var communities: Dictionary = {}
var project_ids: Array[String] = []
var projects: Dictionary = {}


static func load_from_file(path: String) -> FederationData:
	if not FileAccess.file_exists(path):
		push_error("Federation data file does not exist: %s" % path)
		return null
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		push_error("Federation data file is empty: %s" % path)
		return null
	var parser := JSON.new()
	if parser.parse(text) != OK:
		push_error("Invalid JSON in federation data %s: %s" % [path, parser.get_error_message()])
		return null
	return from_dict(parser.data)


static func from_dict(raw: Variant) -> FederationData:
	if not raw is Dictionary:
		return null
	var payload: Dictionary = raw
	var data := FederationData.new()
	var version_value: Variant = payload.get("version")
	if not (version_value is int or version_value is float):
		return null
	var version_number := float(version_value)
	if version_number != floorf(version_number) or int(version_number) != SUPPORTED_VERSION:
		return null
	data.version = int(version_number)

	var governance_value: Variant = payload.get("governance")
	if not governance_value is Dictionary:
		return null
	var governance_raw: Dictionary = governance_value
	var gov_name: Variant = governance_raw.get("display_name")
	var gov_desc: Variant = governance_raw.get("description")
	if not gov_name is String or not gov_desc is String:
		return null
	data.governance = {"display_name": gov_name, "description": gov_desc}

	var cap_value: Variant = payload.get("storage_capacity")
	if not (cap_value is int or cap_value is float):
		return null
	var cap_number := float(cap_value)
	if cap_number <= 0.0 or not is_finite(cap_number):
		return null
	data.storage_capacity = cap_number

	var communities_value: Variant = payload.get("communities")
	if not communities_value is Array or communities_value.is_empty():
		return null
	for item in communities_value:
		var community := _parse_community(item)
		if community.is_empty() or data.communities.has(community.id):
			return null
		data.communities[community.id] = community
		data.community_ids.append(community.id)

	var projects_value: Variant = payload.get("projects")
	if not projects_value is Array:
		return null
	for item in projects_value:
		var project := _parse_project(item)
		if project.is_empty() or data.projects.has(project.id):
			return null
		data.projects[project.id] = project
		data.project_ids.append(project.id)
	for project_id in data.project_ids:
		for prerequisite in data.projects[project_id].get("prerequisites", []):
			if not data.projects.has(prerequisite):
				return null
	return data


static func _parse_community(raw: Variant) -> Dictionary:
	if not raw is Dictionary:
		return {}
	var payload: Dictionary = raw
	var community_id: Variant = payload.get("id")
	var display_name: Variant = payload.get("display_name")
	var role: Variant = payload.get("role")
	var description: Variant = payload.get("description")
	var specialization: Variant = payload.get("specialization")
	if not community_id is String or community_id.is_empty():
		return {}
	if not display_name is String or not role is String or not description is String:
		return {}
	if not specialization is String or specialization.is_empty():
		return {}
	var production: Variant = _parse_rates(payload.get("production", {}))
	if production == null:
		return {}
	var consumption: Variant = _parse_rates(payload.get("consumption", {}))
	if consumption == null:
		return {}
	var imports: Array[String] = []
	var imports_value: Variant = payload.get("imports", [])
	if not imports_value is Array:
		return {}
	for item in imports_value:
		if not item is String or item.is_empty():
			return {}
		imports.append(item)
	var starting_stocks: Variant = _parse_rates(payload.get("starting_stocks", {}))
	if starting_stocks == null:
		return {}
	return {
		"id": community_id,
		"display_name": display_name,
		"role": role,
		"description": description,
		"specialization": specialization,
		"production": production,
		"consumption": consumption,
		"imports": imports,
		"starting_stocks": starting_stocks,
	}


static func _parse_rates(raw: Variant) -> Variant:
	if not raw is Dictionary:
		return null
	var source: Dictionary = raw
	var rates: Dictionary = {}
	for resource_id in source:
		if not resource_id is String:
			return null
		var value: Variant = source[resource_id]
		if not (value is int or value is float):
			return null
		var number := float(value)
		if not is_finite(number) or number < 0.0:
			return null
		rates[resource_id] = number
	return rates


static func _parse_project(raw: Variant) -> Dictionary:
	if not raw is Dictionary:
		return {}
	var payload: Dictionary = raw
	var project_id: Variant = payload.get("id")
	var title: Variant = payload.get("title")
	var description: Variant = payload.get("description")
	var effects_summary: Variant = payload.get("effects_summary", "")
	if not project_id is String or project_id.is_empty():
		return {}
	if not title is String or not description is String or not effects_summary is String:
		return {}
	var cost: Variant = _parse_rates(payload.get("cost", {}))
	if cost == null:
		return {}
	var prerequisites: Array[String] = []
	var prerequisites_value: Variant = payload.get("prerequisites", [])
	if not prerequisites_value is Array:
		return {}
	for item in prerequisites_value:
		if not item is String or item.is_empty():
			return {}
		prerequisites.append(item)
	var modifiers: Variant = _parse_modifiers(payload.get("modifiers", {}))
	if modifiers == null:
		return {}
	return {
		"id": project_id,
		"title": title,
		"description": description,
		"cost": cost,
		"prerequisites": prerequisites,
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


func get_community(community_id: String) -> Dictionary:
	return communities.get(community_id, {})


func get_project(project_id: String) -> Dictionary:
	return projects.get(project_id, {})
