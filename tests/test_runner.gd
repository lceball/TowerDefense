extends SceneTree
## Headless test runner.
## Usage: godot --headless --path . --script res://tests/test_runner.gd
## Exit code 0 = all tests passed, 1 = at least one test or suite failed.

const TEST_DIR := "res://tests/"


func _initialize() -> void:
	_run_all.call_deferred()


func _run_all() -> void:
	await process_frame
	var files := _collect_test_files()
	var total_tests := 0
	var failed_tests := 0

	print("=== TowerDefense test run (%d suites) ===" % files.size())
	for file in files:
		var script: GDScript = load(TEST_DIR + file) as GDScript
		if script == null or not script.can_instantiate():
			failed_tests += 1
			total_tests += 1
			print("  FAIL %s -> suite could not be loaded (parse error or missing class)" % file)
			continue
		var methods := _collect_test_methods(script)
		if methods.is_empty():
			print("  WARN %s -> no test methods found" % file)
			continue
		for method in methods:
			total_tests += 1
			var instance: TestCase = script.new() as TestCase
			instance.tree = self
			instance.root = root
			instance._current_test = "%s::%s" % [file, method]
			instance.before_each()
			await instance.call(method)
			instance.after_each()
			if instance.failures.is_empty():
				print("  PASS %s" % instance._current_test)
			else:
				failed_tests += 1
				for failure in instance.failures:
					print("  FAIL %s" % failure)

	print("=== Result: %d tests, %d passed, %d failed ===" % [total_tests, total_tests - failed_tests, failed_tests])
	quit(1 if failed_tests > 0 else 0)


func _collect_test_files() -> Array[String]:
	var files: Array[String] = []
	var dir := DirAccess.open(TEST_DIR)
	if dir == null:
		return files
	for file_name in dir.get_files():
		if file_name.begins_with("test_") and file_name.ends_with(".gd") and file_name != "test_case.gd" and file_name != "test_runner.gd":
			files.append(file_name)
	files.sort()
	return files


func _collect_test_methods(script: GDScript) -> Array[String]:
	var methods: Array[String] = []
	var instance: Object = script.new()
	for info in instance.get_method_list():
		var method_name: String = info.name
		if method_name.begins_with("test_") and not methods.has(method_name):
			methods.append(method_name)
	methods.sort()
	return methods
