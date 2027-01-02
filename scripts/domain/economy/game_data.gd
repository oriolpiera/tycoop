class_name GameData
extends RefCounted

const SUPPORTED_DATA_VERSION := 13

var data_version: int = 0
var resource_ids: Array[String] = []
var resources: Dictionary = {}
var building_ids: Array[String] = []
var buildings: Dictionary = {}
var starting_stocks: Dictionary = {}
var starting_buildings: Dictionary = {}
var starting_assignments: Dictionary = {}
var starting_population: int = 0
var workforce_ratio: float = 1.0
var food_consumption_per_person: float = 0.0
var growth_interval_seconds: float = 1.0
var wellbeing_food_weight: float = 0.5
var wellbeing_housing_weight: float = 0.5
var food_cover_target_seconds: float = 60.0
var thriving_threshold: int = 90
var stable_threshold: int = 70
var strained_threshold: int = 45
var offline_cap_seconds: float = 28800.0
var collect_interval_seconds: float = 25.0
var collect_bonus_seconds: float = 4.0
var max_collect_baskets: int = 2
var world_grid_size: int = 9
var world_initial_min: int = 1
var world_initial_max: int = 5
var world_building_min_distance: int = 2
var world_unlock_base_cost: Dictionary = {"wood": 20.0, "stone": 10.0}
var world_unlock_cost_growth: float = 1.35
var governance: GovernanceData = null
var research: ResearchData = null
var services: ServiceData = null
var ecology: EcologyData = null
var federation: FederationData = null
var goals: GoalsData = null


static func load_from_file(path: String) -> GameData:
	if not FileAccess.file_exists(path):
		push_error("Game data file does not exist: %s" % path)
		return null
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		push_error("Game data file is empty: %s" % path)
		return null
	var parser := JSON.new()
	if parser.parse(text) != OK:
		push_error("Invalid JSON in game data %s: %s" % [path, parser.get_error_message()])
		return null
	var data := from_dict(parser.data)
	if data == null:
		return null
	var governance_path := path.get_base_dir().path_join("governance.json")
	if FileAccess.file_exists(governance_path):
		var governance := GovernanceData.load_from_file(governance_path)
		if governance == null or not _validate_governance(data, governance):
			push_error("Invalid governance data in %s" % governance_path)
			return null
		data.governance = governance
	var research_path := path.get_base_dir().path_join("research.json")
	if FileAccess.file_exists(research_path):
		var research := ResearchData.load_from_file(research_path)
		if research == null or not _validate_research(data, research):
			push_error("Invalid research data in %s" % research_path)
			return null
		data.research = research
	if data.research == null:
		for building_id in data.building_ids:
			var building: BuildingDefinition = data.buildings[building_id]
			if not building.required_technology.is_empty():
				return null
	var services_path := path.get_base_dir().path_join("services.json")
	if FileAccess.file_exists(services_path):
		var services := ServiceData.load_from_file(services_path)
		if services == null or not _validate_services(data, services):
			push_error("Invalid service data in %s" % services_path)
			return null
		data.services = services
	if data.services == null:
		for building_id in data.building_ids:
			var building: BuildingDefinition = data.buildings[building_id]
			if not building.service_type.is_empty():
				return null
	var ecology_path := path.get_base_dir().path_join("ecology.json")
	if FileAccess.file_exists(ecology_path):
		var ecology := EcologyData.load_from_file(ecology_path)
		if ecology == null or not _validate_ecology(data, ecology):
			push_error("Invalid ecology data in %s" % ecology_path)
			return null
		data.ecology = ecology
	var federation_path := path.get_base_dir().path_join("federation.json")
	if FileAccess.file_exists(federation_path):
		var federation := FederationData.load_from_file(federation_path)
		if federation == null or not _validate_federation(data, federation):
			push_error("Invalid federation data in %s" % federation_path)
			return null
		data.federation = federation
	var goals_path := path.get_base_dir().path_join("goals.json")
	if FileAccess.file_exists(goals_path):
		var goals := GoalsData.load_from_file(goals_path)
		if goals == null or not _validate_goals(data, goals):
			push_error("Invalid goals data in %s" % goals_path)
			return null
		data.goals = goals
	return data


