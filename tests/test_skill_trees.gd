extends TestCase
## Tests des Skill-Tree-Systems (Runde 5 „Konstellation“): vier Bäume mit je drei
## Zweigen × zehn Holo-Knoten (120 Fähigkeiten), zwei Gabelungen je Zweig
## (x2 → x3/x8, x3 → x4/x6), drei Meisterpfade zu je 9 Punkten, XP/Level,
## Freischaltregeln, Modifikator-Obergrenzen, Tooltip-Texte, die neuen Angriffe
## (Lichtschwertwurf per Skill, Schockwelle/Nova), Freischalten im Panel,
## Darstellung ohne „Wolke“-Begriffe und das Konstellations-Layout ohne Überlappungen.

const MAIN_SCENE := preload("res://scenes/main.tscn")
const TOWER_SCENE := preload("res://scenes/towers/tower_basic.tscn")
const TEST_SETTINGS_PATH := "user://test_skill_trees_settings.cfg"
const UNIT_TYPES: Array[String] = ["ahsoka", "anakin", "clone_trooper", "clone_heavy"]
# Neue L1-Geometrie (27.12.2026): gerades Weststück bei z = −8,2 (x −17,2 … −12,4),
# Turm 2,6 m nördlich davon; alle Kampf-Testgegner liegen auf diesem Abschnitt.
const TOWER_POINT := Vector2(-14.2, -5.6)
const PATH_Z := -8.2
const TOL := 0.02

var _game: Game = null
var _extra: Array[Node] = []


func after_each() -> void:
	for node in _extra:
		if is_instance_valid(node):
			if node.get_parent() != null:
				node.get_parent().remove_child(node)
			node.free()
	_extra.clear()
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

func _make_tower(type: String) -> Tower:
	var tower := TOWER_SCENE.instantiate() as Tower
	tower.configure(type)
	root.add_child(tower)
	tower.set_physics_process(false)
	_extra.append(tower)
	return tower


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


## Pfad A: x1 → x2 → x3 → x4 → x5 (Capstone + Meister, 9 Punkte).
func _path_a(prefix: String, letter: String) -> Array:
	var p := "%s%s" % [prefix, letter]
	return [p + "1", p + "2", p + "3", p + "4", p + "5"]


## Pfad B: x1 → x2 → x3 → x6 → x7 (Abzweig nach Gabelung I, 9 Punkte).
func _path_b(prefix: String, letter: String) -> Array:
	var p := "%s%s" % [prefix, letter]
	return [p + "1", p + "2", p + "3", p + "6", p + "7"]


## Pfad C: x1 → x2 → x8 → x9 → x10 (Langpfad nach Gabelung I, 9 Punkte).
func _path_c(prefix: String, letter: String) -> Array:
	var p := "%s%s" % [prefix, letter]
	return [p + "1", p + "2", p + "8", p + "9", p + "10"]


func _with_path(tower_type: String, letter: String, path: String = "a", point: Vector2 = TOWER_POINT) -> Tower:
	var tower := _place(tower_type, point)
	_set_level(tower, 10)
	var prefix := _prefix(tower_type)
	var ids: Array = _path_a(prefix, letter)
	if path == "b":
		ids = _path_b(prefix, letter)
	elif path == "c":
		ids = _path_c(prefix, letter)
	_unlock(tower, ids)
	_game._refresh_support_auras()
	return tower


func _progress_at(x: float, z: float = PATH_Z) -> float:
	var curve := _game.map.path.curve
	var length := curve.get_baked_length()
	var best := 0.0
	var best_dist := INF
	for i in 2401:
		var t := length * float(i) / 2400.0
		var p := curve.sample_baked(t, true)
		var d := Vector2(p.x - x, p.z - z).length()
		if d < best_dist:
			best_dist = d
			best = t
	return best


func _spawn_at(type: String, px: float, pz: float, hp_mult: float = 1.0) -> Enemy:
	var enemy := _game.spawn_enemy(type, 1, hp_mult, 1.0, 0)
	enemy.set_physics_process(false)
	enemy.progress = _progress_at(px, pz)
	enemy.advance(0.0)
	return enemy


## Spawnt einen Gegner am Routenbeginn – sicher außerhalb aller Wirkungsradien.
func _spawn_far(type: String, hp_mult: float = 40.0) -> Enemy:
	var enemy := _game.spawn_enemy(type, 1, hp_mult, 1.0, 0)
	enemy.set_physics_process(false)
	enemy.progress = 0.0
	enemy.advance(0.0)
	return enemy


## Spawnt auf dem geraden Weststück der Level-1-Straße (x ist relative Testkoordinate).
func _spawn(type: String, x: float, hp_mult: float = 1.0) -> Enemy:
	return _spawn_at(type, x - 4.6, PATH_Z, hp_mult)


func _wipe_enemies() -> void:
	for enemy in _game.get_active_enemies():
		enemy.take_damage(10000000.0)
	for route_id in RouteData.ORDER:
		var route_path := _game.map.get_route_path(route_id)
		if route_path == null:
			continue
		for child in route_path.get_children():
			var e := child as Enemy
			if e != null and e.is_dying():
				e.advance(20.0)
	_game.projectile_pool.cancel_all()


func _active_projectiles() -> Array[Projectile]:
	var list: Array[Projectile] = []
	for node in _game.projectile_pool.get_node("Projectiles").get_children():
		var p := node as Projectile
		if p != null and p.is_active():
			list.append(p)
	return list


func _advance_projectile(projectile: Projectile, max_frames: int = 900) -> void:
	for i in max_frames:
		if not projectile.is_active():
			return
		projectile.advance(1.0 / 60.0)


## Feuert einen Schuss über den echten Game-Pfad ab und lässt das Projektil einschlagen.
func _fire_and_resolve(tower: Tower, target: Enemy, damage: float = -1.0) -> Projectile:
	var dmg := damage if damage >= 0.0 else tower.damage
	var before := _active_projectiles()
	_game._on_tower_fired(tower.get_muzzle_position(), target, dmg, tower)
	var after := _active_projectiles()
	var fired: Projectile = null
	for p in after:
		if not before.has(p):
			fired = p
	check_not_null(fired, "Schuss muss ein Projektil erzeugen")
	if fired != null:
		_advance_projectile(fired)
	return fired


## Ein Nahkampfangriff über den echten Pfad (Zähler, Nova, Rückstoß, Lähmung).
func _swing(tower: Tower, target: Enemy) -> float:
	tower._begin_attack()
	var dmg := tower._attack_damage()
	_game._resolve_sabre_melee(tower, target, tower.stats, dmg)
	return dmg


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


func _hit(base: float, armor: float, ion_bonus: float = 0.0) -> float:
	return GameData.hit_damage(base, armor, ion_bonus)


# ==============================================================================
# Datentests (ohne Szene)
# ==============================================================================

