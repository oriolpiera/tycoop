class_name SettingsStore
extends RefCounted

const DEFAULT_PATH := "user://settings.cfg"

var ui_scale: float = 1.0
var sound_enabled: bool = true
var haptics_enabled: bool = true
var tutorial_enabled: bool = true


func load_from_file(path: String = DEFAULT_PATH) -> bool:
	var config := ConfigFile.new()
	if config.load(path) != OK:
		return false
	ui_scale = clampf(float(config.get_value("accessibility", "ui_scale", 1.0)), 0.8, 1.5)
	sound_enabled = bool(config.get_value("feedback", "sound_enabled", true))
	haptics_enabled = bool(config.get_value("feedback", "haptics_enabled", true))
	tutorial_enabled = bool(config.get_value("onboarding", "tutorial_enabled", true))
	return true


func save_to_file(path: String = DEFAULT_PATH) -> bool:
	var config := ConfigFile.new()
	config.set_value("accessibility", "ui_scale", ui_scale)
	config.set_value("feedback", "sound_enabled", sound_enabled)
	config.set_value("feedback", "haptics_enabled", haptics_enabled)
	config.set_value("onboarding", "tutorial_enabled", tutorial_enabled)
	return config.save(path) == OK
