extends TestCase
## Integrations- und Regressionstests des Skill-Tree-Overhauls:
## - das alte Credit-Upgrade-System ist vollständig entfernt (Daten, Eingaben, UI, Code),
## - individueller Fortschritt pro platzierter Einheit (uid, XP, Level, Punkte, Skills),
## - Werte entstehen nur aus Basis + Skill-Mods (keine Alt-Upgrades, kein Doppel-Mod),
## - Skill-Modifikatoren für aktive Fähigkeiten und Synergien wirken im echten Kampf,
## - XP wird genau einmal für Schaden und Abschüsse vergeben,
## - der Kampagnenspeicher enthält keine globalen Skill-Daten.

const MAIN_SCENE := preload("res://scenes/main.tscn")
const TEST_SETTINGS_PATH := "user://test_skill_tree_integration_settings.cfg"

var _game: Game = null


func before_each() -> void:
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


func after_each() -> void:
	if _game != null:
		root.remove_child(_game)
		_game.free()
		_game = null
	Engine.time_scale = 1.0
	GameSettings.release_actions()
	OS.set_environment("EB_SETTINGS_PATH", "")
	if FileAccess.file_exists(TEST_SETTINGS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS_PATH))


# --- Helfer -------------------------------------------------------------------

func _path_point(distance: float) -> Vector3:
	var path := _game.map.path
	return path.global_transform * path.curve.sample_baked(clampf(distance, 0.0, path.curve.get_baked_length()))


## Pfadfortschritt, dessen Abstand zum Turm zwischen min_dist und max_dist liegt (-1 = keiner).
func _progress_between(origin: Vector3, min_dist: float, max_dist: float) -> float:
	var length: float = _game.map.path.curve.get_baked_length()
	var p := 0.0
	while p <= length:
		var q := _path_point(p)
		var dist := Vector2(q.x - origin.x, q.z - origin.z).length()
		if dist >= min_dist and dist <= max_dist:
			return p
		p += 0.25
	return -1.0


func _progress_far_from(origin: Vector3, min_dist: float = 9.0) -> float:
	var length: float = _game.map.path.curve.get_baked_length()
	var p := 0.0
	while p <= length:
		var q := _path_point(p)
		if Vector2(q.x - origin.x, q.z - origin.z).length() >= min_dist:
			return p
		p += 0.5
	return length


func _free_point_near(point: Vector3, min_r: float = 1.5, max_r: float = 3.4) -> Variant:
	var base := Vector2(point.x, point.z)
	var r := min_r
	while r <= max_r + 0.001:
		for i in 24:
			var ang := TAU * float(i) / 24.0
			var cand := base + Vector2(cos(ang), sin(ang)) * r
			if _game.can_place_at(cand):
				return cand
		r += 0.2
	return null


## Sucht rund um ratio einen Pfadpunkt mit freiem Bauplatz direkt daneben.
func _build_spot(ratio: float = 0.4) -> Dictionary:
	var length: float = _game.map.path.curve.get_baked_length()
	var base := length * ratio
	for off in range(0, 80):
		for dir in [1.0, -1.0]:
			var p: float = base + dir * float(off) * 0.5
			if p < 4.0 or p > length - 4.0:
				continue
			var fp: Variant = _free_point_near(_path_point(p))
			if fp != null:
				return {"progress": p, "point": fp as Vector2}
	return {}


func _place(type: String, point: Vector2) -> Tower:
	var before := _game.towers_root.get_child_count()
	var ok := _game.place_tower_at(point, type)
	check(ok, "%s muss bei %s baubar sein" % [type, str(point)])
	if not ok or _game.towers_root.get_child_count() == before:
		return null
	var tower := _game.towers_root.get_child(_game.towers_root.get_child_count() - 1) as Tower
	tower.set_physics_process(false)
	return tower


func _spawn(type: String, progress: float, hp_mult: float = 1.0) -> Enemy:
	var enemy := _game.spawn_enemy(type, 1, hp_mult, 1.0, 0)
	enemy.set_physics_process(false)
	enemy.progress = clampf(progress, 0.0, _game.map.path.curve.get_baked_length())
	return enemy


func _level_to(level: int, tower: Tower) -> void:
	tower.add_xp(float(SkillTrees.xp_for_level(level) - tower.progress.xp))


func _unlock(tower: Tower, ids: Array) -> void:
	for id in ids:
		check(tower.unlock_skill(str(id)), "%s: Knoten %s muss freischaltbar sein" % [tower.get_type(), str(id)])


## Friert nur die normalen Angriffe ein, damit Fähigkeits-Ticks isoliert geprüft werden.
func _freeze_normal_attacks(tower: Tower) -> void:
	tower._attack_cooldown = 100.0


func _active_projectiles() -> Array[Projectile]:
	var out: Array[Projectile] = []
	for child in _game.projectile_pool.get_node("Projectiles").get_children():
		var p := child as Projectile
		if p != null and p.is_active():
			out.append(p)
	return out


func _advance_projectiles_until_done(max_steps: int = 400) -> int:
	var steps := 0
	while steps < max_steps and _game.projectile_pool.active_count() > 0:
		for p in _active_projectiles():
			p.advance(1.0 / 60.0)
		steps += 1
	return steps


func _node_has_text(node: Node, needle: String) -> bool:
	if node is Label and (node as Label).text.contains(needle):
		return true
	if node is Button and (node as Button).text.contains(needle):
		return true
	for child in node.get_children():
		if _node_has_text(child, needle):
			return true
	return false


# ==============================================================================
# Alt-System: vollständig entfernt
# ==============================================================================

