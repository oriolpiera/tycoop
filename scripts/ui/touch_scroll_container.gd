extends ScrollContainer
## ScrollContainer with touch-drag scrolling on Android.
##
## Godot's ScrollContainer only scrolls through its desktop scrollbar/wheel.
## This subclass tracks single-finger screen touches inside its visible rect,
## translates vertical/horizontal drags into scroll offset changes, and cancels
## any accidental button press once the finger leaves the tap deadzone.

const DRAG_DEADZONE := 24.0

var _touch_index := -1
var _touch_start := Vector2.ZERO
var _touch_last := Vector2.ZERO
var _touch_dragging := false
var _drag_remainder := Vector2.ZERO
var _injecting_cancel_drag := false


func _ready() -> void:
	set_process_input(true)


func _input(event: InputEvent) -> void:
	if _injecting_cancel_drag:
		return
	if event is InputEventScreenTouch:
		_handle_touch(event as InputEventScreenTouch)
	elif event is InputEventScreenDrag:
		_handle_drag(event as InputEventScreenDrag)


func _handle_touch(touch: InputEventScreenTouch) -> void:
	if touch.pressed:
		if _touch_index != -1 or not is_visible_in_tree():
			return
		if _is_on_scrollbar(touch.position):
			return
		if not get_global_rect().has_point(touch.position):
			return
		_touch_index = touch.index
		_touch_start = touch.position
		_touch_last = touch.position
		_touch_dragging = false
		_drag_remainder = Vector2.ZERO
		return
	if touch.index != _touch_index:
		return
	_touch_index = -1
	_touch_dragging = false
	_drag_remainder = Vector2.ZERO


func _handle_drag(drag: InputEventScreenDrag) -> void:
	if drag.index != _touch_index:
		return
	if not is_visible_in_tree():
		_touch_index = -1
		_touch_dragging = false
		return
	if not _touch_dragging:
		if drag.position.distance_to(_touch_start) < DRAG_DEADZONE:
			_touch_last = drag.position
			return
		_touch_dragging = true
		_cancel_pending_control_press()
	var delta := drag.position - _touch_last
	_touch_last = drag.position
	_apply_drag_delta(delta)
	get_viewport().set_input_as_handled()


func _apply_drag_delta(delta: Vector2) -> void:
	_drag_remainder += delta
	var step_x := 0
	var step_y := 0
	if horizontal_scroll_mode != SCROLL_MODE_DISABLED:
		step_x = int(_drag_remainder.x)
		_drag_remainder.x -= float(step_x)
	else:
		_drag_remainder.x = 0.0
	if vertical_scroll_mode != SCROLL_MODE_DISABLED:
		step_y = int(_drag_remainder.y)
		_drag_remainder.y -= float(step_y)
	else:
		_drag_remainder.y = 0.0
	if step_x != 0:
		scroll_horizontal -= step_x
	if step_y != 0:
		scroll_vertical -= step_y


func _cancel_pending_control_press() -> void:
	# Any Button under the initial touch has already received the press.
	# A single synthetic drag far outside clears its pressed/inside state so
	# releasing the finger after a scroll does not activate the button.
	_injecting_cancel_drag = true
	var cancel := InputEventScreenDrag.new()
	cancel.index = _touch_index
	cancel.position = Vector2(-100000.0, -100000.0)
	cancel.relative = Vector2.ZERO
	get_viewport().push_input(cancel)
	_injecting_cancel_drag = false


func _is_on_scrollbar(global_pos: Vector2) -> bool:
	var vertical_bar := get_v_scroll_bar()
	if vertical_bar != null and vertical_bar.visible \
			and vertical_bar.get_global_rect().has_point(global_pos):
		return true
	var horizontal_bar := get_h_scroll_bar()
	if horizontal_bar != null and horizontal_bar.visible \
			and horizontal_bar.get_global_rect().has_point(global_pos):
		return true
	return false
