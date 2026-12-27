extends SceneTree
## Headless test runner.
## Usage: godot --headless --path . --script res://tests/test_runner.gd
## Exit code 0 = all tests passed, 1 = at least one test or suite failed.
##
## Steuerung über Umgebungsvariablen (alles optional):
##   EB_TEST_SUITES  Kommaliste von Suiten ("test_enemy", "enemy" oder Muster "test_skill*").
##                   Leer = alle tests/test_*.gd.
##   EB_TEST_FILTER  Kommaliste von Methoden-Teilstrings (nur passende test_*-Methoden laufen).
##   EB_TEST_LIST    "1" = nur Suiten/Methoden auflisten und beenden (kein Testlauf).
##   EB_TEST_REPORT  Pfad für einen JSON-Bericht (Suiten, Tests, Fehler, Dauer).

const TEST_DIR := "res://tests/"
const RUNNER_FILES := ["test_case.gd", "test_runner.gd"]


func _initialize() -> void:
	_run_all.call_deferred()


func _parse_list(raw: String) -> Array[String]:
	var out: Array[String] = []
	for part in raw.split(",", false):
		var item := part.strip_edges()
		if not item.is_empty():
			out.append(item)
	return out


func _normalize_suite_name(raw: String) -> String:
	var name := raw.strip_edges().to_lower()
	if name.ends_with(".gd"):
		name = name.substr(0, name.length() - 3)
	if not name.begins_with("test_"):
		name = "test_" + name
	return name


func _select_files(all_files: Array[String], requested: Array[String]) -> Array[String]:
	if requested.is_empty():
		return all_files
	var selected: Array[String] = []
	var unmatched: Array[String] = []
	for raw in requested:
		var pattern := _normalize_suite_name(raw)
		var matched_any := false
		for file in all_files:
			var stem := file.substr(0, file.length() - 3)
			if stem.match(pattern) or stem == pattern:
				matched_any = true
				if not selected.has(file):
					selected.append(file)
		if not matched_any:
			unmatched.append(raw)
	if not unmatched.is_empty():
		print("  ERROR Unbekannte Testsuite(s): %s" % ", ".join(unmatched))
		selected.append("__UNKNOWN__:" + ",".join(unmatched))
	selected.sort()
	return selected


func _method_matches(method_name: String, filters: Array[String]) -> bool:
	if filters.is_empty():
		return true
	var lower := method_name.to_lower()
	for raw in filters:
		if lower.contains(raw.to_lower()):
			return true
	return false


func _run_all() -> void:
	await process_frame
	var all_files := _collect_test_files()
	var requested := _parse_list(OS.get_environment("EB_TEST_SUITES"))
	var filters := _parse_list(OS.get_environment("EB_TEST_FILTER"))
	var list_only := OS.get_environment("EB_TEST_LIST") == "1"
	var files := _select_files(all_files, requested)

	if not files.is_empty() and files[0].begins_with("__UNKNOWN__:"):
		print("=== Result: 1 tests, 0 passed, 1 failed ===")
		quit(1)
		return

	if list_only:
		var method_total := 0
		for file in files:
			var script: GDScript = load(TEST_DIR + file) as GDScript
			if script == null or not script.can_instantiate():
				print("%s LOAD_ERROR" % file)
				continue
			var methods := _collect_test_methods(script)
			var matching: Array[String] = []
			for method in methods:
				if _method_matches(method, filters):
					matching.append(method)
			method_total += matching.size()
			print("%s (%d tests): %s" % [file, matching.size(), ", ".join(matching)])
		print("=== Available: %d suites, %d matching tests ===" % [files.size(), method_total])
		quit(0)
		return

	var total_tests := 0
	var failed_tests := 0
	var run_started := Time.get_ticks_msec()
	var report_suites: Array = []

	print("=== TowerDefense test run (%d suites) ===" % files.size())
	for file in files:
		var suite_started := Time.get_ticks_msec()
		var suite_tests := 0
		var suite_failed := 0
		var script: GDScript = load(TEST_DIR + file) as GDScript
		if script == null or not script.can_instantiate():
			suite_failed += 1
			suite_tests += 1
			total_tests += 1
			failed_tests += 1
			print("  FAIL %s -> suite could not be loaded (parse error or missing class)" % file)
			report_suites.append({"suite": file, "tests": 1, "failed": 1, "ms": Time.get_ticks_msec() - suite_started})
			continue
		var methods := _collect_test_methods(script)
		var selected_methods: Array[String] = []
		for method in methods:
			if _method_matches(method, filters):
				selected_methods.append(method)
		if selected_methods.is_empty():
			if methods.is_empty():
				print("  WARN %s -> no test methods found" % file)
			continue
		for method in selected_methods:
			total_tests += 1
			suite_tests += 1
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
				suite_failed += 1
				for failure in instance.failures:
					print("  FAIL %s" % failure)
		var suite_ms := Time.get_ticks_msec() - suite_started
		print("  SUITE %s tests=%d failed=%d ms=%d" % [file, suite_tests, suite_failed, suite_ms])
		report_suites.append({"suite": file, "tests": suite_tests, "failed": suite_failed, "ms": suite_ms})

	var total_ms := Time.get_ticks_msec() - run_started
	print("=== Result: %d tests, %d passed, %d failed ===" % [total_tests, total_tests - failed_tests, failed_tests])
	print("=== Duration: %d ms ===" % total_ms)
	_write_report(report_suites, total_tests, failed_tests, total_ms)
	quit(1 if failed_tests > 0 else 0)


func _write_report(suites: Array, total_tests: int, failed_tests: int, total_ms: int) -> void:
	var report_path := OS.get_environment("EB_TEST_REPORT")
	if report_path.is_empty():
		return
	var report := {
		"timestamp": Time.get_datetime_string_from_system(),
		"suites": suites,
		"tests": total_tests,
		"passed": total_tests - failed_tests,
		"failed": failed_tests,
		"ms": total_ms,
	}
	var file := FileAccess.open(report_path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "  "))
		file.close()


func _collect_test_files() -> Array[String]:
	var files: Array[String] = []
	var dir := DirAccess.open(TEST_DIR)
	if dir == null:
		return files
	for file_name in dir.get_files():
		if file_name.begins_with("test_") and file_name.ends_with(".gd") and not RUNNER_FILES.has(file_name):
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
