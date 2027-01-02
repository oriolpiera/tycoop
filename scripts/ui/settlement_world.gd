class_name SettlementWorld
extends Control

signal tile_tapped(tile: Vector2i)

const TILE_W := 148.0
const TILE_H := 74.0
const MIN_ZOOM := 0.8
const MAX_ZOOM := 2.4
const TAP_SLOP := 28.0
const DEFAULT_ZOOM := 1.35
const CONTENT_Y_BIAS := 0.055
const MARKER_FONT_SIZE := 34
const BUBBLE_RADIUS := 28.0
const SPRITE_WIDTH_FACTOR := 1.22
const SPRITE_ANCHOR_Y := 0.68
# Ground-diamond centre of each illustrated sprite as a fraction of image height,
# measured from the fitted bottom edges of the sprite art. Using one shared value
# misplaces sprites whose painted ground plane sits higher/lower (notably garden).
const SPRITE_ANCHOR_Y_BY_BUILDING := {
	"garden": 0.554,
	"housing": 0.652,
	"forestry": 0.649,
	"quarry": 0.604,
	"energy": 0.622,
	"workshop": 0.691,
	"storehouse": 0.666,
	"assembly_hall": 0.79,
	"learning_centre": 0.728,
	"library": 0.681,
	"greenhouse": 0.700,
	"clinic": 0.658,
	"community_centre": 0.675,
	"community_transport": 0.658,
	"automated_workshop": 0.624,
	"recycling_centre": 0.616,
	"solar_array": 0.579,
}
# Many generated sprites paint their ground diamond steeper than the map's 2:1
# tile grid (TILE_H/TILE_W = 0.5), so fence/base edges cut across grid lines.
# Scale each sprite vertically so its ground edges run parallel to the tiles.
const SPRITE_VERTICAL_SCALE_BY_BUILDING := {
	"garden": 0.718,
	"housing": 0.876,
	"forestry": 0.853,
	"quarry": 0.879,
	"energy": 0.818,
	"workshop": 0.938,
	"storehouse": 0.894,
	"learning_centre": 0.839,
	"library": 0.890,
	"greenhouse": 0.830,
	"clinic": 0.869,
	"community_centre": 0.919,
	"community_transport": 0.905,
	"automated_workshop": 0.859,
	"recycling_centre": 0.886,
	"solar_array": 0.857,
}
const SPRITE_LEVEL_GROWTH := 0.05
const SPRITE_DIR := "res://assets/world/buildings"

const COLOR_BG := Color(0.88, 0.92, 0.80, 1.0)
const COLOR_HILL := Color(0.80, 0.88, 0.72, 0.55)
const COLOR_GRASS_A := Color(0.62, 0.77, 0.48, 1.0)
const COLOR_GRASS_B := Color(0.58, 0.73, 0.45, 1.0)
const COLOR_DIRT := Color(0.79, 0.69, 0.50, 1.0)
const COLOR_SOIL_SIDE := Color(0.48, 0.37, 0.24, 0.95)
const COLOR_LOCKED_TOP := Color(0.44, 0.55, 0.38, 1.0)
const COLOR_LOCKED_SIDE := Color(0.32, 0.37, 0.26, 0.95)
const COLOR_TILE_EDGE := Color(0.30, 0.40, 0.24, 0.18)
const COLOR_SELECT := Color(1.0, 0.82, 0.28, 1.0)
const COLOR_PLACE_VALID := Color(0.95, 1.0, 0.86, 0.42)
const COLOR_PLACE_EDGE := Color(0.32, 0.66, 0.38, 0.95)
const COLOR_CONSTRUCTION := Color(0.96, 0.62, 0.20, 0.98)
const COLOR_CONSTRUCTION_BG := Color(0.11, 0.09, 0.06, 0.72)
const COLOR_HARVEST := Color(1.0, 0.85, 0.25, 1.0)
const COLOR_HARVEST_TEXT := Color(0.17, 0.12, 0.03, 1.0)
const COLOR_COLLECT_PROGRESS := Color(0.34, 0.72, 0.42, 0.95)
const COLOR_BAR_BG := Color(0.10, 0.10, 0.08, 0.72)
const COLOR_TEXT_LIGHT := Color(1.0, 0.98, 0.92, 1.0)
const COLOR_TEXT_DARK := Color(0.16, 0.14, 0.10, 1.0)
const COLOR_SHADOW := Color(0.05, 0.07, 0.04, 0.28)
const PATH_TILES := [
	Vector2i(3, 2), Vector2i(3, 3), Vector2i(3, 4),
	Vector2i(2, 3), Vector2i(4, 3),
]
const WALKER_COLORS := [
	Color(0.80, 0.36, 0.26),
	Color(0.86, 0.64, 0.24),
	Color(0.26, 0.54, 0.42),
	Color(0.34, 0.48, 0.72),
	Color(0.58, 0.38, 0.64),
	Color(0.76, 0.50, 0.36),
	Color(0.30, 0.62, 0.66),
	Color(0.66, 0.30, 0.32),
]
const BUILDING_COLORS := [
	Color(0.72, 0.42, 0.28),
	Color(0.36, 0.56, 0.40),
	Color(0.44, 0.52, 0.68),
	Color(0.74, 0.62, 0.30),
	Color(0.56, 0.44, 0.62),
	Color(0.60, 0.48, 0.36),
]

var _session: GameSession
var _textures: Dictionary = {}
var _time := 0.0
var _zoom := DEFAULT_ZOOM
var _pan := Vector2.ZERO
var _selected_tile := Vector2i(-1, -1)
var _placement_building_id := ""
var _placeable_tiles: Dictionary = {}
var _floating_texts: Array[Dictionary] = []
var _pulses: Dictionary = {}
var _walkers: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
var _pressing := false
var _dragging := false
var _press_pos := Vector2.ZERO
var _last_pointer := Vector2.ZERO
var _touches: Dictionary = {}
var _pinch_distance := 0.0
var _pinch_center := Vector2.ZERO
var _hover_tile := Vector2i(-1, -1)
var _marker_font: Font
var _upgrade_badge_texture: Texture2D


func _load_upgrade_badge_texture() -> void:
	if _upgrade_badge_texture != null:
		return
	if not ResourceLoader.exists("res://assets/ui/upgrade_arrow.svg"):
		return
	var badge: Resource = load("res://assets/ui/upgrade_arrow.svg")
	if badge is Texture2D:
		_upgrade_badge_texture = badge


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_rng.seed = 20260101
	if _session == null:
		_rng.randomize()
	_load_upgrade_badge_texture()
	set_process(true)


