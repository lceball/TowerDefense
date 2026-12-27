extends TestCase
## Tests für die neue Projektstruktur, Werkzeug-Verträge und Laufzeit-Optimierungen.
## Prüft: WaveBriefing-Extraktion, LOD-Schnittstelle (headless aus), Testprofile,
## Test-Runner-Auswahl (EB_TEST_SUITES/EB_TEST_LIST) und Vorhandensein der Tools.


const ENEMY_SCENE := preload("res://scenes/enemies/enemy_basic.tscn")


func _profile() -> Dictionary:
	var file := FileAccess.open("res://tests/test_profiles.json", FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	return parsed if parsed is Dictionary else {}


func _suite_names() -> Array:
	var names: Array = []
	var dir := DirAccess.open("res://tests/")
	if dir == null:
		return names
	for file_name in dir.get_files():
		if file_name.begins_with("test_") and file_name.ends_with(".gd") and file_name != "test_case.gd" and file_name != "test_runner.gd":
			names.append(file_name.substr(0, file_name.length() - 3))
	names.sort()
	return names


func test_wave_briefing_preview_matches_wave_data() -> void:
	var manager := WaveManager.new()
	tree.root.add_child(manager)
	manager.set_wave_definitions(GameData.WAVES)
	manager.reset()
	var preview := WaveBriefing.build_wave_preview(10, manager)
	check_eq(int(preview.get("wave", 0)), 10, "Wellennummer")
	check(int(preview.get("enemy_count", 0)) > 0, "Gegneranzahl vorhanden")
	check(str(preview.get("enemies_text", "")).contains("AT-AT"), "Boss in Gegnerliste")
	check(str(preview.get("boss_text", "")).contains("AT-AT"), "Boss-Hinweis")
	var counts: Dictionary = preview.get("route_counts", {})
	check(counts.has("main") and counts.size() == 1, "Routenverteilung: Level 1 nutzt nur den Hauptweg")
	var plain := WaveBriefing.routes_plain(counts, "Routen")
	check(plain.begins_with("Routen: "), "Klartext-Routen")
	var bb := WaveBriefing.routes_bbcode(counts, "Routen")
	check(bb.contains("[b]"), "BBCode-Routen")
	manager.queue_free()


func test_wave_briefing_event_text_states() -> void:
	check_eq(WaveBriefing.situation_event_text(null), "Kein aktives Ereignis.")
	var manager := DynamicEventManager.new()
	tree.root.add_child(manager)
	manager.reset()
	check_eq(WaveBriefing.situation_event_text(manager), "Kein aktives Ereignis.")
	manager.queue_free()


func test_enemy_lod_interface_is_safe_headless() -> void:
	var enemy := ENEMY_SCENE.instantiate() as Enemy
	tree.root.add_child(enemy)
	enemy.configure("stormtrooper", 0, "galactic_empire", "main")
	enemy.activate(1.0, 1.0)
	check(enemy._lod_should_show_visual(), "Headless: LOD blendet nie aus")
	check(not enemy._lod_is_far(), "Headless: kein Schatten-LOD")
	check(not enemy._visual._shadow_lod_far, "Schatten an nach Aktivierung")
	if enemy._visual._shadow_meshes.size() > 0:
		enemy._visual.set_shadow_lod(true)
		check(enemy._visual._shadow_lod_far, "Schatten-LOD aktiv")
		var mi: MeshInstance3D = enemy._visual._shadow_meshes[0]
		check_eq(mi.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "Schatten aus im Fern-LOD")
		enemy._visual.set_shadow_lod(false)
		check_eq(mi.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_ON, "Schatten wieder an")
	else:
		check(false, "Sturmtruppler sollte Schatten-Meshes besitzen")
	enemy.queue_free()


func test_health_bar_hidden_skip_is_position_stable() -> void:
	var enemy := ENEMY_SCENE.instantiate() as Enemy
	tree.root.add_child(enemy)
	enemy.configure("stormtrooper", 0, "galactic_empire", "main")
	enemy.activate(1.0, 1.0)
	enemy.set_always_show_health_bar(false)
	enemy._health_bar.visible = false
	var before := enemy._health_bar.position
	enemy._update_health_bar_position()
	check_eq(enemy._health_bar.position, before, "Versteckter Lebensbalken wird nicht positioniert")
	enemy.queue_free()


func test_test_profiles_are_consistent() -> void:
	var profiles := _profile()
	check(not profiles.is_empty(), "tests/test_profiles.json vorhanden")
	var suites := _suite_names()
	check(suites.size() >= 47, "mindestens 47 Suiten gefunden: %d" % suites.size())
	var modules: Dictionary = profiles.get("modules", {})
	check(modules.size() >= 8, "Module im Profil: %d" % modules.size())
	for module_id in modules:
		var module: Dictionary = modules[module_id]
		var module_suites: Array = module.get("suites", [])
		check(not module_suites.is_empty(), "Modul %s hat Suiten" % module_id)
		for suite in module_suites:
			check(suites.has(str(suite)), "Modul %s verweist auf vorhandene Suite %s" % [module_id, suite])
	var rules: Array = profiles.get("file_rules", [])
	check(rules.size() >= 20, "Dateiregeln vorhanden: %d" % rules.size())
	for raw in rules:
		var rule: Dictionary = raw
		check(str(rule.get("pattern", "")) != "", "Dateiregel mit Muster")
		var rule_suites: Variant = rule.get("suites", [])
		if rule_suites is String:
			check(rule_suites == "ALL", "Dateiregel %s: String nur ALL" % rule.get("pattern", "?"))
			continue
		check(rule_suites is Array, "Dateiregel %s: Suitenliste" % rule.get("pattern", "?"))
		for suite in rule_suites:
			if str(suite) == "@self":
				continue
			check(suites.has(str(suite)), "Dateiregel %s verweist auf vorhandene Suite %s" % [rule.get("pattern", "?"), suite])
	for group_key in ["integration", "full", "always"]:
		var group_value: Variant = profiles.get(group_key, [])
		if group_value is Array:
			for suite in group_value:
				check(suites.has(str(suite)), "Gruppe %s verweist auf vorhandene Suite %s" % [group_key, suite])


func test_profiles_cover_all_modules() -> void:
	var profiles := _profile()
	var modules: Dictionary = profiles.get("modules", {})
	for module_id in modules:
		check(profiles.get("modules", {}).has(module_id), "Modul %s definiert" % module_id)
	for key in ["always", "integration", "full", "modules", "file_rules"]:
		check(profiles.has(key), "Profilschlüssel %s vorhanden" % key)


func test_development_tools_exist() -> void:
	var expected := [
		"res://tools/dev/common.ps1",
		"res://tools/dev/changed_files.ps1",
		"res://tools/dev/select_tests.ps1",
		"res://tools/dev/quick_check.ps1",
		"res://tools/dev/module_test.ps1",
		"res://tools/dev/full_test.ps1",
		"res://tools/dev/project_report.ps1",
		"res://tools/qa/qa_base.gd",
		"res://tools/qa/qa_smoke.gd",
		"res://tools/qa/run_qa.ps1",
		"res://tools/performance/bench_runtime.gd",
		"res://tools/performance/run_bench.ps1",
		"res://docs/architecture/PROJECT_MAP.md",
		"res://docs/architecture/TASK_MAP.md",
		"res://docs/development/AI_WORKFLOW.md",
		"res://docs/development/TEST_WORKFLOW.md",
	]
	for path in expected:
		check(FileAccess.file_exists(path), "Datei vorhanden: %s" % path)


func test_runner_supports_listing_and_selection() -> void:
	var output: Array = []
	var args := ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", "res://tests/test_runner.gd"]
	OS.set_environment("EB_TEST_LIST", "1")
	OS.set_environment("EB_TEST_SUITES", "economy")
	OS.set_environment("EB_TEST_FILTER", "credit")
	var exit_code := OS.execute(OS.get_executable_path(), args, output, false)
	OS.unset_environment("EB_TEST_LIST")
	OS.unset_environment("EB_TEST_SUITES")
	OS.unset_environment("EB_TEST_FILTER")
	var text := "\n".join(output)
	check_eq(exit_code, 0, "Runner-Liste endet mit 0")
	check(text.contains("test_economy.gd"), "Suite test_economy wird aufgelistet")
	check(not text.contains("test_audio_system.gd"), "Nicht gewählte Suiten werden gefiltert")
	check(text.contains("=== Available: 1 suites"), "Genau eine Suite gewählt")
