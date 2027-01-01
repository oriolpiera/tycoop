class_name GovernanceSimulator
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


static func get_active_modifiers(data: GameData, state: GameState) -> Dictionary:
	var modifiers: Dictionary = DEFAULT_MODIFIERS.duplicate()
	var governance := data.governance
	if governance == null:
		return modifiers

	for policy_id in governance.policy_ids:
		var policy: Dictionary = governance.policies.get(policy_id, {})
		if policy.is_empty():
			continue
		var option_id := str(state.policies.get(policy_id, policy.get("default_option", "")))
		var options: Dictionary = policy.get("options", {})
		var option: Dictionary = options.get(option_id, {})
		if not option.is_empty():
			_merge_modifiers(modifiers, option.get("modifiers", {}))

	for proposal_id in state.proposals:
		var choice := governance.get_proposal_choice(
			str(proposal_id),
			str(state.proposals[proposal_id])
		)
		if not choice.is_empty():
			_merge_modifiers(modifiers, choice.get("modifiers", {}))

	for event_id in state.events:
		var choice := governance.get_event_choice(
			str(event_id),
			str(state.events[event_id])
		)
		if not choice.is_empty():
			_merge_modifiers(modifiers, choice.get("modifiers", {}))

	for approach_id in state.approaches:
		var approach := governance.get_approach(str(approach_id))
		if approach.is_empty():
			continue
		if bool(state.approaches[approach_id]):
			_merge_modifiers(modifiers, approach.get("modifiers", {}))

	_merge_modifiers(modifiers, ResearchSimulator.get_active_modifiers(data, state))
	_merge_modifiers(modifiers, FederationSimulator.get_active_modifiers(data, state))
	var spirit := clampf(state.community_spirit, 0.0, 1.0)
	if spirit > 0.0:
		modifiers["participation_bonus"] = float(modifiers.get("participation_bonus", 0.0)) \
			+ spirit * 0.25
		modifiers["coordination_bonus"] = float(modifiers.get("coordination_bonus", 0.0)) \
			+ spirit * 0.10
		modifiers["leisure_bonus"] = float(modifiers.get("leisure_bonus", 0.0)) + spirit * 0.10
	return modifiers


static func _merge_modifiers(target: Dictionary, source: Dictionary) -> void:
	for key in source:
		if not key is String:
			continue
		var value := float(source[key])
		if key.ends_with("_multiplier"):
			target[key] = float(target.get(key, 1.0)) * value
		else:
			target[key] = float(target.get(key, 0.0)) + value


static func get_hall_level(data: GameData, state: GameState) -> int:
	var governance := data.governance
	if governance == null:
		return 0
	return state.get_level(governance.assembly_building_id)


static func get_active_policy_option(
	data: GameData,
	state: GameState,
	policy_id: String
) -> String:
	var governance := data.governance
	if governance == null:
		return ""
	var policy := governance.get_policy(policy_id)
	if policy.is_empty():
		return ""
	return str(state.policies.get(policy_id, policy.get("default_option", "")))


static func compute_indicators(data: GameData, state: GameState) -> Dictionary:
	var governance := data.governance
	if governance == null:
		return {
			"participation": 0.0,
			"coordination": 0.0,
			"participation_percent": 0,
			"coordination_percent": 0,
			"hall_level": 0,
			"active_approach_count": 0,
			"approach_overhead": 0.0,
		}
	var hall_level := get_hall_level(data, state)
	var modifiers := get_active_modifiers(data, state)
	var participation := governance.participation_base \
		+ float(hall_level) * governance.participation_per_hall_level \
		+ float(modifiers.get("participation_bonus", 0.0))
	var excess_population := maxf(
		0.0,
		float(state.population) - governance.coordination_population_free
	)
	var active_approach_count := 0
	for approach_id in state.approaches:
		if bool(state.approaches[approach_id]) \
				and not governance.get_approach(str(approach_id)).is_empty():
			active_approach_count += 1
	var approach_overhead := maxf(0.0, float(active_approach_count - 1)) \
		* governance.approach_overhead_per_extra
	var coordination := governance.coordination_base \
		+ float(hall_level) * governance.coordination_per_hall_level \
		- excess_population * governance.coordination_population_penalty_per_person \
		- approach_overhead \
		+ float(modifiers.get("coordination_bonus", 0.0))
	participation = clampf(participation, 0.0, 1.0)
	coordination = clampf(coordination, 0.0, 1.0)
	return {
		"participation": participation,
		"coordination": coordination,
		"participation_percent": int(round(participation * 100.0)),
		"coordination_percent": int(round(coordination * 100.0)),
		"hall_level": hall_level,
		"active_approach_count": active_approach_count,
		"approach_overhead": approach_overhead,
	}


static func is_event_triggered(
	data: GameData,
	state: GameState,
	event_id: String
) -> bool:
	var governance := data.governance
	if governance == null:
		return false
	var event := governance.get_event(event_id)
	if event.is_empty():
		return false
	var trigger: Dictionary = event.get("trigger", {})
	if trigger.has("min_hall_level"):
		if get_hall_level(data, state) < int(trigger["min_hall_level"]):
			return false
	if trigger.has("min_population"):
		if state.population < int(trigger["min_population"]):
			return false
	if trigger.has("min_food"):
		if state.get_stock("food") < float(trigger["min_food"]):
			return false
	return true


static func get_pending_event_ids(data: GameData, state: GameState) -> Array[String]:
	var pending: Array[String] = []
	var governance := data.governance
	if governance == null:
		return pending
	for event_id in governance.event_ids:
		if state.events.has(event_id):
			continue
		if is_event_triggered(data, state, event_id):
			pending.append(event_id)
	return pending
