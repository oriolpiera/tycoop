class_name SettlementMap
extends Control

signal building_clicked(building_id: String)

const BACKGROUND_PATH := "res://assets/ui/settlement_banner.png"
const MARKER_RADIUS := 21.0
const HIT_RADIUS := 31.0
const BUILT_FILL := Color(0.16, 0.34, 0.24, 0.94)
const UNBUILT_FILL := Color(0.10, 0.11, 0.10, 0.62)
const LOCKED_FILL := Color(0.22, 0.20, 0.18, 0.58)
const OUTLINE := Color(0.98, 0.93, 0.80, 0.95)
const LOCKED_OUTLINE := Color(0.72, 0.67, 0.58, 0.8)
const SELECTED_OUTLINE := Color(1.0, 0.82, 0.28, 1.0)
const TEXT_LIGHT := Color(0.99, 0.96, 0.88, 1.0)
const TEXT_MUTED := Color(0.86, 0.82, 0.73, 0.95)
const MARKER_POSITIONS := {
	"housing": Vector2(0.08, 0.27),
	"assembly_hall": Vector2(0.20, 0.19),
	"learning_centre": Vector2(0.32, 0.28),
	"library": Vector2(0.43, 0.18),
	"energy": Vector2(0.55, 0.24),
	"solar_array": Vector2(0.67, 0.19),
	"clinic": Vector2(0.79, 0.28),
	"community_centre": Vector2(0.91, 0.22),
	"garden": Vector2(0.09, 0.60),
	"greenhouse": Vector2(0.21, 0.51),
	"forestry": Vector2(0.33, 0.65),
	"quarry": Vector2(0.45, 0.56),
	"workshop": Vector2(0.57, 0.66),
	"automated_workshop": Vector2(0.69, 0.54),
	"storehouse": Vector2(0.81, 0.63),
	"recycling_centre": Vector2(0.93, 0.50),
	"community_transport": Vector2(0.72, 0.81),
}
const SHORT_LABELS := {
	"garden": "Garden",
	"forestry": "Forestry",
	"quarry": "Quarry",
	"energy": "Energy",
	"workshop": "Workshop",
	"housing": "Housing",
	"storehouse": "Storehouse",
	"assembly_hall": "Assembly",
	"learning_centre": "Learning",
	"library": "Library",
	"greenhouse": "Greenhouse",
	"clinic": "Clinic",
	"community_centre": "Culture",
	"community_transport": "Transport",
	"automated_workshop": "Auto shop",
	"recycling_centre": "Recycling",
	"solar_array": "Solar",
}
const PEOPLE_COLORS := [
	Color(0.86, 0.42, 0.30),
	Color(0.88, 0.66, 0.28),
	Color(0.29, 0.58, 0.45),
	Color(0.38, 0.52, 0.75),
	Color(0.62, 0.42, 0.68),
	Color(0.83, 0.55, 0.40),
]

var _session: GameSession
var _selected_building_id := ""
var _background: Texture2D
var _time := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	if ResourceLoader.exists(BACKGROUND_PATH):
		_background = load(BACKGROUND_PATH)
	set_process(true)


func set_session(session: GameSession) -> void:
	_session = session
	queue_redraw()


func set_selected_building(building_id: String) -> void:
	_selected_building_id = building_id
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton:
		return
	var mouse_event := event as InputEventMouseButton
	if not mouse_event.pressed or mouse_event.button_index != MOUSE_BUTTON_LEFT:
		return
	if _session == null:
		return
	var best_id := ""
	var best_distance := HIT_RADIUS
	for building_id in _session.data.building_ids:
		var position := _marker_position(building_id)
		var distance := mouse_event.position.distance_to(position)
		if distance <= best_distance:
			best_distance = distance
			best_id = building_id
	if not best_id.is_empty():
		building_clicked.emit(best_id)
		accept_event()


func _draw() -> void:
	if _session == null or size.x <= 1.0 or size.y <= 1.0:
		return
	if _background != null:
		_draw_cover_texture()
	else:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.72, 0.82, 0.70, 1.0))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.07, 0.11, 0.08, 0.16))
	var font := ThemeDB.fallback_font
	for building_id in _session.data.building_ids:
		var definition: BuildingDefinition = _session.data.buildings[building_id]
		var level := _session.get_level(building_id)
		var built := level > 0
		var unlocked := _session.is_building_unlocked(building_id)
		var position := _marker_position(building_id)
		var fill := BUILT_FILL if built else (UNBUILT_FILL if unlocked else LOCKED_FILL)
		var outline := OUTLINE if (built or unlocked) else LOCKED_OUTLINE
		draw_circle(position, MARKER_RADIUS, fill)
		draw_arc(position, MARKER_RADIUS, 0.0, TAU, 32, outline, 2.0, true)
		if building_id == _selected_building_id:
			draw_arc(position, MARKER_RADIUS + 6.0, 0.0, TAU, 40, SELECTED_OUTLINE, 3.0, true)
		var badge := str(level) if built else "+"
		_draw_text_centered(
			font,
			position.x,
			position.y + 6.0,
			badge,
			20 if built else 24,
			TEXT_LIGHT if (built or unlocked) else TEXT_MUTED
		)
		var label := str(SHORT_LABELS.get(building_id, definition.display_name))
		_draw_text_centered(
			font,
			position.x,
			position.y + MARKER_RADIUS + 17.0,
			label,
			13,
			TEXT_LIGHT if (built or unlocked) else TEXT_MUTED
		)
	_draw_people(font)


