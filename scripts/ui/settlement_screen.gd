extends Control

const SAVE_PATH := "user://savegame.json"
const AUTOSAVE_INTERVAL := 5.0
const REFRESH_INTERVAL := 0.1
const DATA_PATH := "res://data/economy.json"

const COLOR_BG := Color(0.953, 0.918, 0.859, 1.0)
const COLOR_PANEL := Color(1.0, 0.98, 0.94, 1.0)
const COLOR_CARD := Color(0.973, 0.945, 0.898, 1.0)
const COLOR_BORDER := Color(0.85, 0.80, 0.72, 1.0)
const COLOR_TEXT := Color(0.184, 0.165, 0.133, 1.0)
const COLOR_MUTED := Color(0.478, 0.435, 0.373, 1.0)
const COLOR_ACCENT := Color(0.247, 0.49, 0.353, 1.0)
const COLOR_ACCENT_DARK := Color(0.184, 0.38, 0.27, 1.0)
const COLOR_WARNING := Color(0.706, 0.325, 0.165, 1.0)
const COLOR_DISABLED_BG := Color(0.81, 0.77, 0.71, 1.0)
const COLOR_WHITE := Color(1.0, 1.0, 1.0, 1.0)

var save_path: String = SAVE_PATH
var _session: GameSession
var _resource_stock_labels: Dictionary = {}
var _resource_rate_labels: Dictionary = {}
var _building_ui: Dictionary = {}
var _housing_label: Label
var _population_label: Label
var _workforce_label: Label
var _food_demand_label: Label
var _growth_label: Label
var _wellbeing_score_label: Label
var _wellbeing_food_label: Label
var _wellbeing_housing_label: Label
var _warnings_label: Label
var _offline_summary_panel: PanelContainer
var _offline_summary_title: Label
var _offline_summary_label: Label
var _offline_summary_button: Button
var _notification_label: Label
var _save_button: Button
var _refresh_elapsed := 0.0
var _autosave_elapsed := 0.0
var _message_time := 0.0
var _pending_message := ""
var _pending_message_color := COLOR_ACCENT
var _save_failure_reported := false


func _ready() -> void:
	_load_session()
	_build_ui()
	if not _pending_message.is_empty():
		_show_message(_pending_message, _pending_message_color)
	_refresh_ui()
	if _session != null:
		_present_offline_summary(_session.last_offline_summary)


func _load_session() -> void:
	var data := GameData.load_from_file(DATA_PATH)
	if data == null:
		push_error("Unable to load game data from %s" % DATA_PATH)
		return
	_session = GameSession.new(data)
	_save_failure_reported = false
	var has_main := FileAccess.file_exists(save_path)
	var has_backup := FileAccess.file_exists(save_path + SaveManager.BACKUP_SUFFIX)
	if has_main or has_backup:
		if _session.load_from_file(save_path):
			if _session.last_save_failed:
				_pending_message = \
					"Settlement loaded, but saving failed. Recent changes may be lost."
				_pending_message_color = COLOR_WARNING
				_save_failure_reported = true
			else:
				_pending_message = "Saved settlement loaded."
				_pending_message_color = COLOR_ACCENT
		else:
			_pending_message = "Save file was invalid. Starting a new settlement."
			_pending_message_color = COLOR_WARNING


func _process(delta: float) -> void:
	if _session == null:
		return

	var active_delta := clampf(delta, 0.0, 0.5)
	_session.advance(active_delta)

	_autosave_elapsed += active_delta
	if _autosave_elapsed >= AUTOSAVE_INTERVAL:
		_autosave_elapsed = 0.0
		_save_game(false)

	_refresh_elapsed += active_delta
	if _refresh_elapsed >= REFRESH_INTERVAL:
		_refresh_elapsed = 0.0
		_refresh_ui()

	if _message_time > 0.0:
		_message_time -= active_delta
		if _message_time <= 0.0 and _notification_label != null:
			if _save_failure_reported:
				_notification_label.text = \
					"Saving failed. Recent changes may be lost."
				_notification_label.add_theme_color_override("font_color", COLOR_WARNING)
			else:
				_notification_label.text = ""


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		if _session != null:
			_save_game(false)
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		if _session != null:
			var summary := _session.apply_offline_progress()
			_save_game(false)
			_present_offline_summary(summary)
			_refresh_ui()


