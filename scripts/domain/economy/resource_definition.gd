class_name ResourceDefinition
extends RefCounted

var id: String = ""
var display_name: String = ""
var description: String = ""
var storage_capacity: float = 100.0


static func from_dict(raw: Variant) -> ResourceDefinition:
	if not raw is Dictionary:
		return null
	var data: Dictionary = raw
	var resource_id: Variant = data.get("id")
	var name: Variant = data.get("display_name")
	if not resource_id is String or not name is String:
		return null
	if resource_id.is_empty() or name.is_empty():
		return null
	var definition := ResourceDefinition.new()
	definition.id = resource_id
	definition.display_name = name
	var description_value: Variant = data.get("description", "")
	if description_value is String:
		definition.description = description_value
	var capacity_value: Variant = data.get("storage_capacity")
	if not (capacity_value is int or capacity_value is float):
		return null
	var capacity_number := float(capacity_value)
	if capacity_number <= 0.0 or not is_finite(capacity_number):
		return null
	definition.storage_capacity = capacity_number
	return definition
