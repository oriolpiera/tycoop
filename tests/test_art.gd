extends "res://tests/test_case.gd"

const DATA_PATH := "res://data/economy.json"


func test_all_building_sprites_are_present() -> void:
	var data := GameData.load_from_file(DATA_PATH)
	assert_true(data != null)
	if data == null:
		return
	for building_id in data.building_ids:
		var path := "res://assets/world/buildings/%s.png" % building_id
		assert_true(ResourceLoader.exists(path),
			"sprite exists for %s" % building_id)
		if ResourceLoader.exists(path):
			var texture: Resource = load(path)
			assert_true(texture is Texture2D, "sprite loads for %s" % building_id)
