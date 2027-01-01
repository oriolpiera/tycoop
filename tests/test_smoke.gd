extends "res://tests/test_case.gd"


func test_project_files_exist() -> void:
	assert_true(FileAccess.file_exists("res://project.godot"), "project.godot must exist")
	assert_true(
		FileAccess.file_exists("res://data/economy.json"),
		"economy data must exist"
	)
	var main_scene := str(ProjectSettings.get_setting("application/run/main_scene", ""))
	assert_true(not main_scene.is_empty(), "main scene must be configured")
	assert_true(ResourceLoader.exists(main_scene), "configured main scene must exist")


func test_main_scene_instantiates() -> void:
	var main_scene := str(ProjectSettings.get_setting("application/run/main_scene", ""))
	var scene: PackedScene = load(main_scene)
	assert_true(scene != null, "main scene must load")
	if scene == null:
		return
	var instance: Node = scene.instantiate()
	assert_eq(instance.name, &"SettlementScreen", "main node name")
	instance.free()