func test_old_credit_upgrade_system_is_removed_everywhere() -> void:
	# Daten: keine Ausbaustufen, keine Upgrade-Kosten oder -Modifikatoren.
	for type in GameData.tower_types():
		var def: Dictionary = GameData.tower(type)
		check(not def.has("upgrades"), "%s: keine Credit-Upgrade-Liste" % type)
		check(not def.has("throw_level"), "%s: kein Wurf ab Stufe 2" % type)
	var gd := GameData.new()
	for method in ["max_level_for", "upgrade_info", "tower_max_upgrades", "blaster_shot_count"]:
		check(not gd.has_method(method), "GameData.%s entfernt" % method)
	var constants: Dictionary = gd.get_script().get_script_constant_map()
	for name in constants:
		check(not str(name).begins_with("UPGRADE_"), "GameData-Konstante %s entfernt" % str(name))
	check(constants.has("ION_BASE_BONUS"), "Ionen-Basiswert bleibt erhalten")
	# Einstellungen: keine Upgrade-Aktion und kein Upgrade-Hotkey.
	for action in GameSettings.ACTIONS:
		check(str(action["id"]) != "upgrade", "keine Upgrade-Aktion in den Einstellungen")
	check(not GameSettings.defaults()["keys"].has("upgrade"))
	check(not InputMap.has_action("eb_upgrade"), "keine Upgrade-Eingabe registriert")
	# Laufzeit-APIs: kein Upgrade-Knopf, kein Callback, keine Turm-Methode.
	var tower := _place("clone_trooper", Vector2(-15.0, 2.0))
	check_not_null(tower)
	check(not tower.has_method("upgrade"), "Tower.upgrade entfernt")
	check(not tower.has_method("set_skill_modifiers"), "alte Skill-Modifikator-API entfernt")
	check(not tower.has_method("get_upgrade_info"))
	check(not _game.has_method("_on_upgrade_pressed"), "Upgrade-Callback entfernt")
	check(not _game.hud.has_method("get_upgrade_button"), "Upgrade-Knopf entfernt")
	check(_game.hud.get("_tower_upgrade_label") == null, "altes Upgrade-Label entfernt")
	check(not _node_has_text(_game.hud._tower_buttons_box, "Upgrade"), "kein Upgrade-Text im Trupp-Panel")
	check(not _node_has_text(_game.hud.get_backpack_panel(), "Upgrade"), "keine Upgrade-Karte im Rucksack")
	_game.set_selected_tower(tower)
	check(_game.hud.get_skill_button().visible and not _game.hud.get_skill_button().disabled, "Skill Tree ist der Zugang")
	check(not _node_has_text(_game.hud._tower_active_box, "Upgrade"), "Auswahlpanel zeigt kein Credit-Upgrade")
	check(not _node_has_text(_game.hud._tower_active_box, "Stufe "), "Auswahlpanel zeigt keine Upgrade-Stufe")
	check(_game.hud.get_skill_button().text.begins_with("SKILL TREE"), "Skill-Tree-Schaltfläche im Panel")
	# Alte Aktion ist wirkungslos: keine Credits, keine Werte, keine Punkte.
	var credits_before := _game.economy.resources
	tower.add_xp(100000.0)
	# Phase 2: Level 5 der ersten Einheit erfüllt „Einheitenmeister“ einmalig (+40 Credits).
	check(_game.get_objectives().is_completed("unit_master"), "Einheitenmeister ab Level 5 erfüllt")
	check_eq(_game.economy.resources, credits_before + 40, "Zielbelohnung Einheitenmeister +40 Credits")
	var credits_after_objective := _game.economy.resources
	_game._handle_action("upgrade")
	check_eq(_game.economy.resources, credits_after_objective, "alte Upgrade-Aktion kostet keine Credits")
	check_almost_eq(tower.damage, float(GameData.tower_stats("clone_trooper", 1)["damage"]), 0.0001, "alte Upgrade-Aktion ändert keine Werte")
	check_eq(tower.get_progress().spent_points(), 0, "alte Upgrade-Aktion verbraucht keine Punkte")
	check(_game.economy.spend(40) and _game.economy.resources == credits_after_objective - 40, "Credits funktionieren weiter")
	# Statischer Code-Check: keine Alt-Aufrufe mehr in aktiven Spieldateien.
	for path in [
		"res://scripts/game/game.gd", "res://scripts/ui/hud.gd", "res://scripts/entities/tower.gd",
		"res://scripts/core/game_data.gd", "res://scripts/settings.gd",
	]:
		var text := FileAccess.get_file_as_string(path)
		check(not text.is_empty(), "%s lesbar" % path)
		for token in ["_on_upgrade_pressed", "get_upgrade_button", "tower.upgrade(", "get_upgrade_info", "UPGRADE_DAMAGE_MULT"]:
			check(not text.contains(token), "%s enthält kein %s mehr" % [path, token])


func test_campaign_progress_stores_only_levels_and_ignores_old_skill_fields() -> void:
	var progress := CampaignProgress.new()
	check(not progress.has_method("unlock_skill") and not progress.has_method("add_xp") and not progress.has_method("get_skill_points"), "kein globales Skill-System im Kampagnenfortschritt")
	check_eq(CampaignProgress.SAVE_VERSION, 3)
	progress.from_dict({
		"version": 1,
		"skills": {"ahsoka": ["ahsoka_b1", "ahsoka_b2"]},
		"skill_points": {"ahsoka": 7, "global": 3},
		"levels": {"hoth/echo_base": {"completed": true, "best_wave": 10, "lives_left": 12}},
	})
	check(progress.is_completed("hoth", "echo_base"))
	check_eq(progress.best_wave("hoth", "echo_base"), 10)
	var data := progress.to_dict()
	check_eq(int(data["version"]), 3)
	check(not data.has("skills"), "alte Skill-Felder werden nicht übernommen")
	check(not data.has("skill_points"), "alte Skillpunkte werden nicht übernommen")
	check_eq(data.keys().size(), 3, "nur Version, Freischaltungen und Levelstände")
	check(data.has("unlocked"), "Freischaltliste wird gespeichert")
	check_eq((data["levels"] as Dictionary).keys(), ["hoth/echo_base"], "nur bekannte Level")
	# Einheiten-Fortschritt lebt nur an der platzierten Instanz, nicht im Kampagnenspeicher.
	var a := _place("ahsoka", Vector2(-15.0, 2.0))
	var b := _place("ahsoka", Vector2(-12.0, 2.0))
	a.add_xp(150.0)
	check(a.unlock_skill("ahsoka_b1"))
	check_eq(a.get_progress().xp, 150)
	check_eq(b.get_progress().xp, 0)
	check(b.get_progress().unlocked.is_empty(), "zweite Einheit bleibt unberührt")
	check_eq((progress.to_dict()["levels"] as Dictionary).size(), 1, "Kampagnenspeicher enthält keinen Einheitenfortschritt")