func test_tree_structure_120_unique_nodes() -> void:
	var total := 0
	var all_ids: Dictionary = {}
	var all_names: Dictionary = {}
	var all_desc: Dictionary = {}
	var expect_tier: Array[int] = [1, 2, 3, 4, 5, 4, 5, 3, 4, 5]
	var expect_cost: Array[int] = [1, 1, 2, 3, 2, 3, 2, 2, 3, 2]
	var expect_parent: Array[int] = [-1, 0, 1, 2, 3, 2, 5, 1, 7, 8]
	var expect_children: Array = [[1], [2, 7], [3, 5], [4], [], [6], [], [8], [9], []]
	for type in UNIT_TYPES:
		check(SkillTrees.has_tree(type), "%s hat einen Skill Tree" % type)
		var branches := SkillTrees.branches(type)
		check_eq(branches.size(), 3, "%s: drei Zweige" % type)
		check_eq(SkillTrees.node_ids(type).size(), 30, "%s: 30 Knoten" % type)
		for bi in branches.size():
			var b: Dictionary = branches[bi]
			check(not str(b.get("id", "")).is_empty() and not str(b.get("name", "")).is_empty(), "Zweig hat ID und Namen")
			check(not str(b.get("summary", "")).is_empty(), "%s/%s: Zusammenfassung" % [type, str(b["id"])])
			check(Color.html_is_valid(str(b.get("color", ""))), "%s/%s: gültige Farbe" % [type, str(b["id"])])
			check_eq(SkillTrees.branch_display_name(type, str(b["id"])), str(b["name"]))
			check_eq(SkillTrees.branch_index_of(type, str(b["id"])), bi)
			check_eq(SkillTrees.branch_cost(type, bi), 9, "%s/%s: Pfadkosten 9" % [type, str(b["id"])])
			var nodes: Array = b["nodes"]
			check_eq(nodes.size(), 10, "%s/%s: zehn Knoten" % [type, str(b["id"])])
			check_eq(SkillTrees.branch_roots(type, bi), [str(nodes[0]["id"])], "einzige Wurzel ist x1")
			var xids: Array[String] = []
			for n in nodes:
				xids.append(str(n["id"]))
			for i in nodes.size():
				var n: Dictionary = nodes[i]
				total += 1
				for key in ["id", "name", "glyph", "cost", "tier", "requires", "desc", "mods"]:
					check(n.has(key), "%s fehlt Schlüssel %s" % [str(n.get("id", "?")), key])
				var nid := str(n["id"])
				var nname := str(n["name"])
				var ndesc := str(n["desc"])
				check(not nid.is_empty() and not nname.is_empty() and not ndesc.is_empty(), "Knoten %d hat ID, Name, Beschreibung" % (i + 1))
				check(not all_ids.has(nid), "ID %s ist eindeutig" % nid)
				check(not all_names.has(nname), "Name %s ist eindeutig" % nname)
				check(not all_desc.has(ndesc), "Beschreibung von %s ist eindeutig" % nname)
				all_ids[nid] = true
				all_names[nname] = true
				all_desc[ndesc] = true
				check(n.get("mods", {}) is Dictionary and not (n["mods"] as Dictionary).is_empty(), "%s hat Modifikatoren" % nid)
				check_eq(int(n["tier"]), expect_tier[i], "%s: Stufe" % nid)
				check_eq(int(n["cost"]), expect_cost[i], "%s: Kosten" % nid)
				check(SkillTrees.TIER_TAGS.size() == 5 and int(n["tier"]) >= 1 and int(n["tier"]) <= 5)
				var want_req := "" if int(expect_parent[i]) < 0 else xids[int(expect_parent[i])]
				check_eq(str(n.get("requires", "")), want_req, "%s: Voraussetzung" % nid)
				check_eq(SkillTrees.node_name(type, nid), nname)
				check_eq(SkillTrees.node_cost(type, nid), int(n["cost"]))
				check(not SkillTrees.node_info(type, nid).is_empty())
				check_eq(SkillTrees.node(type, nid).get("branch_id", ""), str(b["id"]))
				var want_children: Array = []
				for ci in (expect_children[i] as Array):
					want_children.append(xids[int(ci)])
				check_eq(SkillTrees.children_of(type, xids[i]), want_children, "%s: Kinder" % xids[i])
	check_eq(total, 120, "vier Bäume × 3 Zweige × 10 Knoten = 120 Fähigkeiten")
	check_eq(all_ids.size(), 120)
	check_eq(all_names.size(), 120)
	check_eq(all_desc.size(), 120)
	# Alte Ausbau-Upgrades sind jetzt Skill-Knoten.
	check_eq(SkillTrees.node_name("clone_trooper", "ct501_b2"), "Doppelschütze")
	check_eq(SkillTrees.node_name("clone_trooper", "ct501_b8"), "Veteranen-Trupp")
	check_eq(SkillTrees.node_name("clone_heavy", "ct212_b6"), "Ionenwerfer")
	check_eq(SkillTrees.node_name("clone_heavy", "ct212_c10"), "Schwerer Ionenblaster")
	check_eq(SkillTrees.node_name("ahsoka", "ahsoka_b1"), "Lichtschwertwurf")
	check_eq(SkillTrees.node_name("ahsoka", "ahsoka_a7"), "Meisterin der Klingen")
	check_eq(SkillTrees.node_name("anakin", "anakin_a10"), "Auserwählter")
	check_eq(SkillTrees.node_name("anakin", "anakin_c1"), "Klingenwurf")


func _x(prefix: String, letter: String, index: int) -> String:
	return "%s%s%d" % [prefix, letter, index]


func test_fork_paths_exclusive_choices_and_skills() -> void:
	for type in UNIT_TYPES:
		var prefix := _prefix(type)
		for letter in ["a", "b", "c"]:
			check_eq(SkillTrees.children_of(type, _x(prefix, letter, 2)), [_x(prefix, letter, 3), _x(prefix, letter, 8)], "x2 gabelt in x3 und x8")
			check_eq(SkillTrees.children_of(type, _x(prefix, letter, 3)), [_x(prefix, letter, 4), _x(prefix, letter, 6)], "x3 gabelt in x4 und x6")
			check_eq(SkillTrees.children_of(type, _x(prefix, letter, 4)), [_x(prefix, letter, 5)])
			check_eq(SkillTrees.children_of(type, _x(prefix, letter, 6)), [_x(prefix, letter, 7)])
			check_eq(SkillTrees.children_of(type, _x(prefix, letter, 8)), [_x(prefix, letter, 9)])
			check_eq(SkillTrees.children_of(type, _x(prefix, letter, 9)), [_x(prefix, letter, 10)])
			check_eq(SkillTrees.children_of(type, _x(prefix, letter, 5)), [] as Array[String])
			check_eq(SkillTrees.children_of(type, _x(prefix, letter, 7)), [] as Array[String])
			check_eq(SkillTrees.children_of(type, _x(prefix, letter, 10)), [] as Array[String])
			# Exklusivität an beiden Gabelungen.
			check(SkillTrees.exclusive_sibling_owned(type, _x(prefix, letter, 8), [_x(prefix, letter, 3)]), "x8 gesperrt, wenn x3 gewählt wurde")
			check(SkillTrees.exclusive_sibling_owned(type, _x(prefix, letter, 3), [_x(prefix, letter, 8)]), "x3 gesperrt, wenn x8 gewählt wurde")
			check(SkillTrees.exclusive_sibling_owned(type, _x(prefix, letter, 4), [_x(prefix, letter, 6)]), "x4 gesperrt, wenn x6 gewählt wurde")
			check(SkillTrees.exclusive_sibling_owned(type, _x(prefix, letter, 6), [_x(prefix, letter, 4)]), "x6 gesperrt, wenn x4 gewählt wurde")
			check(not SkillTrees.exclusive_sibling_owned(type, _x(prefix, letter, 3), []), "ohne Wahl ist x3 frei")
			check(not SkillTrees.exclusive_sibling_owned(type, _x(prefix, letter, 5), [_x(prefix, letter, 4)]), "einziger Erbe x5 ist nie gesperrt")
			# Drei Meisterpfade zu je 9 Punkten.
			for path_ids in [_path_a(prefix, letter), _path_b(prefix, letter), _path_c(prefix, letter)]:
				var cost := 0
				for id in path_ids:
					cost += SkillTrees.node_cost(type, str(id))
				check_eq(cost, 9, "Pfad %s kostet 9 Punkte" % str(path_ids))
				check_eq(SkillTrees.points_in_branch(type, path_ids, SkillTrees.node(type, str(path_ids[0])).get("branch_id", "")), 9)


func test_xp_curve_levels_and_kill_values() -> void:
	var expected: Array[int] = [0, 60, 150, 280, 450, 660, 900, 1180, 1500, 1900]
	check_eq(SkillTrees.MAX_CHARACTER_LEVEL, 10)
	check_eq(SkillTrees.MAX_SKILL_POINTS, 9)
	for i in expected.size():
		check_eq(SkillTrees.xp_for_level(i + 1), expected[i], "XP-Schwelle Stufe %d" % (i + 1))
	check_eq(SkillTrees.max_xp(), 1900)
	check_eq(SkillTrees.level_for_xp(0), 1)
	check_eq(SkillTrees.level_for_xp(59), 1)
	check_eq(SkillTrees.level_for_xp(60), 2)
	check_eq(SkillTrees.level_for_xp(1899), 9)
	check_eq(SkillTrees.level_for_xp(1900), 10)
	check_eq(SkillTrees.level_for_xp(99999), 10)
	for lvl in range(1, 10):
		check_eq(SkillTrees.xp_span(lvl), expected[lvl] - expected[lvl - 1], "XP-Spanne %d→%d" % [lvl, lvl + 1])
	check_eq(SkillTrees.xp_span(10), 0)
	check_eq(SkillTrees.kill_xp("stormtrooper"), 8)
	check_eq(SkillTrees.kill_xp("atSt"), 25)
	check_eq(SkillTrees.kill_xp("atAt"), 400)
	check_eq(SkillTrees.kill_xp("unknown"), 0)


