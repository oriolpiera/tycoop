class_name SaveManager
extends RefCounted

const DEFAULT_PATH := "user://savegame.json"
const SCHEMA_VERSION := 13
const BACKUP_SUFFIX := ".bak"
const TEMP_SUFFIX := ".tmp"
const LEGACY_V1_RESOURCE_IDS := ["food", "wood", "stone", "energy"]
const LEGACY_V4_RESOURCE_IDS := [
	"food",
	"wood",
	"stone",
	"energy",
	"tools",
	"construction_materials",
]


static func delete_save_files(path: String = DEFAULT_PATH) -> bool:
	var ok := true
	for suffix in ["", BACKUP_SUFFIX, TEMP_SUFFIX]:
		var target: String = path + str(suffix)
		if FileAccess.file_exists(target) or DirAccess.dir_exists_absolute(target):
			var error := DirAccess.remove_absolute(target)
			if error != OK:
				ok = false
	return ok


static func serialize(state: GameState, data: GameData) -> Dictionary:
	var stocks: Dictionary = {}
	for resource_id in data.resource_ids:
		stocks[resource_id] = state.get_stock(resource_id)
	var buildings: Dictionary = {}
	for building_id in data.building_ids:
		var level := state.get_level(building_id)
		if level > 0:
			buildings[building_id] = level
	var assignments: Dictionary = {}
	for building_id in data.building_ids:
		var assigned := state.get_assigned(building_id)
		if assigned > 0:
			assignments[building_id] = assigned
	var collectables: Dictionary = {}
	for building_id in data.building_ids:
		var progress := state.get_collection_progress(building_id)
		var ready := state.get_collection_ready(building_id)
		if progress > 0.0 or ready > 0:
			collectables[building_id] = {
				"progress": progress,
				"ready": ready,
			}
	return {
		"schema_version": SCHEMA_VERSION,
		"last_saved_unix_time": state.last_saved_unix_time,
		"stocks": stocks,
		"buildings": buildings,
		"population": state.population,
		"assignments": assignments,
		"growth_progress": state.growth_progress,
		"simulation_remainder": state.simulation_remainder,
		"policies": state.policies.duplicate(),
		"proposals": state.proposals.duplicate(),
		"events": state.events.duplicate(),
		"approaches": state.approaches.duplicate(),
		"researched": state.researched.duplicate(),
		"ecology": state.ecology.duplicate(),
		"federation": state.federation.duplicate(true),
		"community_spirit": state.community_spirit,
		"claimed_goals": state.claimed_goals.duplicate(),
		"constructions": state.constructions.duplicate(true),
		"collectables": collectables,
		"placements": state.placements.duplicate(true),
		"unlocked_plots": state.unlocked_plots.duplicate(),
	}


