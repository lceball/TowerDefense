extends TestCase
## Tests der Meister- und Abzweig-Ebene (Runde 5 „Konstellation“): alle 36 Meister
## (x5, x7, x10 je Zweig), alle 120 Fähigkeiten haben eine echte Wirkung, jede
## Gabelungsentscheidung ist im Panel exklusiv (x3/x8 und x4/x6), Meister schalten
## die höchste Modell-Ausführung frei, und Zurücksetzen nimmt die Wahl samt Aura zurück.

const MAIN_SCENE := preload("res://scenes/main.tscn")
const TEST_SETTINGS_PATH := "user://test_skill_master_settings.cfg"
const UNIT_TYPES: Array[String] = ["ahsoka", "anakin", "clone_trooper", "clone_heavy"]
const TOWER_POINT := Vector2(-11.0, -1.9)

var _game: Game = null


func after_each() -> void:
	if _game != null:
		root.remove_child(_game)
		_game.free()
		_game = null
		GameSettings.release_actions()
		OS.set_environment("EB_SETTINGS_PATH", "")
		if FileAccess.file_exists(TEST_SETTINGS_PATH):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS_PATH))
	Engine.time_scale = 1.0


# --- Helfer -------------------------------------------------------------------

func _prefix(tower_type: String) -> String:
	match tower_type:
		"ahsoka":
			return "ahsoka_"
		"anakin":
			return "anakin_"
		"clone_trooper":
			return "ct501_"
		_:
			return "ct212_"


## Pfad A: x1 → x2 → x3 → x4 → x5 (Meister x5).
func _path_a(prefix: String, letter: String) -> Array:
	var p := "%s%s" % [prefix, letter]
	return [p + "1", p + "2", p + "3", p + "4", p + "5"]


## Pfad B: x1 → x2 → x3 → x6 → x7 (Abzweig-Meister x7).
func _path_b(prefix: String, letter: String) -> Array:
	var p := "%s%s" % [prefix, letter]
	return [p + "1", p + "2", p + "3", p + "6", p + "7"]


## Pfad C: x1 → x2 → x8 → x9 → x10 (Langpfad-Meister x10).
func _path_c(prefix: String, letter: String) -> Array:
	var p := "%s%s" % [prefix, letter]
	return [p + "1", p + "2", p + "8", p + "9", p + "10"]


func _start_game() -> void:
	OS.set_environment("EB_SETTINGS_PATH", TEST_SETTINGS_PATH)
	if FileAccess.file_exists(TEST_SETTINGS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS_PATH))
	_game = MAIN_SCENE.instantiate() as Game
	root.add_child(_game)
	_game.settings.data["graphics"]["display_mode"] = "window"
	_game.start_new_game()
	_game.main_menu.close_instant()
	_game.camera.complete_transition()
	_game.economy.earn(100000)


func _place(type: String, point: Vector2 = TOWER_POINT) -> Tower:
	var ok := _game.place_tower_at(point, type)
	check(ok, "Turm %s muss auf %s baubar sein" % [type, str(point)])
	return _game.towers_root.get_child(_game.towers_root.get_child_count() - 1) as Tower


func _set_level(tower: Tower, level: int) -> void:
	var target_xp := SkillTrees.xp_for_level(level)
	tower.add_xp(float(target_xp - tower.progress.xp))


func _unlock(tower: Tower, ids: Array) -> void:
	for id in ids:
		check(tower.unlock_skill(str(id)), "%s: %s sollte freischaltbar sein" % [tower.get_type(), str(id)])


func _press_node(node_id: String) -> void:
	var panel := _game.get_skill_tree_panel()
	var button := panel.get_node_button(node_id)
	check_not_null(button, "Knotenbutton %s vorhanden" % node_id)
	if button != null:
		button.pressed.emit()


func _open_panel_for(tower: Tower) -> SkillTreePanel:
	_game.set_selected_tower(tower)
	var opened := _game.open_skill_tree(tower)
	check(opened, "Skill Tree muss sich öffnen")
	return _game.get_skill_tree_panel()


# ==============================================================================
# Daten: Meister, Pfade, Wirkung aller 120 Fähigkeiten
# ==============================================================================