func test_tooltip_texts_for_all_nodes_and_new_attacks() -> void:
	for type in UNIT_TYPES:
		for nid in SkillTrees.node_ids(type):
			var info := SkillTrees.node(type, nid)
			var lines := SkillTrees.tooltip_lines(type, nid, [])
			check(lines.size() >= 7, "%s: Tooltip hat alle Pflichtzeilen" % nid)
			if lines.size() < 7:
				continue
			var text := "\n".join(lines)
			check_eq(lines[0], str(info["name"]))
			check(text.contains(str(info["desc"])), "%s: Beschreibung im Tooltip" % nid)
			var cost := int(info["cost"])
			check(text.contains("Kosten: %d Skillpunkt%s" % [cost, "" if cost == 1 else "e"]), "%s: Kosten" % nid)
			var req := str(info.get("requires", ""))
			if req.is_empty():
				check(text.contains("Voraussetzung: keine"), "%s: keine Voraussetzung" % nid)
			else:
				check(text.contains("Voraussetzung: %s (fehlt)" % SkillTrees.node_name(type, req)), "%s: Voraussetzung fehlt" % nid)
				var with_req := SkillTrees.tooltip_lines(type, nid, [req])
				check("\n".join(with_req).contains("Voraussetzung: %s (erfüllt)" % SkillTrees.node_name(type, req)))
			check(text.contains("Aktuell:"), "%s: Aktuell-Zeile" % nid)
			check(text.contains("Nach Freischaltung:"), "%s: Nach-Freischaltung-Zeile" % nid)
			check(text.contains("Einschränkung:"), "%s: Einschränkungs-Zeile" % nid)
			var owned_lines := SkillTrees.tooltip_lines(type, nid, [nid])
			check("\n".join(owned_lines).contains("Status: bereits freigeschaltet"), "%s: Status freigeschaltet" % nid)
			for key in (info["mods"] as Dictionary):
				check(not SkillTrees.format_mod(str(key), float(info["mods"][key])).is_empty(), "%s: Mod %s hat Text" % [nid, str(key)])
	# Tooltip des Lichtschwertwurfs und der Schockwelle.
	var throw_lines := "\n".join(SkillTrees.tooltip_lines("ahsoka", "ahsoka_b1", []))
	check(throw_lines.contains("Lichtschwertwurf freigeschaltet"), "Wurf-Tooltip nennt den freigeschalteten Angriff")
	check(throw_lines.contains("Nach Freischaltung: Lichtschwertwurf freigeschaltet"))
	var nova_lines := "\n".join(SkillTrees.tooltip_lines("ahsoka", "ahsoka_c4", ["ahsoka_c1", "ahsoka_c2", "ahsoka_c3"]))
	check(nova_lines.contains("Schockwelle: jeder 4. Angriff"), "Nova-Tooltip nennt Intervall")
	check(nova_lines.contains("Schockwellen-Radius 2.6 m"), "Nova-Tooltip nennt Radius")
	check(nova_lines.contains("Schockwellen-Schaden +40 %"), "Nova-Tooltip nennt Schadensanteil")
	check(nova_lines.contains("Schockwellen-Lähmung 0.45 s") or nova_lines.contains("Schockwellen-Lähmung 0,45 s") or nova_lines.contains("Schockwellen-Lähmung 0.45"), "Nova-Tooltip nennt Lähmung")
	check(nova_lines.contains("Einschränkung:") and nova_lines.contains("Schockwellen-Schaden"), "Nova-Tooltip nennt Obergrenze")
	var master_lines := "\n".join(SkillTrees.tooltip_lines("ahsoka", "ahsoka_c5", ["ahsoka_c1", "ahsoka_c2", "ahsoka_c3", "ahsoka_c4"]))
	check(master_lines.contains("Schockwellen-Radius 3.2 m"), "Machtkern-Tooltip kumuliert Radius")
	# Unbekannte Knoten liefern leere Listen.
	check(SkillTrees.tooltip_lines("ahsoka", "gibts_nicht", []).is_empty())
	check(SkillTrees.tooltip_lines("unknown", "x", []).is_empty())


func test_modifier_sums_caps_and_determinism() -> void:
	for type in UNIT_TYPES:
		var all_ids := SkillTrees.node_ids(type)
		var mods_a := SkillTrees.modifiers_for(type, all_ids)
		var rev := all_ids.duplicate()
		rev.reverse()
		var mods_b := SkillTrees.modifiers_for(type, rev)
		for key in mods_a:
			check_almost_eq(float(mods_a[key]), float(mods_b.get(key, 0.0)), 0.000001, "%s: %s ist reihenfolgeunabhängig" % [type, str(key)])
			if SkillTrees.CAPS.has(key):
				check(float(mods_a[key]) <= float(SkillTrees.CAPS[key]) + 0.000001, "%s: %s hält Obergrenze" % [type, str(key)])
	# Neue Schlüssel: Wurf-Freischaltung ist 0 oder 1, Nova-Werte respektieren ihre Caps.
	check_almost_eq(float(SkillTrees.modifiers_for("ahsoka", ["ahsoka_b1"])["unlock_throw"]), 1.0, 0.0001)
	check_almost_eq(float(SkillTrees.modifiers_for("ahsoka", ["ahsoka_b1", "ahsoka_b2"])["unlock_throw"]), 1.0, 0.0001, "unlock_throw wird gekappt")
	var nova_all := SkillTrees.modifiers_for("ahsoka", ["ahsoka_c1", "ahsoka_c2", "ahsoka_c3", "ahsoka_c4", "ahsoka_c5"])
	check_almost_eq(float(nova_all["nova_interval"]), 4.0, 0.001)
	check_almost_eq(float(nova_all["nova_radius"]), 3.2, 0.001)
	check_almost_eq(float(nova_all["nova_frac"]), 0.55, 0.001)
	check_almost_eq(float(nova_all["nova_stun"]), 0.65, 0.001)
	# Intervall-Schlüssel nehmen das Minimum.
	var both := SkillTrees.modifiers_for("ahsoka", ["ahsoka_a2", "ahsoka_a3", "ahsoka_a4", "ahsoka_a6"])
	check_almost_eq(float(both["strike_interval"]), 2.0, 0.001, "kleinstes Spezialintervall gewinnt")
	check_almost_eq(float(both["strike_bonus_pct"]), float(SkillTrees.CAPS["strike_bonus_pct"]), 0.001, "Spezialbonus am Cap")
	# Auren lassen sich mit denselben Regeln mischen.
	var merged := SkillTrees.merge_mods({"damage_pct": 0.5}, {"damage_pct": 0.3})
	check_almost_eq(float(merged["damage_pct"]), float(SkillTrees.CAPS["damage_pct"]), 0.001)
	check(SkillTrees.modifiers_for("unknown", ["x"]).is_empty())


# ==============================================================================
# Freischaltregeln, neue Angriffe und Gameplay-Wirkung
# ==============================================================================

func test_unlock_rules_fork_exclusion_and_reset() -> void:
	var t := _make_tower("ahsoka")
	_set_level(t, 10)
	check_eq(t.progress.available_points(), 9, "Stufe 10 gibt 9 Punkte")
	check(not t.unlock_skill("ahsoka_a2"), "Voraussetzung fehlt")
	check(not t.unlock_skill("gibts_nicht"), "unbekannter Knoten abgelehnt")
	_unlock(t, _path_a("ahsoka_", "a"))
	check_eq(t.progress.available_points(), 0, "Pfad A kostet alle 9 Punkte")
	check_eq(t.progress.spent_points(), 9)
	check(not t.unlock_skill("ahsoka_a6"), "Abzweig x6 gesperrt")
	check(not t.unlock_skill("ahsoka_a8"), "Gabelung I: x8 gesperrt")
	check_eq(t.reset_skills(), 9, "Zurücksetzen erstattet 9 Punkte")
	check(t.progress.unlocked.is_empty())
	check_eq(t.progress.available_points(), 9)
	_unlock(t, _path_c("ahsoka_", "a"))
	check_eq(t.progress.available_points(), 0, "Langpfad kostet alle 9 Punkte")
	check(not t.unlock_skill("ahsoka_a3"), "x3 ist durch x8 gesperrt")
	check(not t.unlock_skill("ahsoka_a6"), "x6 ohne Punkte gesperrt")
	# Auch der Abzweig x6/x7 ist exklusiv zu x4/x5.
	var u := _make_tower("clone_trooper")
	_set_level(u, 10)
	_unlock(u, ["ct501_b1", "ct501_b2", "ct501_b3", "ct501_b6"])
	check(not u.unlock_skill("ct501_b4"), "x4 gesperrt, wenn x6 gewählt wurde")
	check(not u.unlock_skill("ct501_b8"), "x8 gesperrt, wenn x3 gewählt wurde")
	# Fremde Knoten werden abgelehnt.
	var k := _make_tower("clone_trooper")
	_set_level(k, 10)
	check(not k.unlock_skill("ahsoka_b1"), "Knoten einer anderen Einheit abgelehnt")


