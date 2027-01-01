extends RefCounted
## Minimal project-native assertion base for headless tests.

var failures: Array[String] = []


func fail(message: String) -> void:
	failures.append(message)


func assert_true(condition: bool, message: String = "") -> void:
	if not condition:
		fail(_format("Expected condition to be true", message))


func assert_eq(actual: Variant, expected: Variant, message: String = "") -> void:
	if actual != expected:
		fail(_format("Expected %s, got %s" % [str(expected), str(actual)], message))


func assert_almost_eq(
	actual: float,
	expected: float,
	tolerance: float = 0.0001,
	message: String = ""
) -> void:
	if absf(actual - expected) > tolerance:
		fail(_format("Expected %s ± %s, got %s" % [
			str(expected),
			str(tolerance),
			str(actual),
		], message))


func _format(base: String, message: String) -> String:
	if message.is_empty():
		return base
	return "%s: %s" % [message, base]