func _build_ui() -> void:
	var background := ColorRect.new()
	background.color = COLOR_BG
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 40)
	margin.add_theme_constant_override("margin_top", 48)
	margin.add_theme_constant_override("margin_right", 40)
	margin.add_theme_constant_override("margin_bottom", 32)
	add_child(margin)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 14)
	margin.add_child(layout)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 16)
	layout.add_child(header)

	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_constant_override("separation", 0)
	header.add_child(title_box)

	title_box.add_child(_make_label("LA COMUNA", 48, COLOR_TEXT))
	title_box.add_child(_make_label("Shared settlement", 24, COLOR_MUTED))

	_save_button = _make_button("Save")
	_save_button.custom_minimum_size = Vector2(140, 64)
	_save_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_save_button.pressed.connect(_on_save_pressed)
	header.add_child(_save_button)

	_notification_label = _make_label("", 24, COLOR_ACCENT)
	_notification_label.custom_minimum_size = Vector2(0, 30)
	layout.add_child(_notification_label)

	if _session == null:
		layout.add_child(_make_label("Game data could not be loaded.", 28, COLOR_WARNING))
		return

	_offline_summary_panel = _build_offline_summary_panel()
	layout.add_child(_offline_summary_panel)

	layout.add_child(_build_people_panel())
	layout.add_child(_build_wellbeing_panel())
	layout.add_child(_build_resources_panel())

	layout.add_child(_make_label("Buildings", 30, COLOR_TEXT))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	layout.add_child(scroll)

	var buildings_list := VBoxContainer.new()
	buildings_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buildings_list.add_theme_constant_override("separation", 16)
	scroll.add_child(buildings_list)

	for building_id in _session.data.building_ids:
		buildings_list.add_child(_build_building_card(building_id))


func _build_offline_summary_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override(
		"panel",
		_make_style(COLOR_CARD, 20, 18, COLOR_ACCENT, 2)
	)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	panel.add_child(content)

	_offline_summary_title = _make_label("Welcome back", 28, COLOR_ACCENT_DARK)
	content.add_child(_offline_summary_title)
	_offline_summary_label = _make_label("", 22, COLOR_TEXT)
	_offline_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(_offline_summary_label)
	_offline_summary_button = _make_button("Continue")
	_offline_summary_button.custom_minimum_size = Vector2(0, 60)
	_offline_summary_button.pressed.connect(_on_offline_summary_dismiss)
	content.add_child(_offline_summary_button)
	panel.visible = false
	return panel


func _present_offline_summary(summary: Dictionary) -> void:
	if _offline_summary_panel == null:
		return
	if summary.is_empty():
		_offline_summary_panel.visible = false
		return

	if bool(summary.get("clock_moved_backwards", false)):
		_offline_summary_title.text = "Clock moved backwards"
		_offline_summary_label.text = \
			"The device clock moved backwards, so no offline progress was applied."
		_offline_summary_panel.visible = true
		return

	var applied_seconds := float(summary.get("applied_seconds", 0.0))
	if not bool(summary.get("applied", false)) or applied_seconds < 1.0:
		_offline_summary_panel.visible = false
		return

	var raw_seconds := float(summary.get("raw_elapsed_seconds", applied_seconds))
	var capped := bool(summary.get("capped", false))
	var lines: Array[String] = []
	if capped:
		_offline_summary_title.text = "Welcome back — offline cap applied"
		lines.append("You were away for %s; offline progress was capped at %s." % [
			_format_duration(raw_seconds),
			_format_duration(applied_seconds),
		])
	else:
		_offline_summary_title.text = "Welcome back"
		lines.append("You were away for %s; offline progress applied." % _format_duration(applied_seconds))

	var changes: Dictionary = summary.get("resource_changes", {})
	var change_parts: Array[String] = []
	for resource_id in _session.data.resource_ids:
		var delta := float(changes.get(resource_id, 0.0))
		if absf(delta) < 0.05:
			continue
		var resource: ResourceDefinition = _session.data.resources[resource_id]
		var sign_prefix := "+" if delta > 0.0 else ""
		change_parts.append("%s%s %s" % [
			sign_prefix,
			_format_number(delta),
			resource.display_name.to_lower(),
		])
	if change_parts.is_empty():
		lines.append("Resources: no change.")
	else:
		lines.append("Resources: %s." % ", ".join(change_parts))

	var population_gained := int(summary.get("population_gained", 0))
	if population_gained > 0:
		lines.append("Population grew by %d (now %d)." % [
			population_gained,
			int(summary.get("population_after", 0)),
		])

	_offline_summary_label.text = "\n".join(lines)
	_offline_summary_panel.visible = true