func test_jedi_throw_by_skill_and_visual_tier() -> void:
	_start_game()
	var a := _place("ahsoka", TOWER_POINT)
	check_eq(str(a.stats["weapon_kind"]), "melee", "Ahsoka startet im Nahkampf")
	check(not bool(a.stats["sabre_throw"]), "kein Wurf ohne Skill")
	check_eq(a.visual_tier(), 1, "Modell-Ausführung startet als Basis")
	check_eq(a._visual.level, 1)
	check_almost_eq(a.attack_range, GameData.px(78.0), 0.0001, "Startreichweite ist Klingenreichweite")
	_set_level(a, 2)
	_unlock(a, ["ahsoka_b1"])
	check(bool(a.stats["sabre_throw"]), "Lichtschwertwurf durch Skill freigeschaltet")
	check_eq(str(a.stats["weapon_kind"]), "sabre")
	check_almost_eq(float(a.stats["range"]), GameData.px(165.0), 0.0001, "Wurfreichweite 165")
	check_almost_eq(float(a.stats["splash"]), GameData.px(42.0), 0.0001, "Wurfradius 42")
	check_eq(a.visual_tier(), 1, "Einstiegsknoten ändert das Modell noch nicht")
	check_eq(a._visual.level, 1)
	# Anakin: eigener Wurfknoten Klingenwurf (c1).
	var k := _place("anakin", Vector2(-3.0, -1.9))
	check_eq(str(k.stats["weapon_kind"]), "melee", "Anakin startet im Nahkampf")
	_set_level(k, 2)
	_unlock(k, ["anakin_c1"])
	check(bool(k.stats["sabre_throw"]), "Klingenwurf freigeschaltet")
	check_almost_eq(float(k.stats["range"]), GameData.px(175.0), 0.0001)
	check_almost_eq(float(k.stats["splash"]), GameData.px(48.0), 0.0001)
	# Modell-Ausführung steigt mit Capstone (Stufe 4) und Meister (Stufe 5).
	_set_level(k, 10)
	check_eq(k.progress.available_points(), 8, "ein Punkt bereits in c1 investiert")
	_unlock(k, ["anakin_c2", "anakin_c3", "anakin_c4"])
	check_eq(k.visual_tier(), 2, "Capstone (Stufe 4) hebt die Ausführung auf 2")
	check_eq(k._visual.level, 2, "Modell neu gebaut")
	_unlock(k, ["anakin_c5"])
	check_eq(k.progress.available_points(), 0)
	check_eq(k.visual_tier(), 3, "Meister (Stufe 5) hebt die Ausführung auf 3")
	check_eq(k._visual.level, 3)
	k.reset_skills()
	check_eq(k.visual_tier(), 1, "Zurücksetzen stellt die Basis wieder her")
	check_eq(k._visual.level, 1)
	check(not bool(k.stats["sabre_throw"]), "Nach Reset wieder reiner Nahkämpfer")


func test_ahsoka_paths_throw_cleave_and_nova() -> void:
	_start_game()
	# --- Zweig b "Machtwurf", Pfad A: Wurf, Fläche, Bremse, Jagdbonus ---
	var b := _with_path("ahsoka", "b", "a", Vector2(-10.0, -1.9))
	check(bool(b.stats["sabre_throw"]), "Wurf freigeschaltet")
	check_eq(str(b.stats["weapon_kind"]), "sabre")
	check_almost_eq(float(b.stats["splash"]), GameData.px(42.0) * 1.50, 0.001, "Wurfradius +50 % (Obergrenze)")
	check_almost_eq(b.damage, 26.0 * 1.05, 0.0001, "Schaden +5 %")
	check_eq(int(roundf(b.get_mod("strike_interval", 0.0))), 3)
	check_almost_eq(b.get_mod("strike_bonus_pct", 0.0), 0.45, 0.0001)
	check_almost_eq(b.get_mod("splash_slow_add", 0.0), 0.18, 0.0001)
	check_almost_eq(b.get_mod("splash_slow_duration", 0.0), 1.2, 0.0001)
	check_almost_eq(b.get_mod("vs_slowed_pct", 0.0), 0.30, 0.0001)
	var p1 := _spawn("stormtrooper", -8.0, 40.0)
	var p2 := _spawn("stormtrooper", -7.0, 40.0)
	var far := _spawn_far("stormtrooper", 40.0)
	b._attack_counter = 0
	b._begin_attack()
	var h1 := p1.health
	var h2 := p2.health
	_fire_and_resolve(b, p1, b._attack_damage())
	check_almost_eq(h1 - p1.health, 27.3, TOL, "Wurf trifft das Ziel mit vollem Schaden")
	check_almost_eq(h2 - p2.health, 27.3, TOL, "Wurf trifft den Umkreis mit vollem Schaden")
	check_eq(far.health, far.max_health, "Gegner außerhalb des Radius bleibt unberührt")
	check_almost_eq(p2.get_slow_factor(), 0.82, 0.001, "Wurf-Bremse 18 %")
	check_almost_eq(p2.get_slow_time_left(), 1.2, 0.001, "Wurf-Bremse 1,2 s")
	# Zweiter Wurf: Ziel ist gebremst → Wirbeljäger +30 %.
	b._attack_counter = 1
	b._begin_attack()
	h1 = p1.health
	_fire_and_resolve(b, p1, b._attack_damage())
	check_almost_eq(h1 - p1.health, 27.3 * 1.30, TOL, "Wirbeljäger +30 % gegen gebremste Gegner")
	# Dritter Angriff: Wirbelwurf +45 %.
	b._attack_counter = 2
	b._begin_attack()
	check(b.was_strike_attack(), "3. Angriff ist ein Wirbelwurf")
	h2 = p2.health
	_fire_and_resolve(b, p1, b._attack_damage())
	check_almost_eq(h2 - p2.health, 27.3 * 1.45 * 1.30, TOL, "Wirbelwurf +45 % plus Jagdbonus")
	_wipe_enemies()
	b.queue_free()
	await tree.process_frame
	# --- Zweig a "Shien-Klinge", Pfad C: Wirbel mit drei Zielen und Bremse ---
	var c := _with_path("ahsoka", "a", "c", Vector2(-12.5, -1.9))
	check_almost_eq(c.get_mod("cleave_frac", 0.0), 0.50, 0.0001, "Wirbelschaden 50 %")
	check_eq(int(roundf(c.get_mod("cleave_targets", 0.0))), 3, "drei Wirbelziele")
	check_almost_eq(c.get_mod("cleave_radius", 0.0), 2.80, 0.0001, "Wirbelradius 2,8 m")
	check_almost_eq(float(c.stats["armor_pierce"]), 0.75, 0.0001, "Rüstungsdurchdringung 60 % + 15")
	check_almost_eq(c.damage, 26.0 * 1.05, 0.0001, "Schaden +5 %")
	check_almost_eq(c.fire_rate, 1.7 * 1.12, 0.0001, "Feuertempo +12 %")
	check_almost_eq(c.get_mod("cleave_slow_add", 0.0), 0.20, 0.0001)
	var main := _spawn("stormtrooper", -8.0, 20.0)
	var n1 := _spawn("stormtrooper", -7.4, 20.0)
	var n2 := _spawn("stormtrooper", -7.0, 20.0)
	var n3 := _spawn("stormtrooper", -6.6, 20.0)
	var n4 := _spawn_far("stormtrooper", 20.0)
	c._attack_counter = 0
	var before := main.health
	_swing(c, main)
	check_almost_eq(before - main.health, c.damage, TOL, "Hauptziel voller Schaden")
	check_eq(main.get_slow_time_left(), 0.0, "Hauptziel wird nicht gebremst")
	for enemy in [n1, n2, n3]:
		var en := enemy as Enemy
		check_almost_eq(en.max_health - en.health, c.damage * 0.50, TOL, "Wirbelziel bekommt 50 %")
		check_almost_eq(en.get_slow_factor(), 0.80, 0.001, "Wirbel-Bremse 20 %")
		check_almost_eq(en.get_slow_time_left(), 1.0, 0.001, "Wirbel-Bremse 1 s")
	check_eq(n4.health, n4.max_health, "Gegner außerhalb 2,8 m bleibt unberührt")
	_wipe_enemies()
	c.queue_free()
	await tree.process_frame
	# --- Zweig c "Machtband", Pfad A: Rückstoß, Lähmung, neue Attacke Machtstoß ---
	var n := _with_path("ahsoka", "c", "a", TOWER_POINT)
	check_almost_eq(n.get_mod("nova_radius", 0.0), 3.2, 0.001, "Machtkern: Radius 2,6 + 0,6 m")
	check_almost_eq(n.get_mod("nova_frac", 0.0), 0.55, 0.001, "Machtkern: Schaden 40 + 15 %")
	check_almost_eq(n.get_mod("nova_stun", 0.0), 0.65, 0.001, "Machtkern: Lähmung 0,45 + 0,2 s")
	check_eq(int(roundf(n.get_mod("nova_interval", 0.0))), 4, "Machtstoß bei jedem 4. Angriff")
	check_almost_eq(n.get_mod("knock_distance", 0.0), 0.80, 0.0001, "Rückstoß 0,5 + 0,2 + 0,1 m")
	check_almost_eq(n.get_mod("stun_duration", 0.0), 0.70, 0.0001, "Lähmung 0,5 + 0,2 s")
	check_almost_eq(n.fire_rate, 1.7 * 1.05, 0.0001, "Feuertempo +5 %")
	var t0 := _spawn_at("stormtrooper", -12.5, PATH_Z, 40.0)
	var prog := t0.progress
	n._attack_counter = 0
	var hb := t0.health
	_swing(n, t0)
	check_almost_eq(hb - t0.health, n.damage, TOL, "Normaler Hieb voller Schaden")
	check_almost_eq(prog - t0.progress, 0.80, 0.001, "Gedankenanker: Rückstoß 0,8 m bei jedem Hieb")
	check_eq(t0.get_slow_time_left(), 0.0, "1. Hieb lähmt nicht")
	check(not n.was_nova_attack(), "1. Hieb ist kein Machtstoß")
	_wipe_enemies()
	var main2 := _spawn_at("stormtrooper", -13.0, PATH_Z, 40.0)
	var near1 := _spawn_at("stormtrooper", -13.6, PATH_Z, 40.0)
	var near2 := _spawn_at("stormtrooper", -12.4, PATH_Z, 40.0)
	var away := _spawn_far("stormtrooper", 40.0)
	n._attack_counter = 3
	var mh := main2.health
	var ha := near1.health
	var hb2 := near2.health
	_swing(n, main2)
	check(n.was_nova_attack(), "4. Angriff ist ein Machtstoß")
	check_almost_eq(mh - main2.health, n.damage, TOL, "Machtstoß: Hauptziel bekommt nur den Haupttreffer")
	check_almost_eq(ha - near1.health, n.damage * 0.55, TOL, "Machtstoß trifft Nachbarn mit 55 %")
	check_almost_eq(hb2 - near2.health, n.damage * 0.55, TOL, "Machtstoß trifft Nachbarn mit 55 %")
	check_eq(away.health, away.max_health, "Gegner außerhalb 3,2 m bleibt unberührt")
	for enemy in [main2, near1, near2]:
		var en := enemy as Enemy
		check(en.get_slow_time_left() >= 0.649, "Machtstoß lähmt (mindestens 0,65 s)")
		check_almost_eq(en.get_slow_factor(), 0.05, 0.001, "Lähmung: Tempo 5 %")