static func deserialize(payload: Variant, data: GameData) -> GameState:
	if not payload is Dictionary:
		return null
	var raw: Dictionary = payload

	var version_value: Variant = raw.get("schema_version")
	if not (version_value is int or version_value is float):
		return null
	var version_number := float(version_value)
	if not is_finite(version_number) or version_number != floorf(version_number):
		return null
	var version := int(version_number)
	if version == 1:
		return _migrate_v1(raw, data)
	if version == 2:
		return _deserialize_state_fields(raw, data, LEGACY_V1_RESOURCE_IDS)
	if version == 3:
		var legacy_state := _deserialize_state_fields(raw, data, LEGACY_V1_RESOURCE_IDS)
		if legacy_state == null:
			return null
		if not _apply_timestamp(legacy_state, raw):
			return null
		return legacy_state
	if version == 4:
		var v4_state := _deserialize_state_fields(raw, data, LEGACY_V4_RESOURCE_IDS)
		if v4_state == null:
			return null
		if not _apply_timestamp(v4_state, raw):
			return null
		return v4_state
	if version == 5:
		var v5_state := _deserialize_state_fields(raw, data, LEGACY_V4_RESOURCE_IDS)
		if v5_state == null:
			return null
		if not _apply_timestamp(v5_state, raw):
			return null
		if not _apply_governance_state(raw, v5_state, data):
			return null
		return v5_state
	if version == 6:
		var v6_state := _deserialize_state_fields(raw, data, LEGACY_V4_RESOURCE_IDS)
		if v6_state == null:
			return null
		if not _apply_timestamp(v6_state, raw):
			return null
		if not _apply_governance_state(raw, v6_state, data):
			return null
		if not _apply_approaches_state(raw, v6_state, data):
			return null
		return v6_state
	if version == 7:
		var v7_state := _deserialize_state_fields(raw, data, data.resource_ids)
		if v7_state == null:
			return null
		if not _apply_timestamp(v7_state, raw):
			return null
		if not _apply_governance_state(raw, v7_state, data):
			return null
		if not _apply_approaches_state(raw, v7_state, data):
			return null
		if not _apply_research_state(raw, v7_state, data):
			return null
		return v7_state
	if version == 8:
		var v8_state := _deserialize_state_fields(raw, data, data.resource_ids)
		if v8_state == null:
			return null
		if not _apply_timestamp(v8_state, raw):
			return null
		if not _apply_governance_state(raw, v8_state, data):
			return null
		if not _apply_approaches_state(raw, v8_state, data):
			return null
		if not _apply_research_state(raw, v8_state, data):
			return null
		if not _apply_ecology_state(raw, v8_state, data):
			return null
		return v8_state
	if version == 9:
		var v9_state := _deserialize_state_fields(raw, data, data.resource_ids)
		if v9_state == null:
			return null
		if not _apply_timestamp(v9_state, raw):
			return null
		if not _apply_governance_state(raw, v9_state, data):
			return null
		if not _apply_approaches_state(raw, v9_state, data):
			return null
		if not _apply_research_state(raw, v9_state, data):
			return null
		if not _apply_ecology_state(raw, v9_state, data):
			return null
		if not _apply_federation_state(raw, v9_state, data):
			return null
		return v9_state
	if version == 10:
		var v10_state := _deserialize_state_fields(raw, data, data.resource_ids)
		if v10_state == null:
			return null
		if not _apply_timestamp(v10_state, raw):
			return null
		if not _apply_governance_state(raw, v10_state, data):
			return null
		if not _apply_approaches_state(raw, v10_state, data):
			return null
		if not _apply_research_state(raw, v10_state, data):
			return null
		if not _apply_ecology_state(raw, v10_state, data):
			return null
		if not _apply_federation_state(raw, v10_state, data):
			return null
		if not _apply_community_spirit_state(raw, v10_state):
			return null
		return v10_state
	if version == 11:
		var v11_state := _deserialize_state_fields(raw, data, data.resource_ids)
		if v11_state == null:
			return null
		if not _apply_timestamp(v11_state, raw):
			return null
		if not _apply_governance_state(raw, v11_state, data):
			return null
		if not _apply_approaches_state(raw, v11_state, data):
			return null
		if not _apply_research_state(raw, v11_state, data):
			return null
		if not _apply_ecology_state(raw, v11_state, data):
			return null
		if not _apply_federation_state(raw, v11_state, data):
			return null
		if not _apply_community_spirit_state(raw, v11_state):
			return null
		if not _apply_claimed_goals_state(raw, v11_state, data):
			return null
		return v11_state
	if version == 12:
		var v12_state := _deserialize_state_fields(raw, data, data.resource_ids)
		if v12_state == null:
			return null
		if not _apply_timestamp(v12_state, raw):
			return null
		if not _apply_governance_state(raw, v12_state, data):
			return null
		if not _apply_approaches_state(raw, v12_state, data):
			return null
		if not _apply_research_state(raw, v12_state, data):
			return null
		if not _apply_ecology_state(raw, v12_state, data):
			return null
		if not _apply_federation_state(raw, v12_state, data):
			return null
		if not _apply_community_spirit_state(raw, v12_state):
			return null
		if not _apply_claimed_goals_state(raw, v12_state, data):
			return null
		if not _apply_constructions_state(raw, v12_state, data):
			return null
		if not _apply_collection_state(raw, v12_state, data):
			return null
		return v12_state
	if version != SCHEMA_VERSION:
		return null

	var state := _deserialize_state_fields(raw, data, data.resource_ids)
	if state == null:
		return null
	if not _apply_timestamp(state, raw):
		return null
	if not _apply_governance_state(raw, state, data):
		return null
	if not _apply_approaches_state(raw, state, data):
		return null
	if not _apply_research_state(raw, state, data):
		return null
	if not _apply_ecology_state(raw, state, data):
		return null
	if not _apply_federation_state(raw, state, data):
		return null
	if not _apply_community_spirit_state(raw, state):
		return null
	if not _apply_claimed_goals_state(raw, state, data):
		return null
	if not _apply_constructions_state(raw, state, data):
		return null
	if not _apply_collection_state(raw, state, data):
		return null
	if not _apply_world_state(raw, state, data):
		return null
	return state


