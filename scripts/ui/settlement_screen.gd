extends Control

const SAVE_PATH := "user://savegame.json"
const AUTOSAVE_INTERVAL := 5.0
const REFRESH_INTERVAL := 0.1
const DATA_PATH := "res://data/economy.json"
const TouchScrollContainerScript := preload("res://scripts/ui/touch_scroll_container.gd")
const WORLD_BUILD_CATEGORIES := [
	{"id": "housing", "label": "Housing", "buildings": ["housing"]},
	{"id": "production", "label": "Production", "buildings": [
		"garden", "forestry", "quarry", "energy", "workshop", "storehouse",
		"automated_workshop",
	]},
	{"id": "services", "label": "Services", "buildings": [
		"learning_centre", "library", "clinic", "community_transport",
	]},
	{"id": "nature", "label": "Nature", "buildings": [
		"greenhouse", "solar_array", "recycling_centre",
	]},
	{"id": "community", "label": "Community", "buildings": [
		"assembly_hall", "community_centre",
	]},
]
const WORLD_SHORT_NAMES := {
	"housing": "Housing",
	"garden": "Garden",
	"forestry": "Forestry",
	"quarry": "Quarry",
	"energy": "Energy",
	"workshop": "Workshop",
	"storehouse": "Storehouse",
	"assembly_hall": "Assembly hall",
	"learning_centre": "Learning",
	"library": "Library",
	"greenhouse": "Greenhouse",
	"clinic": "Clinic",
	"community_centre": "Culture centre",
	"community_transport": "Transport",
	"automated_workshop": "Auto workshop",
	"recycling_centre": "Recycling",
	"solar_array": "Solar array",
}
const WORLD_RESOURCE_NAMES := {
	"food": "Food",
	"wood": "Wood",
	"stone": "Stone",
	"energy": "Energy",
	"tools": "Tools",
	"construction_materials": "Materials",
	"knowledge": "Knowledge",
}
const WORLD_RESOURCE_COLORS := {
	"food": Color(0.49, 0.69, 0.31, 1.0),
	"wood": Color(0.72, 0.49, 0.27, 1.0),
	"stone": Color(0.60, 0.61, 0.58, 1.0),
	"energy": Color(0.92, 0.78, 0.29, 1.0),
	"tools": Color(0.56, 0.72, 0.81, 1.0),
	"construction_materials": Color(0.78, 0.48, 0.31, 1.0),
	"knowledge": Color(0.50, 0.56, 0.82, 1.0),
}
const RESOURCE_ICON_PATHS := {
	"people": "res://assets/ui/resources/people.svg",
	"food": "res://assets/ui/resources/food.svg",
	"wood": "res://assets/ui/resources/wood.svg",
	"stone": "res://assets/ui/resources/stone.svg",
	"energy": "res://assets/ui/resources/energy.svg",
	"tools": "res://assets/ui/resources/tools.svg",
	"construction_materials": "res://assets/ui/resources/construction_materials.svg",
	"knowledge": "res://assets/ui/resources/knowledge.svg",
}

const COLOR_BG := Color(0.953, 0.918, 0.859, 1.0)
const COLOR_PANEL := Color(1.0, 0.98, 0.94, 1.0)
const COLOR_CARD := Color(0.973, 0.945, 0.898, 1.0)
const COLOR_BORDER := Color(0.85, 0.80, 0.72, 1.0)
const COLOR_TEXT := Color(0.184, 0.165, 0.133, 1.0)
const COLOR_MUTED := Color(0.478, 0.435, 0.373, 1.0)
const COLOR_ACCENT := Color(0.247, 0.49, 0.353, 1.0)
const COLOR_ACCENT_DARK := Color(0.184, 0.38, 0.27, 1.0)
const COLOR_WARNING := Color(0.706, 0.325, 0.165, 1.0)
const COLOR_DISABLED_BG := Color(0.88, 0.86, 0.82, 1.0)
const COLOR_DISABLED_TEXT := Color(0.34, 0.31, 0.26, 1.0)
const COLOR_FOCUS := Color(0.84, 0.56, 0.14, 1.0)
const COLOR_WHITE := Color(1.0, 1.0, 1.0, 1.0)

# The game canvas is 1080x1920 for a 360dp-wide phone, so 1dp == 3 canvas px.
# Base sizes were authored for desktop pixels; UI_TEXT_SCALE converts them to
# legible mobile sizes (body text >= ~40 px, touch targets >= ~100 px tall).
const UI_TEXT_SCALE := 2.0
const UI_METRIC_SCALE := 1.5
const NAV_BUTTON_HEIGHT := 104.0
const TOUCH_MIN_HEIGHT := 104.0
const GOAL_PANEL_WIDTH := 680.0
const WORLD_HUD_WIDTH := 760.0
const TOP_AREA_GOAL_MIN_WIDTH := 500.0

var save_path: String = SAVE_PATH
var settings_path: String = SettingsStore.DEFAULT_PATH
var _settings: SettingsStore
var _audio_player: AudioStreamPlayer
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
var _menu_button: Button
var _settlement_view: VBoxContainer
var _community_view: VBoxContainer
var _assembly_view: VBoxContainer
var _research_view: VBoxContainer
var _federation_view: VBoxContainer
var _settings_view: VBoxContainer
var _menu_view: VBoxContainer
var _section_buttons: Dictionary = {}
var _menu_return_view := "settlement"
var _updating_display_scale := false
var _hud_stock_labels: Dictionary = {}
var _hud_rate_labels: Dictionary = {}
var _hud_bars: Dictionary = {}
var _hud_fill_styles: Dictionary = {}
var _hud_max_labels: Dictionary = {}
var _hud_people_bar: ProgressBar
var _hud_people_fill_style: StyleBoxFlat
var _hud_people_value_label: Label
var _hud_people_max_label: Label
var _goal_title_label: Label
var _goal_description_label: Label
var _goal_reward_label: Label
var _goal_progress_label: Label
var _goal_claim_button: Button
var _active_goal_id := ""
var _tutorial_panel: PanelContainer
var _tutorial_title_label: Label
var _tutorial_step_labels: Array[Label] = []
var _ui_scale_button: Button
var _sound_button: Button
var _haptics_button: Button
var _tutorial_button: Button
var _meal_button: Button
var _auto_assign_button: Button
var _federation_community_ui: Dictionary = {}
var _federation_project_ui: Dictionary = {}
var _active_view := "settlement"
var _participation_label: Label
var _coordination_label: Label
var _modifiers_label: Label
var _assembly_notice_label: Label
var _events_empty_label: Label
var _policy_ui: Dictionary = {}
var _approach_ui: Dictionary = {}
var _proposal_ui: Dictionary = {}
var _event_ui: Dictionary = {}
var _research_ui: Dictionary = {}
var _research_summary_label: Label
var _research_effects_label: Label
var _service_labels: Dictionary = {}
var _services_summary_label: Label
var _time_autonomy_label: Label
var _ecology_labels: Dictionary = {}
var _ecology_summary_label: Label
var _refresh_elapsed := 0.0
var _autosave_elapsed := 0.0
var _message_time := 0.0
var _pending_message := ""
var _pending_message_color := COLOR_ACCENT
var _save_failure_reported := false
var _known_constructions: Dictionary = {}
var _world: SettlementWorld
var _world_stats_label: Label
var _world_build_category := "housing"
var _world_category_buttons: Dictionary = {}
var _world_build_buttons: Dictionary = {}
var _world_build_card_labels: Dictionary = {}
var _world_build_buttons_container: GridContainer
var _world_build_scroll: ScrollContainer
var _world_context_panel: PanelContainer
var _world_goal_panel: PanelContainer
var _world_top_area: GridContainer
var _world_side_row: HBoxContainer
var _world_cycle_box: VBoxContainer
var _world_middle_spacer: Control
var _world_bottom_bar: HBoxContainer
var _world_build_button: Button
var _world_construction_screen: PanelContainer
var _world_construction_close_button: Button
var _world_construction_open := false
var _building_icon_shader: Shader
var _upgrade_badge_texture: Texture2D
var _world_hud_panel: VBoxContainer
var _world_context_title: Label
var _world_context_body: Label
var _world_context_primary_button: Button
var _world_context_collect_button: Button
var _world_context_minus_button: Button
var _world_context_plus_button: Button
var _world_context_close_button: Button
var _world_cycle_prev_button: Button
var _world_cycle_next_button: Button
var _world_cycle_label: Label
var _pending_cycle_focus_building := ""
var _pending_cycle_focus_tile := Vector2i(-1, -1)
var _world_placement_hint: Label
var _world_selected_tile := Vector2i(-1, -1)
var _placement_building_id := ""
var _world_context_action := ""
var _new_game_button: Button
var _new_game_confirm_row: HBoxContainer
var _new_game_confirm_button: Button
var _new_game_cancel_button: Button
var _bold_font: Font


func _ready() -> void:
	_settings = SettingsStore.new()
	_settings.load_from_file(settings_path)
	_apply_display_scale()
	if is_inside_tree() and get_window() != null:
		if not get_window().size_changed.is_connected(_on_window_size_changed):
			get_window().size_changed.connect(_on_window_size_changed)
	_load_session()
	_build_ui()
	if not _pending_message.is_empty():
		_show_message(_pending_message, _pending_message_color)
	_refresh_ui()
	if _session != null:
		_present_offline_summary(_session.last_offline_summary)


func _is_landscape_window_size(window_size: Vector2) -> bool:
	return window_size.x > 0.0 and window_size.y > 0.0 \
		and window_size.x > window_size.y * 1.2


func _display_scale_for_window(window_size: Vector2, ui_scale: float) -> float:
	if _is_landscape_window_size(window_size):
		return ui_scale * (1920.0 / 1080.0)
	return ui_scale


func _apply_display_scale() -> void:
	if not is_inside_tree() or get_window() == null or _settings == null:
		return
	if _updating_display_scale:
		return
	_updating_display_scale = true
	var window_size := Vector2(get_window().size)
	get_window().content_scale_factor = _display_scale_for_window(
		window_size,
		_settings.ui_scale
	)
	_updating_display_scale = false


func _on_window_size_changed() -> void:
	_apply_display_scale()
	if _session != null and _build_world_view_exists():
		_refresh_ui()


func _build_world_view_exists() -> bool:
	return _world_construction_screen != null or _world != null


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
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_bottom", 14)
	add_child(margin)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 10)
	margin.add_child(layout)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 16)
	layout.add_child(header)

	if ResourceLoader.exists("res://assets/ui/icon.png"):
		var icon_rect := TextureRect.new()
		icon_rect.texture = load("res://assets/ui/icon.png")
		icon_rect.custom_minimum_size = Vector2(78, 78)
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		header.add_child(icon_rect)

	var header_spacer := Control.new()
	header_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(header_spacer)

	_save_button = _make_button("Save")
	_save_button.custom_minimum_size = Vector2(184, 100)
	_save_button.add_theme_font_size_override("font_size", _sp(20))
	_save_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_save_button.pressed.connect(_on_save_pressed)
	header.add_child(_save_button)

	_menu_button = _make_icon_button("res://assets/ui/menu.svg", "Sections")
	_menu_button.custom_minimum_size = Vector2(TOUCH_MIN_HEIGHT, TOUCH_MIN_HEIGHT)
	_menu_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_menu_button.pressed.connect(_on_menu_button_pressed)
	header.add_child(_menu_button)

	_notification_label = _make_label("", 17, COLOR_ACCENT)
	_notification_label.custom_minimum_size = Vector2(0, 44)
	_notification_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(_notification_label)

	if _session == null:
		layout.add_child(_make_label("Game data could not be loaded.", 22, COLOR_WARNING))
		return

	_offline_summary_panel = _build_offline_summary_panel()
	layout.add_child(_offline_summary_panel)

	_build_audio_feedback()

	_settlement_view = VBoxContainer.new()
	_settlement_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_settlement_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_settlement_view.add_child(_build_world_view())
	layout.add_child(_settlement_view)

	_community_view = VBoxContainer.new()
	_community_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_community_view.visible = false
	_community_view.add_child(_build_scrollable_community_content())
	layout.add_child(_community_view)

	_assembly_view = VBoxContainer.new()
	_assembly_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_assembly_view.visible = false
	layout.add_child(_assembly_view)
	_build_assembly_view()

	_research_view = VBoxContainer.new()
	_research_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_research_view.visible = false
	layout.add_child(_research_view)
	_build_research_view()

	_federation_view = VBoxContainer.new()
	_federation_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_federation_view.visible = false
	layout.add_child(_federation_view)
	_build_federation_view()

	_settings_view = VBoxContainer.new()
	_settings_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_settings_view.visible = false
	layout.add_child(_settings_view)
	_build_settings_view()

	_menu_view = VBoxContainer.new()
	_menu_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_menu_view.visible = false
	layout.add_child(_menu_view)
	_build_sections_menu()
	_show_view("settlement")


func _show_view(view_name: String) -> void:
	if view_name != "menu":
		_menu_return_view = view_name
	if view_name != "settlement" and _world_construction_open:
		_world_construction_open = false
	_active_view = view_name
	if _settlement_view != null:
		_settlement_view.visible = view_name == "settlement"
	if _community_view != null:
		_community_view.visible = view_name == "community"
	if _assembly_view != null:
		_assembly_view.visible = view_name == "assembly"
	if _research_view != null:
		_research_view.visible = view_name == "research"
	if _federation_view != null:
		_federation_view.visible = view_name == "federation"
	if _settings_view != null:
		_settings_view.visible = view_name == "settings"
	if _menu_view != null:
		_menu_view.visible = view_name == "menu"
	if _menu_button != null:
		_menu_button.tooltip_text = "Close menu" if view_name == "menu" else "Sections"
	_refresh_section_styles()


func _refresh_section_styles() -> void:
	var active_id := _active_view if _active_view != "menu" else _menu_return_view
	for key in _section_buttons:
		var button: Button = _section_buttons[key]
		if button == null:
			continue
		var active := str(key) == active_id
		button.disabled = active
		_style_tab_button(button, active)


func _build_sections_menu() -> void:
	var scroll := TouchScrollContainerScript.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_menu_view.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 10)
	scroll.add_child(content)
	content.add_child(_make_label("Sections", 38, COLOR_TEXT))
	var subtitle := _make_label(
		"Choose a screen to manage the settlement.",
		22,
		COLOR_MUTED
	)
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(subtitle)
	var entries := [
		["settlement", "Settlement"],
		["community", "Community"],
		["assembly", "Assembly"],
		["research", "Research"],
		["federation", "Federation"],
		["settings", "Settings"],
	]
	for entry in entries:
		var view_id := str(entry[0])
		var button := _make_tab_button(str(entry[1]))
		button.custom_minimum_size = Vector2(0, 112)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", _sp(20))
		button.pressed.connect(_on_section_pressed.bind(view_id))
		content.add_child(button)
		_section_buttons[view_id] = button
	_refresh_section_styles()


func _on_menu_button_pressed() -> void:
	if _active_view == "menu":
		_show_view(_menu_return_view)
		return
	_menu_return_view = _active_view
	_show_view("menu")


func _on_section_pressed(view_id: String) -> void:
	_menu_return_view = view_id
	_show_view(view_id)


func _make_icon_button(icon_path: String, tooltip: String) -> Button:
	var button := _make_compact_button("")
	button.tooltip_text = tooltip
	button.clip_contents = true
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	button.add_child(margin)
	if ResourceLoader.exists(icon_path):
		var icon := TextureRect.new()
		icon.texture = load(icon_path)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		margin.add_child(icon)
	return button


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
	_offline_summary_button.custom_minimum_size = Vector2(0, TOUCH_MIN_HEIGHT)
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