func test_anakin_paths_ramp_wurf_and_nova() -> void:
	_start_game()
	# --- Zweig b "Zornrausch", Pfad A: Wutstapel, späterer Verfall, Kriegsrausch ---
	var r := _with_path("anakin", "b", "a", TOWER_POINT)
	check(not bool(r.stats["sabre_throw"]), "Zornrausch enthält keinen Wurf")
	check_almost_eq(r.get_mod("ramp_step_pct", 0.0), 0.04, 0.0001)
	check_eq(int(roundf(r.get_mod("ramp_max", 0.0))), 8, "4 + 2 + 2 Wutstapel")
	check_almost_eq(r.get_mod("ramp_decay_add", 0.0), 1.5, 0.0001)
	check_almost_eq(r.damage, 34.0 * 1.14, 0.0001, "Schaden +14 %")
	check_almost_eq(r.fire_rate, 1.25 * 1.15, 0.0001, "Feuertempo +15 %")
	check_eq(int(roundf(r.get_mod("frenzy_max", 0.0))), 5)
	r._ramp_stacks = 0
	for i in 8:
		r._begin_attack()
	check_eq(r.get_ramp_stacks(), 8, "Wut steigt bis 8 Stapel")
	check_almost_eq(r._attack_damage(), r.damage * (1.0 + 8.0 * 0.04), 0.001, "8 Stapel = +32 %")
	r._begin_attack()
	check_eq(r.get_ramp_stacks(), 8, "Wut bleibt am Cap")
	r.advance(4.9)
	check_eq(r.get_ramp_stacks(), 8, "Wut hält 5 s (3,5 + 1,5)")
	r.advance(0.2)
	check_eq(r.get_ramp_stacks(), 0, "Wut verfällt nach 5 s")
	for i in 7:
		r.add_kill_frenzy()
	check_eq(r.get_frenzy_stacks(), 5, "Kriegsrausch max. 5 Stapel")
	check_almost_eq(r._attack_damage(), r.damage * (1.0 + 5.0 * 0.03), 0.001, "Rausch +15 %")
	r.advance(3.9)
	check_eq(r.get_frenzy_stacks(), 5, "Rausch hält 4 s")
	r.advance(0.2)
	check_eq(r.get_frenzy_stacks(), 0, "Rausch verfällt nach 4 s")
	_wipe_enemies()
	r.queue_free()
	await tree.process_frame
	# --- Zweig a "Klingengewalt", Pfad A: Panzerbrecher, Zornhieb, Finisher ---
	var a := _with_path("anakin", "a", "a", TOWER_POINT)
	check_almost_eq(float(a.stats["armor_pierce"]), 0.80, 0.0001, "60 % + 20 Prozentpunkte")
	check_almost_eq(a.damage, 34.0 * 1.08, 0.0001)
	check_almost_eq(a.get_mod("vs_armored_pct", 0.0), 0.15, 0.0001)
	check_almost_eq(a.get_mod("strike_bonus_pct", 0.0), 0.75, 0.0001, "Zornhieb +50 + 25 %")
	check_eq(int(roundf(a.get_mod("strike_interval", 0.0))), 3)
	check_almost_eq(a.get_mod("vs_boss_pct", 0.0), 0.32, 0.0001)
	check_almost_eq(a.get_mod("execute_pct", 0.0), 0.22, 0.0001)
	var t := _spawn_at("atSt", -15.0, PATH_Z, 30.0)
	var armor := t.get_armor()
	a._attack_counter = 0
	var before := t.health
	_swing(a, t)
	check_almost_eq(before - t.health, _hit(a.damage * 1.15, armor * 0.20), TOL, "Kraftprobe: +15 % gegen Panzer, 80 % Durchdringung")
	a._attack_counter = 2
	before = t.health
	var dmg := _swing(a, t)
	check(a.was_strike_attack(), "3. Angriff ist ein Zornhieb")
	check_almost_eq(dmg, a.damage * 1.75, 0.001, "Zornhieb +75 %")
	check_almost_eq(before - t.health, _hit(dmg * 1.15, armor * 0.20), TOL, "Zornhieb-Schaden")
	t.health = t.max_health * 0.30
	a._attack_counter = 0
	before = t.health
	_swing(a, t)
	check_almost_eq(before - t.health, _hit(a.damage * 1.15 * 1.22, armor * 0.20), TOL, "Henkershieb: +22 % unter 35 % Leben")
	_wipe_enemies()
	a.queue_free()
	await tree.process_frame
	# --- Zweig b, Langpfad C: Lodernde Wut → Zornklinge → Rasender Zorn ---
	var z := _with_path("anakin", "b", "c", TOWER_POINT)
	check_eq(int(roundf(z.get_mod("ramp_per_attack", 0.0))), 2, "Lodernde Wut: 2 Stapel je Angriff")
	check_eq(int(roundf(z.get_mod("ramp_max", 0.0))), 8, "4 + 2 + 1 + 1 Stapel")
	check_almost_eq(z.get_mod("strike_bonus_pct", 0.0), 0.50, 0.0001)
	check_almost_eq(z.damage, 34.0 * 1.10, 0.0001)
	check_almost_eq(z.fire_rate, 1.25 * 1.20, 0.0001, "Feuertempo +20 % (Obergrenze)")
	z._ramp_stacks = 0
	z._begin_attack()
	check_eq(z.get_ramp_stacks(), 2, "jeder Angriff baut 2 Wutstapel auf")
	_wipe_enemies()
	z.queue_free()
	await tree.process_frame
	# --- Zweig c "Machtbruch", Pfad A: Klingenwurf, Bremse, Lähmung, Machtbeben ---
	var c := _with_path("anakin", "c", "a", Vector2(-10.0, -1.9))
	check(bool(c.stats["sabre_throw"]), "Klingenwurf freigeschaltet")
	check_almost_eq(float(c.stats["splash"]), GameData.px(48.0) * 1.33, 0.001, "Wurfradius +33 %")
	check_almost_eq(c.damage, 34.0 * 1.12, 0.0001, "Schaden +12 %")
	check_almost_eq(c.get_mod("splash_slow_add", 0.0), 0.22, 0.0001)
	check_almost_eq(c.get_mod("splash_slow_duration", 0.0), 1.5, 0.0001)
	check_almost_eq(c.get_mod("splash_stun", 0.0), 0.55, 0.0001)
	check_almost_eq(c.get_mod("splash_knock", 0.0), 0.75, 0.0001)
	check_almost_eq(c.get_mod("nova_radius", 0.0), 2.8, 0.001)
	check_almost_eq(c.get_mod("nova_frac", 0.0), 0.45, 0.001)
	check_almost_eq(c.get_mod("nova_stun", 0.0), 0.30, 0.001)
	check_eq(int(roundf(c.get_mod("nova_interval", 0.0))), 4)
	var p1 := _spawn_at("stormtrooper", -13.5, PATH_Z, 40.0)
	var p2 := _spawn_at("stormtrooper", -14.3, PATH_Z, 40.0)
	var far := _spawn_far("stormtrooper", 40.0)
	var prog := p1.progress
	c._attack_counter = 3
	c._begin_attack()
	check(c.was_nova_attack(), "4. Angriff ist ein Machtbeben")
	var h1 := p1.health
	var h2 := p2.health
	_fire_and_resolve(c, p1, c._attack_damage())
	check_almost_eq(h1 - p1.health, c.damage * 1.45, TOL, "Machtbeben: Wurfschaden plus 45 % Nova")
	check_almost_eq(h2 - p2.health, c.damage * 1.45, TOL, "Machtbeben trifft den Umkreis")
	check_eq(far.health, far.max_health, "Gegner außerhalb bleibt unberührt")
	check_almost_eq(prog - p1.progress, 0.75, 0.001, "Zorn-Druckwelle: Rückstoß 0,75 m")
	check_almost_eq(p2.get_slow_time_left(), 0.30, 0.001, "Machtbeben lähmte zuletzt 0,3 s")
	check_almost_eq(p2.get_slow_factor(), 0.05, 0.001, "Lähmung: Tempo 5 %")


