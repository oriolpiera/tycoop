class_name GovernanceData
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
var assembly_building_id: String = "assembly_hall"
var participation_base: float = 0.0
var participation_per_hall_level: float = 0.0
var coordination_base: float = 0.0
var coordination_per_hall_level: float = 0.0
var coordination_population_free: float = 0.0
var coordination_population_penalty_per_person: float = 0.0
var approach_overhead_per_extra: float = 0.0
var time_autonomy_base: float = 0.25
var policy_ids: Array[String] = []
var policies: Dictionary = {}
var approach_ids: Array[String] = []
var approaches: Dictionary = {}
var proposal_ids: Array[String] = []
var proposals: Dictionary = {}
var event_ids: Array[String] = []
var events: Dictionary = {}


static func load_from_file(path: String) -> GovernanceData:
	if not FileAccess.file_exists(path):
		push_error("Governance data file does not exist: %s" % path)
		return null
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		push_error("Governance data file is empty: %s" % path)
		return null
	var parser := JSON.new()
	if parser.parse(text) != OK:
		push_error("Invalid JSON in governance data %s: %s" % [path, parser.get_error_message()])
		return null
	return from_dict(parser.data)


static func from_dict(raw: Variant) -> GovernanceData:
	if not raw is Dictionary:
		return null
	var payload: Dictionary = raw
	var data := GovernanceData.new()
	var version_value: Variant = payload.get("version")
	if not (version_value is int or version_value is float):
		return null
	var version_number := float(version_value)
	if version_number != floorf(version_number) or int(version_number) != SUPPORTED_VERSION:
		return null
	data.version = int(version_number)

	var indicators_value: Variant = payload.get("indicators")
	if not indicators_value is Dictionary:
		return null
	var indicators: Dictionary = indicators_value
	var building_id: Variant = indicators.get("assembly_building_id", "assembly_hall")
	if not building_id is String or building_id.is_empty():
		return null
	data.assembly_building_id = building_id
	var numeric_fields := {
		"participation_base": "participation_base",
		"participation_per_hall_level": "participation_per_hall_level",
		"coordination_base": "coordination_base",
		"coordination_per_hall_level": "coordination_per_hall_level",
		"coordination_population_free": "coordination_population_free",
		"coordination_population_penalty_per_person": "coordination_population_penalty_per_person",
		"approach_overhead_per_extra": "approach_overhead_per_extra",
		"time_autonomy_base": "time_autonomy_base",
	}
	for key in numeric_fields:
		var value: Variant = indicators.get(key)
		if not (value is int or value is float):
			return null
		var number := float(value)
		if not is_finite(number) or number < 0.0:
			return null
		data.set(key, number)

	var policies_value: Variant = payload.get("policies")
	if not policies_value is Array:
		return null
	for item in policies_value:
		var policy := _parse_policy(item)
		if policy.is_empty() or data.policies.has(policy.id):
			return null
		data.policies[policy.id] = policy
		data.policy_ids.append(policy.id)

	var approaches_value: Variant = payload.get("approaches")
	if not approaches_value is Array:
		return null
	for item in approaches_value:
		var approach := _parse_approach(item)
		if approach.is_empty() or data.approaches.has(approach.id):
			return null
		data.approaches[approach.id] = approach
		data.approach_ids.append(approach.id)

	var proposals_value: Variant = payload.get("proposals")
	if not proposals_value is Array:
		return null
	for item in proposals_value:
		var proposal := _parse_decision(item, false)
		if proposal.is_empty() or data.proposals.has(proposal.id):
			return null
		data.proposals[proposal.id] = proposal
		data.proposal_ids.append(proposal.id)

	var events_value: Variant = payload.get("events")
	if not events_value is Array:
		return null
	for item in events_value:
		var event := _parse_decision(item, true)
		if event.is_empty() or data.events.has(event.id):
			return null
		data.events[event.id] = event
		data.event_ids.append(event.id)

	return data