func _on_offline_summary_dismiss() -> void:
	if _offline_summary_panel != null:
		_offline_summary_panel.visible = false


func _format_duration(seconds: float) -> String:
	var total := int(round(maxf(0.0, seconds)))
	if total < 60:
		return "%ds" % total
	var minutes := int(total / 60)
	var secs := total % 60
	if minutes < 60:
		return "%dm %ds" % [minutes, secs] if secs > 0 else "%dm" % minutes
	var hours := int(minutes / 60)
	minutes = minutes % 60
	if hours < 24:
		return "%dh %dm" % [hours, minutes] if minutes > 0 else "%dh" % hours
	var days := int(hours / 24)
	hours = hours % 24
	return "%dd %dh" % [days, hours] if hours > 0 else "%dd" % days


func _build_people_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override(
		"panel",
		_make_style(COLOR_PANEL, 20, 18, COLOR_BORDER, 1)
	)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 6)
	panel.add_child(content)

	var heading_row := HBoxContainer.new()
	heading_row.add_theme_constant_override("separation", 12)
	content.add_child(heading_row)
	heading_row.add_child(_make_label("People", 30, COLOR_TEXT))
	_growth_label = _make_label("", 24, COLOR_MUTED)
	_growth_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_growth_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_growth_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	heading_row.add_child(_growth_label)

	_population_label = _make_label("", 24, COLOR_TEXT)
	content.add_child(_population_label)
	_workforce_label = _make_label("", 24, COLOR_TEXT)
	content.add_child(_workforce_label)
	_food_demand_label = _make_label("", 24, COLOR_TEXT)
	content.add_child(_food_demand_label)
	return panel


func _build_wellbeing_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override(
		"panel",
		_make_style(COLOR_PANEL, 20, 18, COLOR_BORDER, 1)
	)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 6)
	panel.add_child(content)

	var heading_row := HBoxContainer.new()
	heading_row.add_theme_constant_override("separation", 12)
	content.add_child(heading_row)
	heading_row.add_child(_make_label("Wellbeing", 30, COLOR_TEXT))
	_wellbeing_score_label = _make_label("", 24, COLOR_ACCENT)
	_wellbeing_score_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wellbeing_score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_wellbeing_score_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	heading_row.add_child(_wellbeing_score_label)

	_wellbeing_food_label = _make_label("", 24, COLOR_TEXT)
	_wellbeing_food_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(_wellbeing_food_label)
	_wellbeing_housing_label = _make_label("", 24, COLOR_TEXT)
	_wellbeing_housing_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(_wellbeing_housing_label)

	_warnings_label = _make_label("", 22, COLOR_MUTED)
	_warnings_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(_warnings_label)
	return panel