func _draw_cover_texture() -> void:
	var texture_size := _background.get_size()
	if texture_size.x <= 0.0 or texture_size.y <= 0.0:
		return
	var view_aspect := size.x / size.y
	var texture_aspect := texture_size.x / texture_size.y
	var source: Rect2
	if texture_aspect > view_aspect:
		var source_width := texture_size.y * view_aspect
		source = Rect2((texture_size.x - source_width) * 0.5, 0.0, source_width, texture_size.y)
	else:
		var source_height := texture_size.x / view_aspect
		source = Rect2(0.0, (texture_size.y - source_height) * 0.5, texture_size.x, source_height)
	draw_texture_rect_region(_background, Rect2(Vector2.ZERO, size), source)


func _draw_people(font: Font) -> void:
	var person_index := 0
	for building_id in _session.data.building_ids:
		var assigned := _session.get_assigned(building_id)
		if assigned <= 0:
			continue
		var center := _marker_position(building_id)
		for offset_index in range(mini(assigned, 4)):
			var angle := -PI * 0.75 + float(offset_index) * 0.55
			var offset := Vector2(cos(angle), sin(angle)) * (MARKER_RADIUS + 13.0)
			_draw_person(center + offset, person_index)
			person_index += 1
	var unassigned := _session.get_unassigned_workers()
	var plaza := Vector2(size.x * 0.52, size.y * 0.43)
	for index in range(mini(unassigned, 12)):
		var column := index % 4
		var row := int(index / 4)
		var offset := Vector2((column - 1.5) * 16.0, row * 16.0)
		_draw_person(plaza + offset, person_index)
		person_index += 1
	var stats_rect := Rect2(12.0, size.y - 34.0, 370.0, 26.0)
	draw_rect(stats_rect, Color(0.06, 0.09, 0.07, 0.72))
	draw_string(
		font,
		Vector2(22.0, size.y - 15.0),
		"People %d  ·  Working %d  ·  Free %d" % [
			_session.get_population(),
			_session.get_assigned_workers(),
			_session.get_unassigned_workers(),
		],
		HORIZONTAL_ALIGNMENT_LEFT,
		-1.0,
		15,
		TEXT_LIGHT
	)


func _draw_person(base_position: Vector2, index: int) -> void:
	var bob := sin(_time * 2.1 + float(index) * 0.9) * 1.8
	var position := base_position + Vector2(0.0, bob)
	var body_color: Color = PEOPLE_COLORS[index % PEOPLE_COLORS.size()]
	draw_circle(position + Vector2(0.0, 5.0), 5.0, body_color)
	draw_circle(position + Vector2(0.0, -3.5), 3.4, Color(0.92, 0.79, 0.66, 1.0))


func _draw_text_centered(
	font: Font,
	center_x: float,
	baseline_y: float,
	text: String,
	font_size: int,
	color: Color
) -> void:
	var text_size := font.get_string_size(
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1.0,
		font_size
	)
	var position := Vector2(center_x - text_size.x * 0.5, baseline_y)
	draw_string(
		font,
		position + Vector2(1.0, 1.0),
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1.0,
		font_size,
		Color(0.02, 0.03, 0.02, 0.7)
	)
	draw_string(
		font,
		position,
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1.0,
		font_size,
		color
	)


func _marker_position(building_id: String) -> Vector2:
	var normalized: Vector2 = MARKER_POSITIONS.get(building_id, Vector2.ZERO)
	if normalized == Vector2.ZERO:
		var index := _session.data.building_ids.find(building_id)
		var angle := float(index) * 0.7
		normalized = Vector2(
			0.5 + cos(angle) * 0.38,
			0.45 + sin(angle) * 0.28
		)
		normalized = Vector2(
			clampf(normalized.x, 0.06, 0.94),
			clampf(normalized.y, 0.08, 0.86)
		)
	return Vector2(normalized.x * size.x, normalized.y * size.y)