func _build_assembly_view() -> void:
	var scroll := TouchScrollContainerScript.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_assembly_view.add_child(scroll)

	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 16)
	scroll.add_child(content)

	content.add_child(_make_label("Assembly", 38, COLOR_TEXT))
	var assembly_subtitle := _make_label(
		"Collective decisions shape the settlement.",
		24,
		COLOR_MUTED
	)
	assembly_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(assembly_subtitle)
	_assembly_notice_label = _make_label("", 22, COLOR_WARNING)
	_assembly_notice_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(_assembly_notice_label)

	var governance := _session.data.governance
	if governance == null:
		content.add_child(_make_label("Governance data could not be loaded.", 24, COLOR_WARNING))
		return

	var indicators_panel := PanelContainer.new()
	indicators_panel.add_theme_stylebox_override(
		"panel",
		_make_style(COLOR_PANEL, 20, 18, COLOR_BORDER, 1)
	)
	content.add_child(indicators_panel)
	var indicators_box := VBoxContainer.new()
	indicators_box.add_theme_constant_override("separation", 6)
	indicators_panel.add_child(indicators_box)
	indicators_box.add_child(_make_label("Governance indicators", 28, COLOR_TEXT))
	_participation_label = _make_label("", 24, COLOR_TEXT)
	indicators_box.add_child(_participation_label)
	_coordination_label = _make_label("", 24, COLOR_TEXT)
	indicators_box.add_child(_coordination_label)
	_modifiers_label = _make_label("", 22, COLOR_MUTED)
	_modifiers_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	indicators_box.add_child(_modifiers_label)
	var explanation_text := \
		"Indicators rise with Assembly hall levels and active decisions; coordination falls beyond %d residents." \
		% int(round(governance.coordination_population_free))
	if governance.approach_overhead_per_extra > 0.0:
		explanation_text += " Each additional organizational approach adds %d%% coordination overhead." \
			% int(round(governance.approach_overhead_per_extra * 100.0))
	var explanation := _make_label(explanation_text, 20, COLOR_MUTED)
	explanation.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	indicators_box.add_child(explanation)

	content.add_child(_make_label("Policy settings", 30, COLOR_TEXT))
	for policy_id in governance.policy_ids:
		var policy: Dictionary = governance.policies.get(policy_id, {})
		if not policy.is_empty():
			content.add_child(_build_policy_card(policy))

	content.add_child(_make_label("Organizational approaches", 30, COLOR_TEXT))
	for approach_id in governance.approach_ids:
		var approach: Dictionary = governance.approaches.get(approach_id, {})
		if not approach.is_empty():
			content.add_child(_build_approach_card(approach))

	content.add_child(_make_label("Proposals", 30, COLOR_TEXT))
	for proposal_id in governance.proposal_ids:
		var proposal: Dictionary = governance.proposals.get(proposal_id, {})
		if not proposal.is_empty():
			content.add_child(_build_proposal_card(proposal))

	content.add_child(_make_label("Events", 30, COLOR_TEXT))
	_events_empty_label = _make_label("No events right now.", 22, COLOR_MUTED)
	content.add_child(_events_empty_label)
	for event_id in governance.event_ids:
		var event: Dictionary = governance.events.get(event_id, {})
		if not event.is_empty():
			content.add_child(_build_event_card(event))


func _build_policy_card(policy: Dictionary) -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override(
		"panel",
		_make_style(COLOR_PANEL, 20, 18, COLOR_BORDER, 1)
	)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	card.add_child(content)
	var policy_title := _make_label(str(policy.get("display_name", "")), 28, COLOR_TEXT)
	policy_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(policy_title)
	var description := _make_label(str(policy.get("description", "")), 22, COLOR_MUTED)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(description)

	var policy_id := str(policy.get("id", ""))
	var option_buttons: Dictionary = {}
	var options: Dictionary = policy.get("options", {})
	for option_id in policy.get("option_ids", []):
		var option: Dictionary = options.get(option_id, {})
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		content.add_child(row)
		var text_box := VBoxContainer.new()
		text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text_box.add_theme_constant_override("separation", 2)
		row.add_child(text_box)
		var option_title := _make_label(
			str(option.get("display_name", option_id)),
			24,
			COLOR_TEXT
		)
		option_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text_box.add_child(option_title)
		var details := _make_label(
			"%s — %s" % [
				str(option.get("description", "")),
				str(option.get("effects_summary", "")),
			],
			20,
			COLOR_MUTED
		)
		details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text_box.add_child(details)
		var button := _make_choice_button("Choose")
		button.pressed.connect(
			_on_policy_option_pressed.bind(policy_id, str(option_id))
		)
		row.add_child(button)
		option_buttons[str(option_id)] = button
	_policy_ui[policy_id] = {"card": card, "buttons": option_buttons}
	return card


func _build_approach_card(approach: Dictionary) -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override(
		"panel",
		_make_style(COLOR_PANEL, 20, 18, COLOR_BORDER, 1)
	)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	card.add_child(content)
	var title := _make_label(str(approach.get("display_name", "")), 28, COLOR_TEXT)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(title)
	var status_label := _make_label("Not adopted", 22, COLOR_MUTED)
	content.add_child(status_label)
	var description := _make_label(str(approach.get("description", "")), 22, COLOR_MUTED)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(description)
	var effects := _make_label(
		"Effects: %s" % str(approach.get("effects_summary", "")),
		22,
		COLOR_ACCENT_DARK
	)
	effects.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(effects)
	var button := _make_choice_button("Adopt")
	button.pressed.connect(
		_on_approach_toggle_pressed.bind(str(approach.get("id", "")))
	)
	content.add_child(button)
	_approach_ui[str(approach.get("id", ""))] = {
		"card": card,
		"status_label": status_label,
		"button": button,
	}
	return card


func _build_proposal_card(proposal: Dictionary) -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override(
		"panel",
		_make_style(COLOR_PANEL, 20, 18, COLOR_BORDER, 1)
	)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	card.add_child(content)
	var proposal_title := _make_label(str(proposal.get("title", "")), 28, COLOR_TEXT)
	proposal_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(proposal_title)
	var description := _make_label(str(proposal.get("description", "")), 22, COLOR_MUTED)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(description)
	var status_label := _make_label("", 22, COLOR_ACCENT_DARK)
	content.add_child(status_label)

	var proposal_id := str(proposal.get("id", ""))
	var choice_buttons: Dictionary = {}
	var choices: Dictionary = proposal.get("choices", {})
	for choice_id in proposal.get("choice_ids", []):
		var choice: Dictionary = choices.get(choice_id, {})
		var row_data := _build_choice_row(
			choice,
			_on_proposal_choice_pressed.bind(proposal_id, str(choice_id))
		)
		content.add_child(row_data["row"])
		choice_buttons[str(choice_id)] = row_data["button"]
	_proposal_ui[proposal_id] = {
		"card": card,
		"status_label": status_label,
		"buttons": choice_buttons,
	}
	return card


func _build_event_card(event: Dictionary) -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override(
		"panel",
		_make_style(COLOR_CARD, 20, 18, COLOR_WARNING, 1)
	)
	card.visible = false
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	card.add_child(content)
	var event_title := _make_label(str(event.get("title", "")), 28, COLOR_TEXT)
	event_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(event_title)
	var description := _make_label(str(event.get("description", "")), 22, COLOR_MUTED)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(description)

	var event_id := str(event.get("id", ""))
	var choice_buttons: Dictionary = {}
	var choices: Dictionary = event.get("choices", {})
	for choice_id in event.get("choice_ids", []):
		var choice: Dictionary = choices.get(choice_id, {})
		var row_data := _build_choice_row(
			choice,
			_on_event_choice_pressed.bind(event_id, str(choice_id))
		)
		content.add_child(row_data["row"])
		choice_buttons[str(choice_id)] = row_data["button"]
	_event_ui[event_id] = {"card": card, "buttons": choice_buttons}
	return card


func _build_choice_row(choice: Dictionary, callback: Callable) -> Dictionary:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var text_box := VBoxContainer.new()
	text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_box.add_theme_constant_override("separation", 2)
	row.add_child(text_box)
	var choice_label := _make_label(str(choice.get("label", "")), 24, COLOR_TEXT)
	choice_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_box.add_child(choice_label)
	var details_text := str(choice.get("description", ""))
	var effects_summary := str(choice.get("effects_summary", ""))
	if not effects_summary.is_empty():
		details_text += " — " + effects_summary
	var costs: Dictionary = choice.get("costs", {})
	if not costs.is_empty():
		details_text += " · Costs: " + _format_cost(costs)
	var details := _make_label(details_text, 20, COLOR_MUTED)
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_box.add_child(details)
	var button := _make_choice_button("Choose")
	button.pressed.connect(callback)
	row.add_child(button)
	return {"row": row, "button": button}


func _make_choice_button(text: String) -> Button:
	var button := _make_button(text)
	button.custom_minimum_size = Vector2(0, _sp(56))
	button.add_theme_font_size_override("font_size", _sp(22))
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return button


func _refresh_assembly_ui() -> void:
	if _session == null or _assembly_view == null or _assembly_notice_label == null:
		return
	var governance := _session.data.governance
	if governance == null:
		return
	var report := _session.get_governance_report()
	var hall_level := int(report.get("hall_level", 0))
	_participation_label.text = "Participation: %d%%" % int(
		report.get("participation_percent", 0)
	)
	_coordination_label.text = "Coordination: %d%%" % int(
		report.get("coordination_percent", 0)
	)

	var modifiers: Dictionary = report.get("modifiers", {})
	var modifier_parts: Array[String] = []
	var production_mult := float(modifiers.get("production_multiplier", 1.0))
	if absf(production_mult - 1.0) > 0.0001:
		modifier_parts.append("Production %s" % _format_signed_percent(
			(production_mult - 1.0) * 100.0
		))
	var food_mult := float(modifiers.get("food_consumption_multiplier", 1.0))
	if absf(food_mult - 1.0) > 0.0001:
		modifier_parts.append("Food use %s" % _format_signed_percent(
			(food_mult - 1.0) * 100.0
		))
	var storage_mult := float(modifiers.get("storage_multiplier", 1.0))
	if absf(storage_mult - 1.0) > 0.0001:
		modifier_parts.append("Storage %s" % _format_signed_percent(
			(storage_mult - 1.0) * 100.0
		))
	var service_mult := float(modifiers.get("service_capacity_multiplier", 1.0))
	if absf(service_mult - 1.0) > 0.0001:
		modifier_parts.append("Service capacity %s" % _format_signed_percent(
			(service_mult - 1.0) * 100.0
		))
	var leisure_bonus := float(modifiers.get("leisure_bonus", 0.0))
	if absf(leisure_bonus) > 0.0001:
		modifier_parts.append("Time autonomy %s" % _format_signed_percent(
			leisure_bonus * 100.0
		))
	var participation_bonus := float(modifiers.get("participation_bonus", 0.0))
	if absf(participation_bonus) > 0.0001:
		modifier_parts.append("Participation %s" % _format_signed_percent(
			participation_bonus * 100.0
		))
	var coordination_bonus := float(modifiers.get("coordination_bonus", 0.0))
	var approach_overhead := float(report.get("approach_overhead", 0.0))
	var net_coordination := coordination_bonus - approach_overhead
	if absf(net_coordination) > 0.0001:
		var coordination_text := "Coordination %s" % _format_signed_percent(
			net_coordination * 100.0
		)
		if approach_overhead > 0.0001:
			coordination_text += " (including %d%% combination overhead)" \
				% int(round(approach_overhead * 100.0))
		modifier_parts.append(coordination_text)
	if modifier_parts.is_empty():
		_modifiers_label.text = "Active effects: none"
	else:
		_modifiers_label.text = "Active effects: %s" % ", ".join(modifier_parts)

	if hall_level <= 0:
		_assembly_notice_label.text = \
			"Build an Assembly hall in the Settlement to unlock policies, proposals and events."
		_assembly_notice_label.visible = true
	else:
		_assembly_notice_label.text = ""
		_assembly_notice_label.visible = false

	for policy_id in governance.policy_ids:
		var policy: Dictionary = governance.policies.get(policy_id, {})
		var active_option := _session.get_policy_option(policy_id)
		var required_level := int(policy.get("required_hall_level", 0))
		var ui: Dictionary = _policy_ui.get(policy_id, {})
		var buttons: Dictionary = ui.get("buttons", {})
		for option_id in buttons:
			var button: Button = buttons[option_id]
			if str(option_id) == active_option:
				button.text = "Active"
				button.disabled = true
			elif hall_level < required_level:
				button.text = "Locked"
				button.disabled = true
			else:
				button.text = "Choose"
				button.disabled = false

	for approach_id in governance.approach_ids:
		var approach: Dictionary = governance.approaches.get(approach_id, {})
		var ui: Dictionary = _approach_ui.get(approach_id, {})
		var status_label: Label = ui.get("status_label")
		var button: Button = ui.get("button")
		if status_label == null or button == null:
			continue
		var active := _session.is_approach_active(approach_id)
		var required_level := int(approach.get("required_hall_level", 0))
		if active:
			status_label.text = "Active"
			status_label.add_theme_color_override("font_color", COLOR_ACCENT)
			button.text = "Withdraw"
			button.disabled = false
		elif hall_level < required_level:
			status_label.text = "Locked"
			status_label.add_theme_color_override("font_color", COLOR_MUTED)
			button.text = "Locked"
			button.disabled = true
		else:
			status_label.text = "Not adopted"
			status_label.add_theme_color_override("font_color", COLOR_MUTED)
			button.text = "Adopt"
			button.disabled = false

	for proposal_id in governance.proposal_ids:
		var proposal: Dictionary = governance.proposals.get(proposal_id, {})
		var ui: Dictionary = _proposal_ui.get(proposal_id, {})
		var status_label: Label = ui.get("status_label")
		var buttons: Dictionary = ui.get("buttons", {})
		var resolved := _session.state.proposals.has(proposal_id)
		var required_level := int(proposal.get("required_hall_level", 0))
		var chosen_id := str(_session.state.proposals.get(proposal_id, ""))
		var choices: Dictionary = proposal.get("choices", {})
		if resolved:
			var chosen: Dictionary = choices.get(chosen_id, {})
			status_label.text = "Resolved: %s" % str(chosen.get("label", chosen_id))
			status_label.add_theme_color_override("font_color", COLOR_ACCENT)
		elif hall_level < required_level:
			status_label.text = "Locked: needs Assembly hall level %d." % required_level
			status_label.add_theme_color_override("font_color", COLOR_MUTED)
		else:
			status_label.text = "Open proposal"
			status_label.add_theme_color_override("font_color", COLOR_ACCENT_DARK)
		for choice_id in buttons:
			var choice: Dictionary = choices.get(str(choice_id), {})
			var button: Button = buttons[choice_id]
			if resolved:
				button.text = "Chosen" if str(choice_id) == chosen_id else "Closed"
				button.disabled = true
			elif hall_level < required_level:
				button.text = "Locked"
				button.disabled = true
			else:
				var missing := _session.get_missing_for_cost(choice.get("costs", {}))
				if missing.is_empty():
					button.text = "Choose"
					button.disabled = false
				else:
					button.text = "Need resources"
					button.disabled = true

	var pending_ids: Array[String] = _session.get_pending_event_ids()
	var any_event_visible := false
	for event_id in governance.event_ids:
		var event: Dictionary = governance.events.get(event_id, {})
		var ui: Dictionary = _event_ui.get(event_id, {})
		var card: Control = ui.get("card")
		var buttons: Dictionary = ui.get("buttons", {})
		if _session.state.events.has(event_id):
			if card != null:
				card.visible = false
			continue
		var triggered := pending_ids.has(event_id)
		if card != null:
			card.visible = triggered
		if not triggered:
			continue
		any_event_visible = true
		var choices: Dictionary = event.get("choices", {})
		for choice_id in buttons:
			var choice: Dictionary = choices.get(str(choice_id), {})
			var button: Button = buttons[choice_id]
			var missing := _session.get_missing_for_cost(choice.get("costs", {}))
			if missing.is_empty():
				button.text = "Choose"
				button.disabled = false
			else:
				button.text = "Need resources"
				button.disabled = true

	if _events_empty_label != null:
		_events_empty_label.visible = not any_event_visible