static func _parse_policy(raw: Variant) -> Dictionary:
	if not raw is Dictionary:
		return {}
	var payload: Dictionary = raw
	var policy_id: Variant = payload.get("id")
	var display_name: Variant = payload.get("display_name")
	var description: Variant = payload.get("description")
	var required_value: Variant = payload.get("required_hall_level", 1)
	var default_option: Variant = payload.get("default_option")
	if not policy_id is String or policy_id.is_empty():
		return {}
	if not display_name is String or not description is String:
		return {}
	if not default_option is String or default_option.is_empty():
		return {}
	if not (required_value is int or required_value is float):
		return {}
	var required_number := float(required_value)
	if required_number < 0.0 or required_number != floorf(required_number):
		return {}
	var options_value: Variant = payload.get("options")
	if not options_value is Array or options_value.is_empty():
		return {}
	var option_ids: Array[String] = []
	var options: Dictionary = {}
	for item in options_value:
		var option := _parse_option(item)
		if option.is_empty() or options.has(option.id):
			return {}
		options[option.id] = option
		option_ids.append(option.id)
	if not options.has(default_option):
		return {}
	return {
		"id": policy_id,
		"display_name": display_name,
		"description": description,
		"required_hall_level": int(required_number),
		"default_option": default_option,
		"option_ids": option_ids,
		"options": options,
	}


static func _parse_approach(raw: Variant) -> Dictionary:
	if not raw is Dictionary:
		return {}
	var payload: Dictionary = raw
	var approach_id: Variant = payload.get("id")
	var display_name: Variant = payload.get("display_name")
	var description: Variant = payload.get("description")
	var effects_summary: Variant = payload.get("effects_summary", "")
	var required_value: Variant = payload.get("required_hall_level", 1)
	if not approach_id is String or approach_id.is_empty():
		return {}
	if not display_name is String or not description is String:
		return {}
	if not effects_summary is String:
		return {}
	if not (required_value is int or required_value is float):
		return {}
	var required_number := float(required_value)
	if required_number < 0.0 or required_number != floorf(required_number):
		return {}
	var modifiers: Variant = _parse_modifiers(payload.get("modifiers", {}))
	if modifiers == null:
		return {}
	return {
		"id": approach_id,
		"display_name": display_name,
		"description": description,
		"required_hall_level": int(required_number),
		"effects_summary": effects_summary,
		"modifiers": modifiers,
	}


static func _parse_option(raw: Variant) -> Dictionary:
	if not raw is Dictionary:
		return {}
	var payload: Dictionary = raw
	var option_id: Variant = payload.get("id")
	var display_name: Variant = payload.get("display_name")
	var description: Variant = payload.get("description")
	var effects_summary: Variant = payload.get("effects_summary", "")
	if not option_id is String or option_id.is_empty():
		return {}
	if not display_name is String or not description is String:
		return {}
	if not effects_summary is String:
		return {}
	var modifiers: Variant = _parse_modifiers(payload.get("modifiers", {}))
	if modifiers == null:
		return {}
	return {
		"id": option_id,
		"display_name": display_name,
		"description": description,
		"effects_summary": effects_summary,
		"modifiers": modifiers,
	}


static func _parse_decision(raw: Variant, is_event: bool) -> Dictionary:
	if not raw is Dictionary:
		return {}
	var payload: Dictionary = raw
	var decision_id: Variant = payload.get("id")
	var title: Variant = payload.get("title")
	var description: Variant = payload.get("description")
	if not decision_id is String or decision_id.is_empty():
		return {}
	if not title is String or not description is String:
		return {}
	var required_number := 1
	if not is_event:
		var required_value: Variant = payload.get("required_hall_level", 1)
		if not (required_value is int or required_value is float):
			return {}
		var required_float := float(required_value)
		if required_float < 0.0 or required_float != floorf(required_float):
			return {}
		required_number = int(required_float)
	var trigger: Dictionary = {}
	if is_event:
		var trigger_value: Variant = payload.get("trigger", {})
		if not trigger_value is Dictionary:
			return {}
		var trigger_raw: Dictionary = trigger_value
		var trigger_result: Variant = _parse_trigger(trigger_raw)
		if trigger_result == null:
			return {}
		trigger = trigger_result
	var choices_value: Variant = payload.get("choices")
	if not choices_value is Array or choices_value.is_empty():
		return {}
	var choice_ids: Array[String] = []
	var choices: Dictionary = {}
	for item in choices_value:
		var choice := _parse_choice(item)
		if choice.is_empty() or choices.has(choice.id):
			return {}
		choices[choice.id] = choice
		choice_ids.append(choice.id)
	var result := {
		"id": decision_id,
		"title": title,
		"description": description,
		"required_hall_level": required_number,
		"choice_ids": choice_ids,
		"choices": choices,
	}
	if is_event:
		result["trigger"] = trigger
	return result


