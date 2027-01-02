extends "res://tests/test_case.gd"

const TOUCH_SCROLL_SCRIPT := preload("res://scripts/ui/touch_scroll_container.gd")
const TEST_SAVE_PATH := "user://test_touch_scroll_save.json"
const TEST_SETTINGS_PATH := "user://test_touch_scroll_settings.cfg"


func _cleanup() -> void:
	for suffix in ["", ".tmp", ".bak"]:
		var path: String = TEST_SAVE_PATH + str(suffix)
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	if FileAccess.file_exists(TEST_SETTINGS_PATH):
		DirAccess.remove_absolute(TEST_SETTINGS_PATH)


func _push_touch(tree: SceneTree, index: int, pos: Vector2, pressed: bool) -> void:
	var touch := InputEventScreenTouch.new()
	touch.index = index
	touch.position = pos
	touch.pressed = pressed
	tree.root.push_input(touch, true)


func _push_drag(tree: SceneTree, index: int, pos: Vector2, relative: Vector2) -> void:
	var drag := InputEventScreenDrag.new()
	drag.index = index
	drag.position = pos
	drag.relative = relative
	tree.root.push_input(drag, true)


func _drag_vertical(
	tree: SceneTree,
	start: Vector2,
	step_count: int,
	step: Vector2
) -> void:
	_push_touch(tree, 0, start, true)
	var pos := start
	for i in range(step_count):
		pos += step
		_push_drag(tree, 0, pos, step)
	_push_touch(tree, 0, pos, false)


func test_touch_scroll_container_vertical_drag_and_button_cancel() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	await tree.process_frame
	var scroll: ScrollContainer = TOUCH_SCROLL_SCRIPT.new()
	scroll.position = Vector2.ZERO
	scroll.size = Vector2(800, 600)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tree.root.add_child(scroll)
	var content := VBoxContainer.new()
	content.custom_minimum_size = Vector2(780, 3000)
	scroll.add_child(content)
	var button := Button.new()
	button.custom_minimum_size = Vector2(780, 200)
	button.text = "Tap"
	var clicks: Array[int] = [0]
	button.pressed.connect(func() -> void: clicks[0] += 1)
	content.add_child(button)
	for i in range(10):
		var panel := PanelContainer.new()
		panel.custom_minimum_size = Vector2(780, 200)
		content.add_child(panel)
	await tree.process_frame
	await tree.process_frame

	# Drag upward starting on a button and release inside the moved button:
	# scrolling works and the button press is cancelled.
	_drag_vertical(tree, Vector2(200, 150), 5, Vector2(0, -20))
	await tree.process_frame
	assert_true(scroll.scroll_vertical > 50, "vertical touch drag scrolls content")
	assert_eq(clicks[0], 0, "drag released inside button does not activate it")
	assert_true(not button.button_pressed, "dragged button is not left pressed")

	# Drag downward at the top (content cannot move) and release inside the
	# button: crossing the deadzone must still cancel the pending click.
	scroll.scroll_vertical = 0
	await tree.process_frame
	_drag_vertical(tree, Vector2(200, 60), 3, Vector2(0, 20))
	await tree.process_frame
	assert_eq(scroll.scroll_vertical, 0, "dragging down at top does not scroll")
	assert_eq(clicks[0], 0, "top-overdrag release inside button does not click")
	assert_true(not button.button_pressed, "top-overdrag button is not left pressed")

	# A normal tap still works.
	scroll.scroll_vertical = 0
	await tree.process_frame
	_push_touch(tree, 0, Vector2(200, 150), true)
	_push_touch(tree, 0, Vector2(200, 150), false)
	await tree.process_frame
	assert_eq(clicks[0], 1, "tap on button still activates it")

	# Small movement inside deadzone does not scroll.
	scroll.scroll_vertical = 0
	await tree.process_frame
	_push_touch(tree, 0, Vector2(200, 450), true)
	_push_drag(tree, 0, Vector2(200, 442), Vector2(0, -8))
	_push_touch(tree, 0, Vector2(200, 442), false)
	await tree.process_frame
	assert_eq(scroll.scroll_vertical, 0, "jitter inside deadzone does not scroll")

	# Drag starting on plain content also scrolls.
	_drag_vertical(tree, Vector2(200, 450), 5, Vector2(0, -20))
	await tree.process_frame
	assert_true(scroll.scroll_vertical > 0, "drag on content panel scrolls")
	assert_eq(clicks[0], 1, "content drag does not click a button")
	scroll.free()