func _format_signed_percent(value: float) -> String:
	var rounded := int(round(value))
	if rounded > 0:
		return "+%d%%" % rounded
	return "%d%%" % rounded


func _build_research_view() -> void:
	var scroll := TouchScrollContainerScript.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_research_view.add_child(scroll)

	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 16)
	scroll.add_child(content)

	content.add_child(_make_label("Research", 38, COLOR_TEXT))
	var research_subtitle := _make_label(
		"Shared learning unlocks new capabilities.",
		24,
		COLOR_MUTED
	)
	research_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(research_subtitle)

	var research := _session.data.research
	if research == null:
		content.add_child(_make_label("Research data could not be loaded.", 24, COLOR_WARNING))
		return

	var summary_panel := PanelContainer.new()
	summary_panel.add_theme_stylebox_override(
		"panel",
		_make_style(COLOR_PANEL, 20, 18, COLOR_BORDER, 1)
	)
	content.add_child(summary_panel)
	var summary_box := VBoxContainer.new()
	summary_box.add_theme_constant_override("separation", 6)
	summary_panel.add_child(summary_box)
	_research_summary_label = _make_label("", 24, COLOR_TEXT)
	summary_box.add_child(_research_summary_label)
	_research_effects_label = _make_label("", 22, COLOR_MUTED)
	_research_effects_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary_box.add_child(_research_effects_label)

	for category_id in research.category_ids:
		var category: Dictionary = research.categories.get(category_id, {})
		content.add_child(_make_label(str(category.get("display_name", category_id)), 30, COLOR_TEXT))
		var category_description := _make_label(
			str(category.get("description", "")),
			22,
			COLOR_MUTED
		)
		category_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		content.add_child(category_description)
		for technology_id in research.technology_ids:
			var technology: Dictionary = research.technologies.get(technology_id, {})
			if str(technology.get("category", "")) != category_id:
				continue
			content.add_child(_build_research_card(technology))


func _build_research_card(technology: Dictionary) -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override(
		"panel",
		_make_style(COLOR_PANEL, 20, 18, COLOR_BORDER, 1)
	)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	card.add_child(content)
	var title := _make_label(str(technology.get("display_name", "")), 28, COLOR_TEXT)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(title)
	var status_label := _make_label("", 22, COLOR_MUTED)
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(status_label)
	var description := _make_label(str(technology.get("description", "")), 22, COLOR_MUTED)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(description)
	var effects := _make_label(
		"Effects: %s" % str(technology.get("effects_summary", "")),
		22,
		COLOR_ACCENT_DARK
	)
	effects.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(effects)
	var cost_label := _make_label(
		"Cost: %s" % _format_cost(technology.get("cost", {})),
		22,
		COLOR_TEXT
	)
	cost_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(cost_label)
	var prerequisites: Array = technology.get("prerequisites", [])
	if not prerequisites.is_empty():
		var prerequisite_names: Array[String] = []
		for prerequisite_id in prerequisites:
			var prerequisite: Dictionary = _session.data.research.get_technology(
				str(prerequisite_id)
			)
			prerequisite_names.append(
				str(prerequisite.get("display_name", prerequisite_id))
			)
		var prereq_label := _make_label(
			"Requires: %s" % ", ".join(prerequisite_names),
			20,
			COLOR_MUTED
		)
		prereq_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		content.add_child(prereq_label)
	var missing_label := _make_label("", 22, COLOR_WARNING)
	missing_label.custom_minimum_size = Vector2(0, _sp(26))
	missing_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(missing_label)
	var button := _make_choice_button("Research")
	button.pressed.connect(
		_on_research_tech_pressed.bind(str(technology.get("id", "")))
	)
	content.add_child(button)
	var technology_id := str(technology.get("id", ""))
	_research_ui[technology_id] = {
		"card": card,
		"status_label": status_label,
		"missing_label": missing_label,
		"button": button,
	}
	return card


func _refresh_research_ui() -> void:
	if _session == null or _research_view == null or _research_summary_label == null:
		return
	var research := _session.data.research
	if research == null:
		return
	var completed := 0
	for technology_id in research.technology_ids:
		if _session.is_technology_researched(technology_id):
			completed += 1
	_research_summary_label.text = "Completed research: %d / %d" % [
		completed,
		research.technology_ids.size(),
	]
	var knowledge_stock := _session.state.get_stock("knowledge")
	var knowledge_capacity := _session.get_storage_capacity("knowledge")
	_research_effects_label.text = \
		"Knowledge: %s / %s. Research effects apply immediately and combine with policies and organizational approaches." \
		% [
			_format_stock(knowledge_stock),
			_format_stock(knowledge_capacity),
		]

	for technology_id in research.technology_ids:
		var technology: Dictionary = research.technologies.get(technology_id, {})
		var ui: Dictionary = _research_ui.get(technology_id, {})
		if ui.is_empty():
			continue
		var status_label: Label = ui.status_label
		var missing_label: Label = ui.missing_label
		var button: Button = ui.button
		if _session.is_technology_researched(technology_id):
			status_label.text = "Completed"
			status_label.add_theme_color_override("font_color", COLOR_ACCENT)
			missing_label.text = ""
			button.text = "Researched"
			button.disabled = true
			continue
		var missing_prerequisites := ResearchSimulator.get_missing_prerequisites(
			_session.data,
			_session.state,
			technology_id
		)
		if not missing_prerequisites.is_empty():
			var prerequisite_names: Array[String] = []
			for prerequisite_id in missing_prerequisites:
				var prerequisite: Dictionary = research.get_technology(
					str(prerequisite_id)
				)
				prerequisite_names.append(
					str(prerequisite.get("display_name", prerequisite_id))
				)
			status_label.text = "Locked: requires %s" % ", ".join(prerequisite_names)
			status_label.add_theme_color_override("font_color", COLOR_MUTED)
			missing_label.text = ""
			button.text = "Locked"
			button.disabled = true
			continue
		status_label.text = "Available"
		status_label.add_theme_color_override("font_color", COLOR_ACCENT_DARK)
		var missing := _session.get_missing_for_cost(technology.get("cost", {}))
		if missing.is_empty():
			missing_label.text = ""
			button.text = "Research"
			button.disabled = false
		else:
			missing_label.text = "Missing: %s" % _format_missing(missing)
			button.text = "Need resources"
			button.disabled = true


func _build_federation_view() -> void:
	var scroll := TouchScrollContainerScript.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_federation_view.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 16)
	scroll.add_child(content)

	content.add_child(_make_label("Federation", 38, COLOR_TEXT))
	var federation_subtitle := _make_label(
		"Voluntary cooperation between communities that keep their own stocks and decisions.",
		22,
		COLOR_MUTED
	)
	federation_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(federation_subtitle)
	var federation := _session.data.federation
	if federation == null:
		content.add_child(_make_label("Federation data could not be loaded.", 24, COLOR_WARNING))
		return

	var governance_panel := PanelContainer.new()
	governance_panel.add_theme_stylebox_override(
		"panel",
		_make_style(COLOR_PANEL, 20, 16, COLOR_BORDER, 1)
	)
	content.add_child(governance_panel)
	var governance_box := VBoxContainer.new()
	governance_box.add_theme_constant_override("separation", 6)
	governance_panel.add_child(governance_box)
	var governance_title := _make_label(
		str(federation.governance.get("display_name", "Federation council")),
		28,
		COLOR_TEXT
	)
	governance_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	governance_box.add_child(governance_title)
	var governance_description := _make_label(
		str(federation.governance.get("description", "")),
		22,
		COLOR_MUTED
	)
	governance_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	governance_box.add_child(governance_description)

	content.add_child(_make_label("Member communities", 30, COLOR_TEXT))
	for community_id in federation.community_ids:
		var definition: Dictionary = federation.communities[community_id]
		if not definition.is_empty():
			content.add_child(_build_federation_community_card(definition))

	content.add_child(_make_label("Shared projects", 30, COLOR_TEXT))
	for project_id in federation.project_ids:
		var project: Dictionary = federation.projects[project_id]
		if not project.is_empty():
			content.add_child(_build_federation_project_card(project))


func _build_federation_community_card(definition: Dictionary) -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override(
		"panel",
		_make_style(COLOR_PANEL, 20, 16, COLOR_BORDER, 1)
	)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 6)
	card.add_child(content)
	var title := _make_label(str(definition.get("display_name", "")), 28, COLOR_TEXT)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(title)
	var status_label := _make_label("", 22, COLOR_MUTED)
	content.add_child(status_label)
	var role_label := _make_label(str(definition.get("role", "")), 22, COLOR_ACCENT_DARK)
	role_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(role_label)
	var description := _make_label(str(definition.get("description", "")), 22, COLOR_MUTED)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(description)
	var summary := "Specialty: %s" % _resource_display_lower(
		str(definition.get("specialization", ""))
	)
	var production_text := _describe_rate_dict(definition.get("production", {}))
	if not production_text.is_empty():
		summary += " · Produces %s" % production_text
	var consumption_text := _describe_rate_dict(definition.get("consumption", {}))
	if not consumption_text.is_empty():
		summary += " · Needs %s" % consumption_text
	var summary_label := _make_label(summary, 22, COLOR_TEXT)
	summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(summary_label)
	var stock_label := _make_label("", 22, COLOR_TEXT)
	stock_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(stock_label)

	var send_buttons: Dictionary = {}
	var imports: Array = definition.get("imports", [])
	if not imports.is_empty():
		content.add_child(_make_label("Send:", 20, COLOR_MUTED))
		var send_row := HFlowContainer.new()
		send_row.add_theme_constant_override("h_separation", 8)
		send_row.add_theme_constant_override("v_separation", 8)
		content.add_child(send_row)
		for resource_id in imports:
			var button := _make_choice_button("Send 5 %s" % _resource_display_lower(str(resource_id)))
			button.custom_minimum_size = Vector2(0, TOUCH_MIN_HEIGHT)
			button.add_theme_font_size_override("font_size", _sp(18))
			button.pressed.connect(
				_on_send_to_community_pressed.bind(
					str(definition.get("id", "")),
					str(resource_id)
				)
			)
			send_row.add_child(button)
			send_buttons[str(resource_id)] = button
	var specialization := str(definition.get("specialization", ""))
	var request_button := _make_choice_button(
		"Request 5 %s" % _resource_display_lower(specialization)
	)
	request_button.custom_minimum_size = Vector2(0, TOUCH_MIN_HEIGHT)
	request_button.add_theme_font_size_override("font_size", _sp(18))
	request_button.pressed.connect(
		_on_request_from_community_pressed.bind(
			str(definition.get("id", "")),
			specialization
		)
	)
	content.add_child(request_button)
	_federation_community_ui[str(definition.get("id", ""))] = {
		"status_label": status_label,
		"stock_label": stock_label,
		"send_buttons": send_buttons,
		"request_button": request_button,
		"specialization": specialization,
	}
	return card


func _build_federation_project_card(project: Dictionary) -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override(
		"panel",
		_make_style(COLOR_PANEL, 20, 16, COLOR_BORDER, 1)
	)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 6)
	card.add_child(content)
	var title := _make_label(str(project.get("title", "")), 28, COLOR_TEXT)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(title)
	var status_label := _make_label("", 22, COLOR_MUTED)
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(status_label)
	var description := _make_label(str(project.get("description", "")), 22, COLOR_MUTED)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(description)
	var effects := _make_label(
		"Effects: %s" % str(project.get("effects_summary", "")),
		22,
		COLOR_ACCENT_DARK
	)
	effects.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(effects)
	var project_cost_label := _make_label(
		"Cost: %s" % _format_cost(project.get("cost", {})),
		22,
		COLOR_TEXT
	)
	project_cost_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(project_cost_label)
	var prerequisites: Array = project.get("prerequisites", [])
	if not prerequisites.is_empty():
		var names: Array[String] = []
		for prerequisite_id in prerequisites:
			var prerequisite: Dictionary = _session.data.federation.get_project(
				str(prerequisite_id)
			)
			names.append(str(prerequisite.get("title", prerequisite_id)))
		var prerequisite_label := _make_label(
			"Requires: %s" % ", ".join(names),
			20,
			COLOR_MUTED
		)
		prerequisite_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		content.add_child(prerequisite_label)
	var missing_label := _make_label("", 22, COLOR_WARNING)
	missing_label.custom_minimum_size = Vector2(0, _sp(26))
	missing_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(missing_label)
	var button := _make_choice_button("Complete project")
	button.pressed.connect(
		_on_federation_project_pressed.bind(str(project.get("id", "")))
	)
	content.add_child(button)
	_federation_project_ui[str(project.get("id", ""))] = {
		"status_label": status_label,
		"missing_label": missing_label,
		"button": button,
	}
	return card


func _resource_display_lower(resource_id: String) -> String:
	if _session.data.resources.has(resource_id):
		return str(_session.data.resources[resource_id].display_name).to_lower()
	return resource_id


func _describe_rate_dict(rates: Dictionary) -> String:
	var parts: Array[String] = []
	for resource_id in _session.data.resource_ids:
		if not rates.has(resource_id):
			continue
		var amount := float(rates[resource_id]) * 60.0
		if amount <= 0.0:
			continue
		parts.append("%s %s/min" % [
			_format_number(amount),
			_resource_display_lower(resource_id),
		])
	return ", ".join(parts)


func _refresh_federation_ui() -> void:
	if _session == null or _federation_view == null:
		return
	if _session.data.federation == null:
		return
	var report := _session.get_federation_report()
	for community in report.get("communities", []):
		var community_id := str(community.get("id", ""))
		var ui: Dictionary = _federation_community_ui.get(community_id, {})
		if ui.is_empty():
			continue
		var status_label: Label = ui.status_label
		var stock_label: Label = ui.stock_label
		if bool(community.get("producing", false)):
			status_label.text = "Producing"
			status_label.add_theme_color_override("font_color", COLOR_ACCENT)
		else:
			status_label.text = "Paused (needs inputs)"
			status_label.add_theme_color_override("font_color", COLOR_WARNING)
		var stock_parts: Array[String] = []
		for stock in community.get("stock_list", []):
			stock_parts.append("%s %s" % [
				_format_stock(float(stock.get("amount", 0.0))),
				str(stock.get("display_name", "")).to_lower(),
			])
		stock_label.text = "Stocks: %s" % (
			", ".join(stock_parts) if not stock_parts.is_empty() else "empty"
		)
		var stocks: Dictionary = community.get("stocks", {})
		var cap := float(community.get("storage_capacity", 100.0))
		var send_buttons: Dictionary = ui.send_buttons
		for resource_id in send_buttons:
			var send_button: Button = send_buttons[resource_id]
			var home_stock := _session.state.get_stock(str(resource_id))
			var partner_stock := float(stocks.get(resource_id, 0.0))
			send_button.disabled = home_stock < 5.0 or partner_stock + 5.0 > cap + 0.0001
		var request_button: Button = ui.request_button
		var specialization := str(ui.get("specialization", ""))
		var partner_specialty := float(stocks.get(specialization, 0.0))
		var home_stock := _session.state.get_stock(specialization)
		var home_cap := _session.get_storage_capacity(specialization)
		request_button.disabled = partner_specialty < 5.0 \
			or home_stock + 5.0 > home_cap + 0.0001

	for project in report.get("projects", []):
		var project_id := str(project.get("id", ""))
		var ui: Dictionary = _federation_project_ui.get(project_id, {})
		if ui.is_empty():
			continue
		var status_label: Label = ui.status_label
		var missing_label: Label = ui.missing_label
		var button: Button = ui.button
		var project_status := str(project.get("status", "available"))
		if project_status == "completed":
			status_label.text = "Completed"
			status_label.add_theme_color_override("font_color", COLOR_ACCENT)
			missing_label.text = ""
			button.text = "Completed"
			button.disabled = true
		elif project_status == "locked":
			var names: Array[String] = []
			for prerequisite_id in project.get("missing_prerequisites", []):
				var prerequisite: Dictionary = _session.data.federation.get_project(
					str(prerequisite_id)
				)
				names.append(str(prerequisite.get("title", prerequisite_id)).to_lower())
			status_label.text = "Locked: requires %s" % ", ".join(names)
			status_label.add_theme_color_override("font_color", COLOR_MUTED)
			missing_label.text = ""
			button.text = "Locked"
			button.disabled = true
		else:
			status_label.text = "Available"
			status_label.add_theme_color_override("font_color", COLOR_ACCENT_DARK)
			var missing := _session.get_missing_for_cost(project.get("cost", {}))
			if missing.is_empty():
				missing_label.text = ""
				button.text = "Complete project"
				button.disabled = false
			else:
				missing_label.text = "Missing: %s" % _format_missing(missing)
				button.text = "Need resources"
				button.disabled = true