static func _parse_trigger(raw: Dictionary) -> Variant:
	var trigger: Dictionary = {}
	for key in raw:
		if not key is String:
			return null
		var value: Variant = raw[key]
		if not (value is int or value is float):
			return null
		var number := float(value)
		if not is_finite(number) or number < 0.0:
			return null
		if key == "min_hall_level" or key == "min_population":
			if number != floorf(number):
				return null
			trigger[key] = int(number)
		elif key == "min_food":
			trigger[key] = number
		else:
			return null
	return trigger


static func _parse_choice(raw: Variant) -> Dictionary:
	if not raw is Dictionary:
		return {}
	var payload: Dictionary = raw
	var choice_id: Variant = payload.get("id")
	var label: Variant = payload.get("label")
	var description: Variant = payload.get("description")
	var effects_summary: Variant = payload.get("effects_summary", "")
	var costs_value: Variant = payload.get("costs", {})
	var effects_value: Variant = payload.get("effects", {})
	if not choice_id is String or choice_id.is_empty():
		return {}
	if not label is String or not description is String:
		return {}
	if not effects_summary is String:
		return {}
	if not costs_value is Dictionary or not effects_value is Dictionary:
		return {}
	var costs: Dictionary = {}
	for resource_id in costs_value:
		if not resource_id is String:
			return {}
		var amount: Variant = costs_value[resource_id]
		if not (amount is int or amount is float):
			return {}
		var number := float(amount)
		if not is_finite(number) or number < 0.0:
			return {}
		costs[resource_id] = number
	var effects: Dictionary = {}
	for resource_id in effects_value:
		if not resource_id is String:
			return {}
		var amount: Variant = effects_value[resource_id]
		if not (amount is int or amount is float):
			return {}
		var number := float(amount)
		if not is_finite(number):
			return {}
		effects[resource_id] = number
	var modifiers: Variant = _parse_modifiers(payload.get("modifiers", {}))
	if modifiers == null:
		return {}
	return {
		"id": choice_id,
		"label": label,
		"description": description,
		"effects_summary": effects_summary,
		"costs": costs,
		"effects": effects,
		"modifiers": modifiers,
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


func get_policy(policy_id: String) -> Dictionary:
	return policies.get(policy_id, {})


func get_policy_option(policy_id: String, option_id: String) -> Dictionary:
	var policy := get_policy(policy_id)
	if policy.is_empty():
		return {}
	var options: Dictionary = policy.get("options", {})
	return options.get(option_id, {})


func get_approach(approach_id: String) -> Dictionary:
	return approaches.get(approach_id, {})


func get_proposal(proposal_id: String) -> Dictionary:
	return proposals.get(proposal_id, {})


func get_proposal_choice(proposal_id: String, choice_id: String) -> Dictionary:
	var proposal := get_proposal(proposal_id)
	if proposal.is_empty():
		return {}
	var choices: Dictionary = proposal.get("choices", {})
	return choices.get(choice_id, {})


func get_event(event_id: String) -> Dictionary:
	return events.get(event_id, {})


func get_event_choice(event_id: String, choice_id: String) -> Dictionary:
	var event := get_event(event_id)
	if event.is_empty():
		return {}
	var choices: Dictionary = event.get("choices", {})
	return choices.get(choice_id, {})