func set_session(session: GameSession) -> void:
	_session = session
	_load_upgrade_badge_texture()
	_zoom = DEFAULT_ZOOM
	_pan = Vector2.ZERO
	_textures.clear()
	_walkers.clear()
	_floating_texts.clear()
	_pulses.clear()
	_placeable_tiles.clear()
	if _session != null:
		_session.ensure_world_layout()
		_load_textures()
		_sync_walkers(true)
	queue_redraw()


func _load_textures() -> void:
	if _session == null:
		return
	for building_id in _session.data.building_ids:
		var path := "%s/%s.png" % [SPRITE_DIR, building_id]
		if ResourceLoader.exists(path):
			var resource: Resource = load(path)
			if resource is Texture2D:
				_textures[building_id] = resource


func set_selected_tile(tile: Vector2i) -> void:
	_selected_tile = tile
	queue_redraw()


func set_placement_mode(building_id: String) -> void:
	_placement_building_id = building_id
	_placeable_tiles.clear()
	if not building_id.is_empty() and _session != null:
		for tile in _session.get_placeable_tiles():
			_placeable_tiles[tile] = true
	queue_redraw()


func get_zoom() -> float:
	return _zoom


func get_pan() -> Vector2:
	return _pan


func reset_camera() -> void:
	_zoom = DEFAULT_ZOOM
	_pan = Vector2.ZERO
	queue_redraw()


func ensure_tile_visible(tile: Vector2i, visible_rect: Rect2 = Rect2()) -> void:
	var screen_pos := tile_to_screen(tile)
	var half_w := TILE_W * 0.5 * _zoom
	var half_h := TILE_H * 0.5 * _zoom
	var tile_rect := Rect2(
		screen_pos - Vector2(half_w, half_h),
		Vector2(half_w * 2.0, half_h * 2.0)
	)
	var check_rect := visible_rect
	var target := _base_center()
	if check_rect.size.x > 0.0 and check_rect.size.y > 0.0:
		target = check_rect.get_center()
	else:
		check_rect = Rect2(
			size.x * 0.10,
			size.y * 0.20,
			size.x * 0.80,
			size.y * 0.58
		)
	if check_rect.encloses(tile_rect):
		return
	_pan += target - screen_pos
	_clamp_pan()
	queue_redraw()


func ensure_building_visible(
	building_id: String,
	tile: Vector2i,
	visible_rect: Rect2 = Rect2()
) -> void:
	if _session == null:
		ensure_tile_visible(tile, visible_rect)
		return
	var center := tile_to_screen(tile)
	var level := _session.get_level(building_id)
	var bounds := _building_hit_rect(building_id, center, level)
	var check_rect := visible_rect
	var target := _base_center()
	if check_rect.size.x > 0.0 and check_rect.size.y > 0.0:
		target = check_rect.get_center()
	else:
		check_rect = Rect2(
			size.x * 0.10,
			size.y * 0.20,
			size.x * 0.80,
			size.y * 0.58
		)
	if check_rect.encloses(bounds):
		return
	_pan += target - center
	_clamp_pan()
	queue_redraw()


func zoom_at(screen_pos: Vector2, factor: float) -> void:
	var old_zoom := _zoom
	var new_zoom := clampf(old_zoom * factor, MIN_ZOOM, MAX_ZOOM)
	if is_equal_approx(new_zoom, old_zoom):
		return
	var base_center := _base_center()
	var local := (screen_pos - (base_center + _pan)) / old_zoom
	_zoom = new_zoom
	_pan = screen_pos - base_center - local * new_zoom
	_clamp_pan()
	queue_redraw()


func pan_by(delta: Vector2) -> void:
	_pan += delta
	_clamp_pan()
	queue_redraw()


func _clamp_pan() -> void:
	var grid := 7.0
	if _session != null:
		grid = float(_session.data.world_grid_size)
	var max_x := grid * TILE_W * 0.62 * _zoom + size.x * 0.25
	var max_y := grid * TILE_H * 0.9 * _zoom + size.y * 0.25
	_pan.x = clampf(_pan.x, -max_x, max_x)
	_pan.y = clampf(_pan.y, -max_y, max_y)


func _grid_center() -> float:
	if _session == null:
		return 3.0
	var initial_center := float(
		_session.data.world_initial_min + _session.data.world_initial_max
	) * 0.5
	if initial_center > 0.0:
		return initial_center
	return float(_session.data.world_grid_size - 1) * 0.5


func _iso_raw(tile_x: float, tile_y: float) -> Vector2:
	var center := _grid_center()
	return Vector2(
		(tile_x - tile_y) * TILE_W * 0.5,
		(tile_x + tile_y - 2.0 * center) * TILE_H * 0.5
	)


func _base_center() -> Vector2:
	return Vector2(size.x * 0.5, size.y * (0.5 + CONTENT_Y_BIAS))


func _screen_center() -> Vector2:
	return _base_center() + _pan


func _get_marker_font() -> Font:
	if _marker_font == null:
		var variation := FontVariation.new()
		variation.base_font = ThemeDB.fallback_font
		variation.variation_embolden = 0.9
		_marker_font = variation
	return _marker_font


func tile_to_screen(tile: Vector2i) -> Vector2:
	return _screen_center() + _iso_raw(float(tile.x), float(tile.y)) * _zoom


func _tile_float_to_screen(tile_x: float, tile_y: float) -> Vector2:
	return _screen_center() + _iso_raw(tile_x, tile_y) * _zoom


func _sprite_anchor_y(building_id: String) -> float:
	return float(SPRITE_ANCHOR_Y_BY_BUILDING.get(building_id, SPRITE_ANCHOR_Y))


func _sprite_vertical_scale(building_id: String) -> float:
	return float(SPRITE_VERTICAL_SCALE_BY_BUILDING.get(building_id, 1.0))


func _sprite_height(building_id: String, texture: Texture2D, sprite_w: float) -> float:
	var natural_h := sprite_w * float(texture.get_height()) / float(texture.get_width())
	return natural_h * _sprite_vertical_scale(building_id)