func _build_world_view() -> Control:
	var root := Control.new()
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.clip_contents = true

	_world = SettlementWorld.new()
	_world.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(_world)
	_world.set_session(_session)
	_world.tile_tapped.connect(_on_world_tile_tapped)

	var overlay := MarginContainer.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_theme_constant_override("margin_left", 8)
	overlay.add_theme_constant_override("margin_top", 8)
	overlay.add_theme_constant_override("margin_right", 8)
	overlay.add_theme_constant_override("margin_bottom", 8)
	root.add_child(overlay)

	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 8)
	overlay.add_child(column)

	_world_top_area = GridContainer.new()
	_world_top_area.columns = 1
	_world_top_area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_world_top_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world_top_area.add_theme_constant_override("h_separation", 8)
	_world_top_area.add_theme_constant_override("v_separation", 8)
	column.add_child(_world_top_area)

	_world_hud_panel = _build_resource_hud()
	_world_hud_panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_world_top_area.add_child(_world_hud_panel)

	_world_side_row = HBoxContainer.new()
	_world_side_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world_side_row.add_theme_constant_override("separation", 8)
	_world_top_area.add_child(_world_side_row)
	var side_row := _world_side_row

	_world_goal_panel = _build_goal_panel()
	_world_goal_panel.custom_minimum_size = Vector2(GOAL_PANEL_WIDTH, 0)
	_world_goal_panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	side_row.add_child(_world_goal_panel)

	var side_spacer := Control.new()
	side_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side_row.add_child(side_spacer)

	_world_cycle_box = VBoxContainer.new()
	_world_cycle_box.size_flags_horizontal = Control.SIZE_SHRINK_END
	_world_cycle_box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_world_cycle_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world_cycle_box.add_theme_constant_override("separation", 6)
	side_row.add_child(_world_cycle_box)
	var cycle_box := _world_cycle_box
	_world_cycle_prev_button = _make_compact_button("Prev")
	_world_cycle_prev_button.custom_minimum_size = Vector2(120, TOUCH_MIN_HEIGHT)
	_world_cycle_prev_button.tooltip_text = "Previous building"
	_world_cycle_prev_button.pressed.connect(_on_world_cycle_prev)
	cycle_box.add_child(_world_cycle_prev_button)
	_world_cycle_label = _make_label("0 / 0", 14, COLOR_TEXT, true)
	_world_cycle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_world_cycle_label.custom_minimum_size = Vector2(120, 0)
	cycle_box.add_child(_world_cycle_label)
	_world_cycle_next_button = _make_compact_button("Next")
	_world_cycle_next_button.custom_minimum_size = Vector2(120, TOUCH_MIN_HEIGHT)
	_world_cycle_next_button.tooltip_text = "Next building"
	_world_cycle_next_button.pressed.connect(_on_world_cycle_next)
	cycle_box.add_child(_world_cycle_next_button)

	_world_middle_spacer = Control.new()
	_world_middle_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_world_middle_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_world_middle_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_world_middle_spacer)

	_world_construction_screen = _build_world_construction_screen()
	column.add_child(_world_construction_screen)

	_world_context_panel = _build_world_context_panel()
	column.add_child(_world_context_panel)

	_world_placement_hint = _make_label("", 16, COLOR_ACCENT_DARK, true)
	_world_placement_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_world_placement_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_world_placement_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add_text_outline(_world_placement_hint, 8, Color(1.0, 0.98, 0.94, 0.95))
	_world_placement_hint.visible = false
	column.add_child(_world_placement_hint)

	_world_bottom_bar = _build_world_bottom_bar()
	column.add_child(_world_bottom_bar)
	return root


func _make_hud_text(text: String, font_size: int, color: Color) -> Label:
	var label := _make_label(text, font_size, color, true)
	_add_text_outline(label, 7, Color(0.10, 0.08, 0.04, 0.95))
	return label


func _make_progress_style(background: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.corner_radius_top_left = 6
	style.corner_radius_top_right = 6
	style.corner_radius_bottom_left = 6
	style.corner_radius_bottom_right = 6
	style.content_margin_left = 0.0
	style.content_margin_right = 0.0
	style.content_margin_top = 0.0
	style.content_margin_bottom = 0.0
	return style


func _make_hud_chip(icon_path: String) -> Dictionary:
	var root := VBoxContainer.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 2)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top)
	var icon := TextureRect.new()
	if ResourceLoader.exists(icon_path):
		icon.texture = load(icon_path)
	icon.custom_minimum_size = Vector2(40, 40)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(icon)
	var value := _make_hud_text("0", 18, COLOR_WHITE)
	value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	value.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(value)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.min_value = 0.0
	bar.max_value = 1.0
	bar.step = 0.0
	bar.custom_minimum_size = Vector2(0, 12)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill_style := _make_progress_style(COLOR_ACCENT)
	bar.add_theme_stylebox_override("background", _make_progress_style(Color(0.10, 0.13, 0.09, 0.62)))
	bar.add_theme_stylebox_override("fill", fill_style)
	root.add_child(bar)
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 6)
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bottom)
	var max_label := _make_hud_text("", 12, Color(1.0, 0.96, 0.84))
	max_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(max_label)
	var rate_label := _make_hud_text("", 11, COLOR_WHITE)
	rate_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	bottom.add_child(rate_label)
	return {
		"root": root,
		"value": value,
		"bar": bar,
		"max_label": max_label,
		"rate_label": rate_label,
		"fill_style": fill_style,
	}


func _build_resource_hud() -> VBoxContainer:
	var root := VBoxContainer.new()
	root.custom_minimum_size = Vector2(WORLD_HUD_WIDTH, 0)
	root.add_theme_constant_override("separation", 6)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var resources_grid := GridContainer.new()
	resources_grid.columns = 4
	resources_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	resources_grid.add_theme_constant_override("h_separation", 12)
	resources_grid.add_theme_constant_override("v_separation", 8)
	resources_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(resources_grid)
	var people_chip := _make_hud_chip(str(RESOURCE_ICON_PATHS["people"]))
	resources_grid.add_child(people_chip["root"])
	_hud_people_value_label = people_chip["value"]
	_hud_people_bar = people_chip["bar"]
	_hud_people_fill_style = people_chip["fill_style"]
	_hud_people_max_label = people_chip["max_label"]
	var people_rate_label: Label = people_chip["rate_label"]
	people_rate_label.visible = false
	for resource_id in _session.data.resource_ids:
		var icon_path := str(RESOURCE_ICON_PATHS.get(resource_id, ""))
		var chip := _make_hud_chip(icon_path)
		resources_grid.add_child(chip["root"])
		_hud_stock_labels[resource_id] = chip["value"]
		_hud_rate_labels[resource_id] = chip["rate_label"]
		_hud_bars[resource_id] = chip["bar"]
		_hud_fill_styles[resource_id] = chip["fill_style"]
		_hud_max_labels[resource_id] = chip["max_label"]
	_world_stats_label = _make_hud_text("", 17, COLOR_WHITE)
	_world_stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_world_stats_label)
	return root


func _build_world_bottom_bar() -> HBoxContainer:
	var bar := HBoxContainer.new()
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(spacer)
	_world_build_button = _make_hammer_button()
	bar.add_child(_world_build_button)
	return bar


func _make_hammer_button() -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(156, 156)
	button.size_flags_horizontal = Control.SIZE_SHRINK_END
	button.size_flags_vertical = Control.SIZE_SHRINK_END
	button.tooltip_text = "Build buildings"
	button.add_theme_stylebox_override("normal", _make_button_style(COLOR_ACCENT, 12.0, 10.0, 28))
	button.add_theme_stylebox_override("hover", _make_button_style(COLOR_ACCENT_DARK, 12.0, 10.0, 28))
	button.add_theme_stylebox_override("pressed", _make_button_style(COLOR_ACCENT_DARK, 12.0, 10.0, 28))
	button.add_theme_stylebox_override("focus", _make_button_style(COLOR_ACCENT, 12.0, 10.0, 28))
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	button.add_child(margin)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 2)
	margin.add_child(box)
	if ResourceLoader.exists("res://assets/ui/hammer.svg"):
		var icon := TextureRect.new()
		icon.texture = load("res://assets/ui/hammer.svg")
		icon.custom_minimum_size = Vector2(88, 88)
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(icon)
	var label := _make_label("Build", 15, COLOR_WHITE, true)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(label)
	button.pressed.connect(_on_world_open_construction_pressed)
	return button


func _build_world_construction_screen() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override(
		"panel",
		_make_style(COLOR_PANEL, 20, 14, COLOR_BORDER, 2)
	)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.visible = false
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 10)
	panel.add_child(content)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	content.add_child(header)
	var title := _make_label("Construction", 26, COLOR_TEXT, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	_world_construction_close_button = _make_tab_button("Close")
	_world_construction_close_button.custom_minimum_size = Vector2(160, TOUCH_MIN_HEIGHT)
	_world_construction_close_button.add_theme_font_size_override("font_size", _sp(15))
	_world_construction_close_button.pressed.connect(_on_world_construction_close)
	header.add_child(_world_construction_close_button)
	var body := HBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	content.add_child(body)
	var categories_scroll := TouchScrollContainerScript.new()
	categories_scroll.custom_minimum_size = Vector2(250, 0)
	categories_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	categories_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(categories_scroll)
	var categories_box := VBoxContainer.new()
	categories_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	categories_box.add_theme_constant_override("separation", 8)
	categories_scroll.add_child(categories_box)
	for category in WORLD_BUILD_CATEGORIES:
		var category_id := str(category.get("id", ""))
		var tab := _make_tab_button(str(category.get("label", category_id)))
		tab.custom_minimum_size = Vector2(0, TOUCH_MIN_HEIGHT)
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.pressed.connect(_on_world_category_pressed.bind(category_id))
		categories_box.add_child(tab)
		_world_category_buttons[category_id] = tab
	var cards_scroll := TouchScrollContainerScript.new()
	cards_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cards_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cards_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	cards_scroll.follow_focus = true
	body.add_child(cards_scroll)
	_world_build_scroll = cards_scroll
	_world_build_buttons_container = GridContainer.new()
	_world_build_buttons_container.columns = 2
	_world_build_buttons_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_world_build_buttons_container.add_theme_constant_override("h_separation", 12)
	_world_build_buttons_container.add_theme_constant_override("v_separation", 12)
	cards_scroll.add_child(_world_build_buttons_container)
	_populate_world_build_buttons()
	return panel


func _get_grayscale_shader() -> Shader:
	if _building_icon_shader == null:
		_building_icon_shader = load("res://assets/shaders/grayscale.gdshader") as Shader
	return _building_icon_shader


func _load_building_icon(building_id: String) -> Texture2D:
	var path := "res://assets/world/buildings/%s.png" % building_id
	if not ResourceLoader.exists(path):
		return null
	var resource: Resource = load(path)
	if resource is Texture2D:
		return resource
	return null


func _load_upgrade_badge_icon() -> Texture2D:
	if _upgrade_badge_texture == null \
			and ResourceLoader.exists("res://assets/ui/upgrade_arrow.svg"):
		var resource: Resource = load("res://assets/ui/upgrade_arrow.svg")
		if resource is Texture2D:
			_upgrade_badge_texture = resource
	return _upgrade_badge_texture


func _world_build_card_style(unavailable: bool) -> StyleBoxFlat:
	if unavailable:
		return _make_outlined_button_style(COLOR_DISABLED_BG, 0.0, 0.0, COLOR_BORDER, 2)
	return _make_outlined_button_style(COLOR_PANEL, 0.0, 0.0, COLOR_ACCENT, 3)


func _populate_world_build_buttons() -> void:
	if _world_build_buttons_container == null or _session == null:
		return
	for child in _world_build_buttons_container.get_children():
		_world_build_buttons_container.remove_child(child)
		child.free()
	_world_build_buttons.clear()
	_world_build_card_labels.clear()
	var building_ids: Array = []
	for category in WORLD_BUILD_CATEGORIES:
		if str(category.get("id", "")) == _world_build_category:
			building_ids = category.get("buildings", [])
			break
	for building_id_value in building_ids:
		var building_id := str(building_id_value)
		if not _session.data.buildings.has(building_id):
			continue
		var panel := PanelContainer.new()
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		panel.clip_contents = true
		panel.add_theme_stylebox_override("panel", _world_build_card_style(false))
		var card_margin := MarginContainer.new()
		card_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card_margin.add_theme_constant_override("margin_left", 12)
		card_margin.add_theme_constant_override("margin_right", 12)
		card_margin.add_theme_constant_override("margin_top", 10)
		card_margin.add_theme_constant_override("margin_bottom", 10)
		panel.add_child(card_margin)
		var card_box := VBoxContainer.new()
		card_box.alignment = BoxContainer.ALIGNMENT_BEGIN
		card_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card_box.add_theme_constant_override("separation", 4)
		card_margin.add_child(card_box)
		var icon_wrap := Control.new()
		icon_wrap.custom_minimum_size = Vector2(0, 130)
		icon_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		icon_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card_box.add_child(icon_wrap)
		var icon := TextureRect.new()
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		icon.texture = _load_building_icon(building_id)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var shader := _get_grayscale_shader()
		var icon_material: ShaderMaterial = null
		if shader != null:
			icon_material = ShaderMaterial.new()
			icon_material.shader = shader
			icon_material.set_shader_parameter("amount", 0.0)
			icon.material = icon_material
		icon_wrap.add_child(icon)
		var upgrade_badge := TextureRect.new()
		upgrade_badge.texture = _load_upgrade_badge_icon()
		upgrade_badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		upgrade_badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		upgrade_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		upgrade_badge.anchor_left = 1.0
		upgrade_badge.anchor_right = 1.0
		upgrade_badge.anchor_top = 0.0
		upgrade_badge.anchor_bottom = 0.0
		upgrade_badge.offset_left = -46.0
		upgrade_badge.offset_right = -2.0
		upgrade_badge.offset_top = 0.0
		upgrade_badge.offset_bottom = 44.0
		upgrade_badge.visible = false
		icon_wrap.add_child(upgrade_badge)
		var name_label := _make_label("", 16, COLOR_ACCENT_DARK, true)
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		card_box.add_child(name_label)
		var detail_label := _make_label("", 13, COLOR_TEXT)
		detail_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		card_box.add_child(detail_label)
		var button := Button.new()
		button.focus_mode = Control.FOCUS_ALL
		button.custom_minimum_size = Vector2(0, 140)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.size_flags_vertical = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", _sp(16))
		var empty_style := StyleBoxEmpty.new()
		for state in ["normal", "hover", "pressed", "focus", "disabled"]:
			button.add_theme_stylebox_override(state, empty_style)
		button.add_theme_stylebox_override("focus", _make_outlined_button_style(
			Color(0.0, 0.0, 0.0, 0.0), 0.0, 0.0, COLOR_FOCUS, 4))
		button.pressed.connect(_on_world_build_button_pressed.bind(building_id))
		panel.add_child(button)
		_world_build_buttons_container.add_child(panel)
		_world_build_buttons[building_id] = button
		_world_build_card_labels[building_id] = {
			"panel": panel,
			"name": name_label,
			"detail": detail_label,
			"icon": icon,
			"icon_material": icon_material,
			"upgrade_badge": upgrade_badge,
		}


func _format_world_cost(cost: Dictionary) -> String:
	var parts: Array[String] = []
	for resource_id in _session.data.resource_ids:
		if not cost.has(resource_id):
			continue
		var short_name := str(WORLD_RESOURCE_NAMES.get(
			resource_id,
			resource_id
		)).to_lower()
		parts.append("%d %s" % [
			int(round(float(cost[resource_id]))),
			short_name,
		])
	return ", ".join(parts)


func _build_world_context_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override(
		"panel",
		_make_style(COLOR_PANEL, 16, 12, COLOR_ACCENT_DARK, 3)
	)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.visible = false
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	panel.add_child(content)
	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 10)
	content.add_child(title_row)
	_world_context_title = _make_label("", 22, COLOR_TEXT, true)
	_world_context_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_world_context_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_world_context_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_row.add_child(_world_context_title)
	_world_context_close_button = _make_tab_button("Close")
	_world_context_close_button.custom_minimum_size = Vector2(140, TOUCH_MIN_HEIGHT)
	_world_context_close_button.add_theme_font_size_override("font_size", _sp(15))
	_world_context_close_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_world_context_close_button.pressed.connect(_on_world_context_close)
	title_row.add_child(_world_context_close_button)
	_world_context_body = _make_label("", 17, COLOR_MUTED)
	_world_context_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(_world_context_body)
	var buttons_row := HBoxContainer.new()
	buttons_row.add_theme_constant_override("separation", 8)
	content.add_child(buttons_row)
	_world_context_minus_button = _make_choice_button("-")
	_world_context_minus_button.custom_minimum_size = Vector2(108, 112)
	_world_context_minus_button.add_theme_font_size_override("font_size", _sp(24))
	_world_context_minus_button.pressed.connect(_on_world_worker_minus)
	buttons_row.add_child(_world_context_minus_button)
	_world_context_plus_button = _make_choice_button("+")
	_world_context_plus_button.custom_minimum_size = Vector2(108, 112)
	_world_context_plus_button.add_theme_font_size_override("font_size", _sp(24))
	_world_context_plus_button.pressed.connect(_on_world_worker_plus)
	buttons_row.add_child(_world_context_plus_button)
	_world_context_collect_button = _make_choice_button("Harvest")
	_world_context_collect_button.custom_minimum_size = Vector2(220, 112)
	_world_context_collect_button.add_theme_font_size_override("font_size", _sp(18))
	_world_context_collect_button.pressed.connect(_on_world_context_collect)
	buttons_row.add_child(_world_context_collect_button)
	_world_context_primary_button = _make_choice_button("Upgrade")
	_world_context_primary_button.custom_minimum_size = Vector2(280, 112)
	_world_context_primary_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_world_context_primary_button.add_theme_font_size_override("font_size", _sp(18))
	_world_context_primary_button.pressed.connect(_on_world_context_primary)
	buttons_row.add_child(_world_context_primary_button)
	return panel