func _build_resources_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override(
		"panel",
		_make_style(COLOR_PANEL, 20, 18, COLOR_BORDER, 1)
	)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	panel.add_child(content)

	var heading_row := HBoxContainer.new()
	content.add_child(heading_row)
	heading_row.add_child(_make_label("Resources", 30, COLOR_TEXT))
	_housing_label = _make_label("", 24, COLOR_MUTED)
	_housing_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_housing_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	heading_row.add_child(_housing_label)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	content.add_child(grid)

	for resource_id in _session.data.resource_ids:
		var definition: ResourceDefinition = _session.data.resources[resource_id]
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override(
			"panel",
			_make_style(COLOR_CARD, 16, 14, COLOR_BORDER, 1)
		)
		grid.add_child(card)

		var card_content := VBoxContainer.new()
		card_content.add_theme_constant_override("separation", 2)
		card.add_child(card_content)

		card_content.add_child(_make_label(definition.display_name, 24, COLOR_MUTED))
		var stock_label := _make_label("0", 32, COLOR_TEXT)
		card_content.add_child(stock_label)
		var rate_label := _make_label("+0/min", 22, COLOR_MUTED)
		card_content.add_child(rate_label)

		_resource_stock_labels[resource_id] = stock_label
		_resource_rate_labels[resource_id] = rate_label

	return panel


func _build_building_card(building_id: String) -> PanelContainer:
	var definition: BuildingDefinition = _session.data.buildings[building_id]
	var card := PanelContainer.new()
	card.add_theme_stylebox_override(
		"panel",
		_make_style(COLOR_PANEL, 20, 18, COLOR_BORDER, 1)
	)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	card.add_child(content)

	var heading := HBoxContainer.new()
	heading.add_theme_constant_override("separation", 12)
	content.add_child(heading)

	var name_label := _make_label(definition.display_name, 30, COLOR_TEXT)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(name_label)

	var level_label := _make_label("", 24, COLOR_ACCENT)
	level_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	heading.add_child(level_label)

	var description_label := _make_label(definition.description, 22, COLOR_MUTED)
	description_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(description_label)

	var effect_label := _make_label(_describe_effect(definition), 24, COLOR_TEXT)
	effect_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(effect_label)

	var status_label := _make_label("", 22, COLOR_MUTED)
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.visible = false
	content.add_child(status_label)

	var workers_label: Label = null
	var assign_minus_button: Button = null
	var assign_plus_button: Button = null
	if definition.worker_capacity_per_level > 0:
		var worker_row := HBoxContainer.new()
		worker_row.add_theme_constant_override("separation", 12)
		content.add_child(worker_row)

		workers_label = _make_label("Workers: 0 / 0", 24, COLOR_TEXT)
		workers_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		workers_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		worker_row.add_child(workers_label)

		assign_minus_button = _make_button("-")
		assign_minus_button.custom_minimum_size = Vector2(72, 64)
		assign_minus_button.add_theme_font_size_override("font_size", 34)
		assign_minus_button.pressed.connect(_on_unassign_pressed.bind(building_id))
		worker_row.add_child(assign_minus_button)

		assign_plus_button = _make_button("+")
		assign_plus_button.custom_minimum_size = Vector2(72, 64)
		assign_plus_button.add_theme_font_size_override("font_size", 34)
		assign_plus_button.pressed.connect(_on_assign_pressed.bind(building_id))
		worker_row.add_child(assign_plus_button)

	var cost_label := _make_label("", 24, COLOR_TEXT)
	cost_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(cost_label)

	var missing_label := _make_label("", 22, COLOR_WARNING)
	missing_label.custom_minimum_size = Vector2(0, 28)
	missing_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(missing_label)

	var action_button := _make_button("Build")
	action_button.pressed.connect(_on_building_action.bind(building_id))
	content.add_child(action_button)

	_building_ui[building_id] = {
		"level_label": level_label,
		"status_label": status_label,
		"workers_label": workers_label,
		"assign_minus_button": assign_minus_button,
		"assign_plus_button": assign_plus_button,
		"cost_label": cost_label,
		"missing_label": missing_label,
		"action_button": action_button,
	}
	return card