func screen_to_tile(screen_pos: Vector2) -> Vector2i:
	var local := (screen_pos - _screen_center()) / maxf(0.01, _zoom)
	var center := _grid_center()
	var u := local.x / TILE_W + local.y / TILE_H + center
	var v := local.y / TILE_H - local.x / TILE_W + center
	return Vector2i(int(roundf(u)), int(roundf(v)))


func _process(delta: float) -> void:
	_time += delta
	for index in range(_floating_texts.size() - 1, -1, -1):
		var entry: Dictionary = _floating_texts[index]
		entry["age"] = float(entry.get("age", 0.0)) + delta
		if float(entry["age"]) >= 1.4:
			_floating_texts.remove_at(index)
	for building_id in _pulses.keys():
		var value := float(_pulses[building_id]) - delta / 0.8
		if value <= 0.0:
			_pulses.erase(building_id)
		else:
			_pulses[building_id] = value
	if _session != null:
		_sync_walkers(false)
		_update_walkers(delta)
	queue_redraw()


func pulse_building(building_id: String) -> void:
	_pulses[building_id] = 1.0


func spawn_floating_text(building_id: String, text: String, color: Color) -> void:
	if _session == null:
		return
	var tile := _session.get_building_tile(building_id)
	if tile.x < 0:
		return
	_floating_texts.append({
		"tile": tile,
		"text": text,
		"color": color,
		"age": 0.0,
	})


func spawn_tile_floating_text(tile: Vector2i, text: String, color: Color) -> void:
	_floating_texts.append({
		"tile": tile,
		"text": text,
		"color": color,
		"age": 0.0,
	})


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_WHEEL_UP \
				and mouse_event.pressed:
			zoom_at(mouse_event.position, 1.12)
			accept_event()
			return
		if mouse_event.button_index == MOUSE_BUTTON_WHEEL_DOWN \
				and mouse_event.pressed:
			zoom_at(mouse_event.position, 1.0 / 1.12)
			accept_event()
			return
		if mouse_event.button_index == MOUSE_BUTTON_LEFT:
			if mouse_event.pressed:
				_pressing = true
				_dragging = false
				_press_pos = mouse_event.position
				_last_pointer = mouse_event.position
			else:
				var was_pressing := _pressing
				_pressing = false
				if was_pressing and not _dragging:
					_emit_tap(mouse_event.position)
				_dragging = false
			accept_event()
		return
	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		if _pressing and (motion.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			if not _dragging \
					and motion.position.distance_to(_press_pos) > TAP_SLOP:
				_dragging = true
			if _dragging:
				pan_by(motion.relative)
				_last_pointer = motion.position
			accept_event()
		else:
			var hover := screen_to_tile(motion.position)
			if hover != _hover_tile:
				_hover_tile = hover
				queue_redraw()
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_touches[touch.index] = touch.position
			if _touches.size() == 1:
				_pressing = true
				_dragging = false
				_press_pos = touch.position
				_last_pointer = touch.position
			else:
				_dragging = true
				_pinch_distance = _two_touch_distance()
				_pinch_center = _two_touch_center()
			accept_event()
		else:
			var touch_count := _touches.size()
			_touches.erase(touch.index)
			if touch_count == 1 and _pressing:
				_pressing = false
				if not _dragging:
					_emit_tap(touch.position)
				_dragging = false
			elif not _touches.is_empty():
				var remaining: Variant = _touches.values()[0]
				if remaining is Vector2:
					_press_pos = remaining
					_last_pointer = remaining
				_dragging = true
			accept_event()
		return
	if event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		_touches[drag.index] = drag.position
		if _touches.size() >= 2:
			var distance := _two_touch_distance()
			var center := _two_touch_center()
			if _pinch_distance > 0.001 and distance > 0.001:
				zoom_at(center, distance / _pinch_distance)
			pan_by(center - _pinch_center)
			_pinch_distance = distance
			_pinch_center = center
			_dragging = true
		elif _touches.size() == 1:
			if not _dragging \
					and drag.position.distance_to(_press_pos) > TAP_SLOP:
				_dragging = true
			if _dragging:
				pan_by(drag.position - _last_pointer)
				_last_pointer = drag.position
		accept_event()


func _two_touch_distance() -> float:
	if _touches.size() < 2:
		return 0.0
	var values: Array = _touches.values()
	var first: Variant = values[0]
	var second: Variant = values[1]
	if not first is Vector2 or not second is Vector2:
		return 0.0
	return (first as Vector2).distance_to(second as Vector2)


func _two_touch_center() -> Vector2:
	if _touches.size() < 2:
		return Vector2.ZERO
	var values: Array = _touches.values()
	var first: Variant = values[0]
	var second: Variant = values[1]
	if not first is Vector2 or not second is Vector2:
		return Vector2.ZERO
	return ((first as Vector2) + (second as Vector2)) * 0.5


func _emit_tap(screen_pos: Vector2) -> void:
	if _session == null:
		return
	var ground_tile := screen_to_tile(screen_pos)
	if not _placement_building_id.is_empty() \
			and _session.is_tile_in_bounds(ground_tile.x, ground_tile.y) \
			and _session.is_tile_unlocked(ground_tile.x, ground_tile.y) \
			and _session.get_building_at_tile(ground_tile.x, ground_tile.y).is_empty():
		# In placement mode let players build on an empty tile even if a tall
		# sprite in front partially covers it.
		tile_tapped.emit(ground_tile)
		return
	var building_id := building_at_screen(screen_pos)
	if not building_id.is_empty():
		var building_tile := _session.get_building_tile(building_id)
		if building_tile.x >= 0:
			tile_tapped.emit(building_tile)
			return
	if _session.is_tile_in_bounds(ground_tile.x, ground_tile.y):
		tile_tapped.emit(ground_tile)


func building_at_screen(screen_pos: Vector2) -> String:
	if _session == null:
		return ""
	var candidates: Array[Dictionary] = []
	for building_id in _session.data.building_ids:
		var level := _session.get_level(building_id)
		var construction := _session.get_construction_info(building_id)
		if level <= 0 and construction.is_empty():
			continue
		var tile := _session.get_building_tile(building_id)
		if tile.x < 0:
			continue
		var center := tile_to_screen(tile)
		var rect := _building_hit_rect(building_id, center, level)
		if rect.has_point(screen_pos):
			candidates.append({
				"id": building_id,
				"tile": tile,
				"y": rect.end.y,
				"area": rect.size.x * rect.size.y,
			})
	if candidates.is_empty():
		return ""
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ay := float(a.get("y", 0.0))
		var by := float(b.get("y", 0.0))
		if not is_equal_approx(ay, by):
			return ay > by
		return float(a.get("area", 0.0)) < float(b.get("area", 0.0))
	)
	return str(candidates[0].get("id", ""))


