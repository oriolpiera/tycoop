extends SceneTree
## Headless test runner: godot --headless --path . -s res://tests/run_tests.gd

const TEST_DIR := "res://tests"


func _initialize() -> void:
	var total := 0
	var failed := 0
	var failures: Array[String] = []

	var files := DirAccess.get_files_at(TEST_DIR)
	files.sort()
	for file_name in files:
		if not file_name.begins_with("test_") or not file_name.ends_with(".gd"):
			continue
		var path := TEST_DIR.path_join(file_name)
		var script: Script = load(path)
		if script == null:
			failed += 1
			failures.append("%s: failed to load" % path)
			continue
		var test_case: RefCounted = script.new()
		for method in test_case.get_method_list():
			var method_name: String = method.name
			if not method_name.begins_with("test_"):
				continue
			total += 1
			test_case.failures.clear()
			var result: Variant = test_case.call(method_name)
			if result != null:
				await result
			if test_case.failures.is_empty():
				print("PASS  %s::%s" % [file_name, method_name])
			else:
				failed += 1
				print("FAIL  %s::%s" % [file_name, method_name])
				for failure in test_case.failures:
					failures.append("%s::%s: %s" % [file_name, method_name, failure])

	for failure in failures:
		print("  %s" % failure)
	print("\n%d test(s), %d failure(s)" % [total, failed])
	quit(1 if failed > 0 else 0)