# ==============================================================================
# Individueller Fortschritt pro platzierter Einheit
# ==============================================================================

func test_each_placed_unit_has_independent_progress_and_skills() -> void:
	var a1 := _place("ahsoka", Vector2(-15.0, 2.0))
	var a2 := _place("ahsoka", Vector2(-12.0, 2.0))
	var a3 := _place("ahsoka", Vector2(-9.0, 2.0))
	check(a1 != null and a2 != null and a3 != null)
	if a1 == null or a2 == null or a3 == null:
		return
	_level_to(5, a1)
	_level_to(3, a2)
	_level_to(4, a3)
	var uid1 := a1.get_progress().uid
	var uid2 := a2.get_progress().uid
	var uid3 := a3.get_progress().uid
	check(uid1 != uid2 and uid2 != uid3 and uid1 != uid3, "eindeutige Instanz-IDs je Platzierung")
	check_eq(a1.get_level(), 5)
	check_eq(a2.get_level(), 3)
	check_eq(a3.get_level(), 4)
	check_eq(a1.get_progress().xp, SkillTrees.xp_for_level(5))
	check_eq(a2.get_progress().xp, SkillTrees.xp_for_level(3))
	check_eq(a3.get_progress().xp, SkillTrees.xp_for_level(4))
	check_eq(a1.get_progress().available_points(), 4)
	check_eq(a2.get_progress().available_points(), 2)
	check_eq(a3.get_progress().available_points(), 3)
	# Unterschiedliche Schwerpunkte: A Lichtschwertmeisterschaft, B Wirbelwind, C Machtbeherrschung.
	check(a1.unlock_skill("ahsoka_a1"), "A: Shien-Klinge")
	check(a2.unlock_skill("ahsoka_b1"), "B: Lichtschwertwurf")
	check(a3.unlock_skill("ahsoka_c1"), "C: Gedankenanker")
	check_eq(a1.get_progress().unlocked, ["ahsoka_a1"] as Array[String])
	check_eq(a2.get_progress().unlocked, ["ahsoka_b1"] as Array[String])
	check_eq(a3.get_progress().unlocked, ["ahsoka_c1"] as Array[String])
	check_eq(a1.get_progress().available_points(), 3)
	check_eq(a2.get_progress().available_points(), 1)
	check_eq(a3.get_progress().available_points(), 2)
	check_eq(a1.get_progress().spent_points(), 1)
	check_eq(a2.get_progress().spent_points(), 1)
	check_eq(a3.get_progress().spent_points(), 1)
	# Wirkung nur an der jeweiligen Einheit.
	check_almost_eq(a1.get_mod("armor_pierce_add"), 0.15, 0.0001, "A: Rüstungsdurchdringung")
	check_almost_eq(a2.get_mod("armor_pierce_add"), 0.0, 0.0001, "B unverändert")
	check_almost_eq(a3.get_mod("armor_pierce_add"), 0.0, 0.0001, "C unverändert")
	check(a1.stats["sabre_throw"] == false, "A wirft nicht")
	check(a2.stats["sabre_throw"] == true, "nur B hat den Lichtschwertwurf")
	check_almost_eq(a2.attack_range, GameData.px(165.0), 0.001, "nur B wirft auf Wurfreichweite")
	check_almost_eq(a1.attack_range, GameData.px(78.0), 0.001, "A bleibt im Nahkampf")
	check(a3.stats["sabre_throw"] == false, "C wirft nicht")
	check_almost_eq(a3.get_mod("knock_interval"), 1.0, 0.0001, "C: Machtstoß-Intervall")
	check_almost_eq(a1.get_mod("knock_interval"), 0.0, 0.0001)
	# HUD zeigt beim Wechsel der ausgewählten Einheit deren eigenen Fortschritt.
	_game.set_selected_tower(a1)
	check(_game.hud.get_tower_skill_text().begins_with("Level 5/10"), "A: Level 5 im Panel")
	check_eq(_game.hud.get_skill_button().text, "SKILL TREE · 3")
	check(_game.hud.get_tower_spec_text().contains("Shien-Klinge"), "A: Spezialisierung")
	_game.set_selected_tower(a2)
	check(_game.hud.get_tower_skill_text().begins_with("Level 3/10"), "B: Level 3 im Panel")
	check_eq(_game.hud.get_skill_button().text, "SKILL TREE · 1")
	check(_game.hud.get_tower_spec_text().contains("Machtwurf"), "B: Spezialisierung Machtwurf (Wirbelwind)")
	_game.set_selected_tower(a3)
	check(_game.hud.get_tower_skill_text().begins_with("Level 4/10"), "C: Level 4 im Panel")
	check_eq(_game.hud.get_skill_button().text, "SKILL TREE · 2")
	# Verkauf von A lässt B und C unberührt; Neubau an derselben Stelle startet bei null.
	_game.set_selected_tower(a1)
	_game.hud.get_sell_button().pressed.emit()
	check_eq(_game.towers_root.get_child_count(), 2)
	check_eq(a2.get_progress().unlocked, ["ahsoka_b1"] as Array[String], "B behält seine Skills")
	check_eq(a3.get_progress().unlocked, ["ahsoka_c1"] as Array[String], "C behält seine Skills")
	check_eq(a2.get_level(), 3)
	check_eq(a3.get_level(), 4)
	check_eq(a2.get_progress().uid, uid2, "B behält seine Instanz-ID")
	check_eq(a3.get_progress().uid, uid3, "C behält seine Instanz-ID")
	var a4 := _place("ahsoka", Vector2(-15.0, 2.0))
	check_not_null(a4)
	if a4 == null:
		return
	check(a4.get_progress().uid != uid1, "Neubau erhält eine neue Instanz-ID")
	check(a4.get_progress().uid != uid2 and a4.get_progress().uid != uid3)
	check_eq(a4.get_level(), 1)
	check_eq(a4.get_progress().xp, 0)
	check(a4.get_progress().unlocked.is_empty(), "kein Skill-Übertrag auf den Neubau")
	check_eq(a4.get_progress().available_points(), 0)
	check_almost_eq(a4.get_mod("armor_pierce_add"), 0.0, 0.0001)
	check(a4.stats["sabre_throw"] == false, "Neubau ohne Wurf")
	check_almost_eq(a4.attack_range, GameData.px(78.0), 0.001, "Neubau mit Basiswerten")