func _building_anchor(building_id: String, center: Vector2, level: int) -> Vector2:
	var z := _zoom
	if level <= 0:
		return Vector2(center.x, center.y - 150.0 * z)
	var texture: Texture2D = _textures.get(building_id)
	if texture != null:
		var level_scale := 1.0 + SPRITE_LEVEL_GROWTH * float(maxi(0, level - 1))
		var sprite_w := TILE_W * SPRITE_WIDTH_FACTOR * level_scale * z
		var sprite_h := _sprite_height(building_id, texture, sprite_w)
		var top_left := center - Vector2(sprite_w * 0.5, sprite_h * _sprite_anchor_y(building_id))
		return Vector2(center.x, top_left.y - 14.0 * z)
	var wall_h := (58.0 + 6.0 * float(maxi(0, level - 1))) * z
	return Vector2(center.x, center.y - wall_h * 1.8 - 12.0 * z)


func _building_bubble_center(anchor: Vector2) -> Vector2:
	return anchor + Vector2(34.0 * _zoom, -14.0 * _zoom)


func _bubble_tap_radius() -> float:
	return BUBBLE_RADIUS + 3.0


func _building_hit_rect(building_id: String, center: Vector2, level: int) -> Rect2:
	var z := _zoom
	var half_w := TILE_W * 0.5 * z
	var half_h := TILE_H * 0.5 * z
	var texture: Texture2D = _textures.get(building_id)
	if level <= 0:
		var site_anchor := _building_anchor(building_id, center, level)
		var site_rect := Rect2(
			center - Vector2(half_w * 0.75, 142.0 * z),
			Vector2(half_w * 1.5, 142.0 * z + half_h * 0.85)
		)
		return site_rect.merge(
			Rect2(site_anchor - Vector2(30.0 * z, 22.0 * z), Vector2(60.0 * z, 44.0 * z))
		)
	var rect: Rect2
	if texture != null:
		var level_scale := 1.0 + SPRITE_LEVEL_GROWTH * float(maxi(0, level - 1))
		var sprite_w := TILE_W * SPRITE_WIDTH_FACTOR * level_scale * z
		var sprite_h := _sprite_height(building_id, texture, sprite_w)
		var top_left := center - Vector2(sprite_w * 0.5, sprite_h * _sprite_anchor_y(building_id))
		rect = Rect2(
			top_left - Vector2(2.0, 26.0 * z),
			Vector2(sprite_w + 4.0, sprite_h + 26.0 * z + half_h * 0.35)
		)
	else:
		var wall_h := (58.0 + 6.0 * float(maxi(0, level - 1))) * z
		rect = Rect2(
			center - Vector2(half_w * 0.72, wall_h * 1.85 + 18.0 * z),
			Vector2(half_w * 1.44, wall_h * 1.85 + 18.0 * z + half_h * 0.85)
		)
	var anchor := _building_anchor(building_id, center, level)
	var bubble_center := _building_bubble_center(anchor)
	var bubble_radius := _bubble_tap_radius()
	var bubble_rect := Rect2(
		bubble_center - Vector2(bubble_radius, bubble_radius),
		Vector2(bubble_radius * 2.0, bubble_radius * 2.0)
	)
	return rect.merge(bubble_rect)


func _sync_walkers(force: bool) -> void:
	if _session == null:
		return
	var desired := clampi(_session.get_population(), 0, 12)
	while _walkers.size() > desired:
		_walkers.remove_at(_walkers.size() - 1)
	while _walkers.size() < desired:
		var start := _random_unlocked_tile()
		var target := _random_unlocked_tile()
		_walkers.append({
			"pos": Vector2(float(start.x), float(start.y)),
			"target": Vector2(float(target.x), float(target.y)),
			"speed": _rng.randf_range(0.35, 0.65),
			"wait": _rng.randf_range(0.0, 2.0),
			"color": _walkers.size() % WALKER_COLORS.size(),
			"phase": _rng.randf_range(0.0, TAU),
			"facing": 1.0,
			"force": force,
		})


func _random_unlocked_tile() -> Vector2i:
	if _session == null:
		return Vector2i.ZERO
	var grid := _session.data.world_grid_size
	for attempt in range(60):
		var x := _rng.randi_range(0, grid - 1)
		var y := _rng.randi_range(0, grid - 1)
		if _session.is_tile_unlocked(x, y):
			return Vector2i(x, y)
	return Vector2i(int(_grid_center()), int(_grid_center()))


func _update_walkers(delta: float) -> void:
	for walker in _walkers:
		var wait := float(walker.get("wait", 0.0))
		if wait > 0.0:
			walker["wait"] = maxf(0.0, wait - delta)
			continue
		var pos: Vector2 = walker.get("pos", Vector2.ZERO)
		var target: Vector2 = walker.get("target", pos)
		var to_target := target - pos
		if to_target.length() <= 0.04:
			walker["wait"] = _rng.randf_range(0.6, 2.6)
			var next_tile := _random_unlocked_tile()
			walker["target"] = Vector2(float(next_tile.x), float(next_tile.y))
			continue
		var step := float(walker.get("speed", 0.5)) * delta
		var movement := to_target.normalized() * minf(step, to_target.length())
		walker["pos"] = pos + movement
		walker["phase"] = float(walker.get("phase", 0.0)) + delta * 7.0
		walker["facing"] = 1.0 if movement.x >= 0.0 else -1.0


