class_name EcologyData
extends RefCounted

const SUPPORTED_VERSION := 1

var version: int = 0
var metric_ids: Array[String] = []
var metrics: Dictionary = {}
var building_impacts: Dictionary = {}


static func load_from_file(path: String) -> EcologyData:
	if not FileAccess.file_exists(path):
		push_error("Ecology data file does not exist: %s" % path)
		return null
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		push_error("Ecology data file is empty: %s" % path)
		return null
	var parser := JSON.new()
	if parser.parse(text) != OK:
		push_error("Invalid JSON in ecology data %s: %s" % [path, parser.get_error_message()])
		return null
	return from_dict(parser.data)


static func from_dict(raw: Variant) -> EcologyData:
	if not raw is Dictionary:
		return null
	var payload: Dictionary = raw
	var data := EcologyData.new()
	var version_value: Variant = payload.get("version")
	if not (version_value is int or version_value is float):
		return null
	var version_number := float(version_value)
	if version_number != floorf(version_number) or int(version_number) != SUPPORTED_VERSION:
		return null
	data.version = int(version_number)

	var metrics_value: Variant = payload.get("metrics")
	if not metrics_value is Array or metrics_value.is_empty():
		return null
	for item in metrics_value:
		if not item is Dictionary:
			return null
		var raw_metric: Dictionary = item
		var metric_id: Variant = raw_metric.get("id")
		var display_name: Variant = raw_metric.get("display_name")
		var description: Variant = raw_metric.get("description")
		var starting_value: Variant = raw_metric.get("starting_value")
		var regen_value: Variant = raw_metric.get("regeneration_per_second")
		if not metric_id is String or metric_id.is_empty():
			return null
		if not display_name is String or not description is String:
			return null
		if not (starting_value is int or starting_value is float):
			return null
		if not (regen_value is int or regen_value is float):
			return null
		var start_number := float(starting_value)
		var regen_number := float(regen_value)
		if not is_finite(start_number) or start_number < 0.0 or start_number > 1.0:
			return null
		if not is_finite(regen_number) or regen_number < 0.0:
			return null
		if data.metrics.has(metric_id):
			return null
		data.metrics[metric_id] = {
			"id": metric_id,
			"display_name": display_name,
			"description": description,
			"starting_value": start_number,
			"regeneration_per_second": regen_number,
		}
		data.metric_ids.append(metric_id)

	var impacts_value: Variant = payload.get("building_impacts", {})
	if not impacts_value is Dictionary:
		return null
	var impacts_raw: Dictionary = impacts_value
	for building_id in impacts_raw:
		if not building_id is String:
			return null
		var impact_value: Variant = impacts_raw[building_id]
		if not impact_value is Dictionary:
			return null
		var impact_raw: Dictionary = impact_value
		var impact: Dictionary = {}
		for metric_id in impact_raw:
			if not metric_id is String or not data.metrics.has(metric_id):
				return null
			var amount: Variant = impact_raw[metric_id]
			if not (amount is int or amount is float):
				return null
			var number := float(amount)
			if not is_finite(number):
				return null
			impact[metric_id] = number
		data.building_impacts[building_id] = impact
	return data


func get_metric(metric_id: String) -> Dictionary:
	return metrics.get(metric_id, {})