static func _apply_community_spirit_state(raw: Dictionary, state: GameState) -> bool:
	var spirit_value: Variant = raw.get("community_spirit")
	if not (spirit_value is int or spirit_value is float):
		return false
	var spirit_number := float(spirit_value)
	if not is_finite(spirit_number) or spirit_number < 0.0 or spirit_number > 1.0:
		return false
	state.community_spirit = spirit_number
	return true


static func _apply_claimed_goals_state(
	raw: Dictionary,
	state: GameState,
	data: GameData
) -> bool:
	var goals_data := data.goals
	var claimed_value: Variant = raw.get("claimed_goals", {})
	if not claimed_value is Dictionary:
		return false
	var claimed_raw: Dictionary = claimed_value
	for goal_id in claimed_raw:
		if not goal_id is String:
			continue
		if goals_data == null or not goals_data.goals.has(goal_id):
			continue
		var claimed_flag: Variant = claimed_raw[goal_id]
		if not claimed_flag is bool:
			return false
		if bool(claimed_flag):
			state.claimed_goals[goal_id] = true
	return true


static func _apply_constructions_state(
	raw: Dictionary,
	state: GameState,
	data: GameData
) -> bool:
	var constructions_value: Variant = raw.get("constructions")
	if not constructions_value is Dictionary:
		return false
	var constructions_raw: Dictionary = constructions_value
	for building_id in constructions_raw:
		if not building_id is String:
			return false
		if not data.buildings.has(building_id):
			continue
		var entry_value: Variant = constructions_raw[building_id]
		if not entry_value is Dictionary:
			return false
		var entry: Dictionary = entry_value
		var target_value: Variant = entry.get("target_level")
		var remaining_value: Variant = entry.get("remaining")
		var total_value: Variant = entry.get("total")
		if not (target_value is int or target_value is float):
			return false
		if not (remaining_value is int or remaining_value is float):
			return false
		if not (total_value is int or total_value is float):
			return false
		var target_number := float(target_value)
		var remaining_number := float(remaining_value)
		var total_number := float(total_value)
		if target_number < 1.0 or target_number != floorf(target_number):
			return false
		if not is_finite(remaining_number) or not is_finite(total_number):
			return false
		if total_number <= 0.0 or remaining_number < 0.0:
			return false
		if remaining_number > total_number + 0.001:
			return false
		if int(target_number) <= state.get_level(building_id):
			return false
		state.constructions[building_id] = {
			"target_level": int(target_number),
			"remaining": minf(remaining_number, total_number),
			"total": total_number,
		}
	return true


static func _apply_collection_state(
	raw: Dictionary,
	state: GameState,
	data: GameData
) -> bool:
	var collectables_value: Variant = raw.get("collectables")
	if not collectables_value is Dictionary:
		return false
	var collectables_raw: Dictionary = collectables_value
	var interval := maxf(0.001, data.collect_interval_seconds)
	for building_id in collectables_raw:
		if not building_id is String:
			return false
		if not data.buildings.has(building_id):
			continue
		var entry_value: Variant = collectables_raw[building_id]
		if not entry_value is Dictionary:
			return false
		var entry: Dictionary = entry_value
		var progress_value: Variant = entry.get("progress", 0.0)
		var ready_value: Variant = entry.get("ready", 0)
		if not (progress_value is int or progress_value is float):
			return false
		if not (ready_value is int or ready_value is float):
			return false
		var progress_number := float(progress_value)
		var ready_number := float(ready_value)
		if not is_finite(progress_number) or progress_number < 0.0:
			return false
		if progress_number > interval + 0.01:
			return false
		if not is_finite(ready_number) or ready_number < 0.0 \
				or ready_number != floorf(ready_number):
			return false
		var ready_int := int(ready_number)
		if ready_int > data.max_collect_baskets:
			return false
		if ready_int > 0:
			state.collection_ready[building_id] = ready_int
		if progress_number > 0.0:
			state.collection_progress[building_id] = progress_number
	return true