static func _validate_goals(data: GameData, goals: GoalsData) -> bool:
	for goal_id in goals.goal_ids:
		var goal: Dictionary = goals.goals[goal_id]
		for resource_id in goal.get("reward", {}):
			if not data.resources.has(resource_id):
				return false
		if not _validate_condition(data, goal.get("condition", {})):
			return false
	return true


static func _validate_condition(data: GameData, condition: Dictionary) -> bool:
	match str(condition.get("type", "")):
		"building_level", "assigned_workers":
			return data.buildings.has(str(condition.get("building_id", "")))
		"researched":
			if data.research == null:
				return false
			return data.research.technologies.has(str(condition.get("technology_id", "")))
		"project_completed":
			if data.federation == null:
				return false
			return data.federation.projects.has(str(condition.get("project_id", "")))
		"all":
			for sub_condition in condition.get("conditions", []):
				if not _validate_condition(data, sub_condition):
					return false
			return true
	return false


static func _validate_federation(data: GameData, federation: FederationData) -> bool:
	for community_id in federation.community_ids:
		var community: Dictionary = federation.communities[community_id]
		for rates_key in ["production", "consumption", "starting_stocks"]:
			for resource_id in community.get(rates_key, {}):
				if not data.resources.has(resource_id):
					return false
		for resource_id in community.get("imports", []):
			if not data.resources.has(resource_id):
				return false
		if not data.resources.has(community.get("specialization", "")):
			return false
	for project_id in federation.project_ids:
		var project: Dictionary = federation.projects[project_id]
		for resource_id in project.get("cost", {}):
			if not data.resources.has(resource_id):
				return false
	return true


static func _validate_ecology(data: GameData, ecology: EcologyData) -> bool:
	for building_id in ecology.building_impacts:
		if not data.buildings.has(building_id):
			return false
		for metric_id in ecology.building_impacts[building_id]:
			if not ecology.metrics.has(metric_id):
				return false
	return true


static func _validate_services(data: GameData, services: ServiceData) -> bool:
	for building_id in data.building_ids:
		var building: BuildingDefinition = data.buildings[building_id]
		if building.service_type.is_empty():
			continue
		if not services.services.has(building.service_type):
			return false
		if building.service_capacity_per_level <= 0.0:
			return false
	return true


static func _validate_research(data: GameData, research: ResearchData) -> bool:
	for technology_id in research.technology_ids:
		var technology: Dictionary = research.technologies[technology_id]
		for resource_id in technology.get("cost", {}):
			if not data.resources.has(resource_id):
				return false
		for building_id in technology.get("unlock_buildings", []):
			if not data.buildings.has(building_id):
				return false
	for building_id in data.building_ids:
		var building: BuildingDefinition = data.buildings[building_id]
		if building.required_technology.is_empty():
			continue
		if not research.technologies.has(building.required_technology):
			return false
	return true


static func _validate_governance(data: GameData, governance: GovernanceData) -> bool:
	if not data.buildings.has(governance.assembly_building_id):
		return false
	for policy_id in governance.policy_ids:
		var policy: Dictionary = governance.policies[policy_id]
		for option_id in policy.get("option_ids", []):
			var option: Dictionary = policy.get("options", {}).get(option_id, {})
			if option.is_empty():
				return false
	for proposal_id in governance.proposal_ids:
		var proposal: Dictionary = governance.proposals[proposal_id]
		for choice_id in proposal.get("choice_ids", []):
			var choice: Dictionary = proposal.get("choices", {}).get(choice_id, {})
			if not _validate_choice_resources(data, choice):
				return false
	for event_id in governance.event_ids:
		var event: Dictionary = governance.events[event_id]
		for choice_id in event.get("choice_ids", []):
			var choice: Dictionary = event.get("choices", {}).get(choice_id, {})
			if not _validate_choice_resources(data, choice):
				return false
	return true