func _refresh_ui() -> void:
	if _session == null:
		return

	var net_rates := _session.get_rates()
	for resource_id in _session.data.resource_ids:
		var stock_label: Label = _resource_stock_labels[resource_id]
		var rate_label: Label = _resource_rate_labels[resource_id]
		var stock := _session.state.get_stock(resource_id)
		var storage_capacity := _session.get_storage_capacity(resource_id)
		var rate_per_minute := float(net_rates.get(resource_id, 0.0)) * 60.0
		stock_label.text = "%s / %s" % [
			_format_stock(stock),
			_format_stock(storage_capacity),
		]
		stock_label.add_theme_color_override(
			"font_color",
			COLOR_WARNING if stock >= storage_capacity - 0.05 else COLOR_TEXT
		)
		rate_label.text = _format_rate(rate_per_minute)
		if rate_per_minute > 0.05:
			rate_label.add_theme_color_override("font_color", COLOR_ACCENT)
		elif rate_per_minute < -0.05:
			rate_label.add_theme_color_override("font_color", COLOR_WARNING)
		else:
			rate_label.add_theme_color_override("font_color", COLOR_MUTED)

	var population := _session.get_population()
	var housing := _session.get_housing_capacity()
	var workforce := _session.get_workforce()
	var assigned_total := _session.get_assigned_workers()
	var unassigned := _session.get_unassigned_workers()
	_housing_label.text = "Housing capacity: %d" % housing
	_population_label.text = "Population: %d / %d housing" % [population, housing]
	_workforce_label.text = "Workforce: %d · Assigned: %d · Unassigned: %d" % [
		workforce,
		assigned_total,
		unassigned,
	]
	var food_demand := float(_session.get_consumption_rates().get("food", 0.0)) * 60.0
	_food_demand_label.text = "Food demand: %s/min" % _format_number(food_demand)

	var growth := _session.get_growth_status()
	if bool(growth.get("can_grow", false)):
		var remaining := maxf(
			0.0,
			float(growth.get("interval", 0.0)) - float(growth.get("progress", 0.0))
		)
		_growth_label.text = "Next inhabitant in %ds" % int(ceilf(remaining))
		_growth_label.add_theme_color_override("font_color", COLOR_ACCENT)
	else:
		var reason := str(growth.get("reason", ""))
		_growth_label.text = "Growth paused: %s" % reason
		_growth_label.add_theme_color_override(
			"font_color",
			COLOR_MUTED if reason == "Housing full" else COLOR_WARNING
		)

	var report := _session.get_wellbeing_report()
	var score := int(report.get("score", 0))
	var wellbeing_level := str(report.get("level", ""))
	_wellbeing_score_label.text = "%d / 100 · %s" % [score, wellbeing_level]
	var score_color := COLOR_WARNING
	if score >= _session.data.thriving_threshold:
		score_color = COLOR_ACCENT
	elif score >= _session.data.stable_threshold:
		score_color = COLOR_ACCENT_DARK
	_wellbeing_score_label.add_theme_color_override("font_color", score_color)

	for factor in report.get("factors", []):
		var factor_id := str(factor.get("id", ""))
		var factor_text := "%s: %d%% — %s" % [
			str(factor.get("label", "")),
			int(factor.get("percent", 0)),
			str(factor.get("summary", "")),
		]
		var factor_color := COLOR_TEXT \
			if str(factor.get("status", "")) == "positive" else COLOR_WARNING
		if factor_id == "food":
			_wellbeing_food_label.text = factor_text
			_wellbeing_food_label.add_theme_color_override("font_color", factor_color)
		elif factor_id == "housing":
			_wellbeing_housing_label.text = factor_text
			_wellbeing_housing_label.add_theme_color_override("font_color", factor_color)

	var warnings: Array = report.get("warnings", [])
	if warnings.is_empty():
		_warnings_label.text = "No warnings right now."
		_warnings_label.add_theme_color_override("font_color", COLOR_MUTED)
	else:
		var lines: Array[String] = []
		var has_urgent := false
		for warning in warnings:
			var severity := str(warning.get("severity", "info"))
			if severity == "critical" or severity == "warning":
				has_urgent = true
			lines.append("• %s: %s %s" % [
				str(warning.get("title", "")),
				str(warning.get("message", "")),
				str(warning.get("hint", "")),
			])
		_warnings_label.text = "\n".join(lines)
		_warnings_label.add_theme_color_override(
			"font_color",
			COLOR_WARNING if has_urgent else COLOR_MUTED
		)

	for building_id in _session.data.building_ids:
		var definition: BuildingDefinition = _session.data.buildings[building_id]
		var ui: Dictionary = _building_ui[building_id]
		var level := _session.get_level(building_id)
		var assigned := _session.get_assigned(building_id)
		var level_label: Label = ui.level_label
		var status_label: Label = ui.status_label
		var cost_label: Label = ui.cost_label
		var missing_label: Label = ui.missing_label
		var action_button: Button = ui.action_button

		if level <= 0:
			level_label.text = "Not built"
			cost_label.text = "Build cost: %s" % _format_cost(_session.get_next_cost(building_id))
			action_button.text = "Build"
		else:
			var output_rates: Dictionary = _session.get_building_rates(building_id).get(
				"outputs",
				{}
			)
			level_label.text = "Level %d · %s" % [
				level,
				_describe_contribution(definition, level, output_rates),
			]
			cost_label.text = "Upgrade to level %d: %s" % [
				level + 1,
				_format_cost(_session.get_next_cost(building_id)),
			]
			action_button.text = "Upgrade to level %d" % (level + 1)

		var status := _session.get_building_status(building_id)
		var status_state := str(status.get("state", ""))
		if level <= 0 or status_state == "passive":
			status_label.visible = false
			status_label.text = ""
		else:
			status_label.visible = true
			var reason_parts: Array[String] = []
			for reason in status.get("reasons", []):
				reason_parts.append(str(reason))
			var reasons_text := " ".join(reason_parts)
			if status_state == "stopped":
				status_label.text = "Stopped — %s" % (
					reasons_text if not reasons_text.is_empty() else "Production halted."
				)
				status_label.add_theme_color_override("font_color", COLOR_WARNING)
			elif status_state == "reduced":
				status_label.text = "Reduced — %s" % (
					reasons_text if not reasons_text.is_empty() else "Production reduced."
				)
				status_label.add_theme_color_override("font_color", COLOR_WARNING)
			else:
				status_label.text = "Producing"
				if not reasons_text.is_empty():
					status_label.text += " — " + reasons_text
				status_label.add_theme_color_override("font_color", COLOR_ACCENT)

		var cost := _session.get_next_cost(building_id)
		var missing := _session.get_missing_for_cost(cost)
		var affordable := missing.is_empty()
		action_button.disabled = not affordable
		if affordable:
			missing_label.text = ""
			cost_label.add_theme_color_override("font_color", COLOR_TEXT)
		else:
			missing_label.text = "Missing: %s" % _format_missing(missing)
			cost_label.add_theme_color_override("font_color", COLOR_WARNING)

		if definition.worker_capacity_per_level > 0:
			var workers_label: Label = ui.workers_label
			var minus_button: Button = ui.assign_minus_button
			var plus_button: Button = ui.assign_plus_button
			var capacity := _session.get_worker_capacity(building_id)
			if level <= 0:
				workers_label.text = "Workers: 0 / 0 (build first)"
			else:
				workers_label.text = "Workers: %d / %d" % [assigned, capacity]
			minus_button.disabled = assigned <= 0
			plus_button.disabled = level <= 0 or assigned >= capacity or unassigned <= 0