static func _apply_world_state(
	raw: Dictionary,
	state: GameState,
	data: GameData
) -> bool:
	var placements_value: Variant = raw.get("placements")
	var unlocked_value: Variant = raw.get("unlocked_plots")
	if not placements_value is Dictionary or not unlocked_value is Array:
		return false
	var placements_raw: Dictionary = placements_value
	var occupied: Dictionary = {}
	for building_id in placements_raw:
		if not building_id is String:
			return false
		if not data.buildings.has(building_id):
			continue
		var entry_value: Variant = placements_raw[building_id]
		if not entry_value is Dictionary:
			return false
		var entry: Dictionary = entry_value
		var x_value: Variant = entry.get("x")
		var y_value: Variant = entry.get("y")
		if not (x_value is int or x_value is float):
			return false
		if not (y_value is int or y_value is float):
			return false
		var x_number := float(x_value)
		var y_number := float(y_value)
		if x_number != floorf(x_number) or y_number != floorf(y_number):
			return false
		var x := int(x_number)
		var y := int(y_number)
		if x < 0 or y < 0 or x >= data.world_grid_size or y >= data.world_grid_size:
			return false
		var tile_key := "%d,%d" % [x, y]
		if occupied.has(tile_key):
			return false
		occupied[tile_key] = building_id
		state.placements[building_id] = {"x": x, "y": y}
	var unlocked_raw: Array = unlocked_value
	var seen_unlocked: Dictionary = {}
	for item in unlocked_raw:
		if not item is String:
			return false
		var parts: PackedStringArray = str(item).split(",")
		if parts.size() != 2:
			return false
		if not parts[0].is_valid_int() or not parts[1].is_valid_int():
			return false
		var x := int(parts[0])
		var y := int(parts[1])
		if x < 0 or y < 0 or x >= data.world_grid_size or y >= data.world_grid_size:
			return false
		if x >= data.world_initial_min and x <= data.world_initial_max \
				and y >= data.world_initial_min and y <= data.world_initial_max:
			# Initially free plots never belong in the paid-unlock list.
			continue
		var tile_key := "%d,%d" % [x, y]
		if seen_unlocked.has(tile_key):
			return false
		seen_unlocked[tile_key] = true
		state.unlocked_plots.append(tile_key)
	return true


static func _apply_federation_state(
	raw: Dictionary,
	state: GameState,
	data: GameData
) -> bool:
	var federation_data := data.federation
	if federation_data == null:
		return true
	var federation_value: Variant = raw.get("federation")
	if not federation_value is Dictionary:
		return false
	var federation_raw: Dictionary = federation_value
	var communities_value: Variant = federation_raw.get("communities")
	if not communities_value is Dictionary:
		return false
	var communities_raw: Dictionary = communities_value
	var cap := federation_data.storage_capacity
	for community_id in federation_data.community_ids:
		if not communities_raw.has(community_id):
			return false
		var community_value: Variant = communities_raw[community_id]
		if not community_value is Dictionary:
			return false
		var community_raw: Dictionary = community_value
		var stocks_value: Variant = community_raw.get("stocks")
		if not stocks_value is Dictionary:
			return false
		var stocks_raw: Dictionary = stocks_value
		for resource_id in data.resource_ids:
			if not stocks_raw.has(resource_id):
				return false
			var stock_value: Variant = stocks_raw[resource_id]
			if not (stock_value is int or stock_value is float):
				return false
			var stock_number := float(stock_value)
			if not is_finite(stock_number) or stock_number < 0.0 or stock_number > cap:
				return false
			state.federation["communities"][community_id]["stocks"][resource_id] = stock_number
	var projects_value: Variant = federation_raw.get("projects", {})
	if not projects_value is Dictionary:
		return false
	var projects_raw: Dictionary = projects_value
	for project_id in projects_raw:
		if not project_id is String:
			continue
		if not federation_data.projects.has(project_id):
			continue
		var completed_value: Variant = projects_raw[project_id]
		if not completed_value is bool:
			return false
		if bool(completed_value):
			state.federation["projects"][project_id] = true
	return true