func test_clone_trooper_paths_shots_mark_aura_and_schrapnell() -> void:
	_start_game()
	# --- Zweig b "Sturmfeuer", Pfad A: Doppelschütze, Dauerfeuer, Schockmunition ---
	var s := _with_path("clone_trooper", "b", "a", TOWER_POINT)
	check_eq(s.get_shot_count(), 3, "Doppelschütze + Dauerfeuer = 3 Schüsse je Salve")
	check_almost_eq(s.damage, 9.0 * 1.06, 0.0001)
	check_almost_eq(s.fire_rate, 2.2 * 1.20, 0.0001)
	check_almost_eq(s.attack_range, GameData.px(130.0) * 1.10, 0.0001)
	check_eq(int(roundf(s.get_mod("stun_interval", 0.0))), 4)
	check_almost_eq(s.get_mod("stun_duration", 0.0), 0.35, 0.0001)
	s._attack_counter = 0
	s._begin_attack()
	check(not s.was_strike_attack(), "1. Schuss normal")
	s._attack_counter = 2
	s._begin_attack()
	check(s.was_strike_attack(), "3. Schuss ist ein Feuerstoß")
	check_almost_eq(s._attack_damage(), s.damage * 1.55, 0.001)
	check(not s.was_nova_attack(), "kein Schrapnell in diesem Pfad")
	_wipe_enemies()
	s.queue_free()
	await tree.process_frame
	# --- Zweig b, Langpfad C: Veteranen-Trupp, Schrapnellschuss, Elite der Republik ---
	var n := _with_path("clone_trooper", "b", "c", TOWER_POINT)
	check_eq(n.get_shot_count(), 3, "Doppelschütze + Veteranen-Trupp = 3 Schüsse")
	check_almost_eq(n.get_mod("nova_radius", 0.0), 3.0, 0.001, "Schrapnell: 2,4 + 0,6 m")
	check_almost_eq(n.get_mod("nova_frac", 0.0), 0.60, 0.001, "Schrapnell: 50 + 10 %")
	check_eq(int(roundf(n.get_mod("nova_interval", 0.0))), 4, "jeder 4. Schuss")
	check_almost_eq(n.get_mod("nova_stun", 0.0), 0.0, 0.0001, "Schrapnell betäubt nicht")
	check_almost_eq(n.damage, 9.0, 0.0001, "kein Schadensbonus in diesem Pfad")
	var t := _spawn("stormtrooper", -8.0, 40.0)
	var t2 := _spawn("stormtrooper", -8.8, 40.0)
	var tfar := _spawn_far("stormtrooper", 40.0)
	n._attack_counter = 3
	n._begin_attack()
	check(n.was_nova_attack(), "4. Schuss ist ein Schrapnellschuss")
	var ht := t.health
	var h2 := t2.health
	_fire_and_resolve(n, t, n._attack_damage())
	check_almost_eq(ht - t.health, 9.0, TOL, "Schrapnell: Hauptziel bekommt den Haupttreffer")
	check_almost_eq(h2 - t2.health, 9.0 * 0.60, TOL, "Schrapnell trifft Nachbarn mit 60 %")
	check_eq(tfar.health, tfar.max_health, "Gegner außerhalb 3,0 m bleibt unberührt")
	_wipe_enemies()
	n.queue_free()
	await tree.process_frame
	# --- Zweig c "Kommando-Netz", Pfad A: Markierung, Bremse, Aura, Kettenfunk ---
	var m := _with_path("clone_trooper", "c", "a", TOWER_POINT)
	check_almost_eq(m.get_mod("mark_bonus", 0.0), 0.24, 0.0001, "Markierung 10 + 6 + 8 %")
	check_almost_eq(m.get_mod("mark_duration_add", 0.0), 5.5, 0.0001, "Markierung 2,5 + 1 + 1,5 + 0,5 s")
	check_almost_eq(m.get_mod("mark_slow_add", 0.0), 0.22, 0.0001)
	check_almost_eq(m.get_mod("mark_slow_duration", 0.0), 1.5, 0.0001)
	check_almost_eq(m.get_mod("aura_radius", 0.0), 7.0, 0.0001)
	check_almost_eq(m.get_mod("aura_fire_rate_pct", 0.0), 0.08, 0.0001)
	check_almost_eq(m.get_mod("aura_damage_pct", 0.0), 0.10, 0.0001)
	check_almost_eq(m.get_mod("aura_range_pct", 0.0), 0.06, 0.0001)
	check_almost_eq(m.get_mod("mark_spread_radius", 0.0), 3.0, 0.0001)
	check_almost_eq(m.get_mod("mark_spread_duration", 0.0), 3.0, 0.0001)
	var ally := _place("clone_trooper", Vector2(-13.5, -1.9))
	_game._refresh_support_auras()
	check_almost_eq(ally.get_mod("damage_pct", 0.0), 0.10, 0.0001, "Aura: +10 % Schaden")
	check_almost_eq(ally.get_mod("range_pct", 0.0), 0.06, 0.0001, "Aura: +6 % Reichweite")
	check_almost_eq(ally.get_mod("fire_rate_pct", 0.0), 0.08, 0.0001, "Aura: +8 % Feuertempo")
	check_almost_eq(ally.damage, 9.0 * 1.10, 0.0001)
	check_almost_eq(m.get_mod("damage_pct", 0.0), 0.0, 0.0001, "Spender erhält die eigene Aura nicht")
	var victim := _spawn("stormtrooper", -8.0, 40.0)
	var bystander := _spawn("stormtrooper", -8.8, 40.0)
	m._attack_counter = 0
	m._begin_attack()
	_fire_and_resolve(m, victim, m._attack_damage())
	check(victim.is_marked(), "Zielaufschaltung markiert das Ziel")
	check_almost_eq(victim.get_mark_bonus(), 0.24, 0.0001)
	check_almost_eq(victim.get_mark_time_left(), 5.5, 0.001, "Markierung hält 5,5 s")
	check_almost_eq(victim.get_slow_factor(), 0.78, 0.001, "Schwächungssalve bremst 22 %")
	check_almost_eq(victim.get_slow_time_left(), 1.5, 0.001)
	check(not bystander.is_marked(), "Nachbar noch nicht markiert")
	# Kettenfunk: Tod eines markierten Ziels überträgt die Markierung.
	victim.health = 1.0
	m._attack_counter = 1
	m._begin_attack()
	_fire_and_resolve(m, victim, m._attack_damage())
	check(not victim.is_alive(), "markiertes Ziel stirbt")
	check(bystander.is_marked(), "Kettenfunk überträgt die Markierung auf Nachbarn")
	check_almost_eq(bystander.get_mark_bonus(), 0.24, 0.0001)
	check_almost_eq(bystander.get_mark_time_left(), 3.0, 0.001, "Kettenfunk 3 s")


