class_name ServiceData
extends RefCounted

const SUPPORTED_VERSION := 1

var version: int = 0
var service_ids: Array[String] = []
var services: Dictionary = {}


static func load_from_file(path: String) -> ServiceData:
	if not FileAccess.file_exists(path):
		push_error("Service data file does not exist: %s" % path)
		return null
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		push_error("Service data file is empty: %s" % path)
		return null
	var parser := JSON.new()
	if parser.parse(text) != OK:
		push_error("Invalid JSON in service data %s: %s" % [path, parser.get_error_message()])
		return null
	return from_dict(parser.data)


static func from_dict(raw: Variant) -> ServiceData:
	if not raw is Dictionary:
		return null
	var payload: Dictionary = raw
	var data := ServiceData.new()
	var version_value: Variant = payload.get("version")
	if not (version_value is int or version_value is float):
		return null
	var version_number := float(version_value)
	if version_number != floorf(version_number) or int(version_number) != SUPPORTED_VERSION:
		return null
	data.version = int(version_number)

	var services_value: Variant = payload.get("services")
	if not services_value is Array or services_value.is_empty():
		return null
	for item in services_value:
		if not item is Dictionary:
			return null
		var service_raw: Dictionary = item
		var service_id: Variant = service_raw.get("id")
		var display_name: Variant = service_raw.get("display_name")
		var description: Variant = service_raw.get("description")
		var hint: Variant = service_raw.get("hint", "")
		if not service_id is String or service_id.is_empty():
			return null
		if not display_name is String or not description is String or not hint is String:
			return null
		if data.services.has(service_id):
			return null
		data.services[service_id] = {
			"id": service_id,
			"display_name": display_name,
			"description": description,
			"hint": hint,
		}
		data.service_ids.append(service_id)
	return data


func get_service(service_id: String) -> Dictionary:
	return services.get(service_id, {})