static func _apply_ecology_state(
	raw: Dictionary,
	state: GameState,
	data: GameData
) -> bool:
	var ecology_data := data.ecology
	if ecology_data == null:
		return true
	var ecology_value: Variant = raw.get("ecology")
	if not ecology_value is Dictionary:
		return false
	var ecology_raw: Dictionary = ecology_value
	for metric_id in ecology_data.metric_ids:
		if not ecology_raw.has(metric_id):
			return false
		var value: Variant = ecology_raw[metric_id]
		if not (value is int or value is float):
			return false
		var number := float(value)
		if not is_finite(number) or number < 0.0 or number > 1.0:
			return false
		state.ecology[metric_id] = number
	return true


static func _apply_approaches_state(
	raw: Dictionary,
	state: GameState,
	data: GameData
) -> bool:
	var governance := data.governance
	if governance == null:
		return true
	var approaches_value: Variant = raw.get("approaches", {})
	if not approaches_value is Dictionary:
		return false
	var approaches_raw: Dictionary = approaches_value
	for approach_id in approaches_raw:
		if not approach_id is String:
			continue
		if not governance.approaches.has(approach_id):
			continue
		var active_value: Variant = approaches_raw[approach_id]
		if not active_value is bool:
			return false
		if bool(active_value):
			state.approaches[approach_id] = true
	return true


static func _apply_research_state(
	raw: Dictionary,
	state: GameState,
	data: GameData
) -> bool:
	var research := data.research
	if research == null:
		return true
	var researched_value: Variant = raw.get("researched", {})
	if not researched_value is Dictionary:
		return false
	var researched_raw: Dictionary = researched_value
	for technology_id in researched_raw:
		if not technology_id is String:
			continue
		if not research.technologies.has(technology_id):
			continue
		var researched_flag: Variant = researched_raw[technology_id]
		if not researched_flag is bool:
			return false
		if bool(researched_flag):
			state.researched[technology_id] = true
	return true


static func _apply_governance_state(
	raw: Dictionary,
	state: GameState,
	data: GameData
) -> bool:
	var governance := data.governance
	if governance == null:
		return true
	var policies_value: Variant = raw.get("policies", {})
	if not policies_value is Dictionary:
		return false
	var policies_raw: Dictionary = policies_value
	for policy_id in policies_raw:
		if not policy_id is String:
			continue
		if not governance.policies.has(policy_id):
			continue
		var option_id: Variant = policies_raw[policy_id]
		if not option_id is String:
			return false
		var options: Dictionary = governance.policies[policy_id].get("options", {})
		if not options.has(option_id):
			return false
		state.policies[policy_id] = option_id

	var proposals_value: Variant = raw.get("proposals", {})
	if not proposals_value is Dictionary:
		return false
	var proposals_raw: Dictionary = proposals_value
	for proposal_id in proposals_raw:
		if not proposal_id is String:
			continue
		if not governance.proposals.has(proposal_id):
			continue
		var choice_id: Variant = proposals_raw[proposal_id]
		if not choice_id is String:
			return false
		var choices: Dictionary = governance.proposals[proposal_id].get("choices", {})
		if not choices.has(choice_id):
			return false
		state.proposals[proposal_id] = choice_id

	var events_value: Variant = raw.get("events", {})
	if not events_value is Dictionary:
		return false
	var events_raw: Dictionary = events_value
	for event_id in events_raw:
		if not event_id is String:
			continue
		if not governance.events.has(event_id):
			continue
		var event_choice_id: Variant = events_raw[event_id]
		if not event_choice_id is String:
			return false
		var event_choices: Dictionary = governance.events[event_id].get("choices", {})
		if not event_choices.has(event_choice_id):
			return false
		state.events[event_id] = event_choice_id
	return true