func test_all_masters_are_tier5_leaves_of_nine_point_paths() -> void:
	var master_count := 0
	var path_count := 0
	for type in UNIT_TYPES:
		var prefix := _prefix(type)
		for bi in 3:
			var letter: String = str(["a", "b", "c"][bi])
			for path_ids in [_path_a(prefix, letter), _path_b(prefix, letter), _path_c(prefix, letter)]:
				if true:
					path_count += 1
					var master_id := str(path_ids[4])
					var master := SkillTrees.node(type, master_id)
					check(not master.is_empty(), "%s: Meister existiert" % master_id)
					check_eq(int(master.get("tier", 0)), 5, "%s: Meisterstufe 5" % master_id)
					check_eq(int(master.get("cost", 0)), 2, "%s: Meister kostet 2" % master_id)
					check_eq(SkillTrees.children_of(type, master_id), [] as Array[String], "%s ist ein Blatt" % master_id)
					var req := str(master.get("requires", ""))
					check_eq(req, str(path_ids[3]), "%s folgt auf den Capstone" % master_id)
					check(int(SkillTrees.node(type, req).get("tier", 0)) == 4, "%s: Voraussetzung ist Stufe 4" % master_id)
					var cost := 0
					for id in path_ids:
						cost += SkillTrees.node_cost(type, str(id))
					check_eq(cost, 9, "%s: kompletter Pfad kostet 9 Punkte" % master_id)
					check_eq(SkillTrees.branch_cost(type, bi), 9, "Zweigkosten 9")
					master_count += 1
	check_eq(path_count, 36, "4 Einheiten × 3 Zweige × 3 Meisterpfade")
	check_eq(master_count, 36, "36 Meisterfähigkeiten")


func test_every_node_has_a_real_effect_over_its_prerequisites() -> void:
	var checked := 0
	for type in UNIT_TYPES:
		for nid in SkillTrees.node_ids(type):
			var info := SkillTrees.node(type, nid)
			var req := str(info.get("requires", ""))
			var before_list: Array = []
			if not req.is_empty():
				before_list.append(req)
			var after_list: Array = before_list.duplicate()
			after_list.append(nid)
			var before := SkillTrees.modifiers_for(type, before_list)
			var after := SkillTrees.modifiers_for(type, after_list)
			var changed := false
			for key in after:
				if absf(float(after[key]) - float(before.get(key, 0.0))) > 0.000001:
					changed = true
					break
			check(changed, "%s (%s) verändert mindestens einen Modifikator" % [str(info.get("name", nid)), nid])
			checked += 1
	check_eq(checked, 120, "alle 120 Fähigkeiten geprüft")


func test_master_tooltips_name_tier_and_cap() -> void:
	for type in UNIT_TYPES:
		for bi in 3:
			var letter: String = str(["a", "b", "c"][bi])
			var prefix := _prefix(type)
			for path_ids in [_path_a(prefix, letter), _path_b(prefix, letter), _path_c(prefix, letter)]:
				var master_id := str(path_ids[4])
				var prereqs: Array = [path_ids[0], path_ids[1], path_ids[2], path_ids[3]]
				var lines := SkillTrees.tooltip_lines(type, master_id, prereqs)
				var text := "\n".join(lines)
				check(text.contains(str(SkillTrees.node_name(type, master_id))), "%s: Tooltip nennt den Namen" % master_id)
				check(text.contains("Kosten: 2 Skillpunkte"), "%s: Tooltip nennt 2 Punkte" % master_id)
				check(text.contains("Voraussetzung: %s (erfüllt)" % SkillTrees.node_name(type, str(path_ids[3]))), "%s: Voraussetzung erfüllt" % master_id)
				var owned_text := "\n".join(SkillTrees.tooltip_lines(type, master_id, prereqs + [master_id]))
				check(owned_text.contains("Status: bereits freigeschaltet"), "%s: Status aktiv" % master_id)
				check(text.contains("Einschränkung:"), "%s: Tooltip nennt eine Einschränkung" % master_id)


# ==============================================================================
# Panel: Gabelungsentscheidung für jede Einheit
# ==============================================================================