# ==============================================================================
# Zentrale Wertberechnung: keine Alt-Upgrades, keine Doppel-Modifikatoren
# ==============================================================================

func test_stats_come_only_from_base_and_skill_mods_without_doubling() -> void:
	for type in ["clone_trooper", "clone_heavy", "ahsoka", "anakin"]:
		var base: Dictionary = GameData.tower_stats(type, 1)
		var spot := _build_spot(0.45)
		check(not spot.is_empty(), "%s: Bauplatz gefunden" % type)
		if spot.is_empty():
			continue
		var tower := _place(type, spot["point"])
		check_not_null(tower)
		if tower == null:
			continue
		# Basisausführung: exakt die GameData-Basiswerte.
		check_eq(tower.get_level(), 1)
		check(tower.stats == base, "%s: Basiswerte exakt wie GameData" % type)
		# Level 10 ohne Skills darf nichts verändern (alte Upgrade-Stufen zählen nicht mehr).
		_level_to(10, tower)
		check_eq(tower.get_level(), 10)
		check(tower.stats == base, "%s: Levelaufstieg allein ändert keine Werte" % type)
		check_eq(tower.visual_tier(), 1, "%s: Levelaufstieg allein ändert das Modell nicht" % type)
		# Kompletten Pfad A freischalten (9 Punkte) und Werte gegen die zentrale Mod-Rechnung prüfen.
		var prefix: String = {"clone_trooper": "ct501_", "clone_heavy": "ct212_", "ahsoka": "ahsoka_", "anakin": "anakin_"}[type]
		var ids := [prefix + "a1", prefix + "a2", prefix + "a3", prefix + "a4", prefix + "a5"]
		_unlock(tower, ids)
		check_eq(tower.get_progress().available_points(), 0, "%s: 9 Punkte verbraucht" % type)
		var mods: Dictionary = SkillTrees.modifiers_for(type, tower.get_progress().unlocked)
		var tower_mods: Dictionary = tower.get_skill_modifiers()
		check_eq(tower_mods.size(), mods.size(), "%s: gleiche Mod-Menge wie SkillTrees.modifiers_for" % type)
		for key in mods:
			check_almost_eq(tower.get_mod(key), float(mods[key]), 0.0001, "%s: Mod %s genau einmal" % [type, key])
		check(tower.aura_mods.is_empty(), "%s: keine Aura von anderen Türmen" % type)
		check_almost_eq(float(tower.get_synergy_bonuses().get("damage_mult", 0.0)), 0.0, 0.0001, "%s: keine Synergie" % type)
		# Erwartete Werte unabhängig nachrechnen: Basis × (1 + Skill-Prozent), nichts anderes.
		var exp_damage := float(base["damage"]) * (1.0 + float(mods.get("damage_pct", 0.0)))
		check_almost_eq(tower.damage, exp_damage, 0.0001, "%s: Schaden = Basis × (1 + Skill)" % type)
		var exp_rate := float(base["fire_rate"]) * (1.0 + float(mods.get("fire_rate_pct", 0.0)))
		check_almost_eq(tower.fire_rate, exp_rate, 0.0001, "%s: Feuerrate = Basis × (1 + Skill)" % type)
		var exp_range := 0.0
		if bool(base.get("melee", false)):
			if tower.get_mod("unlock_throw", 0.0) >= 0.5:
				exp_range = float(base.get("throw_range", 0.0)) * (1.0 + float(mods.get("range_pct", 0.0)))
			else:
				exp_range = float(base.get("melee_range", 0.0)) * (1.0 + float(mods.get("range_pct", 0.0)))
		else:
			exp_range = float(base["range"]) * (1.0 + float(mods.get("range_pct", 0.0)))
		check_almost_eq(tower.attack_range, exp_range, 0.0001, "%s: Reichweite = Basis × (1 + Skill)" % type)
		var exp_pierce := clampf(float(base.get("armor_pierce", 0.0)) + float(mods.get("armor_pierce_add", 0.0)), 0.0, 1.0)
		check_almost_eq(float(tower.stats["armor_pierce"]), exp_pierce, 0.0001, "%s: Rüstungsdurchdringung = Basis + Skill" % type)
		# Zurücksetzen: exakt Basis, keine Rest-Modifikatoren; zweiter Durchlauf liefert dieselben Werte.
		check_eq(tower.reset_skills(), 9, "%s: 9 Punkte zurück" % type)
		check(tower.stats == base, "%s: nach Reset exakt Basiswerte" % type)
		check_eq(tower.visual_tier(), 1, "%s: Modell nach Reset wieder Basis" % type)
		check_eq(tower.get_level(), 10, "%s: Charakterlevel bleibt erhalten" % type)
		check_eq(tower.get_progress().available_points(), 9)
		_unlock(tower, ids)
		check_almost_eq(tower.damage, exp_damage, 0.0001, "%s: zweiter Durchlauf gleicher Schaden (kein Doppel-Mod)" % type)
		check_almost_eq(tower.fire_rate, exp_rate, 0.0001, "%s: zweiter Durchlauf gleiche Feuerrate" % type)
		check_almost_eq(tower.attack_range, exp_range, 0.0001)
		tower.reset_skills()
		check(tower.stats == base, "%s: zweiter Reset exakt Basis" % type)
		# Verkauf entfernt die Einheit vollständig; der Bauplatz ist wieder frei.
		_game.set_selected_tower(tower)
		_game.hud.get_sell_button().pressed.emit()
		check_eq(_game.towers_root.get_child_count(), 0, "%s: verkauft und entfernt" % type)
		check(_game.can_place_at(spot["point"]), "%s: Bauplatz wieder frei" % type)