static func _apply_timestamp(state: GameState, raw: Dictionary) -> bool:
	var timestamp_value: Variant = raw.get("last_saved_unix_time")
	if not (timestamp_value is int or timestamp_value is float):
		return false
	var timestamp_number := float(timestamp_value)
	if timestamp_number < 0.0 or not is_finite(timestamp_number):
		return false
	state.last_saved_unix_time = timestamp_number
	return true


static func _deserialize_state_fields(
	raw: Dictionary,
	data: GameData,
	required_resource_ids: Array
) -> GameState:
	var stocks_value: Variant = _parse_stocks(
		raw.get("stocks"),
		data,
		required_resource_ids
	)
	if not stocks_value is Dictionary:
		return null
	var buildings_value: Variant = _parse_buildings(raw.get("buildings"), data)
	if not buildings_value is Dictionary:
		return null

	var state := GameState.new()
	state.stocks = stocks_value
	state.buildings = buildings_value

	var population_value: Variant = raw.get("population")
	if not (population_value is int or population_value is float):
		return null
	var population_number := float(population_value)
	if population_number < 0.0 or not is_finite(population_number):
		return null
	if population_number != floorf(population_number):
		return null
	state.population = int(population_number)

	var assignments_value: Variant = raw.get("assignments")
	if not assignments_value is Dictionary:
		return null
	var assignments_raw: Dictionary = assignments_value
	for building_id in assignments_raw:
		if not building_id is String:
			continue
		if not data.buildings.has(building_id):
			continue
		var assigned_value: Variant = assignments_raw[building_id]
		if not (assigned_value is int or assigned_value is float):
			return null
		var assigned_number := float(assigned_value)
		if not is_finite(assigned_number) or assigned_number != floorf(assigned_number):
			return null
		if assigned_number < 0.0:
			return null
		var assigned := int(assigned_number)
		if assigned == 0:
			continue
		if state.get_level(building_id) <= 0:
			return null
		var capacity := EconomySimulator.get_worker_capacity(data, state, building_id)
		if assigned > capacity:
			return null
		state.assignments[building_id] = assigned
	if EconomySimulator.get_assigned_workers(data, state) \
			> EconomySimulator.get_workforce(data, state):
		return null

	var growth_value: Variant = raw.get("growth_progress", 0.0)
	if not (growth_value is int or growth_value is float):
		return null
	var growth_number := float(growth_value)
	if growth_number < 0.0 or not is_finite(growth_number):
		return null
	state.growth_progress = growth_number

	var remainder_value: Variant = raw.get("simulation_remainder", 0.0)
	if not (remainder_value is int or remainder_value is float):
		return null
	var remainder_number := float(remainder_value)
	if remainder_number < 0.0 or not is_finite(remainder_number):
		return null
	if remainder_number >= EconomySimulator.FIXED_STEP + 0.0001:
		return null
	state.simulation_remainder = remainder_number
	state.ecology = EcologySimulator.get_starting_values(data)
	state.federation = FederationSimulator.create_initial_state(data)

	return state


static func _migrate_v1(raw: Dictionary, data: GameData) -> GameState:
	var stocks_value: Variant = _parse_stocks(
		raw.get("stocks"),
		data,
		LEGACY_V1_RESOURCE_IDS
	)
	if not stocks_value is Dictionary:
		return null
	var buildings_value: Variant = _parse_buildings(raw.get("buildings"), data)
	if not buildings_value is Dictionary:
		return null

	var state := GameState.create_initial(data)
	state.stocks = stocks_value
	var merged_buildings: Dictionary = {}
	var old_buildings: Dictionary = buildings_value
	for building_id in old_buildings:
		merged_buildings[building_id] = int(old_buildings[building_id])
	for building_id in data.starting_buildings:
		var starting_level := int(data.starting_buildings[building_id])
		if int(merged_buildings.get(building_id, 0)) < starting_level:
			merged_buildings[building_id] = starting_level
	state.buildings = merged_buildings

	var initial_assignments := state.assignments.duplicate()
	state.assignments = {}
	for building_id in initial_assignments:
		var assigned := int(initial_assignments[building_id])
		if state.get_level(building_id) <= 0:
			continue
		var capacity := EconomySimulator.get_worker_capacity(data, state, building_id)
		if assigned > 0 and assigned <= capacity:
			state.assignments[building_id] = assigned
	if EconomySimulator.get_assigned_workers(data, state) \
			> EconomySimulator.get_workforce(data, state):
		state.assignments = {}
	state.growth_progress = 0.0
	state.simulation_remainder = 0.0
	state.last_saved_unix_time = -1.0
	return state