func _build_scrollable_community_content() -> ScrollContainer:
	var scroll := TouchScrollContainerScript.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 14)
	scroll.add_child(content)
	content.add_child(_make_label("Community", 38, COLOR_TEXT))
	var community_subtitle := _make_label(
		"People, wellbeing, services, ecology and detailed stocks.",
		22,
		COLOR_MUTED
	)
	community_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(community_subtitle)
	var actions_row := HFlowContainer.new()
	actions_row.add_theme_constant_override("h_separation", 8)
	actions_row.add_theme_constant_override("v_separation", 8)
	content.add_child(actions_row)
	_meal_button = _make_choice_button("Share meal (5 food)")
	_meal_button.add_theme_font_size_override("font_size", _sp(20))
	_meal_button.pressed.connect(_on_share_meal_pressed)
	actions_row.add_child(_meal_button)
	_auto_assign_button = _make_choice_button("Assign idle workers")
	_auto_assign_button.add_theme_font_size_override("font_size", _sp(20))
	_auto_assign_button.pressed.connect(_on_auto_assign_pressed)
	actions_row.add_child(_auto_assign_button)
	_tutorial_panel = _build_tutorial_panel()
	content.add_child(_tutorial_panel)
	content.add_child(_build_people_panel())
	content.add_child(_build_wellbeing_panel())
	content.add_child(_build_services_panel())
	content.add_child(_build_ecology_panel())
	content.add_child(_build_resources_panel())
	content.add_child(_make_label("Buildings", 30, COLOR_TEXT))
	var buildings_list := VBoxContainer.new()
	buildings_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buildings_list.add_theme_constant_override("separation", 16)
	content.add_child(buildings_list)
	for building_id in _session.data.building_ids:
		buildings_list.add_child(_build_building_card(building_id))
	return scroll


func _build_goal_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override(
		"panel",
		_make_style(COLOR_CARD, 16, 12, COLOR_ACCENT, 3)
	)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 6)
	panel.add_child(content)
	var heading := HBoxContainer.new()
	heading.add_theme_constant_override("separation", 8)
	content.add_child(heading)
	_goal_title_label = _make_label("", 22, COLOR_ACCENT_DARK, true)
	_goal_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_goal_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heading.add_child(_goal_title_label)
	_goal_progress_label = _make_label("", 14, COLOR_MUTED)
	_goal_progress_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	heading.add_child(_goal_progress_label)
	_goal_description_label = _make_label("", 17, COLOR_TEXT)
	_goal_description_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(_goal_description_label)
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 8)
	content.add_child(footer)
	_goal_reward_label = _make_label("", 14, COLOR_ACCENT_DARK, true)
	_goal_reward_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_goal_reward_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_goal_reward_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	footer.add_child(_goal_reward_label)
	_goal_claim_button = _make_choice_button("Claim reward")
	_goal_claim_button.custom_minimum_size = Vector2(220, 100)
	_goal_claim_button.add_theme_font_size_override("font_size", _sp(17))
	_goal_claim_button.pressed.connect(_on_claim_goal_pressed)
	footer.add_child(_goal_claim_button)
	return panel


func _refresh_goal_ui() -> void:
	if _goal_title_label == null or _session == null:
		return
	var active := _session.get_active_goal()
	if active.is_empty():
		_goal_title_label.text = "All goals complete!"
		_goal_description_label.text = "The guided start is done. Keep building a thriving cooperative community."
		_goal_reward_label.text = ""
		_goal_progress_label.text = ""
		_goal_claim_button.visible = false
		_active_goal_id = ""
		return
	if bool(active.get("all_complete", false)):
		_goal_title_label.text = "All goals complete!"
		_goal_description_label.text = "You have finished the guided goals. Keep growing your community, services, ecology and federation."
		_goal_reward_label.text = ""
		_goal_progress_label.text = "%d / %d" % [
			int(active.get("total", 0)),
			int(active.get("total", 0)),
		]
		_goal_claim_button.visible = false
		_active_goal_id = ""
		return
	_active_goal_id = str(active.get("id", ""))
	_goal_title_label.text = str(active.get("title", ""))
	_goal_description_label.text = str(active.get("description", ""))
	_goal_progress_label.text = "Goal %d / %d" % [
		int(active.get("index", 0)),
		int(active.get("total", 0)),
	]
	var reward: Dictionary = active.get("reward", {})
	_goal_reward_label.text = "Reward: %s" % _format_cost(reward)
	var complete := bool(active.get("complete", false))
	_goal_claim_button.visible = true
	_goal_claim_button.disabled = not complete
	_goal_claim_button.text = "Claim reward" if complete else "In progress"


func _on_claim_goal_pressed() -> void:
	if _session == null or _active_goal_id.is_empty():
		return
	_handle_action_result(_session.claim_goal(_active_goal_id))


func _refresh_hud_ui() -> void:
	if _session == null:
		return
	var population := _session.get_population()
	var housing := maxi(1, _session.get_housing_capacity())
	if _world_stats_label != null:
		var wellbeing := _session.get_wellbeing_report()
		_world_stats_label.text = "Wellbeing %d%% (%s) · Spirit: %d%%" % [
			int(wellbeing.get("score", 0)),
			str(wellbeing.get("level", "")),
			int(round(_session.state.community_spirit * 100.0)),
		]
	if _hud_people_value_label != null:
		_hud_people_value_label.text = "%d" % population
	if _hud_people_max_label != null:
		_hud_people_max_label.text = "max %d" % housing
	if _hud_people_bar != null:
		_hud_people_bar.max_value = float(housing)
		_hud_people_bar.value = float(clampi(population, 0, housing))
	if _hud_people_fill_style != null:
		_hud_people_fill_style.bg_color = COLOR_WARNING \
			if population >= housing else COLOR_ACCENT
	if _hud_people_value_label != null:
		_hud_people_value_label.add_theme_color_override(
			"font_color",
			Color(1.0, 0.78, 0.55) if population >= housing else COLOR_WHITE
		)
	var net_rates := _session.get_rates()
	for resource_id in _session.data.resource_ids:
		var stock := _session.state.get_stock(resource_id)
		var capacity := _session.get_storage_capacity(resource_id)
		var near_cap := stock >= capacity - 0.05
		var rate_per_minute := float(net_rates.get(resource_id, 0.0)) * 60.0
		if _hud_stock_labels.has(resource_id):
			var stock_label: Label = _hud_stock_labels[resource_id]
			stock_label.text = _format_stock(stock)
			stock_label.add_theme_color_override(
				"font_color",
				Color(1.0, 0.78, 0.55) if near_cap else COLOR_WHITE
			)
		if _hud_max_labels.has(resource_id):
			var max_label: Label = _hud_max_labels[resource_id]
			max_label.text = "max %s" % _format_stock(capacity)
		if _hud_bars.has(resource_id):
			var bar: ProgressBar = _hud_bars[resource_id]
			bar.max_value = maxf(1.0, capacity)
			bar.value = clampf(stock, 0.0, maxf(1.0, capacity))
		if _hud_fill_styles.has(resource_id):
			var fill_style: StyleBoxFlat = _hud_fill_styles[resource_id]
			fill_style.bg_color = COLOR_WARNING if near_cap \
				else WORLD_RESOURCE_COLORS.get(resource_id, COLOR_ACCENT)
		if _hud_rate_labels.has(resource_id):
			var rate_label: Label = _hud_rate_labels[resource_id]
			rate_label.text = _format_rate(rate_per_minute).replace("/min", "/m")
			if rate_per_minute > 0.05:
				rate_label.add_theme_color_override(
					"font_color", Color(0.78, 0.95, 0.66)
				)
			elif rate_per_minute < -0.05:
				rate_label.add_theme_color_override(
					"font_color", Color(1.0, 0.72, 0.52)
				)
			else:
				rate_label.add_theme_color_override(
					"font_color", Color(0.90, 0.87, 0.78)
				)


func _refresh_quick_actions_ui() -> void:
	if _session == null:
		return
	if _meal_button != null:
		_meal_button.disabled = _session.state.population <= 0 \
			or _session.state.get_stock("food") < 5.0 - 0.000001
	if _auto_assign_button != null:
		_auto_assign_button.disabled = _session.get_unassigned_workers() <= 0


func _build_grid_columns_for_width(width: float) -> int:
	if width <= 0.0:
		return 2
	return clampi(int(width / 400.0), 2, 5)


func _compute_top_area_layout(
	available_width: float,
	landscape: bool,
	cycle_width: float
) -> Dictionary:
	var goal_width := GOAL_PANEL_WIDTH
	var columns := 1
	if available_width > 0.0:
		var single_goal := clampf(
			available_width - cycle_width - 16.0,
			480.0,
			GOAL_PANEL_WIDTH
		)
		goal_width = single_goal
		if landscape:
			var two_col_goal := available_width - WORLD_HUD_WIDTH - 8.0 \
				- cycle_width - 16.0
			if two_col_goal >= TOP_AREA_GOAL_MIN_WIDTH:
				columns = 2
				goal_width = minf(GOAL_PANEL_WIDTH, two_col_goal)
	elif landscape:
		columns = 2
	return {"columns": columns, "goal_width": goal_width}


func _update_responsive_layout() -> void:
	var landscape := false
	if is_inside_tree() and get_window() != null:
		landscape = _is_landscape_window_size(Vector2(get_window().size))
	var available_width := 0.0
	if is_inside_tree() and get_viewport() != null:
		available_width = maxf(0.0, get_viewport().get_visible_rect().size.x - 56.0)
	elif _world != null and _world.size.x > 1.0:
		available_width = maxf(0.0, _world.size.x - 16.0)
	var cycle_width := 120.0
	if _world_cycle_box != null:
		cycle_width = maxf(120.0, _world_cycle_box.get_combined_minimum_size().x)
	var layout := _compute_top_area_layout(available_width, landscape, cycle_width)
	if _world_top_area != null:
		_world_top_area.columns = int(layout["columns"])
	if _world_goal_panel != null:
		_world_goal_panel.custom_minimum_size.x = float(layout["goal_width"])
	if _world_build_buttons_container != null:
		var width := _world.size.x if _world != null else 0.0
		_world_build_buttons_container.columns = _build_grid_columns_for_width(width)


func _refresh_world_ui() -> void:
	if _session == null or _world == null:
		return
	_session.ensure_world_layout()
	_update_responsive_layout()
	_world.set_selected_tile(_world_selected_tile)
	_world.set_placement_mode(_placement_building_id)
	_refresh_world_build_menu()
	_refresh_world_context()
	_refresh_world_cycle_buttons()
	var has_context := _world_context_panel != null and _world_context_panel.visible
	if _world_construction_screen != null:
		_world_construction_screen.visible = _world_construction_open
	if _world_construction_open:
		if _world_context_panel != null:
			_world_context_panel.visible = false
		if _world_goal_panel != null:
			_world_goal_panel.visible = false
		if _world_side_row != null:
			_world_side_row.visible = false
		if _world_middle_spacer != null:
			_world_middle_spacer.visible = false
		if _world_bottom_bar != null:
			_world_bottom_bar.visible = false
		if _world_placement_hint != null:
			_world_placement_hint.visible = false
		_world.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_world.queue_redraw()
		return
	_world.mouse_filter = Control.MOUSE_FILTER_STOP
	if _world_side_row != null:
		_world_side_row.visible = true
	if _world_middle_spacer != null:
		_world_middle_spacer.visible = true
	if _world_goal_panel != null:
		_world_goal_panel.visible = not has_context
	if _world_bottom_bar != null:
		_world_bottom_bar.visible = not has_context
	if not _placement_building_id.is_empty() \
			and _session.data.buildings.has(_placement_building_id):
		var placement_def: BuildingDefinition = _session.data.buildings[
			_placement_building_id
		]
		_world_placement_hint.visible = true
		_world_placement_hint.text = \
			"Tap a highlighted plot to place %s · open Build to change or cancel" \
			% placement_def.display_name
	else:
		_world_placement_hint.visible = false
	_world.queue_redraw()


func _get_placed_building_ids() -> Array[String]:
	var result: Array[String] = []
	if _session == null:
		return result
	_session.ensure_world_layout()
	for building_id in _session.data.building_ids:
		var tile := _session.get_building_tile(building_id)
		if tile.x >= 0:
			result.append(building_id)
	return result


func _refresh_world_cycle_buttons() -> void:
	if _world_cycle_prev_button == null or _session == null:
		return
	var building_ids := _get_placed_building_ids()
	var selected_id := ""
	if _world_selected_tile.x >= 0:
		selected_id = _session.get_building_at_tile(
			_world_selected_tile.x,
			_world_selected_tile.y
		)
	var index := -1
	if not selected_id.is_empty():
		index = building_ids.find(selected_id)
	if building_ids.is_empty():
		_world_cycle_label.text = "0 / 0"
	else:
		_world_cycle_label.text = "%d / %d" % [
			index + 1 if index >= 0 else 0,
			building_ids.size(),
		]
	var can_cycle := building_ids.size() > 1
	_world_cycle_prev_button.disabled = not can_cycle
	_world_cycle_next_button.disabled = not can_cycle