func _describe_effect(definition: BuildingDefinition) -> String:
	var output_parts: Array[String] = []
	for resource_id in definition.outputs:
		var amount := float(definition.outputs[resource_id]) * 60.0
		var resource: ResourceDefinition = _session.data.resources[resource_id]
		output_parts.append("+%s %s/min" % [
			_format_number(amount),
			resource.display_name.to_lower(),
		])
	if definition.housing_capacity_per_level > 0:
		output_parts.append("+%d housing capacity" % definition.housing_capacity_per_level)
	var input_parts: Array[String] = []
	for resource_id in definition.inputs:
		var amount := float(definition.inputs[resource_id]) * 60.0
		var resource: ResourceDefinition = _session.data.resources[resource_id]
		input_parts.append("%s %s/min" % [
			_format_number(amount),
			resource.display_name.to_lower(),
		])
	var storage_parts: Array[String] = []
	for resource_id in definition.storage_capacity_per_level:
		var amount := float(definition.storage_capacity_per_level[resource_id])
		if amount > 0.0:
			var resource: ResourceDefinition = _session.data.resources[resource_id]
			storage_parts.append("+%s %s" % [
				_format_number(amount),
				resource.display_name.to_lower(),
			])
	var result := ""
	if not output_parts.is_empty():
		result = "Each level: %s" % ", ".join(output_parts)
	if not input_parts.is_empty():
		var input_text := "Uses %s" % ", ".join(input_parts)
		result = input_text if result.is_empty() else "%s · %s" % [result, input_text]
	if not storage_parts.is_empty():
		var storage_text := "Storage per level: %s" % ", ".join(storage_parts)
		result = storage_text if result.is_empty() else "%s · %s" % [result, storage_text]
	if result.is_empty():
		return "No effect yet."
	if definition.worker_capacity_per_level > 0:
		result += " (%d worker%s)" % [
			definition.worker_capacity_per_level,
			"" if definition.worker_capacity_per_level == 1 else "s",
		]
	return result


