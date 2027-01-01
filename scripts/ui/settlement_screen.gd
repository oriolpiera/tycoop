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

var _session: GameSession
var _resource_stock_labels: Dictionary = {}
var _resource_rate_labels: Dictionary = {}
var _building_ui: Dictionary = {}
var _housing_label: Label
var _notification_label: Label
var _save_button: Button
var _refresh_elapsed := 0.0
var _autosave_elapsed := 0.0
var _message_time := 0.0
var _pending_message := ""
var _pending_message_color := COLOR_ACCENT


func _ready() -> void:
	_load_session()
	_build_ui()
	if not _pending_message.is_empty():
		_show_message(_pending_message, _pending_message_color)
	_refresh_ui()


func _load_session() -> void:
	var data := GameData.load_from_file(DATA_PATH)
	if data == null:
		push_error("Unable to load game data from %s" % DATA_PATH)
		return
	_session = GameSession.new(data)
	if FileAccess.file_exists(SAVE_PATH):
		if _session.load_from_file(SAVE_PATH):
			_pending_message = "Saved settlement loaded."
			_pending_message_color = COLOR_ACCENT
		else:
			_pending_message = "Save file was invalid. Starting a new settlement."
			_pending_message_color = COLOR_WARNING


func _process(delta: float) -> void:
	if _session == null:
		return

	_session.advance(delta)

	_autosave_elapsed += delta
	if _autosave_elapsed >= AUTOSAVE_INTERVAL:
		_autosave_elapsed = 0.0
		_save_game(false)

	_refresh_elapsed += delta
	if _refresh_elapsed >= REFRESH_INTERVAL:
		_refresh_elapsed = 0.0
		_refresh_ui()

	if _message_time > 0.0:
		_message_time -= delta
		if _message_time <= 0.0 and _notification_label != null:
			_notification_label.text = ""


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		if _session != null:
			_session.save_to_file(SAVE_PATH)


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
	layout.add_theme_constant_override("separation", 16)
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
	_notification_label.custom_minimum_size = Vector2(0, 32)
	layout.add_child(_notification_label)

	if _session == null:
		layout.add_child(_make_label("Game data could not be loaded.", 28, COLOR_WARNING))
		return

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


func _build_resources_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override(
		"panel",
		_make_style(COLOR_PANEL, 20, 20, COLOR_BORDER, 1)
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
		"cost_label": cost_label,
		"missing_label": missing_label,
		"action_button": action_button,
	}
	return card


func _refresh_ui() -> void:
	if _session == null:
		return

	var rates := _session.get_rates()
	for resource_id in _session.data.resource_ids:
		var stock_label: Label = _resource_stock_labels[resource_id]
		var rate_label: Label = _resource_rate_labels[resource_id]
		var stock := _session.state.get_stock(resource_id)
		var rate_per_minute := float(rates.get(resource_id, 0.0)) * 60.0
		stock_label.text = _format_stock(stock)
		rate_label.text = "+%s/min" % _format_number(rate_per_minute)
		rate_label.add_theme_color_override(
			"font_color",
			COLOR_ACCENT if rate_per_minute > 0.0001 else COLOR_MUTED
		)

	_housing_label.text = "Housing capacity: %d" % _session.get_housing_capacity()

	for building_id in _session.data.building_ids:
		var definition: BuildingDefinition = _session.data.buildings[building_id]
		var ui: Dictionary = _building_ui[building_id]
		var level := _session.get_level(building_id)
		var level_label: Label = ui.level_label
		var cost_label: Label = ui.cost_label
		var missing_label: Label = ui.missing_label
		var action_button: Button = ui.action_button

		if level <= 0:
			level_label.text = "Not built"
			cost_label.text = "Build cost: %s" % _format_cost(_session.get_next_cost(building_id))
			action_button.text = "Build"
		else:
			level_label.text = "Level %d · %s" % [level, _describe_contribution(definition, level)]
			cost_label.text = "Upgrade to level %d: %s" % [
				level + 1,
				_format_cost(_session.get_next_cost(building_id)),
			]
			action_button.text = "Upgrade to level %d" % (level + 1)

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


func _describe_effect(definition: BuildingDefinition) -> String:
	var parts: Array[String] = []
	for resource_id in definition.outputs:
		var amount := float(definition.outputs[resource_id]) * 60.0
		var resource: ResourceDefinition = _session.data.resources[resource_id]
		parts.append("+%s %s/min" % [
			_format_number(amount),
			resource.display_name.to_lower(),
		])
	if definition.housing_capacity_per_level > 0:
		parts.append("+%d housing capacity" % definition.housing_capacity_per_level)
	if parts.is_empty():
		return "No effect yet."
	return "Each level: %s" % ", ".join(parts)


func _describe_contribution(definition: BuildingDefinition, level: int) -> String:
	var parts: Array[String] = []
	for resource_id in definition.outputs:
		var amount := float(definition.outputs[resource_id]) * 60.0 * float(level)
		var resource: ResourceDefinition = _session.data.resources[resource_id]
		parts.append("+%s %s/min" % [
			_format_number(amount),
			resource.display_name.to_lower(),
		])
	if definition.housing_capacity_per_level > 0:
		parts.append("+%d housing" % (definition.housing_capacity_per_level * level))
	if parts.is_empty():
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


func _on_building_action(building_id: String) -> void:
	if _session == null:
		return
	var level := _session.get_level(building_id)
	var result: Dictionary
	if level <= 0:
		result = _session.build(building_id)
	else:
		result = _session.upgrade(building_id)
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
	var saved := _session.save_to_file(SAVE_PATH)
	if not saved and show_error:
		_show_message("Could not save the settlement.", COLOR_WARNING)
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