# ==============================================================================
# XP und Skillpunkte
# ==============================================================================

func test_xp_is_awarded_once_for_damage_and_kills() -> void:
	var tower := _place("clone_trooper", Vector2(-15.0, 2.0))
	check_not_null(tower)
	if tower == null:
		return
	var dummy := _spawn("stormtrooper", 6.0)
	dummy.max_health = 5000.0
	dummy.health = 5000.0
	check_eq(tower.get_level(), 1)
	check_eq(tower.get_progress().xp, 0)
	# 100 Schaden = 10 XP (0,10 XP je HP); 6 Treffer = 60 XP = Level 2, 1 Punkt.
	for i in 6:
		var dealt := _game._apply_damage(dummy, 100.0, "blaster", tower, {})
		check_almost_eq(dealt, 100.0, 0.001)
	check_eq(tower.get_progress().xp, 60, "60 XP nach 600 Schaden")
	check_eq(tower.get_level(), 2, "Level 2 ab 60 XP")
	check_eq(tower.get_progress().available_points(), 1, "genau 1 Skillpunkt")
	check_eq(tower.get_progress().earned_points(), 1)
	# Drei weitere Treffer: 90 XP, noch kein Level 3 (Schwelle 150).
	for i in 3:
		_game._apply_damage(dummy, 100.0, "blaster", tower, {})
	check_eq(tower.get_progress().xp, 90)
	check_eq(tower.get_level(), 2)
	check_eq(tower.get_progress().available_points(), 1, "kein doppelter Punkt bei gleichem Level")
	# 15 Treffer gesamt: 150 XP → Level 3, 2 Punkte.
	for i in 6:
		_game._apply_damage(dummy, 100.0, "blaster", tower, {})
	check_eq(tower.get_progress().xp, 150)
	check_eq(tower.get_level(), 3)
	check_eq(tower.get_progress().available_points(), 2)
	check_eq(tower.get_progress().earned_points(), 2)
	# Kein Überkill-XP: 100 Schaden auf 20 LP geben nur 20 LP Verlust = 2 XP.
	dummy.health = 20.0
	var overkill := _game._apply_damage(dummy, 100.0, "blaster", tower, {})
	check_almost_eq(overkill, 20.0, 0.001, "Rückgabe ist der tatsächliche LP-Verlust")
	check_eq(tower.get_progress().xp, 152, "nur 2 XP für 20 LP, kein Überkill")
	check(not dummy.is_alive())
	check_almost_eq(dummy.last_damage_taken, 20.0, 0.001)
	# Kein XP für tote Gegner.
	check_almost_eq(_game._apply_damage(dummy, 50.0, "blaster", tower, {}), 0.0, 0.001)
	check_eq(tower.get_progress().xp, 152)
	# Abschluss-XP genau einmal je Abschuss (Kill-XP aus SkillTrees).
	var kills_before := tower.kills
	_game._credit_kill(tower, 1, SkillTrees.kill_xp("stormtrooper"))
	check_eq(tower.get_progress().xp, 160, "160 XP = 152 + 8 Kill-XP")
	check_eq(tower.kills, kills_before + 1)
	_game._credit_kill(tower, 0, 8)
	check_eq(tower.get_progress().xp, 160, "count 0 ändert nichts")
	_game._credit_kill(tower, 1, SkillTrees.kill_xp("scout"))
	check_eq(tower.get_progress().xp, 165, "Späher-Kill-XP 5")
	check_eq(SkillTrees.kill_xp("shield_bearer"), 12)
	check_eq(SkillTrees.kill_xp("technician"), 10)
	check_eq(SkillTrees.kill_xp("atSt"), 25)
	check_eq(SkillTrees.kill_xp("atAt"), 400)
	# Derselbe Gegner zählt nicht doppelt: nach dem Tod greift _credit_kill nicht mehr über _apply_damage.
	check_eq(tower.kills, kills_before + 2)


# ==============================================================================
# Aktive Fähigkeiten: Skill-Modifikatoren im echten Kampf
# ==============================================================================