static func _parse_stocks(
	raw_value: Variant,
	data: GameData,
	required_resource_ids: Array
) -> Variant:
	if not raw_value is Dictionary:
		return null
	var source: Dictionary = raw_value
	var stocks: Dictionary = {}
	for resource_id in data.resource_ids:
		if not source.has(resource_id):
			if not required_resource_ids.has(resource_id):
				stocks[resource_id] = float(data.starting_stocks.get(resource_id, 0.0))
				continue
			return null
		var value: Variant = source[resource_id]
		if not (value is int or value is float):
			return null
		var number := float(value)
		if number < 0.0 or not is_finite(number):
			return null
		stocks[resource_id] = number
	return stocks


static func _parse_buildings(raw_value: Variant, data: GameData) -> Variant:
	if not raw_value is Dictionary:
		return null
	var source: Dictionary = raw_value
	var buildings: Dictionary = {}
	for building_id in source:
		if not building_id is String:
			continue
		if not data.buildings.has(building_id):
			continue
		var value: Variant = source[building_id]
		if not (value is int or value is float):
			return null
		var number := float(value)
		if number < 1.0 or not is_finite(number) or number != floorf(number):
			return null
		buildings[building_id] = int(number)
	return buildings


static func save_to_file(
	path: String,
	state: GameState,
	data: GameData,
	now_unix: float = -1.0
) -> bool:
	var resolved_now := now_unix
	if resolved_now < 0.0:
		resolved_now = TimeService.now_unix()
	if not is_finite(resolved_now) or resolved_now < 0.0:
		return false
	state.last_saved_unix_time = resolved_now
	var payload := serialize(state, data)
	var tmp_path := path + TEMP_SUFFIX
	var backup_path := path + BACKUP_SUFFIX
	if not path.begins_with("user://") and not path.begins_with("res://"):
		var directory := path.get_base_dir()
		if not directory.is_empty():
			var dir_error := DirAccess.make_dir_recursive_absolute(directory)
			if dir_error != OK and dir_error != ERR_ALREADY_EXISTS:
				return false

	var file := FileAccess.open(tmp_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()

	if FileAccess.file_exists(path):
		var existing_valid := _read_state(path, data) != null
		if existing_valid:
			if FileAccess.file_exists(backup_path):
				var backup_remove_error := DirAccess.remove_absolute(backup_path)
				if backup_remove_error != OK:
					DirAccess.remove_absolute(tmp_path)
					return false
			var move_backup_error := DirAccess.rename_absolute(path, backup_path)
			if move_backup_error != OK:
				DirAccess.remove_absolute(tmp_path)
				return false
			var replace_error := DirAccess.rename_absolute(tmp_path, path)
			if replace_error != OK:
				DirAccess.rename_absolute(backup_path, path)
				DirAccess.remove_absolute(tmp_path)
				return false
			return true
		var remove_invalid_error := DirAccess.remove_absolute(path)
		if remove_invalid_error != OK:
			DirAccess.remove_absolute(tmp_path)
			return false

	var rename_error := DirAccess.rename_absolute(tmp_path, path)
	if rename_error != OK:
		DirAccess.remove_absolute(tmp_path)
		return false
	return true


static func load_from_file(path: String, data: GameData) -> GameState:
	var primary_state := _read_state(path, data)
	if primary_state != null:
		return primary_state
	var backup_state := _read_state(path + BACKUP_SUFFIX, data)
	if backup_state != null:
		return backup_state
	return null


static func _read_state(path: String, data: GameData) -> GameState:
	if not FileAccess.file_exists(path):
		return null
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		return null
	var parser := JSON.new()
	if parser.parse(text) != OK:
		return null
	return deserialize(parser.data, data)