func _draw() -> void:
	if size.x <= 1.0 or size.y <= 1.0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), COLOR_BG)
	draw_circle(Vector2(size.x * 0.12, size.y * 0.12), size.x * 0.42, COLOR_HILL)
	draw_circle(Vector2(size.x * 0.92, size.y * 0.30), size.x * 0.34, COLOR_HILL)
	draw_circle(Vector2(size.x * 0.30, size.y * 0.96), size.x * 0.46, COLOR_HILL)
	if _session == null:
		return
	var font := _get_marker_font()
	var grid := _session.data.world_grid_size
	var building_tiles: Dictionary = {}
	for building_id in _session.data.building_ids:
		var tile := _session.get_building_tile(building_id)
		if tile.x >= 0:
			building_tiles[tile] = building_id
	_draw_tiles(grid, building_tiles)
	var drawables: Array[Dictionary] = _collect_decorations(grid, building_tiles)
	for building_id in _session.data.building_ids:
		var level := _session.get_level(building_id)
		var construction := _session.get_construction_info(building_id)
		if level <= 0 and construction.is_empty():
			continue
		var tile := _session.get_building_tile(building_id)
		if tile.x < 0:
			continue
		var screen_pos := tile_to_screen(tile)
		drawables.append({
			"y": screen_pos.y + TILE_H * 0.25 * _zoom,
			"type": "building",
			"id": building_id,
			"tile": tile,
			"pos": screen_pos,
			"level": level,
			"construction": construction,
		})
	for walker in _walkers:
		var tile_pos: Vector2 = walker.get("pos", Vector2.ZERO)
		var walker_screen := _tile_float_to_screen(tile_pos.x, tile_pos.y)
		drawables.append({
			"y": walker_screen.y,
			"type": "walker",
			"walker": walker,
			"pos": walker_screen,
		})
	drawables.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a.get("y", 0.0)) < float(b.get("y", 0.0))
	)
	for item in drawables:
		match str(item.get("type", "")):
			"tree":
				_draw_tree(item.get("pos", Vector2.ZERO), float(item.get("scale", 1.0)))
			"rock":
				_draw_rock(item.get("pos", Vector2.ZERO))
			"bush":
				_draw_bush(item.get("pos", Vector2.ZERO))
			"flower":
				_draw_flower(item.get("pos", Vector2.ZERO), item.get("color", Color.WHITE))
			"building":
				_draw_building(item, font)
			"walker":
				var walker_data: Dictionary = item.get("walker", {})
				_draw_walker(item.get("pos", Vector2.ZERO), walker_data)
	_draw_pulses(font)
	_draw_floating_texts(font)
	_draw_hover_and_placement(grid, building_tiles)


func _draw_tiles(grid: int, building_tiles: Dictionary) -> void:
	for tile_sum in range(0, grid * 2 - 1):
		for x in range(0, grid):
			var y := tile_sum - x
			if y < 0 or y >= grid:
				continue
			var tile := Vector2i(x, y)
			var pos := tile_to_screen(tile)
			var unlocked := _session.is_tile_unlocked(x, y)
			var has_building := building_tiles.has(tile)
			var top_color := COLOR_LOCKED_TOP if not unlocked else _grass_color(x, y)
			var side_color := COLOR_LOCKED_SIDE if not unlocked else COLOR_SOIL_SIDE
			if unlocked and PATH_TILES.has(tile) and not has_building:
				top_color = COLOR_DIRT
			var half_w := TILE_W * 0.5 * _zoom
			var half_h := TILE_H * 0.5 * _zoom
			var depth := 11.0 * _zoom
			var side_points := PackedVector2Array([
				pos + Vector2(-half_w, 0.0),
				pos + Vector2(0.0, half_h),
				pos + Vector2(0.0, half_h + depth),
				pos + Vector2(-half_w, depth),
			])
			draw_colored_polygon(side_points, side_color)
			var right_side := PackedVector2Array([
				pos + Vector2(0.0, half_h),
				pos + Vector2(half_w, 0.0),
				pos + Vector2(half_w, depth),
				pos + Vector2(0.0, half_h + depth),
			])
			draw_colored_polygon(right_side, side_color.darkened(0.12))
			var top := PackedVector2Array([
				pos + Vector2(0.0, -half_h),
				pos + Vector2(half_w, 0.0),
				pos + Vector2(0.0, half_h),
				pos + Vector2(-half_w, 0.0),
			])
			draw_colored_polygon(top, top_color)
			var outline := PackedVector2Array([
				pos + Vector2(0.0, -half_h),
				pos + Vector2(half_w, 0.0),
				pos + Vector2(0.0, half_h),
				pos + Vector2(-half_w, 0.0),
				pos + Vector2(0.0, -half_h),
			])
			draw_polyline(outline, COLOR_TILE_EDGE, maxf(1.0, 1.2 * _zoom), true)
			if not unlocked:
				_draw_locked_mark(pos, tile)


func _grass_color(x: int, y: int) -> Color:
	var checker := (x + y) % 2 == 0
	var base := COLOR_GRASS_A if checker else COLOR_GRASS_B
	var variation := float((x * 17 + y * 31) % 7) * 0.006
	return base.lightened(variation)


func _draw_locked_mark(pos: Vector2, tile: Vector2i) -> void:
	var hash_value := (tile.x * 7 + tile.y * 13) % 5
	if hash_value != 0:
		return
	var radius := 9.0 * _zoom
	draw_circle(pos + Vector2(0.0, -radius * 0.3), radius, Color(0.22, 0.26, 0.18, 0.55))
	draw_arc(
		pos + Vector2(0.0, -radius * 0.3),
		radius,
		0.0,
		TAU,
		16,
		Color(0.90, 0.88, 0.76, 0.55),
		1.6 * _zoom,
		true
	)
	draw_rect(
		Rect2(pos + Vector2(-radius * 0.45, -radius * 0.25), Vector2(radius * 0.9, radius * 0.65)),
		Color(0.90, 0.88, 0.76, 0.55)
	)