func test_ahsoka_whirl_skills_add_tick_power_and_radius_in_combat() -> void:
	var spot := _build_spot(0.4)
	check(not spot.is_empty())
	if spot.is_empty():
		return
	var tower := _place("ahsoka", spot["point"])
	var d := float(spot["progress"])
	_level_to(10, tower)
	_unlock(tower, ["ahsoka_b1", "ahsoka_b2", "ahsoka_b8", "ahsoka_b9", "ahsoka_b10"])
	check_eq(tower.get_progress().available_points(), 0, "9 Punkte verbraucht")
	check_eq(tower.get_progress().spent_points(), 9)
	check_eq(tower.get_ability_shots(), 1, "Klingenhagel: +1 Wirbelwelle")
	check_almost_eq(tower.get_ability_power(), 1.2, 0.0001, "Sturm der Klingen: Macht +20 %")
	check_almost_eq(tower.get_ability_radius(), 4.4 * 1.15, 0.0001, "Wirkradius +15 %")
	check_almost_eq(tower.damage, 26.0 * 1.13, 0.0001, "Schaden 26 × (1 + 0,05 + 0,08)")
	check_almost_eq(tower.get_ability_cooldown(), 16.0, 0.0001, "Abklingzeit unverändert 16 s")
	_freeze_normal_attacks(tower)
	var e1 := _spawn("stormtrooper", d - 0.4, 6.0)
	var e2 := _spawn("stormtrooper", d, 6.0)
	var e3 := _spawn("stormtrooper", d + 0.4, 6.0)
	var edge_p := _progress_between(tower.global_position, 4.6, 4.95)
	check(edge_p >= 0.0, "Pfadpunkt zwischen Basisradius 4,4 m und Skill-Radius 5,06 m vorhanden")
	if edge_p < 0.0:
		return
	var edge := _spawn("stormtrooper", edge_p, 6.0)
	var far := _spawn("stormtrooper", _progress_far_from(tower.global_position, 9.0), 6.0)
	check_almost_eq(e1.max_health, 204.0, 0.001)
	check_eq(_game.get_active_enemies().size(), 5, "fünf Gegner aktiv")
	_game.set_selected_tower(tower)
	check(_game.use_selected_ability(), "Doppelklingenwirbel startet")
	var per_tick := tower.damage * 1.2
	# Welle 1 (×0,8) trifft sofort – auch den Grenzgegner im erweiterten Radius.
	check_almost_eq(e1.health, 204.0 - per_tick * 0.8, 0.001)
	check_almost_eq(e2.health, 204.0 - per_tick * 0.8, 0.001)
	check_almost_eq(e3.health, 204.0 - per_tick * 0.8, 0.001)
	check_almost_eq(edge.health, 204.0 - per_tick * 0.8, 0.001, "Skill-Radius erreicht den Grenzgegner")
	check_almost_eq(far.health, 204.0, 0.001, "weit außerhalb kein Schaden")
	tower.advance(0.165)  # Welle 2 (×1,0)
	check_almost_eq(e2.health, 204.0 - per_tick * (0.8 + 1.0), 0.001)
	tower.advance(0.165)  # Welle 3 (×1,2)
	check_almost_eq(e3.health, 204.0 - per_tick * (0.8 + 1.0 + 1.2), 0.001)
	check(tower.is_ability_active(), "vierte Welle läuft noch")
	tower.advance(0.165)  # Welle 4 (×1,2, Klingenhagel-Zusatzwelle)
	check_almost_eq(e2.health, 204.0 - per_tick * (0.8 + 1.0 + 1.2 + 1.2), 0.001, "vierte Welle trifft")
	check_almost_eq(edge.health, 204.0 - per_tick * (0.8 + 1.0 + 1.2 + 1.2), 0.001, "Grenzgegner viermal getroffen")
	check(not tower.is_ability_active(), "Fähigkeit nach vier Wellen beendet")
	check(e2.is_alive() and edge.is_alive())
	check_almost_eq(far.health, 204.0, 0.001)
	check(tower.ability_cooldown_left > 15.0 and tower.ability_cooldown_left <= 16.0, "Abklingzeit läuft")


func test_anakin_force_push_skills_hit_further_and_harder() -> void:
	var spot := _build_spot(0.42)
	check(not spot.is_empty())
	if spot.is_empty():
		return
	var tower := _place("anakin", spot["point"])
	_level_to(10, tower)
	_unlock(tower, ["anakin_c1", "anakin_c2", "anakin_c3", "anakin_c4", "anakin_c5"])
	check_eq(tower.get_progress().available_points(), 0, "9 Punkte verbraucht")
	check_almost_eq(tower.get_ability_power(), 1.7 * 1.25, 0.0001, "Machtstoß +25 % (Capstone + Meister)")
	check_almost_eq(tower.get_ability_radius(), 5.0 * 1.15, 0.0001, "Wirkradius +15 %")
	check_almost_eq(tower.damage, 34.0 * 1.12, 0.0001, "Schaden 34 × (1 + 0,05 + 0,07)")
	check_almost_eq(tower.get_ability_cooldown(), 17.0, 0.0001, "Abklingzeit unverändert 17 s")
	_freeze_normal_attacks(tower)
	var edge_p := _progress_between(tower.global_position, 5.25, 5.6)
	check(edge_p >= 0.0, "Pfadpunkt zwischen Basisradius 5,0 m und Skill-Radius 5,75 m vorhanden")
	if edge_p < 0.0:
		return
	var edge := _spawn("stormtrooper", edge_p, 4.0)
	var near := _spawn("stormtrooper", float(spot["progress"]), 4.0)
	var far := _spawn("stormtrooper", _progress_far_from(tower.global_position, 9.0), 4.0)
	check_almost_eq(edge.max_health, 136.0, 0.001)
	_game.set_selected_tower(tower)
	var push_damage := tower.damage * 2.125
	check(_game.use_selected_ability(), "Machtstoß startet")
	check_almost_eq(edge.health, 136.0 - push_damage, 0.001, "Skill-Radius erfasst den Grenzgegner")
	check_almost_eq(near.health, 136.0 - push_damage, 0.001, "Machtstoß trifft härter (+25 %)")
	check_almost_eq(far.health, 136.0, 0.001, "weit außerhalb kein Schaden")
	check(edge.is_alive() and edge.is_slowed(), "verlangsamt statt getötet")
	check_almost_eq(edge.get_slow_factor(), 0.5, 0.001, "Verlangsamung 50 %")
	check_almost_eq(edge.get_slow_time_left(), 2.0, 0.001, "Dauer 2 s")
	check(not edge.is_ion_weak(), "Machtstoß ist kein Ionenschaden")
	check_almost_eq(tower.ability_cooldown_left, 17.0, 0.001)