func test_panel_fork_choice_for_every_unit() -> void:
	_start_game()
	for type in UNIT_TYPES:
		var tower := _place(type)
		_set_level(tower, 10)
		var panel := _open_panel_for(tower)
		var prefix := _prefix(type)
		# Gabelung I: x3 wählen → x8 verschwindet, x4 und x6 werden sichtbar.
		_press_node(prefix + "a1")
		_press_node(prefix + "a2")
		check_eq(panel.get_next_node_ids(0), [prefix + "a3", prefix + "a8"] as Array[String], "%s: Gabelung I" % type)
		_press_node(prefix + "a3")
		check(not panel.is_visible_node(prefix + "a8"), "%s: x8 nach x3 gesperrt" % type)
		check_eq(panel.get_next_node_ids(0), [prefix + "a4", prefix + "a6"] as Array[String], "%s: Gabelung II" % type)
		_press_node(prefix + "a6")
		check(not panel.is_visible_node(prefix + "a4"), "%s: x4 nach x6 gesperrt" % type)
		check_eq(panel.get_next_node_ids(0), [prefix + "a7"] as Array[String], "%s: nur Abzweig-Meister x7" % type)
		_press_node(prefix + "a7")
		check_eq(panel.get_next_node_ids(0), [] as Array[String], "%s: Abzweig-Meister vollendet den Zweig" % type)
		check_eq(panel.get_branch_points_text(0), "9 / 9 P.")
		check_eq(tower.visual_tier(), 3, "%s: Meister schaltet Modell-Ausführung 3 frei" % type)
		# Zurücksetzen über den Bestätigungsdialog.
		panel.get_reset_button().pressed.emit()
		check(panel.get_confirm_visible(), "%s: Bestätigung nötig" % type)
		panel.get_confirm_button().pressed.emit()
		check(tower.progress.unlocked.is_empty(), "%s: zurückgesetzt" % type)
		check_eq(tower.visual_tier(), 1, "%s: Modell wieder Basis" % type)
		check_eq(panel.get_next_node_ids(0), [prefix + "a1"] as Array[String], "%s: Wurzel wieder offen" % type)
		# Langpfad C: x8 → x9 → x10.
		_press_node(prefix + "a1")
		_press_node(prefix + "a2")
		_press_node(prefix + "a8")
		check(not panel.is_visible_node(prefix + "a3"), "%s: x3 nach x8 gesperrt" % type)
		_press_node(prefix + "a9")
		_press_node(prefix + "a10")
		check_eq(panel.get_next_node_ids(0), [] as Array[String], "%s: Langpfad-Meister vollendet den Zweig" % type)
		check_eq(panel.get_branch_points_text(0), "9 / 9 P.")
		check_eq(tower.visual_tier(), 3, "%s: auch x10 hebt die Ausführung auf 3" % type)
		panel.get_close_button().pressed.emit()
		check(not panel.is_open())
		tower.queue_free()
		await tree.process_frame


# ==============================================================================
# Gameplay: Meister-Wirkung und Aura-Rücknahme beim Zurücksetzen
# ==============================================================================

func test_master_effects_and_aura_reset_in_game() -> void:
	_start_game()
	# 501st: Kettenfunk (Meister c5) überträgt die Markierung, Aura (c4) hilft Verbündeten.
	var officer := _place("clone_trooper", TOWER_POINT)
	_set_level(officer, 10)
	_unlock(officer, _path_a("ct501_", "c"))
	_game._refresh_support_auras()
	var ally := _place("clone_trooper", Vector2(-13.5, -1.9))
	_game._refresh_support_auras()
	check_almost_eq(ally.get_mod("damage_pct", 0.0), 0.10, 0.0001, "Einsatzleitung: +10 % Schaden für Verbündete")
	check_almost_eq(ally.get_mod("range_pct", 0.0), 0.06, 0.0001, "Einsatzleitung: +6 % Reichweite")
	check_almost_eq(float(officer.get_mod("mark_bonus", 0.0)), 0.24, 0.0001, "Markierung insgesamt +24 %")
	check_eq(officer.visual_tier(), 3, "Kettenfunk ist ein Meisterknoten")
	# Zurücksetzen entfernt die Aura beim Verbündeten wieder.
	officer.reset_skills()
	_game._refresh_support_auras()
	check_almost_eq(ally.get_mod("damage_pct", 0.0), 0.0, 0.0001, "Aura nach Reset weg")
	check_almost_eq(ally.get_mod("range_pct", 0.0), 0.0, 0.0001)
	check_eq(officer.visual_tier(), 1)
	officer.queue_free()
	ally.queue_free()
	await tree.process_frame
	# 212th: Schwerer Ionenblaster (Meister c10) erhöht Schaden und Feuertempo.
	var heavy := _place("clone_heavy", Vector2(-12.5, -1.9))
	_set_level(heavy, 10)
	_unlock(heavy, _path_c("ct212_", "c"))
	check_almost_eq(heavy.damage, 8.0 * 1.18, 0.0001, "Reaktor-Werkstatt: Schaden +18 %")
	check_almost_eq(heavy.fire_rate, 1.0 * 1.20, 0.0001, "Schwerer Ionenblaster: Feuertempo +20 % (Obergrenze)")
	check_eq(heavy.get_shot_count(), 1, "c-Pfad nutzt keine Zusatzschüsse")
	check_eq(heavy.visual_tier(), 3)
	heavy.queue_free()
	await tree.process_frame
	# Anakin: Auserwählter (Meister a10) erhöht Schaden und Boss-Schaden.
	var chosen := _place("anakin", Vector2(-3.0, -1.9))
	_set_level(chosen, 10)
	_unlock(chosen, _path_c("anakin_", "a"))
	check_almost_eq(chosen.damage, 34.0 * 1.22, 0.001, "Auserwählter: Schaden +22 % im Pfad C")
	check_almost_eq(float(chosen.get_mod("vs_boss_pct", 0.0)), 0.45, 0.0001, "Auserwählter: +45 % gegen Bosse")
	check(not bool(chosen.stats["sabre_throw"]), "Klingengewalt bleibt Nahkampf")
	check_eq(chosen.visual_tier(), 3)
