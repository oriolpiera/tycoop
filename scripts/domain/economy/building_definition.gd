class_name BuildingDefinition
extends RefCounted

var id: String = ""
var display_name: String = ""
var description: String = ""
var base_cost: Dictionary = {}
var cost_growth: float = 1.0
var worker_capacity_per_level: int = 0
var required_technology: String = ""
var service_type: String = ""
var service_capacity_per_level: float = 0.0
var inputs: Dictionary = {}
var outputs: Dictionary = {}
var housing_capacity_per_level: int = 0
var storage_capacity_per_level: Dictionary = {}
var construction_seconds: float = 15.0


static func from_dict(raw: Variant) -> BuildingDefinition:
	if not raw is Dictionary:
		return null
	var data: Dictionary = raw
	var building_id: Variant = data.get("id")
	var name: Variant = data.get("display_name")
	if not building_id is String or not name is String:
		return null
	if building_id.is_empty() or name.is_empty():
		return null

	var definition := BuildingDefinition.new()
	definition.id = building_id
	definition.display_name = name
	var description_value: Variant = data.get("description", "")
	if description_value is String:
		definition.description = description_value

	var cost_value: Variant = data.get("base_cost", {})
	if not cost_value is Dictionary:
		return null
	for resource_id in cost_value:
		if not resource_id is String:
			return null
		var amount: Variant = cost_value[resource_id]
		if not (amount is int or amount is float):
			return null
		if float(amount) < 0.0 or not is_finite(float(amount)):
			return null
		definition.base_cost[resource_id] = float(amount)

	var growth_value: Variant = data.get("cost_growth", 1.0)
	if not (growth_value is int or growth_value is float):
		return null
	if float(growth_value) <= 0.0 or not is_finite(float(growth_value)):
		return null
	definition.cost_growth = float(growth_value)

	var worker_capacity_value: Variant = data.get("worker_capacity_per_level", 0)
	if not (worker_capacity_value is int or worker_capacity_value is float):
		return null
	var worker_capacity_number := float(worker_capacity_value)
	if worker_capacity_number < 0.0 or worker_capacity_number != floorf(worker_capacity_number):
		return null
	definition.worker_capacity_per_level = int(worker_capacity_number)

	var required_tech_value: Variant = data.get("required_technology", "")
	if required_tech_value is String:
		definition.required_technology = required_tech_value
	elif required_tech_value == null:
		definition.required_technology = ""
	else:
		return null

	var service_type_value: Variant = data.get("service_type", "")
	if service_type_value is String:
		definition.service_type = service_type_value
	elif service_type_value == null:
		definition.service_type = ""
	else:
		return null
	var service_capacity_value: Variant = data.get("service_capacity_per_level", 0)
	if not (service_capacity_value is int or service_capacity_value is float):
		return null
	var service_capacity_number := float(service_capacity_value)
	if service_capacity_number < 0.0 or not is_finite(service_capacity_number):
		return null
	definition.service_capacity_per_level = service_capacity_number

	var inputs_value: Variant = data.get("inputs", {})
	if not inputs_value is Dictionary:
		return null
	for resource_id in inputs_value:
		if not resource_id is String:
			return null
		var amount: Variant = inputs_value[resource_id]
		if not (amount is int or amount is float):
			return null
		if float(amount) < 0.0 or not is_finite(float(amount)):
			return null
		definition.inputs[resource_id] = float(amount)

	var outputs_value: Variant = data.get("outputs", {})
	if not outputs_value is Dictionary:
		return null
	for resource_id in outputs_value:
		if not resource_id is String:
			return null
		var amount: Variant = outputs_value[resource_id]
		if not (amount is int or amount is float):
			return null
		if float(amount) < 0.0 or not is_finite(float(amount)):
			return null
		definition.outputs[resource_id] = float(amount)

	var storage_value: Variant = data.get("storage_capacity_per_level", {})
	if not storage_value is Dictionary:
		return null
	for resource_id in storage_value:
		if not resource_id is String:
			return null
		var amount: Variant = storage_value[resource_id]
		if not (amount is int or amount is float):
			return null
		if float(amount) < 0.0 or not is_finite(float(amount)):
			return null
		definition.storage_capacity_per_level[resource_id] = float(amount)

	var housing_value: Variant = data.get("housing_capacity_per_level", 0)
	if not (housing_value is int or housing_value is float):
		return null
	var housing_number := float(housing_value)
	if housing_number < 0.0 or housing_number != floorf(housing_number):
		return null
	definition.housing_capacity_per_level = int(housing_number)

	var construction_value: Variant = data.get("construction_seconds", 15.0)
	if not (construction_value is int or construction_value is float):
		return null
	var construction_number := float(construction_value)
	if construction_number <= 0.0 or not is_finite(construction_number):
		return null
	definition.construction_seconds = construction_number

	return definition
