class_name GoalsData
extends RefCounted

const SUPPORTED_VERSION := 1

var version: int = 0
var goal_ids: Array[String] = []
var goals: Dictionary = {}


static func load_from_file(path: String) -> GoalsData:
	if not FileAccess.file_exists(path):
		return null
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		return null
	var parser := JSON.new()
	if parser.parse(text) != OK:
		return null
	return from_dict(parser.data)


static func from_dict(raw: Variant) -> GoalsData:
	if not raw is Dictionary:
		return null
	var payload: Dictionary = raw
	var data := GoalsData.new()
	var version_value: Variant = payload.get("version")
	if not (version_value is int or version_value is float):
		return null
	var version_number := float(version_value)
	if version_number != floorf(version_number) or int(version_number) != SUPPORTED_VERSION:
		return null
	data.version = int(version_number)

	var goals_value: Variant = payload.get("goals")
	if not goals_value is Array or goals_value.is_empty():
		return null
	for item in goals_value:
		if not item is Dictionary:
			return null
		var goal_raw: Dictionary = item
		var goal_id: Variant = goal_raw.get("id")
		var title: Variant = goal_raw.get("title")
		var description: Variant = goal_raw.get("description")
		if not goal_id is String or goal_id.is_empty():
			return null
		if not title is String or not description is String:
			return null
		var condition: Variant = _parse_condition(goal_raw.get("condition"))
		if condition == null:
			return null
		var reward: Variant = _parse_reward(goal_raw.get("reward", {}))
		if reward == null:
			return null
		if data.goals.has(goal_id):
			return null
		data.goals[goal_id] = {
			"id": goal_id,
			"title": title,
			"description": description,
			"condition": condition,
			"reward": reward,
		}
		data.goal_ids.append(goal_id)
	return data


static func _parse_condition(raw: Variant) -> Variant:
	if not raw is Dictionary:
		return null
	var condition: Dictionary = raw
	var condition_type: Variant = condition.get("type")
	if not condition_type is String:
		return null
	match condition_type:
		"building_level":
			var building_id: Variant = condition.get("building_id")
			var level_value: Variant = condition.get("level")
			if not building_id is String or building_id.is_empty():
				return null
			if not (level_value is int or level_value is float):
				return null
			var level_number := float(level_value)
			if level_number < 1.0 or level_number != floorf(level_number):
				return null
			return {
				"type": condition_type,
				"building_id": building_id,
				"level": int(level_number),
			}
		"assigned_workers":
			var building_id: Variant = condition.get("building_id")
			var count_value: Variant = condition.get("count")
			if not building_id is String or building_id.is_empty():
				return null
			if not (count_value is int or count_value is float):
				return null
			var count_number := float(count_value)
			if count_number < 1.0 or count_number != floorf(count_number):
				return null
			return {
				"type": condition_type,
				"building_id": building_id,
				"count": int(count_number),
			}
		"researched":
			var technology_id: Variant = condition.get("technology_id")
			if not technology_id is String or technology_id.is_empty():
				return null
			return {"type": condition_type, "technology_id": technology_id}
		"project_completed":
			var project_id: Variant = condition.get("project_id")
			if not project_id is String or project_id.is_empty():
				return null
			return {"type": condition_type, "project_id": project_id}
		"all":
			var conditions_value: Variant = condition.get("conditions")
			if not conditions_value is Array or conditions_value.is_empty():
				return null
			var parsed: Array = []
			for item in conditions_value:
				var sub_condition: Variant = _parse_condition(item)
				if sub_condition == null:
					return null
				parsed.append(sub_condition)
			return {"type": condition_type, "conditions": parsed}
		_:
			return null


static func _parse_reward(raw: Variant) -> Variant:
	if not raw is Dictionary:
		return null
	var source: Dictionary = raw
	var reward: Dictionary = {}
	for resource_id in source:
		if not resource_id is String:
			return null
		var amount: Variant = source[resource_id]
		if not (amount is int or amount is float):
			return null
		var number := float(amount)
		if not is_finite(number) or number < 0.0:
			return null
		reward[resource_id] = number
	return reward
