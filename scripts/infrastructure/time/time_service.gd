class_name TimeService
extends RefCounted


static func now_unix() -> float:
	return Time.get_unix_time_from_system()