func _describe_contribution(
	definition: BuildingDefinition,
	_level: int,
	output_rates: Dictionary
) -> String:
	var parts: Array[String] = []
	for resource_id in definition.outputs:
		var amount := float(output_rates.get(resource_id, 0.0)) * 60.0
		if amount > 0.05:
			var resource: ResourceDefinition = _session.data.resources[resource_id]
			parts.append("+%s %s/min" % [
				_format_number(amount),
				resource.display_name.to_lower(),
			])
	if definition.housing_capacity_per_level > 0:
		parts.append("+%d housing" % (
			definition.housing_capacity_per_level * _level
		))
	if not definition.storage_capacity_per_level.is_empty():
		var storage_parts: Array[String] = []
		for resource_id in definition.storage_capacity_per_level:
			var bonus := float(definition.storage_capacity_per_level[resource_id]) \
				* float(_level)
			if bonus > 0.0:
				var resource: ResourceDefinition = _session.data.resources[resource_id]
				storage_parts.append("+%s %s" % [
					_format_number(bonus),
					resource.display_name.to_lower(),
				])
		if not storage_parts.is_empty():
			parts.append("storage: %s" % ", ".join(storage_parts))
	if parts.is_empty():
		if not definition.outputs.is_empty():
			return "no output"
		return "no effect"
	return ", ".join(parts)


func _format_cost(cost: Dictionary) -> String:
	var parts: Array[String] = []
	for resource_id in _session.data.resource_ids:
		if not cost.has(resource_id):
			continue
		var resource: ResourceDefinition = _session.data.resources[resource_id]
		parts.append("%d %s" % [
			int(round(float(cost[resource_id]))),
			resource.display_name.to_lower(),
		])
	return ", ".join(parts)


func _format_missing(missing: Dictionary) -> String:
	var parts: Array[String] = []
	for resource_id in _session.data.resource_ids:
		if not missing.has(resource_id):
			continue
		var resource: ResourceDefinition = _session.data.resources[resource_id]
		parts.append("%s more %s" % [
			_format_number(ceilf(float(missing[resource_id]))),
			resource.display_name.to_lower(),
		])
	return ", ".join(parts)


func _format_stock(value: float) -> String:
	return _format_number(value)