func _collect_decorations(grid: int, building_tiles: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for y in range(0, grid):
		for x in range(0, grid):
			var tile := Vector2i(x, y)
			if building_tiles.has(tile):
				continue
			var pos := tile_to_screen(tile)
			var unlocked := _session.is_tile_unlocked(x, y)
			var hash_value := (x * 37 + y * 53 + x * y * 7) % 11
			if not unlocked:
				if hash_value < 6:
					result.append({
						"y": pos.y + 2.0,
						"type": "tree",
						"pos": pos + Vector2(float((hash_value - 3)) * 8.0 * _zoom, 0.0),
						"scale": 0.85 + float(hash_value % 3) * 0.12,
					})
				elif hash_value == 6:
					result.append({
						"y": pos.y + 2.0,
						"type": "rock",
						"pos": pos,
					})
				continue
			if PATH_TILES.has(tile):
				continue
			if hash_value == 2:
				result.append({
					"y": pos.y + 1.0,
					"type": "tree",
					"pos": pos + Vector2(-10.0 * _zoom, -2.0 * _zoom),
					"scale": 0.65,
				})
			elif hash_value == 5:
				result.append({
					"y": pos.y + 1.0,
					"type": "bush",
					"pos": pos + Vector2(12.0 * _zoom, 4.0 * _zoom),
				})
			elif hash_value == 8:
				result.append({
					"y": pos.y + 1.0,
					"type": "flower",
					"pos": pos + Vector2(-14.0 * _zoom, 8.0 * _zoom),
					"color": Color(0.95, 0.78, 0.30, 1.0),
				})
			elif hash_value == 9:
				result.append({
					"y": pos.y + 1.0,
					"type": "flower",
					"pos": pos + Vector2(15.0 * _zoom, -4.0 * _zoom),
					"color": Color(0.90, 0.52, 0.52, 1.0),
				})
	return result


func _draw_tree(pos: Vector2, scale_value: float) -> void:
	var z := _zoom * scale_value
	var height := 52.0 * z
	_draw_ellipse(pos + Vector2(4.0 * z, 3.0 * z), Vector2(16.0 * z, 5.0 * z), COLOR_SHADOW)
	draw_rect(
		Rect2(pos + Vector2(-4.0 * z, -height * 0.45), Vector2(8.0 * z, height * 0.48)),
		Color(0.43, 0.30, 0.18, 1.0)
	)
	draw_circle(pos + Vector2(0.0, -height * 0.62), 18.0 * z, Color(0.24, 0.47, 0.27, 1.0))
	draw_circle(pos + Vector2(-11.0 * z, -height * 0.48), 13.0 * z, Color(0.30, 0.55, 0.31, 1.0))
	draw_circle(pos + Vector2(11.0 * z, -height * 0.50), 12.0 * z, Color(0.28, 0.52, 0.29, 1.0))
	draw_circle(pos + Vector2(-3.0 * z, -height * 0.78), 10.0 * z, Color(0.41, 0.66, 0.36, 1.0))


func _draw_rock(pos: Vector2) -> void:
	var z := _zoom
	_draw_ellipse(pos + Vector2(2.0 * z, 4.0 * z), Vector2(14.0 * z, 5.0 * z), COLOR_SHADOW)
	draw_circle(pos + Vector2(-4.0 * z, -2.0 * z), 9.0 * z, Color(0.55, 0.56, 0.52, 1.0))
	draw_circle(pos + Vector2(6.0 * z, 0.0), 7.0 * z, Color(0.63, 0.63, 0.58, 1.0))
	draw_circle(pos + Vector2(-5.0 * z, -5.0 * z), 4.0 * z, Color(0.73, 0.73, 0.68, 1.0))


func _draw_bush(pos: Vector2) -> void:
	var z := _zoom
	_draw_ellipse(pos + Vector2(2.0 * z, 4.0 * z), Vector2(13.0 * z, 4.5 * z), COLOR_SHADOW)
	draw_circle(pos + Vector2(-3.0 * z, -2.0 * z), 8.0 * z, Color(0.32, 0.56, 0.32, 1.0))
	draw_circle(pos + Vector2(5.0 * z, -1.0 * z), 7.0 * z, Color(0.38, 0.62, 0.36, 1.0))
	draw_circle(pos + Vector2(0.0, -6.0 * z), 6.0 * z, Color(0.44, 0.68, 0.40, 1.0))


func _draw_flower(pos: Vector2, color: Color) -> void:
	var z := _zoom
	draw_circle(pos + Vector2(0.0, 1.0 * z), 3.2 * z, color)
	draw_circle(pos, 1.6 * z, Color(1.0, 0.95, 0.72, 1.0))


func _draw_building(item: Dictionary, font: Font) -> void:
	var building_id := str(item.get("id", ""))
	var tile: Vector2i = item.get("tile", Vector2i.ZERO)
	var pos: Vector2 = item.get("pos", Vector2.ZERO)
	var level := int(item.get("level", 0))
	var construction: Dictionary = item.get("construction", {})
	var selected := tile == _selected_tile
	var z := _zoom
	var half_w := TILE_W * 0.5 * z
	var half_h := TILE_H * 0.5 * z
	if selected:
		_draw_diamond_outline(pos + Vector2(0.0, 5.0 * z), half_w + 4.0 * z, half_h + 3.0 * z, COLOR_SELECT, 3.2 * z)
	if level <= 0 and not construction.is_empty():
		_draw_construction_site(pos, construction, font)
		_draw_building_effects(
			building_id,
			tile,
			pos,
			_building_anchor(building_id, pos, level),
			construction,
			font
		)
		return
	var texture: Texture2D = _textures.get(building_id)
	var anchor := _building_anchor(building_id, pos, level)
	if texture != null:
		var level_scale := 1.0 + SPRITE_LEVEL_GROWTH * float(maxi(0, level - 1))
		var sprite_w := TILE_W * SPRITE_WIDTH_FACTOR * level_scale * z
		var sprite_h := _sprite_height(building_id, texture, sprite_w)
		var top_left := pos - Vector2(sprite_w * 0.5, sprite_h * _sprite_anchor_y(building_id))
		var modulate := Color(1, 1, 1, 1)
		if not construction.is_empty():
			modulate = Color(0.82, 0.82, 0.82, 0.92)
		draw_texture_rect(texture, Rect2(top_left, Vector2(sprite_w, sprite_h)), false, modulate)
	else:
		_draw_fallback_building(building_id, pos, half_w, half_h, level)
	_draw_building_effects(building_id, tile, pos, anchor, construction, font)
	if _session != null and _session.is_building_upgradable(building_id):
		_draw_upgrade_badge(anchor, z)


func _draw_upgrade_badge(anchor: Vector2, z: float) -> void:
	var badge_size := Vector2(44.0, 44.0)
	var center := anchor + Vector2(-32.0 * z, 18.0 * z)
	if _upgrade_badge_texture != null:
		draw_texture_rect(
			_upgrade_badge_texture,
			Rect2(center - badge_size * 0.5, badge_size),
			false,
			Color(1.0, 1.0, 1.0, 1.0)
		)
		return
	draw_circle(center, 22.0, COLOR_SELECT)
	draw_arc(center, 22.0, 0.0, TAU, 24, Color(0.29, 0.20, 0.10, 0.95), 4.0, true)
	var arrow := PackedVector2Array([
		center + Vector2(0.0, -13.0),
		center + Vector2(12.0, 1.0),
		center + Vector2(5.0, 1.0),
		center + Vector2(5.0, 13.0),
		center + Vector2(-5.0, 13.0),
		center + Vector2(-5.0, 1.0),
		center + Vector2(-12.0, 1.0),
	])
	draw_colored_polygon(arrow, Color(1.0, 0.97, 0.9, 1.0))


func _draw_fallback_building(
	building_id: String,
	pos: Vector2,
	half_w: float,
	half_h: float,
	_level: int
) -> void:
	var color_index := building_id.hash() % BUILDING_COLORS.size()
	if color_index < 0:
		color_index = -color_index
	var wall_color: Color = BUILDING_COLORS[color_index]
	var z := _zoom
	var wall_h := (58.0 + 6.0 * float(maxi(0, _level - 1))) * z
	var top_y := pos.y - wall_h
	_draw_ellipse(pos + Vector2(3.0 * z, 6.0 * z), Vector2(half_w * 0.62, half_h * 0.42), COLOR_SHADOW)
	var left_wall := PackedVector2Array([
		pos + Vector2(-half_w * 0.55, -wall_h * 0.4),
		pos + Vector2(0.0, 0.0),
		pos + Vector2(0.0, -wall_h),
		pos + Vector2(-half_w * 0.55, -wall_h * 1.4),
	])
	draw_colored_polygon(left_wall, wall_color.darkened(0.12))
	var right_wall := PackedVector2Array([
		pos + Vector2(0.0, 0.0),
		pos + Vector2(half_w * 0.55, -wall_h * 0.4),
		pos + Vector2(half_w * 0.55, -wall_h * 1.4),
		pos + Vector2(0.0, -wall_h),
	])
	draw_colored_polygon(right_wall, wall_color)
	var roof := PackedVector2Array([
		pos + Vector2(0.0, -wall_h * 1.75),
		pos + Vector2(half_w * 0.68, -wall_h * 1.2),
		pos + Vector2(0.0, -wall_h * 0.86),
		pos + Vector2(-half_w * 0.68, -wall_h * 1.2),
	])
	draw_colored_polygon(roof, Color(0.56, 0.28, 0.20, 1.0))
	draw_polyline(
		PackedVector2Array([roof[0], roof[1], roof[2], roof[3], roof[0]]),
		Color(0.28, 0.16, 0.10, 0.8),
		2.0 * z,
		true
	)
	draw_rect(
		Rect2(pos + Vector2(-6.0 * z, -wall_h * 0.62), Vector2(12.0 * z, wall_h * 0.62)),
		Color(0.26, 0.19, 0.13, 1.0)
	)
	draw_rect(
		Rect2(pos + Vector2(8.0 * z, -wall_h * 0.9), Vector2(10.0 * z, 10.0 * z)),
		Color(0.96, 0.85, 0.48, 0.9)
	)


func _draw_construction_site(pos: Vector2, construction: Dictionary, font: Font) -> void:
	var z := _zoom
	var half_w := TILE_W * 0.44 * z
	var half_h := TILE_H * 0.44 * z
	var base := PackedVector2Array([
		pos + Vector2(0.0, -half_h),
		pos + Vector2(half_w, 0.0),
		pos + Vector2(0.0, half_h),
		pos + Vector2(-half_w, 0.0),
	])
	draw_colored_polygon(base, Color(0.62, 0.46, 0.28, 0.92))
	var plank_color := Color(0.80, 0.63, 0.40, 0.95)
	for index in range(3):
		var offset := pos + Vector2(-half_w * 0.5 + float(index) * half_w * 0.5, -2.0 * z)
		var plank := PackedVector2Array([
			offset + Vector2(-10.0 * z, -6.0 * z),
			offset + Vector2(14.0 * z, -10.0 * z),
			offset + Vector2(20.0 * z, 4.0 * z),
			offset + Vector2(-4.0 * z, 8.0 * z),
		])
		draw_colored_polygon(plank, plank_color)
	var post := pos + Vector2(half_w * 0.34, -6.0 * z)
	draw_line(post, post + Vector2(0.0, -46.0 * z), Color(0.45, 0.31, 0.18, 1.0), 4.0 * z)
	var arm := post + Vector2(-16.0 * z, -42.0 * z)
	draw_line(arm, arm + Vector2(34.0 * z, 0.0), Color(0.45, 0.31, 0.18, 1.0), 4.0 * z)
	var remaining := int(ceilf(float(construction.get("remaining", 0.0))))
	var bar_center := pos + Vector2(0.0, -124.0 * z)
	_draw_bar(
		bar_center,
		92.0 * z,
		14.0 * z,
		float(construction.get("fraction", 0.0)),
		COLOR_CONSTRUCTION
	)
	_draw_text_centered(
		font,
		pos.x,
		bar_center.y - 12.0 * z,
		"%ds" % remaining,
		MARKER_FONT_SIZE,
		COLOR_CONSTRUCTION
	)


func _draw_building_effects(
	building_id: String,
	_tile: Vector2i,
	_pos: Vector2,
	anchor: Vector2,
	construction: Dictionary,
	font: Font
) -> void:
	var z := _zoom
	if not construction.is_empty():
		var remaining := int(ceilf(float(construction.get("remaining", 0.0))))
		_draw_bar(
			anchor,
			92.0 * z,
			14.0 * z,
			float(construction.get("fraction", 0.0)),
			COLOR_CONSTRUCTION
		)
		_draw_text_centered(
			font,
			anchor.x,
			anchor.y - 12.0 * z,
			"%ds" % remaining,
			MARKER_FONT_SIZE,
			COLOR_CONSTRUCTION
		)
		return
	var collection := _session.get_collection_info(building_id)
	if not bool(collection.get("eligible", false)):
		return
	var ready := int(collection.get("ready", 0))
	if ready > 0:
		var bubble_center := _building_bubble_center(anchor)
		var bubble_radius := BUBBLE_RADIUS + sin(_time * 5.0) * 3.0
		draw_circle(bubble_center, bubble_radius, COLOR_HARVEST)
		draw_arc(
			bubble_center,
			bubble_radius,
			0.0,
			TAU,
			28,
			Color(0.32, 0.22, 0.04, 0.95),
			4.0,
			true
		)
		_draw_text_centered(
			font,
			bubble_center.x,
			bubble_center.y + 12.0,
			str(ready),
			MARKER_FONT_SIZE,
			COLOR_HARVEST_TEXT
		)
		return
	if bool(collection.get("paused", false)):
		return
	var interval := maxf(0.001, float(collection.get("interval", 1.0)))
	var progress := clampf(float(collection.get("progress", 0.0)) / interval, 0.0, 1.0)
	if progress > 0.03:
		_draw_bar(anchor, 76.0 * z, 12.0 * z, progress, COLOR_COLLECT_PROGRESS)


func _draw_bar(center: Vector2, width: float, height: float, fraction: float, fill: Color) -> void:
	var rect := Rect2(center - Vector2(width * 0.5, height * 0.5), Vector2(width, height))
	draw_rect(rect, COLOR_BAR_BG)
	var fill_rect := Rect2(
		rect.position + Vector2(1.0, 1.0),
		Vector2((width - 2.0) * clampf(fraction, 0.0, 1.0), height - 2.0)
	)
	if fill_rect.size.x > 0.0:
		draw_rect(fill_rect, fill)


func _draw_walker(pos: Vector2, walker: Dictionary) -> void:
	var z := _zoom
	var color_index := int(walker.get("color", 0))
	if color_index < 0 or color_index >= WALKER_COLORS.size():
		color_index = 0
	var body_color: Color = WALKER_COLORS[color_index]
	var phase := float(walker.get("phase", 0.0))
	var moving := float(walker.get("wait", 0.0)) <= 0.0
	var bob := 0.0
	if moving:
		bob = sin(phase) * 1.6 * z
	_draw_ellipse(pos + Vector2(2.0 * z, 3.0 * z), Vector2(9.0 * z, 3.2 * z), COLOR_SHADOW)
	var leg_swing := sin(phase) * 3.2 * z if moving else 0.0
	var leg_color := Color(0.28, 0.24, 0.20, 1.0)
	draw_line(
		pos + Vector2(-3.0 * z, -8.0 * z + bob),
		pos + Vector2(-3.0 * z - leg_swing, 1.0 * z),
		leg_color,
		3.2 * z
	)
	draw_line(
		pos + Vector2(3.0 * z, -8.0 * z + bob),
		pos + Vector2(3.0 * z + leg_swing, 1.0 * z),
		leg_color,
		3.2 * z
	)
	draw_circle(pos + Vector2(0.0, -16.0 * z + bob), 8.0 * z, body_color)
	draw_circle(pos + Vector2(0.0, -27.0 * z + bob), 6.0 * z, Color(0.90, 0.75, 0.60, 1.0))
	draw_arc(
		pos + Vector2(0.0, -29.0 * z + bob),
		5.4 * z,
		PI,
		TAU,
		12,
		Color(0.28, 0.20, 0.14, 0.95),
		3.0 * z,
		true
	)


func _draw_pulses(font: Font) -> void:
	if _session == null:
		return
	for building_id in _pulses:
		var value := float(_pulses[building_id])
		var tile := _session.get_building_tile(str(building_id))
		if tile.x < 0:
			continue
		var pos := tile_to_screen(tile)
		var z := _zoom
		var radius := (26.0 + (1.0 - value) * 30.0) * z
		var color := Color(COLOR_SELECT.r, COLOR_SELECT.g, COLOR_SELECT.b, value * 0.85)
		_draw_diamond_outline(pos + Vector2(0.0, 8.0 * z), radius, radius * 0.5, color, 3.0 * z)


func _draw_floating_texts(font: Font) -> void:
	for entry in _floating_texts:
		var tile: Vector2i = entry.get("tile", Vector2i.ZERO)
		var age := float(entry.get("age", 0.0))
		var base_color: Color = entry.get("color", COLOR_SELECT)
		var alpha := clampf(1.0 - age / 1.4, 0.0, 1.0)
		var pos := tile_to_screen(tile) + Vector2(0.0, -92.0 * _zoom - age * 30.0 * _zoom)
		var color := Color(base_color.r, base_color.g, base_color.b, alpha)
		_draw_text_centered(
			font,
			pos.x,
			pos.y,
			str(entry.get("text", "")),
			MARKER_FONT_SIZE,
			color
		)


func _draw_hover_and_placement(grid: int, building_tiles: Dictionary) -> void:
	if _session == null:
		return
	var z := _zoom
	var half_w := TILE_W * 0.5 * z
	var half_h := TILE_H * 0.5 * z
	if not _placement_building_id.is_empty():
		for y in range(0, grid):
			for x in range(0, grid):
				var tile := Vector2i(x, y)
				if not _placeable_tiles.has(tile):
					continue
				var pos := tile_to_screen(tile)
				var fill := PackedVector2Array([
					pos + Vector2(0.0, -half_h),
					pos + Vector2(half_w, 0.0),
					pos + Vector2(0.0, half_h),
					pos + Vector2(-half_w, 0.0),
				])
				draw_colored_polygon(fill, COLOR_PLACE_VALID)
				_draw_diamond_outline(pos, half_w, half_h, COLOR_PLACE_EDGE, 2.4 * z)
	if _hover_tile.x >= 0 and _session.is_tile_in_bounds(_hover_tile.x, _hover_tile.y):
		var pos := tile_to_screen(_hover_tile)
		_draw_diamond_outline(pos, half_w, half_h, Color(1, 1, 1, 0.55), 1.8 * z)


func _draw_diamond_outline(
	center: Vector2,
	half_w: float,
	half_h: float,
	color: Color,
	width: float
) -> void:
	var points := PackedVector2Array([
		center + Vector2(0.0, -half_h),
		center + Vector2(half_w, 0.0),
		center + Vector2(0.0, half_h),
		center + Vector2(-half_w, 0.0),
		center + Vector2(0.0, -half_h),
	])
	draw_polyline(points, color, width, true)


func _draw_ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	var segments := 16
	for index in range(segments):
		var angle := TAU * float(index) / float(segments)
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_colored_polygon(points, color)


func _draw_text_centered(
	font: Font,
	center_x: float,
	baseline_y: float,
	text: String,
	font_size: int,
	color: Color
) -> void:
	if text.is_empty():
		return
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size)
	var position := Vector2(center_x - text_size.x * 0.5, baseline_y)
	draw_string(
		font,
		position + Vector2(2.0, 2.0),
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1.0,
		font_size,
		Color(0.02, 0.03, 0.02, 0.85)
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