func _on_world_cycle_prev() -> void:
	_cycle_world_building(-1)


func _on_world_cycle_next() -> void:
	_cycle_world_building(1)


func _cycle_world_building(step: int) -> void:
	if _session == null or _world == null:
		return
	var building_ids := _get_placed_building_ids()
	if building_ids.is_empty():
		return
	var selected_id := ""
	if _world_selected_tile.x >= 0:
		selected_id = _session.get_building_at_tile(
			_world_selected_tile.x,
			_world_selected_tile.y
		)
	var index := -1
	if not selected_id.is_empty():
		index = building_ids.find(selected_id)
	var next_index := 0
	if index >= 0:
		next_index = (index + step + building_ids.size()) % building_ids.size()
	elif step < 0:
		next_index = building_ids.size() - 1
	var building_id := building_ids[next_index]
	var tile := _session.get_building_tile(building_id)
	if tile.x < 0:
		return
	_placement_building_id = ""
	_world_selected_tile = tile
	_world.set_placement_mode("")
	_world.set_selected_tile(tile)
	_world.pulse_building(building_id)
	_refresh_ui()
	_pending_cycle_focus_building = building_id
	_pending_cycle_focus_tile = tile
	call_deferred("_apply_pending_cycle_focus")


func _apply_pending_cycle_focus() -> void:
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if _session == null or _world == null:
		return
	if _pending_cycle_focus_building.is_empty():
		return
	if _world_selected_tile != _pending_cycle_focus_tile:
		return
	var building_id := _pending_cycle_focus_building
	var tile := _pending_cycle_focus_tile
	_pending_cycle_focus_building = ""
	_pending_cycle_focus_tile = Vector2i(-1, -1)
	_world.ensure_building_visible(building_id, tile, _world_visible_map_rect())


func _world_visible_map_rect() -> Rect2:
	if _world == null:
		return Rect2()
	var world_rect := _world.get_global_rect()
	var top := 12.0
	if _world_top_area != null:
		var top_rect := _world_top_area.get_global_rect()
		top = maxf(top, top_rect.end.y - world_rect.position.y + 8.0)
	elif _world_hud_panel != null:
		var hud_rect := _world_hud_panel.get_global_rect()
		top = maxf(top, hud_rect.end.y - world_rect.position.y + 8.0)
	var bottom := _world.size.y - 12.0
	if _world_context_panel != null and _world_context_panel.visible:
		var panel_height := maxf(
			_world_context_panel.size.y,
			_world_context_panel.get_combined_minimum_size().y
		)
		bottom = _world.size.y - 8.0 - panel_height - 8.0
	elif _world_bottom_bar != null and _world_bottom_bar.visible:
		var bar_height := maxf(
			_world_bottom_bar.size.y,
			_world_bottom_bar.get_combined_minimum_size().y
		)
		bottom = _world.size.y - 8.0 - bar_height - 8.0
	var left := 12.0
	var right := _world.size.x - 140.0
	if right - left < 80.0:
		right = left + 80.0
	if bottom - top < 80.0:
		bottom = top + 80.0
	return Rect2(left, top, right - left, bottom - top)


func _refresh_world_build_menu() -> void:
	if _session == null:
		return
	for category_id in _world_category_buttons:
		var tab: Button = _world_category_buttons[category_id]
		var active := str(category_id) == _world_build_category
		tab.disabled = active
		_style_tab_button(tab, active)
	for building_id in _world_build_buttons:
		var button: Button = _world_build_buttons[building_id]
		var definition: BuildingDefinition = _session.data.buildings[building_id]
		var short_name := str(WORLD_SHORT_NAMES.get(
			building_id,
			definition.display_name
		))
		var labels: Dictionary = _world_build_card_labels.get(building_id, {})
		var panel: PanelContainer = labels.get("panel")
		var name_label: Label = labels.get("name")
		var detail_label: Label = labels.get("detail")
		var icon: TextureRect = labels.get("icon")
		var icon_material: ShaderMaterial = labels.get("icon_material")
		var upgrade_badge: TextureRect = labels.get("upgrade_badge")
		if name_label == null or detail_label == null:
			continue
		var level := _session.get_level(building_id)
		var construction := _session.get_construction_info(building_id)
		var unlocked := _session.is_building_unlocked(building_id)
		var detail_text := ""
		var tooltip_text := definition.display_name
		name_label.text = short_name
		var unavailable := false
		if not unlocked and level <= 0:
			detail_text = "Locked\nNeeds %s" % _session.get_required_technology_name(
				building_id
			)
			unavailable = true
		elif not construction.is_empty():
			var remaining := int(ceilf(float(construction.get("remaining", 0.0))))
			detail_text = "Building\n%ds left" % remaining
			unavailable = true
		elif level > 0:
			detail_text = "Built\nLv %d" % level
			unavailable = true
		else:
			var cost := _session.get_next_cost(building_id)
			var missing := _session.get_missing_for_cost(cost)
			if building_id == _placement_building_id:
				detail_text = "Selected\nTap a highlighted plot"
			else:
				detail_text = _format_world_cost(cost)
				if not missing.is_empty():
					detail_text += "\nNot enough resources"
			unavailable = not missing.is_empty()
			tooltip_text = "%s — %s" % [
				definition.display_name,
				_format_cost(cost),
			]
			if not missing.is_empty():
				tooltip_text += " Missing: %s" % _format_missing(missing)
		button.disabled = unavailable
		button.tooltip_text = tooltip_text
		if panel != null:
			panel.add_theme_stylebox_override("panel", _world_build_card_style(unavailable))
		detail_label.text = detail_text
		var label_color := COLOR_ACCENT_DARK if not unavailable else COLOR_DISABLED_TEXT
		var detail_color := COLOR_TEXT if not unavailable else COLOR_DISABLED_TEXT
		name_label.add_theme_color_override("font_color", label_color)
		detail_label.add_theme_color_override("font_color", detail_color)
		if icon_material != null:
			icon_material.set_shader_parameter("amount", 1.0 if unavailable else 0.0)
		if icon != null:
			icon.modulate = Color(1.0, 1.0, 1.0, 0.72) if unavailable else COLOR_WHITE
		var upgradable := _session.is_building_upgradable(building_id)
		if upgrade_badge != null:
			upgrade_badge.visible = upgradable
		if level > 0 and construction.is_empty():
			tooltip_text = "%s — Level %d (upgradable)" % [
				definition.display_name,
				level,
			]
			button.tooltip_text = tooltip_text


func _refresh_world_context() -> void:
	if _world_context_panel == null or _session == null:
		return
	if _world_selected_tile.x < 0 \
			or not _session.is_tile_in_bounds(
				_world_selected_tile.x,
				_world_selected_tile.y
			):
		_world_context_panel.visible = false
		return
	var tile_x := _world_selected_tile.x
	var tile_y := _world_selected_tile.y
	var building_id := _session.get_building_at_tile(tile_x, tile_y)
	if building_id.is_empty():
		if _session.is_tile_unlocked(tile_x, tile_y):
			_world_context_panel.visible = false
			return
		_world_context_panel.visible = true
		_world_context_action = "unlock"
		_world_context_title.text = "Wild land · locked"
		var unlock_cost := _session.get_unlock_cost()
		var unlock_missing := _session.get_missing_for_cost(unlock_cost)
		var unlock_body := "Unlock this plot to expand the settlement. Cost: %s." \
			% _format_cost(unlock_cost)
		if not unlock_missing.is_empty():
			unlock_body += " Missing: %s." % _format_missing(unlock_missing)
		_world_context_body.text = unlock_body
		_world_context_primary_button.visible = true
		_world_context_primary_button.text = "Unlock" if unlock_missing.is_empty() \
			else "Need resources"
		_world_context_primary_button.disabled = not unlock_missing.is_empty()
		_world_context_collect_button.visible = false
		_world_context_minus_button.visible = false
		_world_context_plus_button.visible = false
		return
	var definition: BuildingDefinition = _session.data.buildings[building_id]
	var level := _session.get_level(building_id)
	var construction := _session.get_construction_info(building_id)
	var collection := _session.get_collection_info(building_id)
	var capacity := _session.get_worker_capacity(building_id)
	var assigned := _session.get_assigned(building_id)
	var title := definition.display_name
	if not construction.is_empty():
		if level <= 0:
			title += " · under construction"
		else:
			title += " · upgrading to Lv %d" % int(
				construction.get("target_level", level + 1)
			)
	elif level > 0:
		title += " · Lv %d" % level
	_world_context_title.text = title
	var parts: Array[String] = []
	if not construction.is_empty():
		var remaining := int(ceilf(float(construction.get("remaining", 0.0))))
		if level <= 0:
			parts.append("Construction: %ds left." % remaining)
		else:
			parts.append("Upgrade: %ds left (current level keeps producing)." % remaining)
	else:
		var status := _session.get_building_status(building_id)
		var status_state := str(status.get("state", ""))
		if status_state == "stopped":
			parts.append("Status: Stopped — %s" % \
				" ".join(status.get("reasons", [])))
		elif status_state == "reduced":
			parts.append("Status: Reduced — %s" % \
				" ".join(status.get("reasons", [])))
		elif status_state == "producing":
			parts.append("Status: Producing.")
		var effect_text := _describe_effect(definition)
		if not effect_text.is_empty():
			parts.append(effect_text + ".")
		if bool(collection.get("eligible", false)) and level > 0:
			var ready := int(collection.get("ready", 0))
			if ready > 0:
				parts.append("Harvest ready x%d." % ready)
			elif bool(collection.get("paused", false)):
				parts.append("Harvest paused: %s." % str(
					collection.get("paused_reason", "")
				))
			else:
				parts.append("Next harvest in %ds." % int(ceilf(
					float(collection.get("seconds_remaining", 0.0))
				)))
		if capacity > 0 and level > 0:
			parts.append("Workers: %d / %d." % [assigned, capacity])
		if level > 0:
			var upgrade_cost := _session.get_next_cost(building_id)
			var upgrade_missing := _session.get_missing_for_cost(upgrade_cost)
			var upgrade_line := "Upgrade to Lv %d: %s." % [
				level + 1,
				_format_cost(upgrade_cost),
			]
			if not upgrade_missing.is_empty():
				upgrade_line += " Missing: %s." % _format_missing(upgrade_missing)
			parts.append(upgrade_line)
	_world_context_body.text = " ".join(parts)
	_world_context_panel.visible = true
	var ready_count := int(collection.get("ready", 0))
	_world_context_collect_button.visible = level > 0 \
		and bool(collection.get("eligible", false)) and ready_count > 0
	_world_context_collect_button.text = "Harvest x%d" % ready_count
	_world_context_collect_button.disabled = ready_count <= 0
	var has_workers := capacity > 0 and level > 0
	_world_context_minus_button.visible = has_workers
	_world_context_plus_button.visible = has_workers
	if has_workers:
		_world_context_minus_button.disabled = assigned <= 0
		_world_context_plus_button.disabled = assigned >= capacity \
			or _session.get_unassigned_workers() <= 0
	if not construction.is_empty():
		_world_context_action = "none"
		_world_context_primary_button.visible = true
		_world_context_primary_button.text = "Constructing..." if level <= 0 \
			else "Upgrading..."
		_world_context_primary_button.disabled = true
	elif level > 0:
		var missing := _session.get_missing_for_cost(_session.get_next_cost(building_id))
		_world_context_action = "upgrade"
		_world_context_primary_button.visible = true
		_world_context_primary_button.text = "Upgrade to Lv %d" % (level + 1)
		_world_context_primary_button.disabled = not missing.is_empty()
	else:
		_world_context_action = "none"
		_world_context_primary_button.visible = false


func _on_world_open_construction_pressed() -> void:
	if _session == null:
		return
	_world_selected_tile = Vector2i(-1, -1)
	if _world != null:
		_world.set_selected_tile(_world_selected_tile)
	_world_construction_open = true
	_refresh_world_ui()


func _on_world_construction_close() -> void:
	_world_construction_open = false
	_refresh_world_ui()


func _on_world_category_pressed(category_id: String) -> void:
	if category_id == _world_build_category:
		return
	_world_build_category = category_id
	_placement_building_id = ""
	if _world != null:
		_world.set_placement_mode("")
	_populate_world_build_buttons()
	_refresh_world_ui()


func _on_world_build_button_pressed(building_id: String) -> void:
	if _session == null or _world == null:
		return
	if _placement_building_id == building_id:
		_placement_building_id = ""
	else:
		if _session.get_level(building_id) > 0 \
				or _session.has_construction(building_id):
			return
		if not _session.is_building_unlocked(building_id):
			return
		if not _session.get_missing_for_cost(
			_session.get_next_cost(building_id)
		).is_empty():
			return
		_placement_building_id = building_id
		_world_selected_tile = Vector2i(-1, -1)
		_world.set_selected_tile(_world_selected_tile)
	_world_construction_open = false
	_refresh_world_ui()


func _on_world_tile_tapped(tile: Vector2i) -> void:
	if _session == null or _world == null:
		return
	var building_id := _session.get_building_at_tile(tile.x, tile.y)
	if not _placement_building_id.is_empty():
		if building_id.is_empty() and _session.is_tile_unlocked(tile.x, tile.y):
			var placed_id := _placement_building_id
			var result := _session.start_build_at(placed_id, tile.x, tile.y)
			if bool(result.get("ok", false)):
				_placement_building_id = ""
				_world_selected_tile = tile
				_world.set_selected_tile(tile)
				_world.set_placement_mode("")
				_world.pulse_building(placed_id)
			_handle_action_result(result)
			return
		_placement_building_id = ""
		_world.set_placement_mode("")
	if building_id.is_empty():
		if _session.is_tile_in_bounds(tile.x, tile.y) \
				and not _session.is_tile_unlocked(tile.x, tile.y):
			_world_selected_tile = tile
			_world.set_selected_tile(tile)
		else:
			_world_selected_tile = Vector2i(-1, -1)
			_world.set_selected_tile(Vector2i(-1, -1))
		_refresh_ui()
		return
	_world_selected_tile = tile
	_world.set_selected_tile(tile)
	if _session.get_collection_ready(building_id) > 0:
		_collect_world_building(building_id)
	else:
		_refresh_ui()


func _collect_world_building(building_id: String) -> void:
	if _session == null:
		return
	var result := _session.collect_building(building_id)
	if bool(result.get("ok", false)) and _world != null:
		var collected: Dictionary = result.get("collected", {})
		var parts: Array[String] = []
		for resource_id in collected:
			var resource: ResourceDefinition = _session.data.resources.get(resource_id)
			var display_name := str(resource_id)
			if resource != null:
				display_name = resource.display_name.to_lower()
			parts.append("+%s %s" % [
				_format_stock(float(collected[resource_id])),
				display_name,
			])
		if not parts.is_empty():
			_world.spawn_floating_text(building_id, " ".join(parts), COLOR_ACCENT)
		_world.pulse_building(building_id)
	_handle_action_result(result)


func _on_world_context_primary() -> void:
	if _session == null:
		return
	var tile_x := _world_selected_tile.x
	var tile_y := _world_selected_tile.y
	if _world_context_action == "unlock":
		var result := _session.unlock_tile(tile_x, tile_y)
		if bool(result.get("ok", false)) and _world != null:
			_world.spawn_tile_floating_text(_world_selected_tile, "Unlocked!", COLOR_ACCENT)
		_handle_action_result(result)
	elif _world_context_action == "upgrade":
		var building_id := _session.get_building_at_tile(tile_x, tile_y)
		if building_id.is_empty():
			return
		var result := _session.start_upgrade(building_id)
		if bool(result.get("ok", false)) and _world != null:
			_world.pulse_building(building_id)
		_handle_action_result(result)


func _on_world_context_collect() -> void:
	if _session == null:
		return
	var building_id := _session.get_building_at_tile(
		_world_selected_tile.x,
		_world_selected_tile.y
	)
	if building_id.is_empty():
		return
	_collect_world_building(building_id)