func _format_number(value: float) -> String:
	if absf(value) >= 10000.0:
		return "%.1fk" % (value / 1000.0)
	if absf(value - roundf(value)) < 0.05:
		return "%d" % int(roundf(value))
	return "%.1f" % value


func _format_rate(rate_per_minute: float) -> String:
	if absf(rate_per_minute) < 0.05:
		return "0/min"
	var sign := "+" if rate_per_minute > 0.0 else ""
	return "%s%s/min" % [sign, _format_number(rate_per_minute)]


func _on_building_action(building_id: String) -> void:
	if _session == null:
		return
	var level := _session.get_level(building_id)
	var result: Dictionary
	if level <= 0:
		result = _session.build(building_id)
	else:
		result = _session.upgrade(building_id)
	_handle_action_result(result)


func _on_assign_pressed(building_id: String) -> void:
	if _session == null:
		return
	_handle_action_result(_session.assign_worker(building_id))


func _on_unassign_pressed(building_id: String) -> void:
	if _session == null:
		return
	_handle_action_result(_session.unassign_worker(building_id))


func _handle_action_result(result: Dictionary) -> void:
	if bool(result.get("ok", false)):
		_show_message(str(result.get("message", "")), COLOR_ACCENT)
		_save_game(false)
	else:
		_show_message(str(result.get("message", "Action failed.")), COLOR_WARNING)
	_refresh_ui()


func _on_save_pressed() -> void:
	if _save_game(true):
		_show_message("Settlement saved.", COLOR_ACCENT)


func _save_game(show_error: bool) -> bool:
	if _session == null:
		return false
	var was_reported := _save_failure_reported
	var saved := _session.save_to_file(save_path)
	if saved:
		_save_failure_reported = false
	else:
		_save_failure_reported = true
		if show_error or not was_reported:
			_show_message(
				"Could not save the settlement. Recent changes may be lost.",
				COLOR_WARNING
			)
	return saved


func _show_message(text: String, color: Color) -> void:
	if _notification_label == null:
		return
	_notification_label.text = text
	_notification_label.add_theme_color_override("font_color", color)
	_message_time = 3.0


func _make_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _make_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 68)
	button.add_theme_font_size_override("font_size", 28)
	button.add_theme_color_override("font_color", COLOR_WHITE)
	button.add_theme_color_override("font_hover_color", COLOR_WHITE)
	button.add_theme_color_override("font_pressed_color", COLOR_WHITE)
	button.add_theme_color_override("font_focus_color", COLOR_WHITE)
	button.add_theme_color_override("font_disabled_color", COLOR_MUTED)
	button.add_theme_stylebox_override("normal", _make_button_style(COLOR_ACCENT))
	button.add_theme_stylebox_override("hover", _make_button_style(COLOR_ACCENT_DARK))
	button.add_theme_stylebox_override("pressed", _make_button_style(COLOR_ACCENT_DARK))
	button.add_theme_stylebox_override("focus", _make_button_style(COLOR_ACCENT))
	button.add_theme_stylebox_override("disabled", _make_button_style(COLOR_DISABLED_BG))
	return button


func _make_button_style(background: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.corner_radius_top_left = 16
	style.corner_radius_top_right = 16
	style.corner_radius_bottom_left = 16
	style.corner_radius_bottom_right = 16
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	return style


func _make_style(
	background: Color,
	radius: int,
	margin: int,
	border_color: Color = Color(0, 0, 0, 0),
	border_width: int = 0
) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.corner_radius_top_left = radius
	style.corner_radius_top_right = radius
	style.corner_radius_bottom_left = radius
	style.corner_radius_bottom_right = radius
	style.content_margin_left = margin
	style.content_margin_right = margin
	style.content_margin_top = margin
	style.content_margin_bottom = margin
	if border_width > 0:
		style.border_width_left = border_width
		style.border_width_right = border_width
		style.border_width_top = border_width
		style.border_width_bottom = border_width
		style.border_color = border_color
	return style