func test_touch_scroll_container_horizontal_axis_and_disabled_vertical() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	await tree.process_frame
	var scroll: ScrollContainer = TOUCH_SCROLL_SCRIPT.new()
	scroll.position = Vector2.ZERO
	scroll.size = Vector2(400, 200)
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	tree.root.add_child(scroll)
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(2000, 180)
	scroll.add_child(row)
	await tree.process_frame
	await tree.process_frame
	_push_touch(tree, 0, Vector2(300, 100), true)
	for i in range(4):
		var pos := Vector2(300 - (i + 1) * 30, 100)
		_push_drag(tree, 0, pos, Vector2(-30, 0))
	_push_touch(tree, 0, Vector2(180, 100), false)
	await tree.process_frame
	assert_true(scroll.scroll_horizontal > 50, "horizontal touch drag scrolls row")
	var horizontal_after := scroll.scroll_horizontal
	# Vertical drag is ignored on a horizontally-only scroller.
	_drag_vertical(tree, Vector2(200, 100), 4, Vector2(0, -30))
	await tree.process_frame
	assert_eq(scroll.scroll_horizontal, horizontal_after,
		"vertical drag does not move horizontal scroller")
	scroll.free()


func test_screen_scroll_views_use_touch_scroll_container() -> void:
	_cleanup()
	var scene: PackedScene = load("res://scenes/settlement/settlement_screen.tscn")
	var screen: Control = scene.instantiate()
	screen.set("save_path", TEST_SAVE_PATH)
	screen.set("settings_path", TEST_SETTINGS_PATH)
	screen.call("_ready")
	for scroll in screen.find_children("*", "ScrollContainer", true, false):
		assert_eq((scroll as ScrollContainer).get_script(), TOUCH_SCROLL_SCRIPT,
			"screen ScrollContainer uses touch drag support")
	for view_key in [
		"_community_view",
		"_assembly_view",
		"_research_view",
		"_federation_view",
		"_settings_view",
	]:
		var view: Control = screen.get(view_key)
		assert_true(view != null and view.get_child_count() > 0,
			"%s has scroll content" % view_key)
		if view != null and view.get_child_count() > 0:
			assert_eq(view.get_child(0).get_script(), TOUCH_SCROLL_SCRIPT,
				"%s uses TouchScrollContainer" % view_key)
	screen.free()
	_cleanup()


func test_community_view_scrolls_by_touch_drag_in_screen() -> void:
	_cleanup()
	var tree := Engine.get_main_loop() as SceneTree
	await tree.process_frame
	var scene: PackedScene = load("res://scenes/settlement/settlement_screen.tscn")
	var screen: Control = scene.instantiate()
	screen.set("save_path", TEST_SAVE_PATH)
	screen.set("settings_path", TEST_SETTINGS_PATH)
	tree.root.add_child(screen)
	await tree.process_frame
	await tree.process_frame
	screen.call("_show_view", "community")
	await tree.process_frame
	await tree.process_frame
	var community_view: Control = screen.get("_community_view")
	var scroll: ScrollContainer = community_view.get_child(0)
	assert_true(scroll.get_v_scroll_bar().max_value > scroll.size.y,
		"community content is taller than the viewport")
	var rect := scroll.get_global_rect()
	var start := rect.position + Vector2(rect.size.x * 0.5, rect.size.y * 0.65)
	_drag_vertical(tree, start, 8, Vector2(0, -30))
	await tree.process_frame
	assert_true(scroll.scroll_vertical > 50,
		"touch drag scrolls Community tab in the screen")
	screen.free()
	_cleanup()