func _on_world_worker_minus() -> void:
	if _session == null:
		return
	var building_id := _session.get_building_at_tile(
		_world_selected_tile.x,
		_world_selected_tile.y
	)
	if building_id.is_empty():
		return
	_handle_action_result(_session.unassign_worker(building_id))


func _on_world_worker_plus() -> void:
	if _session == null:
		return
	var building_id := _session.get_building_at_tile(
		_world_selected_tile.x,
		_world_selected_tile.y
	)
	if building_id.is_empty():
		return
	_handle_action_result(_session.assign_worker(building_id))


func _on_world_context_close() -> void:
	_world_selected_tile = Vector2i(-1, -1)
	if _world != null:
		_world.set_selected_tile(_world_selected_tile)
	_refresh_ui()


func _on_share_meal_pressed() -> void:
	if _session == null:
		return
	_handle_action_result(_session.share_meal())


func _on_auto_assign_pressed() -> void:
	if _session == null:
		return
	_handle_action_result(_session.assign_idle_workers())


func _build_tutorial_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override(
		"panel",
		_make_style(COLOR_CARD, 20, 14, COLOR_ACCENT, 1)
	)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 4)
	panel.add_child(content)
	_tutorial_title_label = _make_label("Getting started", 26, COLOR_ACCENT_DARK)
	content.add_child(_tutorial_title_label)
	var step_texts := [
		"Build Forestry or Quarry",
		"Build a Workshop",
		"Build a Learning centre and research a technology",
		"Build an Assembly hall",
		"Complete the Federation council project",
	]
	for step_text in step_texts:
		var label := _make_label("[ ] %s" % step_text, 22, COLOR_TEXT)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		content.add_child(label)
		_tutorial_step_labels.append(label)
	return panel


func _refresh_tutorial_ui() -> void:
	if _tutorial_panel == null or _session == null:
		return
	_tutorial_panel.visible = _settings.tutorial_enabled
	if not _tutorial_panel.visible:
		return
	var completed := [
		_session.get_level("forestry") > 0 or _session.get_level("quarry") > 0,
		_session.get_level("workshop") > 0,
		_session.get_level("learning_centre") > 0 \
			and not _session.state.researched.is_empty(),
		_session.get_level("assembly_hall") > 0,
		_session.is_federation_project_completed("federation_council"),
	]
	var all_done := true
	for index in range(_tutorial_step_labels.size()):
		var done := bool(completed[index])
		if not done:
			all_done = false
		var text := _tutorial_step_labels[index].text
		var step_name := text.substr(4)
		_tutorial_step_labels[index].text = "%s %s" % ["[x]" if done else "[ ]", step_name]
		_tutorial_step_labels[index].add_theme_color_override(
			"font_color",
			COLOR_ACCENT if done else COLOR_TEXT
		)
	_tutorial_title_label.text = "Getting started — all complete!" if all_done else "Getting started"


func _build_settings_view() -> void:
	var scroll := TouchScrollContainerScript.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_settings_view.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 14)
	scroll.add_child(content)
	content.add_child(_make_label("Settings", 38, COLOR_TEXT))
	var settings_subtitle := _make_label(
		"Accessibility, feedback and onboarding preferences.",
		22,
		COLOR_MUTED
	)
	settings_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(settings_subtitle)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override(
		"panel",
		_make_style(COLOR_PANEL, 20, 16, COLOR_BORDER, 1)
	)
	content.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	_ui_scale_button = _add_setting_row(box, "Text size", _on_ui_scale_pressed)
	_sound_button = _add_setting_row(box, "Sound effects", _on_sound_pressed)
	_haptics_button = _add_setting_row(box, "Haptics", _on_haptics_pressed)
	_tutorial_button = _add_setting_row(box, "Getting started checklist", _on_tutorial_pressed)
	var privacy := _make_label(
		"Privacy: LA COMUNA stores saves and settings locally on this device. No accounts, analytics, ads or network access are used.",
		22,
		COLOR_MUTED
	)
	privacy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(privacy)

	var reset_panel := PanelContainer.new()
	reset_panel.add_theme_stylebox_override(
		"panel",
		_make_style(COLOR_PANEL, 20, 16, COLOR_BORDER, 1)
	)
	content.add_child(reset_panel)
	var reset_box := VBoxContainer.new()
	reset_box.add_theme_constant_override("separation", 10)
	reset_panel.add_child(reset_box)
	reset_box.add_child(_make_label("New settlement", 28, COLOR_TEXT))
	var reset_note := _make_label(
		"Clearing the device cache does not erase app data. Use this to erase your local save and start a fresh village. Your settings are kept.",
		21,
		COLOR_MUTED
	)
	reset_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reset_box.add_child(reset_note)
	_new_game_button = _make_choice_button("Start a new settlement")
	_new_game_button.add_theme_font_size_override("font_size", _sp(20))
	_new_game_button.pressed.connect(_on_new_game_pressed)
	reset_box.add_child(_new_game_button)
	_new_game_confirm_row = HBoxContainer.new()
	_new_game_confirm_row.add_theme_constant_override("separation", 8)
	_new_game_confirm_row.visible = false
	reset_box.add_child(_new_game_confirm_row)
	var confirm_label := _make_label(
		"This permanently erases your current settlement. Are you sure?",
		20,
		COLOR_WARNING
	)
	confirm_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	confirm_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_new_game_confirm_row.add_child(confirm_label)
	_new_game_cancel_button = _make_choice_button("Cancel")
	_new_game_cancel_button.add_theme_font_size_override("font_size", _sp(18))
	_new_game_cancel_button.pressed.connect(_on_new_game_cancel)
	_new_game_confirm_row.add_child(_new_game_cancel_button)
	_new_game_confirm_button = _make_choice_button("Erase and restart")
	_new_game_confirm_button.add_theme_font_size_override("font_size", _sp(18))
	_new_game_confirm_button.pressed.connect(_on_new_game_confirmed)
	_new_game_confirm_row.add_child(_new_game_confirm_button)


func _add_setting_row(box: VBoxContainer, label_text: String, callback: Callable) -> Button:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	var label := _make_label(label_text, 24, COLOR_TEXT)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(label)
	var button := _make_choice_button("On")
	button.pressed.connect(callback)
	row.add_child(button)
	return button


func _refresh_settings_ui() -> void:
	if _ui_scale_button == null or _settings == null:
		return
	_ui_scale_button.text = "%.2fx" % _settings.ui_scale if _settings.ui_scale > 1.05 else "1.0x"
	_sound_button.text = "On" if _settings.sound_enabled else "Off"
	_haptics_button.text = "On" if _settings.haptics_enabled else "Off"
	_tutorial_button.text = "Show" if _settings.tutorial_enabled else "Hidden"


func _save_settings() -> bool:
	if _settings == null:
		return false
	var saved := _settings.save_to_file(settings_path)
	if not saved:
		_show_message("Could not save settings. Recent changes may be lost.", COLOR_WARNING)
	return saved


func _on_ui_scale_pressed() -> void:
	if _settings == null:
		return
	_settings.ui_scale = 1.0 if _settings.ui_scale > 1.05 else 1.25
	_apply_display_scale()
	_save_settings()
	_refresh_settings_ui()


func _on_sound_pressed() -> void:
	if _settings == null:
		return
	_settings.sound_enabled = not _settings.sound_enabled
	_save_settings()
	_refresh_settings_ui()


func _on_haptics_pressed() -> void:
	if _settings == null:
		return
	_settings.haptics_enabled = not _settings.haptics_enabled
	_save_settings()
	_refresh_settings_ui()


func _on_tutorial_pressed() -> void:
	if _settings == null:
		return
	_settings.tutorial_enabled = not _settings.tutorial_enabled
	_save_settings()
	_refresh_settings_ui()
	_refresh_tutorial_ui()


func _on_new_game_pressed() -> void:
	if _new_game_confirm_row == null or _session == null:
		return
	_new_game_confirm_row.visible = true
	if _new_game_button != null:
		_new_game_button.disabled = true


func _on_new_game_cancel() -> void:
	if _new_game_confirm_row == null:
		return
	_new_game_confirm_row.visible = false
	if _new_game_button != null:
		_new_game_button.disabled = false


func _on_new_game_confirmed() -> void:
	if _session == null:
		return
	var removed := SaveManager.delete_save_files(save_path)
	_session = GameSession.new(_session.data)
	_session.last_save_failed = false
	_save_failure_reported = false
	_known_constructions.clear()
	_placement_building_id = ""
	_world_selected_tile = Vector2i(-1, -1)
	_world_construction_open = false
	_autosave_elapsed = 0.0
	if _new_game_confirm_row != null:
		_new_game_confirm_row.visible = false
	if _new_game_button != null:
		_new_game_button.disabled = false
	if _offline_summary_panel != null:
		_offline_summary_panel.visible = false
	if _world != null:
		_world.set_selected_tile(Vector2i(-1, -1))
		_world.set_placement_mode("")
		_world.set_session(_session)
		_world.reset_camera()
	_refresh_ui()
	var saved := _save_game(false)
	if not saved:
		# Keep the save-failure warning raised by _save_game() visible.
		return
	if removed:
		_show_message("New settlement started.", COLOR_ACCENT)
	else:
		_show_message(
			"New settlement started, but the old save file could not be removed.",
			COLOR_WARNING
		)


func _build_audio_feedback() -> void:
	if _audio_player != null:
		return
	_audio_player = AudioStreamPlayer.new()
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 22050
	var samples := 1100
	var data := PackedByteArray()
	data.resize(samples * 2)
	for index in range(samples):
		var envelope := 1.0 - float(index) / float(samples)
		var sample := sin(TAU * 660.0 * float(index) / 22050.0) * envelope * 0.25
		data.encode_s16(index * 2, int(clampf(sample, -1.0, 1.0) * 32767.0))
	wav.data = data
	_audio_player.stream = wav
	add_child(_audio_player)


func _play_feedback() -> void:
	if _settings == null or not is_inside_tree():
		return
	if _settings.sound_enabled and _audio_player != null:
		_audio_player.play()
	if _settings.haptics_enabled and OS.has_feature("mobile"):
		Input.vibrate_handheld(20)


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
	_growth_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heading_row.add_child(_growth_label)

	_population_label = _make_label("", 24, COLOR_TEXT)
	_population_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(_population_label)
	_workforce_label = _make_label("", 24, COLOR_TEXT)
	_workforce_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(_workforce_label)
	_food_demand_label = _make_label("", 24, COLOR_TEXT)
	_food_demand_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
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


func _build_services_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override(
		"panel",
		_make_style(COLOR_PANEL, 20, 16, COLOR_BORDER, 1)
	)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	panel.add_child(content)
	content.add_child(_make_label("Public services", 28, COLOR_TEXT))
	_services_summary_label = _make_label("", 22, COLOR_MUTED)
	_services_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(_services_summary_label)
	var services := _session.data.services
	if services == null:
		content.add_child(_make_label("Service data could not be loaded.", 22, COLOR_WARNING))
		return panel
	var grid := GridContainer.new()
	grid.columns = 1
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 6)
	content.add_child(grid)
	for service_id in services.service_ids:
		var label := _make_label("", 22, COLOR_TEXT)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(label)
		_service_labels[service_id] = label
	_time_autonomy_label = _make_label("Time autonomy: 25%", 22, COLOR_TEXT)
	content.add_child(_time_autonomy_label)
	return panel


func _build_ecology_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override(
		"panel",
		_make_style(COLOR_PANEL, 20, 16, COLOR_BORDER, 1)
	)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	panel.add_child(content)
	content.add_child(_make_label("Ecology", 28, COLOR_TEXT))
	_ecology_summary_label = _make_label("", 22, COLOR_MUTED)
	_ecology_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(_ecology_summary_label)
	var ecology := _session.data.ecology
	if ecology == null:
		content.add_child(_make_label("Ecology data could not be loaded.", 22, COLOR_WARNING))
		return panel
	var grid := GridContainer.new()
	grid.columns = 1
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 6)
	content.add_child(grid)
	for metric_id in ecology.metric_ids:
		var label := _make_label("", 22, COLOR_TEXT)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(label)
		_ecology_labels[metric_id] = label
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
	_housing_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heading_row.add_child(_housing_label)

	var grid := GridContainer.new()
	grid.columns = 1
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

	var name_label := _make_label(definition.display_name, 30, COLOR_TEXT)
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(name_label)

	var level_label := _make_label("", 24, COLOR_ACCENT)
	level_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(level_label)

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
		assign_minus_button.custom_minimum_size = Vector2(104, 104)
		assign_minus_button.add_theme_font_size_override("font_size", _sp(24))
		assign_minus_button.pressed.connect(_on_unassign_pressed.bind(building_id))
		worker_row.add_child(assign_minus_button)

		assign_plus_button = _make_button("+")
		assign_plus_button.custom_minimum_size = Vector2(104, 104)
		assign_plus_button.add_theme_font_size_override("font_size", _sp(24))
		assign_plus_button.pressed.connect(_on_assign_pressed.bind(building_id))
		worker_row.add_child(assign_plus_button)

	var cost_label := _make_label("", 24, COLOR_TEXT)
	cost_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(cost_label)

	var missing_label := _make_label("", 22, COLOR_WARNING)
	missing_label.custom_minimum_size = Vector2(0, _sp(28))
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


func _sync_construction_feedback() -> void:
	if _session == null:
		return
	var finished: Array[String] = []
	for building_id in _known_constructions.keys():
		if not _session.state.constructions.has(str(building_id)):
			finished.append(str(building_id))
	for building_id in finished:
		_known_constructions.erase(building_id)
		if not _session.data.buildings.has(building_id):
			continue
		var definition: BuildingDefinition = _session.data.buildings[building_id]
		var level := _session.get_level(building_id)
		var message := "%s built! Tap its marker to collect harvests." \
			% definition.display_name
		if level > 1:
			message = "%s upgraded to level %d." % [definition.display_name, level]
		_show_message(message, COLOR_ACCENT)
		_play_feedback()
		if _world != null:
			_world.pulse_building(building_id)
			_world.spawn_floating_text(building_id, "Done!", COLOR_ACCENT)
		_save_game(false)
	for building_id in _session.state.constructions.keys():
		_known_constructions[str(building_id)] = true


