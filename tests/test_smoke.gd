extends "res://tests/test_case.gd"


func test_project_files_exist() -> void:
	assert_true(FileAccess.file_exists("res://project.godot"), "project.godot must exist")
	assert_true(
		ResourceLoader.exists("res://scenes/main/main.tscn"),
		"main scene must exist"
	)


func test_main_scene_instantiates() -> void:
	var scene: PackedScene = load("res://scenes/main/main.tscn")
	assert_true(scene != null, "main scene must load")
	if scene == null:
		return
	var instance: Node = scene.instantiate()
	assert_eq(instance.name, &"Main", "main node name")
	instance.free()