func test_clone_heavy_paths_ion_nova_and_aura() -> void:
	_start_game()
	# --- Zweig b "Ionensturm", Langpfad C: Ionenbonus, Bremse, Ionen-Nova ---
	var i := _with_path("clone_heavy", "b", "c", TOWER_POINT)
	check_almost_eq(float(i.stats["ion_bonus"]), 2.0 * 1.32, 0.001, "Ionenbonus 2,0 × 1,32")
	check_almost_eq(float(i.stats["slow"]), 0.35, 0.0001, "Verlangsamung 55 % − 20 Prozentpunkte")
	check_almost_eq(float(i.stats["slow_duration"]), 3.0, 0.0001, "Verlangsamung 2,0 + 0,5 + 0,5 s")
	check_almost_eq(i.get_mod("nova_radius", 0.0), 2.8, 0.001, "Ionen-Nova 2,2 + 0,6 m")
	check_almost_eq(i.get_mod("nova_frac", 0.0), 0.60, 0.001, "Ionen-Nova 45 + 15 %")
	check_almost_eq(i.get_mod("nova_stun", 0.0), 0.30, 0.001, "Ionen-Nova lähmt 0,3 s")
	check_eq(int(roundf(i.get_mod("nova_interval", 0.0))), 4)
	var t := _spawn("stormtrooper", -8.0, 40.0)
	var t2 := _spawn("stormtrooper", -8.8, 40.0)
	var tfar := _spawn_far("stormtrooper", 40.0)
	i._attack_counter = 3
	i._begin_attack()
	check(i.was_nova_attack(), "4. Schuss löst die Ionen-Nova aus")
	var ht := t.health
	var h2 := t2.health
	_fire_and_resolve(i, t, i._attack_damage())
	check_almost_eq(ht - t.health, 8.0 * 2.64, TOL, "Ionentref  2,64-fach")
	check_almost_eq(h2 - t2.health, 8.0 * 0.60, TOL, "Ionen-Nova trifft Nachbarn mit 60 %")
	check_eq(tfar.health, tfar.max_health, "Gegner außerhalb 2,8 m bleibt unberührt")
	check_almost_eq(t.get_slow_factor(), 0.05, 0.001, "Ionen-Nova lähmt das Ziel")
	check_almost_eq(t.get_slow_time_left(), 0.30, 0.001, "Lähmung 0,3 s")
	check_almost_eq(t2.get_slow_factor(), 0.05, 0.001, "Ionen-Nova lähmt den Umkreis")
	check_almost_eq(t2.get_slow_time_left(), 0.30, 0.001)
	_wipe_enemies()
	i.queue_free()
	await tree.process_frame
	# --- Zweig a "Sprenggeschütz", Langpfad C: Durchschlag, Flächenladung, Detonation ---
	var e := _with_path("clone_heavy", "a", "c", TOWER_POINT)
	check_almost_eq(float(e.stats["armor_pierce"]), 0.20, 0.0001, "Panzersprenger: +20 Prozentpunkte")
	check_almost_eq(e.get_mod("vs_armored_pct", 0.0), 0.20, 0.0001)
	check_eq(int(roundf(e.get_mod("pierce_targets", 0.0))), 1)
	check_almost_eq(e.get_mod("pierce_frac", 0.0), 0.25, 0.0001)
	check_almost_eq(e.damage, 8.0 * 1.05, 0.0001)
	check_almost_eq(e.get_mod("nova_radius", 0.0), 2.8, 0.001, "Flächenladung 2,3 + 0,5 m")
	check_almost_eq(e.get_mod("nova_frac", 0.0), 0.55, 0.001, "Flächenladung 45 + 10 %")
	check_almost_eq(e.get_mod("nova_stun", 0.0), 0.35, 0.001)
	check_eq(int(roundf(e.get_mod("nova_interval", 0.0))), 4)
	var v := _spawn("stormtrooper", -8.0, 40.0)
	var v2 := _spawn("stormtrooper", -8.8, 40.0)
	var vfar := _spawn_far("stormtrooper", 40.0)
	e._attack_counter = 3
	e._begin_attack()
	check(e.was_nova_attack(), "4. Schuss ist eine Flächenladung")
	var hv := v.health
	var hv2 := v2.health
	_fire_and_resolve(e, v, e._attack_damage())
	check_almost_eq(hv - v.health, 8.4 * 2.0, TOL, "Hauptziel: Ionentreffer 16,8")
	check_almost_eq(hv2 - v2.health, 8.4 * 0.25 * 2.0 + 8.4 * 0.55, TOL, "Nachbar: Durchschlag 4,2 plus Flächenladung 4,62")
	check_eq(vfar.health, vfar.max_health, "Gegner außerhalb bleibt unberührt")
	check_almost_eq(v2.get_slow_factor(), 0.05, 0.001, "Detonation betäubt den Umkreis")
	check_almost_eq(v2.get_slow_time_left(), 0.35, 0.001)
	_wipe_enemies()
	e.queue_free()
	await tree.process_frame
	# --- Zweig c "Reaktor-Werkstatt", Abzweig B: Aura und Salvenwerfer ---
	var w := _with_path("clone_heavy", "c", "b", TOWER_POINT)
	check_eq(w.get_shot_count(), 3, "Salvenwerfer + Reaktorsturm = 3 Schüsse")
	check_almost_eq(w.fire_rate, 1.0 * 1.20, 0.0001, "Feuertempo +20 % (Obergrenze)")
	check_almost_eq(w.attack_range, GameData.px(150.0) * 1.16, 0.0001, "Reichweite +16 %")
	check_almost_eq(w.get_mod("aura_radius", 0.0), 6.0, 0.0001)
	check_almost_eq(w.get_mod("aura_range_pct", 0.0), 0.08, 0.0001)
	check_almost_eq(w.get_mod("aura_fire_rate_pct", 0.0), 0.06, 0.0001)
	var ally := _place("clone_trooper", Vector2(-13.5, -1.9))
	_game._refresh_support_auras()
	check_almost_eq(ally.get_mod("range_pct", 0.0), 0.08, 0.0001, "Aura: +8 % Reichweite")
	check_almost_eq(ally.get_mod("fire_rate_pct", 0.0), 0.06, 0.0001, "Aura: +6 % Feuertempo")
	check_almost_eq(ally.get_mod("damage_pct", 0.0), 0.0, 0.0001, "keine Schadensaura in diesem Pfad")


# ==============================================================================
# Panel: Konstellation, Sichtbarkeit, Gabelungen, Layout
# ==============================================================================

func test_panel_initial_state_visibility_and_hints() -> void:
	_start_game()
	var tower := _place("ahsoka", TOWER_POINT)
	_set_level(tower, 2)
	var panel := _open_panel_for(tower)
	check(panel.is_open())
	var visible_ids := panel.get_visible_node_ids()
	check_eq(visible_ids.size(), 3, "drei Wurzelknoten sichtbar")
	for root_id in ["ahsoka_a1", "ahsoka_b1", "ahsoka_c1"]:
		check(visible_ids.has(root_id), "%s sichtbar" % root_id)
	check(not panel.is_visible_node("ahsoka_a2"), "Nachfolger erst nach Freischalten sichtbar")
	check_eq(panel.get_next_node_ids(0), ["ahsoka_a1"] as Array[String])
	check_eq(panel.get_next_node_ids(1), ["ahsoka_b1"] as Array[String])
	check_eq(panel.get_next_node_ids(2), ["ahsoka_c1"] as Array[String])
	check_eq(panel.get_branch_name_text(0), "SHIEN-KLINGE")
	check_eq(panel.get_branch_name_text(1), "MACHTWURF")
	check_eq(panel.get_branch_name_text(2), "MACHTBAND")
	check_eq(panel.get_branch_points_text(0), "0 / 9 P.")
	check(panel.get_status_text().contains("Knoten"), "Statuszeile spricht von Knoten")
	check(not panel.get_status_text().to_lower().contains("wolke"))
	var b1 := panel.get_node_button("ahsoka_a1")
	check_not_null(b1)
	if b1 != null:
		check_eq(b1.name, "Node_ahsoka_a1")
	# Legende und alle Texte ohne Wolken-Begriffe.
	var joined := "|".join(collect_texts(panel))
	check(joined.contains("KONSTELLATION"), "Legende heißt Konstellation")
	check(joined.contains("Freigeschalteter Knoten"))
	check(joined.contains("Nächster Knoten"))
	check(joined.contains("NÄCHSTE KNOTEN"))
	check(not joined.to_lower().contains("wolke"), "kein Wolken-Begriff mehr im Panel")
	# Hover auf die Wurzel zeigt das Datenblatt.
	panel.hover_node("ahsoka_a1")
	check_eq(panel.get_hovered_node_id(), "ahsoka_a1")
	var tip := panel.get_tooltip_text()
	check(tip.contains("Wachsames Auge"), "Tooltip nennt den Namen")
	check(tip.contains("Kosten: 1 Skillpunkt"), "Tooltip nennt die Kosten")
	check(tip.contains("Rüstungsdurchdringung"), "Tooltip nennt die Wirkung")
	# Freischalten über den Button.
	_press_node("ahsoka_a1")
	check(tower.get_progress().has_skill("ahsoka_a1"), "Klick schaltet a1 frei")
	check(panel.is_visible_node("ahsoka_a2"), "nächster Knoten erscheint")
	check_eq(panel.get_branch_points_text(0), "1 / 9 P.")
	check_eq(panel.get_node_button("ahsoka_a1").name, "Node_ahsoka_a1")
	# Zu wenig Punkte: a2 ist sichtbar, aber nicht freischaltbar.
	_press_node("ahsoka_a2")
	check(not tower.get_progress().has_skill("ahsoka_a2"), "ohne Punkte bleibt a2 gesperrt")
	check(panel.get_status_text().contains("Skillpunkt") or panel.get_status_text().contains("Punkte"), "Status erklärt fehlende Punkte")