func _refresh_ui() -> void:
	if _session == null:
		return
	_sync_construction_feedback()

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

	var quality_report := _session.get_quality_of_life_report()
	var covered_services := 0
	for service in quality_report.get("services", []):
		var service_id := str(service.get("id", ""))
		if not _service_labels.has(service_id):
			continue
		var service_label: Label = _service_labels[service_id]
		var service_status := str(service.get("status", "unmet"))
		var status_word := "Covered" if service_status == "covered" \
			else ("Partial" if service_status == "partial" else "Unmet")
		service_label.text = "%s: %d%% (%s)" % [
			str(service.get("display_name", service_id)),
			int(service.get("percent", 0)),
			status_word,
		]
		if service_status == "covered":
			covered_services += 1
			service_label.add_theme_color_override("font_color", COLOR_ACCENT)
		elif service_status == "partial":
			service_label.add_theme_color_override("font_color", COLOR_ACCENT_DARK)
		else:
			service_label.add_theme_color_override("font_color", COLOR_WARNING)
	if _services_summary_label != null:
		_services_summary_label.text = "Covered: %d / %d · paid by build costs and worker time" % [
			covered_services,
			_service_labels.size(),
		]
	if _time_autonomy_label != null:
		_time_autonomy_label.text = "Time autonomy: %d%%" % int(round(
			float(quality_report.get("time_autonomy", 0.25)) * 100.0
		))
	var ecology_report := _session.get_ecology_report()
	for metric in ecology_report.get("metrics", []):
		var metric_id := str(metric.get("id", ""))
		if not _ecology_labels.has(metric_id):
			continue
		var metric_label: Label = _ecology_labels[metric_id]
		var metric_status := str(metric.get("status", "healthy"))
		metric_label.text = "%s: %d%% (%s)" % [
			str(metric.get("display_name", metric_id)),
			int(metric.get("percent", 0)),
			metric_status.capitalize(),
		]
		if metric_status == "healthy":
			metric_label.add_theme_color_override("font_color", COLOR_ACCENT)
		elif metric_status == "strained":
			metric_label.add_theme_color_override("font_color", COLOR_ACCENT_DARK)
		else:
			metric_label.add_theme_color_override("font_color", COLOR_WARNING)
	if _ecology_summary_label != null:
		_ecology_summary_label.text = "Ecosystem health: %d%% (%s)" % [
			int(ecology_report.get("overall_percent", 0)),
			str(ecology_report.get("overall_status", "healthy")).capitalize(),
		]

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

		if not _session.is_building_unlocked(building_id) and level <= 0:
			level_label.text = "Locked"
			status_label.visible = true
			status_label.text = "Requires research: %s" % \
				_session.get_required_technology_name(building_id)
			status_label.add_theme_color_override("font_color", COLOR_MUTED)
			cost_label.text = "Build cost: %s" % _format_cost(
				_session.get_next_cost(building_id)
			)
			cost_label.add_theme_color_override("font_color", COLOR_MUTED)
			missing_label.text = ""
			action_button.text = "Locked"
			action_button.disabled = true
			if definition.worker_capacity_per_level > 0:
				var locked_workers_label: Label = ui.workers_label
				var locked_minus_button: Button = ui.assign_minus_button
				var locked_plus_button: Button = ui.assign_plus_button
				locked_workers_label.text = "Workers: 0 / 0 (locked)"
				locked_minus_button.disabled = true
				locked_plus_button.disabled = true
			continue

		var construction := _session.get_construction_info(building_id)
		var has_construction := not construction.is_empty()
		var construction_remaining := int(ceilf(
			float(construction.get("remaining", 0.0))
		))
		var construction_target := int(construction.get(
			"target_level",
			level + 1
		))
		if has_construction:
			if level <= 0:
				level_label.text = "Under construction"
				cost_label.text = "Building: %ds left" % construction_remaining
				action_button.text = "Constructing..."
				status_label.visible = true
				status_label.text = "Workers can be assigned once construction finishes."
			else:
				level_label.text = "Level %d -> %d (upgrading)" % [
					level,
					construction_target,
				]
				cost_label.text = "Upgrading: %ds left" % construction_remaining
				action_button.text = "Upgrading..."
				status_label.visible = true
				status_label.text = "Upgrade in progress — current level keeps producing."
			status_label.add_theme_color_override("font_color", COLOR_ACCENT_DARK)
			action_button.disabled = true
			missing_label.text = ""
			cost_label.add_theme_color_override("font_color", COLOR_ACCENT_DARK)
		else:
			if level <= 0:
				level_label.text = "Not built"
				cost_label.text = "Build cost: %s" % _format_cost(
					_session.get_next_cost(building_id)
				)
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

	_refresh_hud_ui()
	_refresh_quick_actions_ui()
	_refresh_goal_ui()
	_refresh_world_ui()
	_refresh_assembly_ui()
	_refresh_research_ui()
	_refresh_federation_ui()
	_refresh_tutorial_ui()
	_refresh_settings_ui()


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
	if not definition.service_type.is_empty() and definition.service_capacity_per_level > 0.0:
		var service_data := _session.data.services
		var service_name := definition.service_type
		if service_data != null:
			var service := service_data.get_service(definition.service_type)
			service_name = str(service.get("display_name", definition.service_type)).to_lower()
		var service_text := "%s coverage for %s people per level when fully staffed" % [
			service_name,
			_format_number(definition.service_capacity_per_level),
		]
		result = service_text if result.is_empty() else "%s · %s" % [result, service_text]
	var ecology_text := _describe_ecology_effect(definition.id, 1, 1.0)
	if not ecology_text.is_empty():
		result = ecology_text if result.is_empty() else "%s · %s" % [result, ecology_text]
	var governance := _session.data.governance
	if governance != null and definition.id == governance.assembly_building_id:
		var governance_parts: Array[String] = []
		var participation_gain := int(round(
			governance.participation_per_hall_level * 100.0
		))
		var coordination_gain := int(round(
			governance.coordination_per_hall_level * 100.0
		))
		if participation_gain != 0:
			governance_parts.append("+%d%% participation" % participation_gain)
		if coordination_gain != 0:
			governance_parts.append("+%d%% coordination" % coordination_gain)
		if not governance_parts.is_empty():
			var governance_text := "Each level: %s" % ", ".join(governance_parts)
			result = governance_text if result.is_empty() else "%s · %s" % [
				result,
				governance_text,
			]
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
	if not definition.service_type.is_empty() and definition.service_capacity_per_level > 0.0:
		var service_name := definition.service_type
		if _session.data.services != null:
			var service: Dictionary = _session.data.services.get_service(
				definition.service_type
			)
			service_name = str(service.get("display_name", definition.service_type)).to_lower()
		var staffing := 1.0
		var worker_slots := _session.get_worker_capacity(definition.id)
		if worker_slots > 0:
			staffing = clampf(
				float(_session.get_assigned(definition.id)) / float(worker_slots),
				0.0,
				1.0
			)
		var service_multiplier := float(
			_session.get_active_modifiers().get("service_capacity_multiplier", 1.0)
		)
		var coverage_people := definition.service_capacity_per_level \
			* float(_level) * staffing * service_multiplier
		parts.append("%s coverage: %s people" % [
			service_name,
			_format_number(coverage_people),
		])
	var staffing_ecology := 1.0
	if definition.worker_capacity_per_level > 0:
		staffing_ecology = clampf(
			float(_session.get_assigned(definition.id)) \
				/ float(definition.worker_capacity_per_level * _level),
			0.0,
			1.0
		)
	var ecology_contribution := _describe_ecology_effect(
		definition.id,
		_level,
		staffing_ecology
	)
	if not ecology_contribution.is_empty():
		parts.append(ecology_contribution)
	var governance := _session.data.governance
	if governance != null and definition.id == governance.assembly_building_id:
		var participation_gain := int(round(
			governance.participation_per_hall_level * float(_level) * 100.0
		))
		var coordination_gain := int(round(
			governance.coordination_per_hall_level * float(_level) * 100.0
		))
		if participation_gain != 0:
			parts.append("+%d%% participation" % participation_gain)
		if coordination_gain != 0:
			parts.append("+%d%% coordination" % coordination_gain)
	if parts.is_empty():
		if not definition.outputs.is_empty():
			return "no output"
		return "no effect"
	return ", ".join(parts)


func _describe_ecology_effect(
	building_id: String,
	level: int,
	staffing: float
) -> String:
	var ecology := _session.data.ecology
	if ecology == null or not ecology.building_impacts.has(building_id):
		return ""
	var impacts: Dictionary = ecology.building_impacts[building_id]
	var parts: Array[String] = []
	for metric_id in ecology.metric_ids:
		if not impacts.has(metric_id):
			continue
		var per_second := float(impacts[metric_id]) * float(level) * staffing
		if absf(per_second) < 0.000001:
			continue
		var metric: Dictionary = ecology.get_metric(metric_id)
		var per_minute_percent := per_second * 60.0 * 100.0
		var sign_prefix := "+" if per_minute_percent > 0.0 else ""
		parts.append("%s %s%s%%/min" % [
			str(metric.get("display_name", metric_id)).to_lower(),
			sign_prefix,
			_format_number(per_minute_percent),
		])
	if parts.is_empty():
		return ""
	return "Ecology: %s" % ", ".join(parts)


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


func _on_policy_option_pressed(policy_id: String, option_id: String) -> void:
	if _session == null:
		return
	_handle_action_result(_session.set_policy_option(policy_id, option_id))


func _on_send_to_community_pressed(community_id: String, resource_id: String) -> void:
	if _session == null:
		return
	_handle_action_result(_session.transfer_to_community(community_id, resource_id, 5.0))


func _on_request_from_community_pressed(
	community_id: String,
	resource_id: String
) -> void:
	if _session == null:
		return
	_handle_action_result(_session.transfer_from_community(community_id, resource_id, 5.0))


func _on_federation_project_pressed(project_id: String) -> void:
	if _session == null:
		return
	_handle_action_result(_session.complete_federation_project(project_id))


func _on_research_tech_pressed(technology_id: String) -> void:
	if _session == null:
		return
	_handle_action_result(_session.research_technology(technology_id))


func _on_approach_toggle_pressed(approach_id: String) -> void:
	if _session == null:
		return
	var active := _session.is_approach_active(approach_id)
	_handle_action_result(_session.set_approach_active(approach_id, not active))


func _on_proposal_choice_pressed(proposal_id: String, choice_id: String) -> void:
	if _session == null:
		return
	_handle_action_result(_session.resolve_proposal(proposal_id, choice_id))


func _on_event_choice_pressed(event_id: String, choice_id: String) -> void:
	if _session == null:
		return
	_handle_action_result(_session.resolve_event(event_id, choice_id))


func _on_building_action(building_id: String) -> void:
	if _session == null:
		return
	if _session.has_construction(building_id):
		return
	var level := _session.get_level(building_id)
	var result: Dictionary
	if level <= 0:
		result = _session.start_build(building_id)
	else:
		result = _session.start_upgrade(building_id)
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
		_play_feedback()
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


func _sp(base: int) -> int:
	return int(round(float(base) * UI_TEXT_SCALE))


func _get_bold_font() -> Font:
	if _bold_font == null:
		var variation := FontVariation.new()
		variation.base_font = ThemeDB.fallback_font
		variation.variation_embolden = 0.8
		_bold_font = variation
	return _bold_font


func _add_text_outline(label: Label, outline_size: int, color: Color) -> void:
	label.add_theme_constant_override("outline_size", outline_size)
	label.add_theme_color_override("font_outline_color", color)


func _make_label(text: String, font_size: int, color: Color, bold: bool = false) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", _sp(font_size))
	label.add_theme_color_override("font_color", color)
	if bold or font_size >= 26:
		label.add_theme_font_override("font", _get_bold_font())
	return label


func _make_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, _sp(68))
	button.add_theme_font_override("font", _get_bold_font())
	button.add_theme_font_size_override("font_size", _sp(28))
	button.add_theme_color_override("font_color", COLOR_WHITE)
	button.add_theme_color_override("font_hover_color", COLOR_WHITE)
	button.add_theme_color_override("font_pressed_color", COLOR_WHITE)
	button.add_theme_color_override("font_focus_color", COLOR_WHITE)
	button.add_theme_color_override("font_disabled_color", COLOR_DISABLED_TEXT)
	button.add_theme_stylebox_override("normal", _make_button_style(COLOR_ACCENT))
	button.add_theme_stylebox_override("hover", _make_button_style(COLOR_ACCENT_DARK))
	button.add_theme_stylebox_override("pressed", _make_button_style(COLOR_ACCENT_DARK))
	button.add_theme_stylebox_override("focus", _make_button_style(COLOR_ACCENT))
	button.add_theme_stylebox_override("disabled", _make_button_style(COLOR_DISABLED_BG))
	return button


func _make_compact_button(text: String) -> Button:
	var button := _make_button(text)
	button.custom_minimum_size = Vector2(0, TOUCH_MIN_HEIGHT)
	button.add_theme_font_size_override("font_size", _sp(16))
	button.add_theme_stylebox_override("normal", _make_button_style(COLOR_ACCENT, 12.0, 12.0, 20))
	button.add_theme_stylebox_override("hover", _make_button_style(COLOR_ACCENT_DARK, 12.0, 12.0, 20))
	button.add_theme_stylebox_override("pressed", _make_button_style(COLOR_ACCENT_DARK, 12.0, 12.0, 20))
	button.add_theme_stylebox_override("focus", _make_button_style(COLOR_ACCENT, 12.0, 12.0, 20))
	button.add_theme_stylebox_override("disabled", _make_button_style(COLOR_DISABLED_BG, 12.0, 12.0, 20))
	return button


func _make_tab_button(text: String) -> Button:
	var button := _make_choice_button(text)
	button.custom_minimum_size = Vector2(0, TOUCH_MIN_HEIGHT)
	button.add_theme_font_size_override("font_size", _sp(17))
	_style_tab_button(button, false)
	return button


func _style_tab_button(button: Button, active: bool) -> void:
	if active:
		button.add_theme_stylebox_override("disabled", _make_outlined_button_style(
			COLOR_ACCENT_DARK, 14.0, 10.0, COLOR_ACCENT_DARK, 2))
		button.add_theme_stylebox_override("normal", _make_outlined_button_style(
			COLOR_ACCENT_DARK, 14.0, 10.0, COLOR_ACCENT_DARK, 2))
		button.add_theme_stylebox_override("hover", _make_outlined_button_style(
			COLOR_ACCENT_DARK, 14.0, 10.0, COLOR_ACCENT_DARK, 2))
		button.add_theme_stylebox_override("pressed", _make_outlined_button_style(
			COLOR_ACCENT_DARK, 14.0, 10.0, COLOR_ACCENT_DARK, 2))
		button.add_theme_color_override("font_disabled_color", COLOR_WHITE)
		button.add_theme_color_override("font_color", COLOR_WHITE)
	else:
		button.add_theme_stylebox_override("normal", _make_outlined_button_style(
			COLOR_PANEL, 14.0, 10.0))
		button.add_theme_stylebox_override("hover", _make_outlined_button_style(
			COLOR_CARD, 14.0, 10.0))
		button.add_theme_stylebox_override("pressed", _make_outlined_button_style(
			COLOR_CARD, 14.0, 10.0))
		button.add_theme_stylebox_override("focus", _make_outlined_button_style(
			COLOR_PANEL, 14.0, 10.0))
		button.add_theme_color_override("font_color", COLOR_ACCENT_DARK)
		button.add_theme_color_override("font_hover_color", COLOR_ACCENT_DARK)
		button.add_theme_color_override("font_pressed_color", COLOR_ACCENT_DARK)
		button.add_theme_color_override("font_focus_color", COLOR_ACCENT_DARK)


func _make_button_style(
	background: Color,
	h_padding: float = 28.0,
	v_padding: float = 16.0,
	radius: int = 24
) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.corner_radius_top_left = radius
	style.corner_radius_top_right = radius
	style.corner_radius_bottom_left = radius
	style.corner_radius_bottom_right = radius
	style.content_margin_left = h_padding
	style.content_margin_right = h_padding
	style.content_margin_top = v_padding
	style.content_margin_bottom = v_padding
	return style


func _make_outlined_button_style(
	background: Color,
	h_padding: float = 28.0,
	v_padding: float = 16.0,
	border_color: Color = COLOR_ACCENT,
	border_width: int = 2
) -> StyleBoxFlat:
	var style := _make_button_style(background, h_padding, v_padding)
	style.border_color = border_color
	style.border_width_left = border_width
	style.border_width_right = border_width
	style.border_width_top = border_width
	style.border_width_bottom = border_width
	return style


func _make_outline_button_style(background: Color) -> StyleBoxFlat:
	return _make_outlined_button_style(background, 24.0, 12.0)


func _make_style(
	background: Color,
	radius: int,
	margin: int,
	border_color: Color = Color(0, 0, 0, 0),
	border_width: int = 0
) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	var scaled_radius := int(round(float(radius) * UI_METRIC_SCALE))
	var scaled_margin := int(round(float(margin) * UI_METRIC_SCALE))
	style.corner_radius_top_left = scaled_radius
	style.corner_radius_top_right = scaled_radius
	style.corner_radius_bottom_left = scaled_radius
	style.corner_radius_bottom_right = scaled_radius
	style.content_margin_left = scaled_margin
	style.content_margin_right = scaled_margin
	style.content_margin_top = scaled_margin
	style.content_margin_bottom = scaled_margin
	if border_width > 0:
		style.border_width_left = border_width
		style.border_width_right = border_width
		style.border_width_top = border_width
		style.border_width_bottom = border_width
		style.border_color = border_color
	return style