static func _validate_choice_resources(data: GameData, choice: Dictionary) -> bool:
	if choice.is_empty():
		return false
	for resource_id in choice.get("costs", {}):
		if not data.resources.has(resource_id):
			return false
	for resource_id in choice.get("effects", {}):
		if not data.resources.has(resource_id):
			return false
	return true


static func from_dict(raw: Variant) -> GameData:
	if not raw is Dictionary:
		return null
	var payload: Dictionary = raw
	var data := GameData.new()

	var version_value: Variant = payload.get("version")
	if not (version_value is int or version_value is float):
		return null
	var version_number := float(version_value)
	if version_number != floorf(version_number) or int(version_number) != SUPPORTED_DATA_VERSION:
		return null
	data.data_version = int(version_number)

	var resources_value: Variant = payload.get("resources")
	if not resources_value is Array:
		return null
	for item in resources_value:
		var definition := ResourceDefinition.from_dict(item)
		if definition == null or data.resources.has(definition.id):
			return null
		data.resources[definition.id] = definition
		data.resource_ids.append(definition.id)
	if data.resource_ids.is_empty():
		return null

	var buildings_value: Variant = payload.get("buildings")
	if not buildings_value is Array:
		return null
	for item in buildings_value:
		var definition := BuildingDefinition.from_dict(item)
		if definition == null or data.buildings.has(definition.id):
			return null
		for resource_id in definition.base_cost:
			if not data.resources.has(resource_id):
				return null
		for resource_id in definition.inputs:
			if not data.resources.has(resource_id):
				return null
		for resource_id in definition.outputs:
			if not data.resources.has(resource_id):
				return null
		for resource_id in definition.storage_capacity_per_level:
			if not data.resources.has(resource_id):
				return null
		data.buildings[definition.id] = definition
		data.building_ids.append(definition.id)
	if data.building_ids.is_empty():
		return null

	var stocks_value: Variant = payload.get("starting_stocks", {})
	if not stocks_value is Dictionary:
		return null
	for resource_id in data.resource_ids:
		data.starting_stocks[resource_id] = 0.0
	for resource_id in stocks_value:
		if not resource_id is String or not data.resources.has(resource_id):
			return null
		var amount: Variant = stocks_value[resource_id]
		if not (amount is int or amount is float):
			return null
		var amount_number := float(amount)
		if amount_number < 0.0 or not is_finite(amount_number):
			return null
		data.starting_stocks[resource_id] = amount_number

	var buildings_start_value: Variant = payload.get("starting_buildings", {})
	if not buildings_start_value is Dictionary:
		return null
	for building_id in buildings_start_value:
		if not building_id is String or not data.buildings.has(building_id):
			return null
		var level_value: Variant = buildings_start_value[building_id]
		if not (level_value is int or level_value is float):
			return null
		var level_number := float(level_value)
		if level_number < 1.0 or level_number != floorf(level_number):
			return null
		data.starting_buildings[building_id] = int(level_number)

	var population_value: Variant = payload.get("population")
	if not population_value is Dictionary:
		return null
	var population_raw: Dictionary = population_value

	var starting_population_value: Variant = population_raw.get("starting_population")
	if not (starting_population_value is int or starting_population_value is float):
		return null
	var starting_population_number := float(starting_population_value)
	if starting_population_number < 0.0 \
			or starting_population_number != floorf(starting_population_number):
		return null
	data.starting_population = int(starting_population_number)

	var ratio_value: Variant = population_raw.get("workforce_ratio")
	if not (ratio_value is int or ratio_value is float):
		return null
	var ratio_number := float(ratio_value)
	if ratio_number < 0.0 or ratio_number > 1.0 or not is_finite(ratio_number):
		return null
	data.workforce_ratio = ratio_number

	var food_value: Variant = population_raw.get("food_consumption_per_person")
	if not (food_value is int or food_value is float):
		return null
	var food_number := float(food_value)
	if food_number < 0.0 or not is_finite(food_number):
		return null
	data.food_consumption_per_person = food_number

	var growth_value: Variant = population_raw.get("growth_interval_seconds")
	if not (growth_value is int or growth_value is float):
		return null
	var growth_number := float(growth_value)
	if growth_number <= 0.0 or not is_finite(growth_number):
		return null
	data.growth_interval_seconds = growth_number

	var assignments_value: Variant = payload.get("starting_assignments", {})
	if not assignments_value is Dictionary:
		return null
	var assigned_total := 0
	for building_id in assignments_value:
		if not building_id is String or not data.buildings.has(building_id):
			return null
		var assigned_value: Variant = assignments_value[building_id]
		if not (assigned_value is int or assigned_value is float):
			return null
		var assigned_number := float(assigned_value)
		if assigned_number < 1.0 or assigned_number != floorf(assigned_number):
			return null
		var assigned_int := int(assigned_number)
		var building_level := int(data.starting_buildings.get(building_id, 0))
		if building_level <= 0:
			return null
		var definition: BuildingDefinition = data.buildings[building_id]
		var capacity := definition.worker_capacity_per_level * building_level
		if assigned_int > capacity:
			return null
		data.starting_assignments[building_id] = assigned_int
		assigned_total += assigned_int

	var workforce := int(floor(float(data.starting_population) * data.workforce_ratio + 0.000001))
	if assigned_total > workforce:
		return null

	var wellbeing_value: Variant = payload.get("wellbeing")
	if not wellbeing_value is Dictionary:
		return null
	var wellbeing_raw: Dictionary = wellbeing_value
	var food_weight_value: Variant = wellbeing_raw.get("food_weight")
	var housing_weight_value: Variant = wellbeing_raw.get("housing_weight")
	if not (food_weight_value is int or food_weight_value is float):
		return null
	if not (housing_weight_value is int or housing_weight_value is float):
		return null
	var food_weight_number := float(food_weight_value)
	var housing_weight_number := float(housing_weight_value)
	if food_weight_number < 0.0 or housing_weight_number < 0.0:
		return null
	if not is_finite(food_weight_number) or not is_finite(housing_weight_number):
		return null
	if food_weight_number + housing_weight_number <= 0.0:
		return null
	data.wellbeing_food_weight = food_weight_number
	data.wellbeing_housing_weight = housing_weight_number

	var cover_value: Variant = wellbeing_raw.get("food_cover_target_seconds")
	if not (cover_value is int or cover_value is float):
		return null
	var cover_number := float(cover_value)
	if cover_number <= 0.0 or not is_finite(cover_number):
		return null
	data.food_cover_target_seconds = cover_number

	var thresholds := {
		"thriving_threshold": "thriving_threshold",
		"stable_threshold": "stable_threshold",
		"strained_threshold": "strained_threshold",
	}
	var parsed_thresholds: Dictionary = {}
	for key in thresholds:
		var raw_threshold: Variant = wellbeing_raw.get(key)
		if not (raw_threshold is int or raw_threshold is float):
			return null
		var threshold_number := float(raw_threshold)
		if threshold_number < 0.0 or threshold_number > 100.0:
			return null
		if threshold_number != floorf(threshold_number):
			return null
		parsed_thresholds[key] = int(threshold_number)
	data.strained_threshold = int(parsed_thresholds["strained_threshold"])
	data.stable_threshold = int(parsed_thresholds["stable_threshold"])
	data.thriving_threshold = int(parsed_thresholds["thriving_threshold"])
	if not (data.strained_threshold < data.stable_threshold \
			and data.stable_threshold < data.thriving_threshold):
		return null

	var offline_value: Variant = payload.get("offline_progression")
	if not offline_value is Dictionary:
		return null
	var offline_raw: Dictionary = offline_value
	var cap_value: Variant = offline_raw.get("cap_seconds")
	if not (cap_value is int or cap_value is float):
		return null
	var cap_number := float(cap_value)
	if cap_number <= 0.0 or not is_finite(cap_number):
		return null
	data.offline_cap_seconds = cap_number

	var collection_value: Variant = payload.get("active_collection")
	if not collection_value is Dictionary:
		return null
	var collection_raw: Dictionary = collection_value
	var interval_value: Variant = collection_raw.get("interval_seconds")
	var bonus_value: Variant = collection_raw.get("bonus_seconds")
	var baskets_value: Variant = collection_raw.get("max_baskets")
	if not (interval_value is int or interval_value is float):
		return null
	if not (bonus_value is int or bonus_value is float):
		return null
	if not (baskets_value is int or baskets_value is float):
		return null
	var interval_number := float(interval_value)
	var bonus_number := float(bonus_value)
	var baskets_number := float(baskets_value)
	if interval_number <= 0.0 or not is_finite(interval_number):
		return null
	if bonus_number <= 0.0 or not is_finite(bonus_number):
		return null
	if baskets_number < 1.0 or baskets_number != floorf(baskets_number) \
			or not is_finite(baskets_number):
		return null
	data.collect_interval_seconds = interval_number
	data.collect_bonus_seconds = bonus_number
	data.max_collect_baskets = int(baskets_number)

	var world_value: Variant = payload.get("world")
	if not world_value is Dictionary:
		return null
	var world_raw: Dictionary = world_value
	var grid_value: Variant = world_raw.get("grid_size")
	var initial_min_value: Variant = world_raw.get("initial_min")
	var initial_max_value: Variant = world_raw.get("initial_max")
	var min_distance_value: Variant = world_raw.get("building_min_distance")
	var world_growth_value: Variant = world_raw.get("unlock_cost_growth")
	if not (grid_value is int or grid_value is float):
		return null
	if not (initial_min_value is int or initial_min_value is float):
		return null
	if not (initial_max_value is int or initial_max_value is float):
		return null
	if not (min_distance_value is int or min_distance_value is float):
		return null
	if not (world_growth_value is int or world_growth_value is float):
		return null
	var grid_number := float(grid_value)
	var initial_min_number := float(initial_min_value)
	var initial_max_number := float(initial_max_value)
	var min_distance_number := float(min_distance_value)
	var world_growth_number := float(world_growth_value)
	if grid_number < 3.0 or grid_number > 32.0 \
			or grid_number != floorf(grid_number) or not is_finite(grid_number):
		return null
	if initial_min_number < 0.0 or initial_min_number != floorf(initial_min_number):
		return null
	if initial_max_number >= grid_number or initial_max_number < initial_min_number \
			or initial_max_number != floorf(initial_max_number):
		return null
	if min_distance_number < 1.0 or min_distance_number > grid_number \
			or min_distance_number != floorf(min_distance_number) \
			or not is_finite(min_distance_number):
		return null
	if world_growth_number <= 0.0 or not is_finite(world_growth_number):
		return null
	data.world_grid_size = int(grid_number)
	data.world_initial_min = int(initial_min_number)
	data.world_initial_max = int(initial_max_number)
	data.world_building_min_distance = int(min_distance_number)
	data.world_unlock_cost_growth = world_growth_number
	var unlock_cost_value: Variant = world_raw.get("unlock_base_cost")
	if not unlock_cost_value is Dictionary:
		return null
	var unlock_cost_raw: Dictionary = unlock_cost_value
	data.world_unlock_base_cost = {}
	for resource_id in unlock_cost_raw:
		if not resource_id is String or not data.resources.has(resource_id):
			return null
		var cost_amount: Variant = unlock_cost_raw[resource_id]
		if not (cost_amount is int or cost_amount is float):
			return null
		var cost_number := float(cost_amount)
		if cost_number < 0.0 or not is_finite(cost_number):
			return null
		data.world_unlock_base_cost[resource_id] = cost_number

	return data