func test_clone_trooper_salvo_skills_add_shots_and_elite_bonuses() -> void:
	var spot := _build_spot(0.4)
	check(not spot.is_empty())
	if spot.is_empty():
		return
	var tower := _place("clone_trooper", spot["point"])
	var d := float(spot["progress"])
	_level_to(10, tower)
	# Sturmfeuer-Abzweig: Schneller Finger → Doppelschütze → Feuerwand → Dauerbeschuss → Kugelhagel.
	_unlock(tower, ["ct501_b1", "ct501_b2", "ct501_b3", "ct501_b6", "ct501_b7"])
	check_eq(tower.get_progress().available_points(), 0, "9 Punkte verbraucht")
	check_eq(tower.get_ability_shots(), 1, "Kugelhagel: +1 Salvenschuss")
	check_eq(tower.get_shot_count(), 3, "Doppelschütze + Kugelhagel: 3 Schüsse je Salve")
	check_almost_eq(tower.damage, 9.0 * 1.08, 0.0001, "Dauerbeschuss: Schaden +8 %")
	check_almost_eq(tower.get_ability_power(), 1.5, 0.0001, "kein Macht-Bonus in diesem Pfad")
	_freeze_normal_attacks(tower)
	var target := _spawn("atSt", d, 5.0)
	check_almost_eq(target.max_health, 750.0, 0.001)
	_game.set_selected_tower(tower)
	check(_game.use_selected_ability(), "Präzisionssalve startet")
	check_eq(_game.projectile_pool.active_count(), 1, "erster Salvenschuss sofort")
	for i in 5:
		tower.advance(0.165)
		check_eq(_game.projectile_pool.active_count(), i + 2, "Salvenschuss %d abgefeuert" % (i + 2))
	check(not tower.is_ability_active(), "Salve nach sechs Schüssen beendet")
	var per_shot: float = tower.damage * 1.5 - 3.0 * 0.6  # Panzerung 3, 40 % durchdrungen
	check_almost_eq(per_shot, 9.72 * 1.5 - 1.8, 0.001)
	_advance_projectiles_until_done()
	check_eq(_game.projectile_pool.active_count(), 0, "alle sechs Schüsse angekommen")
	check_almost_eq(target.health, 750.0 - 6.0 * per_shot, 0.01, "sechs Treffer statt fünf")
	check(target.is_alive())
	# Zweiter 501st mit Elite-Pfad: Macht +15 %, Abklingzeit −15 %.
	var spot2 := _build_spot(0.6)
	check(not spot2.is_empty())
	if spot2.is_empty():
		return
	var elite := _place("clone_trooper", spot2["point"])
	_level_to(10, elite)
	_unlock(elite, ["ct501_b1", "ct501_b2", "ct501_b8", "ct501_b9", "ct501_b10"])
	check_eq(elite.get_progress().available_points(), 0, "9 Punkte verbraucht")
	check_almost_eq(elite.get_ability_power(), 1.5 * 1.15, 0.0001, "Elite der Republik: Macht +15 %")
	check_almost_eq(elite.get_ability_cooldown(), 14.0 * 0.85, 0.0001, "Abklingzeit −15 % auf 11,9 s")
	check_almost_eq(elite.ability_cooldown_total, 14.0 * 0.85, 0.0001, "Turmdaten übernehmen die Skill-Abklingzeit")
	check_eq(elite.get_ability_shots(), 0, "kein Zusatzschuss in diesem Pfad")
	check_eq(elite.get_shot_count(), 3, "Doppelschütze + Veteranen-Trupp: 3 Schüsse je Salve")


func test_clone_heavy_emp_skills_extend_radius_power_and_slow() -> void:
	var spot := _build_spot(0.4)
	check(not spot.is_empty())
	if spot.is_empty():
		return
	var tower := _place("clone_heavy", spot["point"])
	_level_to(10, tower)
	# Ionensturm-Pfad: Aufgeladener Schuss → Haltefeld → Resonanzspule → Ionenentladung → Kettenblitz.
	_unlock(tower, ["ct212_b1", "ct212_b2", "ct212_b3", "ct212_b4", "ct212_b5"])
	check_eq(tower.get_progress().available_points(), 0, "9 Punkte verbraucht")
	check_almost_eq(tower.get_ability_power(), 2.0 * 1.15, 0.0001, "Kettenblitz: Macht +15 %")
	check_almost_eq(tower.get_ability_radius(), 5.0 * 1.15, 0.0001, "Ionenentladung: Radius +15 %")
	check_almost_eq(tower.get_ability_cooldown(), 18.0, 0.0001, "Abklingzeit unverändert 18 s")
	check_almost_eq(tower.damage, 8.0 * 1.06, 0.0001, "Resonanzspule: Schaden +6 %")
	check_almost_eq(float(tower.stats["ion_bonus"]), 2.0 * 1.30, 0.0001, "Ionenbonus +30 %")
	check_almost_eq(float(tower.stats["slow"]), 0.51, 0.0001, "Verlangsamung 51 %")
	check_almost_eq(float(tower.stats["slow_duration"]), 2.5, 0.0001, "Verlangsamungsdauer 2,5 s")
	_freeze_normal_attacks(tower)
	var edge_p := _progress_between(tower.global_position, 5.25, 5.6)
	check(edge_p >= 0.0, "Pfadpunkt zwischen Basisradius 5,0 m und Skill-Radius 5,75 m vorhanden")
	if edge_p < 0.0:
		return
	var edge := _spawn("atSt", edge_p, 5.0)
	var far := _spawn("atSt", _progress_far_from(tower.global_position, 9.0), 2.0)
	check_almost_eq(edge.max_health, 750.0, 0.001)
	_game.set_selected_tower(tower)
	# Erwarteter EMP-Schaden: 8,48 (Schaden) × 2,3 (Fähigkeit) × 2,6 (Ion) × 1,2 (vs. Panzer) − 3 Panzerung.
	var expected := 8.48 * 2.3 * 2.6 * 1.20 - 3.0
	check(_game.use_selected_ability(), "Ionen-EMP startet")
	check_almost_eq(edge.health, 750.0 - expected, 0.001, "Skill-Radius und -Macht wirken im EMP")
	check_almost_eq(far.health, far.max_health, 0.001, "weit außerhalb kein Schaden")
	check(edge.is_alive() and edge.is_ion_weak(), "AT-ST ionengeschwächt")
	check(edge.is_slowed(), "AT-ST verlangsamt")
	check_almost_eq(edge.get_slow_factor(), 0.40 - 0.04, 0.001, "EMP-Verlangsamung 36 % aus Skill")
	check_almost_eq(edge.get_slow_time_left(), 3.0 + 0.5, 0.001, "EMP-Dauer 3,5 s aus Skill")
	check(not far.is_slowed())