func test_panel_fork_display_and_exclusive_choice() -> void:
	_start_game()
	var tower := _place("ahsoka", TOWER_POINT)
	_set_level(tower, 10)
	var panel := _open_panel_for(tower)
	_press_node("ahsoka_a1")
	_press_node("ahsoka_a2")
	check_eq(panel.get_next_node_ids(0), ["ahsoka_a3", "ahsoka_a8"] as Array[String], "Gabelung I zeigt x3 und x8")
	var vis := panel.get_visible_node_ids()
	check(vis.has("ahsoka_a3") and vis.has("ahsoka_a8"), "beide Gabelungsoptionen sichtbar")
	check(not vis.has("ahsoka_a4"), "Capstone noch verborgen")
	_press_node("ahsoka_a3")
	check_eq(panel.get_next_node_ids(0), ["ahsoka_a4", "ahsoka_a6"] as Array[String], "Gabelung II zeigt x4 und x6")
	_press_node("ahsoka_a4")
	check_eq(panel.get_next_node_ids(0), ["ahsoka_a5"] as Array[String])
	check(not panel.is_visible_node("ahsoka_a6"), "Abzweig x6 verschwindet nach Wahl von x4")
	check_eq(panel.get_node_button("ahsoka_a6"), null, "gesperrter Abzweig hat keinen Button")
	_press_node("ahsoka_a5")
	check_eq(panel.get_next_node_ids(0), [] as Array[String], "Pfad A vollendet")
	check_eq(panel.get_branch_points_text(0), "9 / 9 P.")
	check_eq(tower.progress.available_points(), 0)
	# Zurücksetzen über den Bestätigungsdialog.
	var reset_btn := panel.get_reset_button()
	check(reset_btn != null and not reset_btn.disabled, "Zurücksetzen ist möglich")
	if reset_btn != null:
		reset_btn.pressed.emit()
	check(panel.get_confirm_visible(), "Bestätigung wird verlangt")
	panel.get_confirm_button().pressed.emit()
	check(not panel.get_confirm_visible())
	check(tower.progress.unlocked.is_empty(), "Skills zurückgesetzt")
	check_eq(tower.progress.available_points(), 9, "alle 9 Punkte zurück")
	check_eq(panel.get_next_node_ids(0), ["ahsoka_a1"] as Array[String])
	check_eq(panel.get_branch_points_text(0), "0 / 9 P.")
	# Langpfad C: x8 wählen, x3 verschwindet.
	_press_node("ahsoka_a1")
	_press_node("ahsoka_a2")
	_press_node("ahsoka_a8")
	check(not panel.is_visible_node("ahsoka_a3"), "x3 ist nach x8 gesperrt")
	check_eq(panel.get_next_node_ids(0), ["ahsoka_a9"] as Array[String])
	_press_node("ahsoka_a9")
	check_eq(panel.get_next_node_ids(0), ["ahsoka_a10"] as Array[String])
	_press_node("ahsoka_a10")
	check_eq(panel.get_next_node_ids(0), [] as Array[String])
	check_eq(panel.get_branch_points_text(0), "9 / 9 P.")
	check_not_null(panel.get_node_button("ahsoka_a10"), "x10 hat einen Button")
	# Schließen über den Knopf.
	panel.get_close_button().pressed.emit()
	check(not panel.is_open(), "Panel geschlossen")
	check(not _game.is_skill_tree_open())


func test_panel_constellation_layout_no_overlaps() -> void:
	var cw := SkillTreePanel.TREE_AREA_W
	var ch := SkillTreePanel.TREE_AREA_H
	var center: Vector2 = SkillTreePanel.CANVAS_CENTER
	var nw := SkillTreePanel.NODE_W
	var nh := SkillTreePanel.NODE_H
	check_eq(SkillTreePanel.SLOT_OFFSETS.size(), 3, "drei Zweige")
	var canvas_rect := Rect2(0.0, 0.0, cw, ch)
	# Runde 10: Die Detailkarte liegt im Panel-Raster, Knoten und Beschriftungen im
	# Canvas-Raster (CANVAS_POS). Für echte Überlappungsprüfungen muss die Detailkarte
	# in Canvas-Koordinaten umgerechnet werden.
	var canvas_pos: Vector2 = SkillTreePanel.CANVAS_POS
	var detail := Rect2(Vector2(SkillTreePanel.DETAIL_X, SkillTreePanel.DETAIL_Y) - canvas_pos, Vector2(SkillTreePanel.DETAIL_W, SkillTreePanel.DETAIL_H))
	var core := Rect2(center - Vector2(34.0, 34.0), Vector2(68.0, 68.0))
	var rects: Array = []
	var label_rects: Array = []
	for bi in 3:
		var offs: Array = SkillTreePanel.SLOT_OFFSETS[bi]
		check_eq(offs.size(), 10, "zehn Holo-Slots je Zweig")
		for off in offs:
			var r := Rect2(center + (off as Vector2) - Vector2(nw, nh) * 0.5, Vector2(nw, nh))
			check(canvas_rect.encloses(r), "Slot liegt im Canvas: %s" % str(r))
			check(not r.intersects(detail), "Slot überlappt die Detailkarte nicht: %s" % str(r))
			check(not r.intersects(core), "Slot überlappt den Start-Kern nicht: %s" % str(r))
			for prev in rects:
				check(not r.grow(3.0).intersects(prev as Rect2), "Knoten überlappen sich nicht: %s" % str(r))
			rects.append(r)
		var lpos: Vector2 = SkillTreePanel.BRANCH_LABEL_POS[bi]
		var lrect := Rect2(lpos, Vector2(SkillTreePanel.BRANCH_LABEL_W[bi], 36.0))
		check(canvas_rect.encloses(lrect), "Zweig-Label %d liegt im Canvas" % bi)
		check(not lrect.intersects(detail), "Zweig-Label %d überlappt die Detailkarte nicht" % bi)
		for prev in rects:
			check(not lrect.intersects((prev as Rect2).grow(2.0)), "Zweig-Label %d überlappt keinen Knoten" % bi)
		for prev_label in label_rects:
			check(not lrect.intersects((prev_label as Rect2).grow(2.0)), "Zweig-Label %d überlappt kein anderes Label" % bi)
		label_rects.append(lrect)
	# Sichtbare Buttons liegen exakt an den Slot-Positionen (Pfad A komplett).
	_start_game()
	var tower := _place("ahsoka", TOWER_POINT)
	_set_level(tower, 10)
	var panel := _open_panel_for(tower)
	for id in ["ahsoka_a1", "ahsoka_a2", "ahsoka_a3", "ahsoka_a4", "ahsoka_a5"]:
		_press_node(id)
	for slot in 5:
		var id := "ahsoka_a%d" % (slot + 1)
		var btn := panel.get_node_button(id)
		check_not_null(btn, "%s hat einen Button" % id)
		if btn != null:
			check_eq(btn.position, center + (SkillTreePanel.SLOT_OFFSETS[0][slot] as Vector2) - Vector2(nw, nh) * 0.5, "%s sitzt auf Slot %d" % [id, slot + 1])
			check_eq(btn.size, Vector2(nw, nh), "Knoten hat die Holo-Maße")
	# Andere Einheit: Anakin-Baum nutzt dieselben Slots.
	panel.get_close_button().pressed.emit()
	var anakin := _place("anakin", Vector2(-12.5, -1.9))
	_set_level(anakin, 2)
	var panel2 := _open_panel_for(anakin)
	check_eq(panel2.get_branch_name_text(0), "KLINGENGEWALT")
	check_eq(panel2.get_branch_name_text(1), "ZORNRAUSCH")
	check_eq(panel2.get_branch_name_text(2), "MACHTBRUCH")
	var c1_btn := panel2.get_node_button("anakin_c1")
	check_not_null(c1_btn, "Klingenwurf-Wurzel sichtbar")
	if c1_btn != null:
		check_eq(c1_btn.position, center + (SkillTreePanel.SLOT_OFFSETS[2][0] as Vector2) - Vector2(nw, nh) * 0.5)