# ==============================================================================
# Synergien: synergy_pct verstärkt aktive Synergien
# ==============================================================================

func test_synergy_pct_amplifies_active_synergy_and_resets_cleanly() -> void:
	var anakin := _place("anakin", Vector2(-12.0, 2.0))
	var heavy := _place("clone_heavy", Vector2(-9.0, 2.0))
	check(anakin != null and heavy != null)
	if anakin == null or heavy == null:
		return
	check(_game.is_synergy_active("controlled_attack"), "Kontrollierter Angriff aktiv")
	var active_ids: Array = _game.get_active_synergies()
	check_eq(active_ids, ["controlled_attack"], "nur diese Synergie")
	check_almost_eq(_game._tower_synergy_power(anakin), 1.0, 0.0001, "ohne Skill Faktor 1,0")
	_game.set_selected_tower(anakin)
	check(_game.hud.get_tower_synergy_text().contains("● Kontrollierter Angriff"), "Panel zeigt aktive Synergie")
	# Basis: +30 % auf ionengeschwächte Gegner, +25 % zusätzlich für den Machtstoß.
	var t1 := _spawn("stormtrooper", 6.0, 5.0)
	t1.apply_ion_weak(10.0)
	check_almost_eq(_game._apply_damage(t1, 10.0, "melee", anakin), 13.0, 0.001, "Basis: +30 %")
	t1.apply_ion_weak(10.0)
	check_almost_eq(_game._apply_damage(t1, 10.0, "push", anakin), 15.5, 0.001, "Basis: +55 % für Machtstoß")
	# Skill-Knoten Machtband-Abzweig (c3 → c6 → c7) gibt synergy_pct +15 %.
	_level_to(10, anakin)
	_unlock(anakin, ["anakin_c1", "anakin_c2", "anakin_c3", "anakin_c6", "anakin_c7"])
	check_eq(anakin.get_progress().available_points(), 0, "9 Punkte verbraucht")
	check_almost_eq(anakin.get_mod("synergy_pct"), 0.15, 0.0001, "Synergie-Verstärkung +15 %")
	_game._recompute_synergies()
	check_almost_eq(_game._tower_synergy_power(anakin), 1.15, 0.0001, "Faktor 1,15 auf Anakin")
	check_almost_eq(_game._tower_synergy_power(heavy), 1.0, 0.0001, "der Klon-Schwere bleibt Faktor 1,0")
	check(_game.is_synergy_active("controlled_attack"), "Synergie bleibt aktiv")
	var t2 := _spawn("stormtrooper", 6.0, 5.0)
	t2.apply_ion_weak(10.0)
	check_almost_eq(_game._apply_damage(t2, 10.0, "melee", anakin), 10.0 * (1.0 + 0.30 * 1.15), 0.001, "verstärkt: +34,5 %")
	t2.apply_ion_weak(10.0)
	check_almost_eq(_game._apply_damage(t2, 10.0, "push", anakin), 10.0 * (1.0 + 0.55 * 1.15), 0.001, "verstärkt: +63,25 % für Machtstoß")
	# Zurücksetzen entfernt die Verstärkung vollständig.
	check_eq(anakin.reset_skills(), 9)
	_game._recompute_synergies()
	check_almost_eq(anakin.get_mod("synergy_pct"), 0.0, 0.0001, "kein synergy_pct nach Reset")
	check_almost_eq(_game._tower_synergy_power(anakin), 1.0, 0.0001, "Faktor wieder 1,0")
	var t3 := _spawn("stormtrooper", 6.0, 5.0)
	t3.apply_ion_weak(10.0)
	check_almost_eq(_game._apply_damage(t3, 10.0, "melee", anakin), 13.0, 0.001, "nach Reset wieder Basis +30 %")
	# Verkauf deaktiviert die Synergie und entfernt alle Synergieboni.
	_game.set_selected_tower(anakin)
	_game.hud.get_sell_button().pressed.emit()
	check(not _game.is_synergy_active("controlled_attack"), "Synergie ohne Anakin inaktiv")
	check(_game.get_active_synergies().is_empty())
	var bonuses := heavy.get_synergy_bonuses()
	check_almost_eq(float(bonuses.get("damage_mult", 0.0)), 0.0, 0.0001, "kein Rest-Synergiebonus am Klon-Schweren")
	check_almost_eq(float(bonuses.get("range_mult", 0.0)), 0.0, 0.0001)
	check_almost_eq(float(bonuses.get("fire_rate_mult", 0.0)), 0.0, 0.0001)
	check(_game._tower_synergy_ids(heavy).is_empty(), "keine Synergie-IDs mehr am Klon-Schweren")
