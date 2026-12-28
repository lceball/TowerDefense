extends TestCase
## Tests der vier Einheiten-Synergien (Kampfsystem-Overhaul):
## Jedi-Kampfverbund, Klontruppen-Koordination, Unterstützungsverbund und Kontrollierter Angriff
## – Auslöser, Radius, Panel-Anzeige, Schadensboni, Markierungen und Deaktivierung.

const MAIN_SCENE := preload("res://scenes/main.tscn")
const TEST_SETTINGS_PATH := "user://test_synergies_settings.cfg"

# Freie Baufelder in Echo Base mit bekannten Abständen (Meter):
# PA-PB 3,0 · PB-PC 3,0 · PA-PC 6,0 · PC-PD 5,39 · PA-PE 13,6 · PB-PC 3,0
const PA := Vector2(-15.0, 2.0)
const PB := Vector2(-12.0, 2.0)
const PC := Vector2(-9.0, 2.0)
const PD := Vector2(-4.0, 0.0)
const PE := Vector2(-2.0, 5.8)  # frei neben dem neuen L1-Vorfeld (alter Platz lag auf dem Weg)

var _game: Game = null


func before_each() -> void:
	OS.set_environment("EB_SETTINGS_PATH", TEST_SETTINGS_PATH)
	OS.set_environment("EB_PROGRESS_PATH", "")
	if FileAccess.file_exists(TEST_SETTINGS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS_PATH))
	_game = MAIN_SCENE.instantiate() as Game
	root.add_child(_game)
	_game.settings.data["graphics"]["display_mode"] = "window"
	_game.start_new_game()
	_game.main_menu.close_instant()
	_game.camera.complete_transition()
	_game.economy.earn(3000)


func after_each() -> void:
	if _game != null:
		root.remove_child(_game)
		_game.free()
		_game = null
	Engine.time_scale = 1.0
	GameSettings.release_actions()
	OS.set_environment("EB_SETTINGS_PATH", "")
	OS.set_environment("EB_PROGRESS_PATH", "")
	if FileAccess.file_exists(TEST_SETTINGS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS_PATH))


func _build(type: String, point: Vector2) -> Tower:
	var before := _game.towers_root.get_child_count()
	var ok := _game.place_tower_at(point, type)
	check(ok, "%s muss bei %s baubar sein" % [type, str(point)])
	if not ok or _game.towers_root.get_child_count() == before:
		return null
	return _game.towers_root.get_child(_game.towers_root.get_child_count() - 1) as Tower


func _sell(tower: Tower) -> void:
	if tower == null:
		return
	_game.set_selected_tower(tower)
	_game.hud.get_sell_button().pressed.emit()
	_game.set_selected_tower(null)


func _sell_all() -> void:
	var towers: Array[Tower] = []
	for child in _game.towers_root.get_children():
		towers.append(child as Tower)
	for t in towers:
		_sell(t)
	check_eq(_game.towers_root.get_child_count(), 0, "alle Türme verkauft")


func _spawn(type: String, hp_mult: float = 5.0, progress: float = 0.0) -> Enemy:
	var enemy := _game.spawn_enemy(type, 1, hp_mult, 1.0, 0)
	enemy.set_physics_process(false)
	enemy.progress = progress
	return enemy


func _path_point(distance: float) -> Vector3:
	var path := _game.map.path
	return path.global_transform * path.curve.sample_baked(clampf(distance, 0.0, path.curve.get_baked_length()))


func _free_point_near(point: Vector3, min_r: float = 1.5, max_r: float = 6.0) -> Variant:
	var base := Vector2(point.x, point.z)
	var r := min_r
	while r <= max_r + 0.001:
		for i in 32:
			var ang := TAU * float(i) / 32.0
			var cand := base + Vector2(cos(ang), sin(ang)) * r
			if _game.can_place_at(cand):
				return cand
		r += 0.25
	return null


## Baut einen Turm nahe des Pfadpunkts d, der alle Abstandsauflagen erfüllt ([[Turm, max_m], ...]).
func _build_near(type: String, d: float, constraints: Array = []) -> Tower:
	var pp := _path_point(d)
	var base := Vector2(pp.x, pp.z)
	var r := 1.5
	while r <= 7.5:
		for i in 40:
			var ang := TAU * float(i) / 40.0
			var cand := base + Vector2(cos(ang), sin(ang)) * r
			if not _game.can_place_at(cand):
				continue
			var ok := true
			for c in constraints:
				var t: Tower = c[0]
				var tp := Vector2(t.global_position.x, t.global_position.z)
				if cand.distance_to(tp) > float(c[1]):
					ok = false
					break
			if ok and _game.place_tower_at(cand, type):
				return _game.towers_root.get_child(_game.towers_root.get_child_count() - 1) as Tower
		r += 0.25
	# Fallback: rund um den ersten Bezugsturm suchen (z. B. wenn der Pfadpunkt eng ist).
	if not constraints.is_empty():
		var anchor: Tower = constraints[0][0]
		var center := Vector2(anchor.global_position.x, anchor.global_position.z)
		var rr := 1.5
		while rr <= 6.0:
			for i in 40:
				var ang := TAU * float(i) / 40.0
				var cand := center + Vector2(cos(ang), sin(ang)) * rr
				if not _game.can_place_at(cand):
					continue
				var ok2 := true
				for c in constraints:
					var t: Tower = c[0]
					var tp := Vector2(t.global_position.x, t.global_position.z)
					if cand.distance_to(tp) > float(c[1]):
						ok2 = false
						break
				if ok2 and _game.place_tower_at(cand, type):
					return _game.towers_root.get_child(_game.towers_root.get_child_count() - 1) as Tower
			rr += 0.25
	return null


# --- Daten ---------------------------------------------------------------------------------

func test_synergy_data_defines_four_distinct_limited_synergies() -> void:
	check_eq(SynergyData.ORDER, ["jedi_bond", "clone_coordination", "support_link", "controlled_attack"] as Array[String])
	var names: Array[String] = []
	for id in SynergyData.ORDER:
		var def := SynergyData.get_def(id)
		check(not def.is_empty(), "Definition %s vorhanden" % id)
		names.append(SynergyData.synergy_name(id))
		var radius := SynergyData.radius(id)
		check(radius >= 3.0 and radius <= 7.0, "%s: begrenzter Radius (%.1f m)" % [id, radius])
		check((def.get("units", []) as Array).size() >= 2, "%s: mindestens zwei Einheiten" % id)
		check((def.get("pairs", []) as Array).size() >= 1, "%s: Partnervoraussetzung" % id)
		check(not SynergyData.desc(id).is_empty(), "%s: Beschreibung" % id)
	var expected_names := ["Jedi-Kampfverbund", "Klontruppen-Koordination", "Unterstützungsverbund", "Kontrollierter Angriff"]
	check_eq(names, expected_names, "deutsche Synergienamen")
	check_eq(SynergyData.ids_for_type("ahsoka"), ["jedi_bond", "support_link"] as Array[String])
	check_eq(SynergyData.ids_for_type("anakin"), ["jedi_bond", "controlled_attack"] as Array[String])
	check_eq(SynergyData.ids_for_type("clone_trooper"), ["clone_coordination", "support_link"] as Array[String])
	check_eq(SynergyData.ids_for_type("clone_heavy"), ["clone_coordination", "support_link", "controlled_attack"] as Array[String])
	check(SynergyData.ids_for_type("unbekannt").is_empty())
	# Berechnung ohne oder mit einem Turm liefert keine Synergie.
	var empty := SynergyData.compute([])
	check((empty["active_ids"] as Array).is_empty())
	check((empty["active"] as Dictionary).is_empty())
	var lone := Tower.new()
	lone.configure("ahsoka")
	check((SynergyData.compute([lone])["active_ids"] as Array).is_empty())
	lone.free()


# --- Jedi-Kampfverbund ----------------------------------------------------------------------

func test_jedi_bond_activates_for_both_jedi_improves_stats_and_toggles_with_panel() -> void:
	var ahsoka := _build("ahsoka", PC)
	var anakin := _build("anakin", PD)  # 5,39 m von Ahsoka (Radius 5,5 m)
	check_not_null(ahsoka)
	check_not_null(anakin)
	if ahsoka == null or anakin == null:
		return
	check(_game.is_synergy_active("jedi_bond"), "Jedi-Kampfverbund aktiv")
	check_eq(_game.get_active_synergies(), ["jedi_bond"] as Array[String], "keine weiteren Synergien")
	var base_a := GameData.tower_stats("ahsoka", 1)
	var base_n := GameData.tower_stats("anakin", 1)
	check_almost_eq(float(ahsoka.stats["damage"]), float(base_a["damage"]) * 1.15, 0.001, "Ahsoka +15 % Schaden")
	check_almost_eq(float(ahsoka.stats["fire_rate"]), float(base_a["fire_rate"]) * 1.08, 0.001, "Ahsoka +8 % Feuerrate")
	check_almost_eq(float(ahsoka.stats["range"]), float(base_a["range"]), 0.001, "Ahsoka-Reichweite unverändert")
	check_almost_eq(float(anakin.stats["damage"]), float(base_n["damage"]) * 1.15, 0.001, "Anakin +15 % Schaden")
	check_almost_eq(float(anakin.stats["fire_rate"]), float(base_n["fire_rate"]) * 1.08, 0.001, "Anakin +8 % Feuerrate")
	check_almost_eq(float(anakin.stats["range"]), float(base_n["range"]), 0.001, "Anakin-Reichweite unverändert")
	# Panel: aktive Synergie grün mit Punkt, mögliche grau mit Kreis.
	_game.set_selected_tower(ahsoka)
	check(_game.hud.is_tower_synergy_visible(), "Synergieanzeige im Trupp-Panel sichtbar")
	var text := _game.hud.get_tower_synergy_text()
	check(text.contains("● Jedi-Kampfverbund"), "aktive Synergie hervorgehoben")
	check(text.contains("○ Unterstützungsverbund"), "mögliche, aber inaktive Synergie grau")
	_game.set_selected_tower(anakin)
	var text_n := _game.hud.get_tower_synergy_text()
	check(text_n.contains("● Jedi-Kampfverbund"))
	check(text_n.contains("○ Kontrollierter Angriff"))
	# Deaktivierung beim Verkauf eines Partners.
	_game.hud.clear_toast_queue()
	_sell(anakin)
	check(not _game.is_synergy_active("jedi_bond"), "nach Verkauf von Anakin ist die Synergie aus")
	check(_game.get_active_synergies().is_empty())
	check_almost_eq(float(ahsoka.stats["damage"]), float(base_a["damage"]), 0.001, "Ahsoka-Basiswerte wiederhergestellt")
	check_almost_eq(float(ahsoka.stats["fire_rate"]), float(base_a["fire_rate"]), 0.001)
	_game.set_selected_tower(ahsoka)
	check(_game.hud.get_tower_synergy_text().contains("○ Jedi-Kampfverbund"), "Panel zeigt Synergie wieder als inaktiv")
	# Erneutes Platzieren aktiviert sie wieder und meldet sie als Toast.
	_game.hud.clear_toast_queue()
	var anakin2 := _build("anakin", PD)
	check(_game.is_synergy_active("jedi_bond"), "mit neuem Partner wieder aktiv")
	check_eq(_game.hud.get_toast_queue_size(), 1, "Aktivierung wird gemeldet")
	check_almost_eq(float(anakin2.stats["damage"]), float(base_n["damage"]) * 1.15, 0.001)
	check_almost_eq(float(ahsoka.stats["damage"]), float(base_a["damage"]) * 1.15, 0.001, "Bonus nicht kumulativ gestapelt")


# --- Radius-Grenzen --------------------------------------------------------------------------

func test_synergies_require_proximity_and_deactivate_outside_radius() -> void:
	# Jedi-Paar weit auseinander (18 m): keine Synergie.
	var ahsoka := _build("ahsoka", PA)
	var anakin := _build("anakin", PE)
	check(not _game.is_synergy_active("jedi_bond"), "Jedi außerhalb 5,5 m: keine Synergie")
	check(not _game.is_synergy_active("support_link"))
	check(not _game.is_synergy_active("controlled_attack"))
	check_almost_eq(float(ahsoka.stats["damage"]), float(GameData.tower_stats("ahsoka", 1)["damage"]), 0.001)
	check_almost_eq(float(anakin.stats["damage"]), float(GameData.tower_stats("anakin", 1)["damage"]), 0.001)
	_game.set_selected_tower(ahsoka)
	check(_game.hud.get_tower_synergy_text().contains("○ Jedi-Kampfverbund"), "Panel zeigt inaktive Synergie")
	_sell_all()
	# Klontruppen weit auseinander: keine Koordination, keine Ion-Markierung.
	var trooper := _build("clone_trooper", PA)
	var heavy := _build("clone_heavy", PE)
	check(not _game.is_synergy_active("clone_coordination"), "Klone außerhalb 6,0 m: keine Koordination")
	check(not _game.is_synergy_active("support_link"))
	var enemy := _spawn("stormtrooper", 5.0)
	_game._apply_damage(enemy, 10.0, "ion", heavy, {"ion_bonus": 2.0})
	check(not enemy.has_ion_mark(), "ohne Koordination keine Ion-Markierung")
	var hp1 := enemy.health
	check_almost_eq(_game._apply_damage(enemy, 10.0, "blaster", trooper), 10.0, 0.001, "ohne Markierung normaler Schaden")
	check_almost_eq(enemy.health, hp1 - 10.0, 0.001)
	_sell_all()
	# Ahsoka + Klon weit auseinander: kein Unterstützungsverbund.
	var ahsoka2 := _build("ahsoka", PA)
	var trooper2 := _build("clone_trooper", PE)
	check(not _game.is_synergy_active("support_link"), "Unterstützungsverbund außerhalb 6,5 m inaktiv")
	check_almost_eq(float(trooper2.stats["range"]), float(GameData.tower_stats("clone_trooper", 1)["range"]), 0.001, "keine Reichweitenerhöhung")
	var enemy2 := _spawn("stormtrooper", 5.0)
	_game._apply_damage(enemy2, 10.0, "melee", ahsoka2)
	check(not enemy2.has_sabre_mark(), "ohne Unterstützungsverbund keine Klingenmarkierung")
	_sell_all()
	# Anakin + 212th weit auseinander: kein Kontrollierter Angriff.
	var anakin2 := _build("anakin", PA)
	var heavy2 := _build("clone_heavy", PE)
	check(not _game.is_synergy_active("controlled_attack"), "Kontrollierter Angriff außerhalb 6,0 m inaktiv")
	var enemy3 := _spawn("stormtrooper", 5.0)
	enemy3.apply_ion_weak(5.0)
	check_almost_eq(_game._apply_damage(enemy3, 10.0, "melee", anakin2), 10.0, 0.001, "kein Bonus auf ionengeschwächte Gegner ohne Synergie")
	check_almost_eq(_game._apply_damage(enemy3, 10.0, "push", anakin2), 10.0, 0.001)
	check_not_null(heavy2)


# --- Klontruppen-Koordination ----------------------------------------------------------------

func test_clone_coordination_ion_marks_targets_for_501st_blasters() -> void:
	var trooper := _build("clone_trooper", PA)
	var heavy := _build("clone_heavy", PB)  # 3,0 m <= 6,0 m
	check(_game.is_synergy_active("clone_coordination"), "Klontruppen-Koordination aktiv")
	check_eq(_game.get_active_synergies(), ["clone_coordination"] as Array[String])
	# Kein pauschaler Schadens- oder Reichweitenbonus.
	check_almost_eq(float(trooper.stats["range"]), float(GameData.tower_stats("clone_trooper", 1)["range"]), 0.001)
	check_almost_eq(float(heavy.stats["range"]), float(GameData.tower_stats("clone_heavy", 1)["range"]), 0.001)
	check_almost_eq(float(trooper.stats["damage"]), float(GameData.tower_stats("clone_trooper", 1)["damage"]), 0.001)
	_game.set_selected_tower(heavy)
	check(_game.hud.get_tower_synergy_text().contains("● Klontruppen-Koordination"), "Panel zeigt aktive Koordination")
	check(_game.hud.get_tower_synergy_text().contains("○ Kontrollierter Angriff"), "übrige Synergie inaktiv")
	# 212th-Ionentladung markiert das Ziel (4 s); 501st-Blaster treffen es für +25 %.
	var target := _spawn("stormtrooper", 5.0)  # 170 LP, Panzerung 0
	var ion_applied := _game._apply_damage(target, 10.0, "ion", heavy, {"ion_bonus": 2.0})
	check_almost_eq(ion_applied, 20.0, 0.001, "Ionentreffer 10 * 2,0")
	check(target.has_ion_mark(), "Ionentladung markiert das Ziel")
	check(target.is_ion_weak(), "Ionenschwäche ebenfalls gesetzt")
	var hp_after_ion := target.health
	var marked_hit := _game._apply_damage(target, 10.0, "blaster", trooper)
	check_almost_eq(marked_hit, 12.5, 0.001, "501st-Blaster auf markiertes Ziel: +25 %")
	check_almost_eq(target.health, hp_after_ion - 12.5, 0.001)
	# Ein nicht markiertes Ziel erhält keinen Bonus.
	var fresh := _spawn("stormtrooper", 5.0)
	check_almost_eq(_game._apply_damage(fresh, 10.0, "blaster", trooper), 10.0, 0.001)
	# Andere Turmtypen profitieren nicht vom 501st-Bonus (nur 501st-Blaster).
	var heavy_hit := _game._apply_damage(target, 10.0, "blaster", heavy)
	check_almost_eq(heavy_hit, 10.0, 0.001, "212th-Blaster erhält den 501st-Markierungsbonus nicht")
	# Markierung läuft nach 4 s ab.
	target.advance(4.1)
	check(not target.has_ion_mark(), "Ion-Markierung abgelaufen")
	var unmarked_hit := _game._apply_damage(target, 10.0, "blaster", trooper)
	check_almost_eq(unmarked_hit, 10.0, 0.001, "nach Ablauf kein Bonus mehr")
	# Ohne Partner markiert der 212th nicht.
	_sell(heavy)
	check(not _game.is_synergy_active("clone_coordination"))
	var heavy_far := _build("clone_heavy", PE)
	var lone_target := _spawn("stormtrooper", 5.0)
	_game._apply_damage(lone_target, 10.0, "ion", heavy_far, {"ion_bonus": 2.0})
	check(not lone_target.has_ion_mark(), "ohne Koordination keine Markierung")
	check_almost_eq(_game._apply_damage(lone_target, 10.0, "blaster", trooper), 10.0, 0.001)


func test_clone_coordination_does_not_stack_with_multiple_heavy_troopers() -> void:
	var trooper := _build("clone_trooper", PA)
	var heavy_b := _build("clone_heavy", PB)
	var heavy_c := _build("clone_heavy", PC)  # 6,0 m von PA, 3,0 m von PB
	check_not_null(trooper)
	check_not_null(heavy_b)
	check_not_null(heavy_c)
	if trooper == null or heavy_b == null or heavy_c == null:
		return
	check(_game.is_synergy_active("clone_coordination"), "Koordination mit zwei 212th aktiv")
	check_eq(_game.get_active_synergies(), ["clone_coordination"] as Array[String], "Synergie zählt nur einmal")
	var target := _spawn("stormtrooper", 5.0)
	_game._apply_damage(target, 10.0, "ion", heavy_b, {"ion_bonus": 2.0})
	_game._apply_damage(target, 10.0, "ion", heavy_c, {"ion_bonus": 2.0})
	check(target.has_ion_mark())
	var hit := _game._apply_damage(target, 10.0, "blaster", trooper)
	check_almost_eq(hit, 12.5, 0.001, "Markierungsbonus bleibt +25 % (kein Stapeln auf +50 %)")


# --- Unterstützungsverbund ---------------------------------------------------------------------

func test_support_link_extends_clone_range_and_marks_targets_for_clones() -> void:
	var ahsoka := _build("ahsoka", PB)
	var trooper := _build("clone_trooper", PC)  # 3,0 m <= 6,5 m
	check(_game.is_synergy_active("support_link"), "Unterstützungsverbund aktiv")
	check_eq(_game.get_active_synergies(), ["support_link"] as Array[String])
	var base_c := GameData.tower_stats("clone_trooper", 1)
	var base_a := GameData.tower_stats("ahsoka", 1)
	check_almost_eq(float(trooper.stats["range"]), float(base_c["range"]) * 1.12, 0.001, "Klontruppen +12 % Reichweite")
	check_almost_eq(float(trooper.stats["damage"]), float(base_c["damage"]), 0.001, "kein pauschaler Schadensbonus")
	check_almost_eq(float(ahsoka.stats["range"]), float(base_a["range"]), 0.001, "Ahsoka erhält keinen Reichweitenbonus")
	check_almost_eq(float(ahsoka.stats["damage"]), float(base_a["damage"]), 0.001)
	_game.set_selected_tower(trooper)
	check(_game.hud.get_tower_synergy_text().contains("● Unterstützungsverbund"), "Panel zeigt aktiven Verbund")
	# Ahsoka markiert mit der Klinge (Nahkampf, Lichtschwertwurf, Wirbel).
	var target := _spawn("stormtrooper", 5.0)
	var melee_hit := _game._apply_damage(target, 10.0, "melee", ahsoka)
	check_almost_eq(melee_hit, 10.0, 0.001)
	check(target.has_sabre_mark(), "Klingentreffer markiert das Ziel (4 s)")
	var hp_before := target.health
	var boosted := _game._apply_damage(target, 10.0, "blaster", trooper)
	check_almost_eq(boosted, 11.5, 0.001, "Klontruppen-Blaster auf Klingenmarkierung: +15 %")
	check_almost_eq(target.health, hp_before - 11.5, 0.001)
	var fresh := _spawn("stormtrooper", 5.0)
	check_almost_eq(_game._apply_damage(fresh, 10.0, "blaster", trooper), 10.0, 0.001, "unmarkiertes Ziel: normal")
	# Lichtschwertwurf (sabre) markiert ebenfalls, Blaster nicht.
	var target2 := _spawn("stormtrooper", 5.0)
	_game._apply_damage(target2, 10.0, "blaster", ahsoka)
	check(not target2.has_sabre_mark(), "kein Klingenhieb, keine Markierung")
	_game._apply_damage(target2, 10.0, "sabre", ahsoka)
	check(target2.has_sabre_mark(), "Lichtschwertwurf markiert")
	# Sichtbarer Statusring folgt der Markierung und verschwindet mit ihr.
	target2.advance(0.05)
	check(target2.get_visual().is_mark_fx_visible(), "Markierungsring sichtbar")
	target2.advance(4.1)
	check(not target2.has_sabre_mark(), "Klingenmarkierung nach 4 s abgelaufen")
	check(not target2.get_visual().is_mark_fx_visible(), "Markierungsring verschwunden")
	var expired_hit := _game._apply_damage(target2, 10.0, "blaster", trooper)
	check_almost_eq(expired_hit, 10.0, 0.001, "nach Ablauf kein Bonus")
	# 212th profitiert ebenfalls von Reichweite und Klingenmarkierung.
	var heavy := _build("clone_heavy", PA)  # 3,0 m von PB? PA-PB = 3,0 -> in Reichweite (6,5 m)
	check(_game.is_synergy_active("support_link"))
	check(_game.is_synergy_active("clone_coordination"), "Klone bilden zusätzlich Koordination")
	check_almost_eq(float(heavy.stats["range"]), float(GameData.tower_stats("clone_heavy", 1)["range"]) * 1.12, 0.001, "auch 212th +12 % Reichweite")
	var target3 := _spawn("stormtrooper", 5.0)
	_game._apply_damage(target3, 10.0, "melee", ahsoka)
	var heavy_hit := _game._apply_damage(target3, 10.0, "blaster", heavy)
	check_almost_eq(heavy_hit, 11.5, 0.001, "212th-Blaster profitiert von der Klingenmarkierung")


# --- Kontrollierter Angriff --------------------------------------------------------------------

func test_controlled_attack_boosts_anakin_against_ion_weakened_enemies() -> void:
	var anakin := _build("anakin", PB)
	var heavy := _build("clone_heavy", PC)  # 3,0 m <= 6,0 m
	check(_game.is_synergy_active("controlled_attack"), "Kontrollierter Angriff aktiv")
	check_eq(_game.get_active_synergies(), ["controlled_attack"] as Array[String])
	check_almost_eq(float(anakin.stats["damage"]), float(GameData.tower_stats("anakin", 1)["damage"]), 0.001, "kein pauschaler Schadensbonus")
	_game.set_selected_tower(anakin)
	check(_game.hud.get_tower_synergy_text().contains("● Kontrollierter Angriff"))
	check(_game.hud.get_tower_synergy_text().contains("○ Jedi-Kampfverbund"))
	# Ionenschwäche organisch über einen 212th-Treffer erzeugen.
	var target := _spawn("stormtrooper", 6.0)  # 204 LP
	var ion_hit := _game._apply_damage(target, 5.0, "ion", heavy, {"ion_bonus": 2.0})
	check_almost_eq(ion_hit, 10.0, 0.001, "212th verursacht regulären Ionenschaden (kein Anakin-Bonus)")
	check(target.is_ion_weak(), "Ziel ionengeschwächt")
	check(not target.has_ion_mark(), "ohne 501st keine Markierung")
	var hp0 := target.health
	var melee_hit := _game._apply_damage(target, 10.0, "melee", anakin)
	check_almost_eq(melee_hit, 13.0, 0.001, "Anakin +30 % auf ionengeschwächte Gegner")
	check_almost_eq(target.health, hp0 - 13.0, 0.001)
	var push_hit := _game._apply_damage(target, 10.0, "push", anakin)
	check_almost_eq(push_hit, 15.5, 0.001, "Machtstoß zusätzlich +25 % (+30 % + 25 % = +55 %)")
	# Nicht ionengeschwächte Gegner erhalten keinen Bonus.
	var plain := _spawn("stormtrooper", 6.0)
	check_almost_eq(_game._apply_damage(plain, 10.0, "melee", anakin), 10.0, 0.001)
	check_almost_eq(_game._apply_damage(plain, 10.0, "push", anakin), 10.0, 0.001)
	# Der Bonus gilt nur für Anakin, nicht für andere Türme.
	var hp2 := target.health
	check_almost_eq(_game._apply_damage(target, 10.0, "blaster", heavy), 10.0, 0.001, "212th erhält keinen Anakin-Bonus")
	check_almost_eq(target.health, hp2 - 10.0, 0.001)
	# Schwäche läuft ab: danach normaler Schaden.
	target.advance(3.6)
	check(not target.is_ion_weak(), "Ionenschwäche abgelaufen")
	check_almost_eq(_game._apply_damage(target, 10.0, "melee", anakin), 10.0, 0.001)
	# Ein zweiter 212th stapelt den Bonus nicht.
	var heavy_b := _build("clone_heavy", PA)  # 3,0 m von Anakin (PB), 6,0 m von 212th (PC)
	check_not_null(heavy_b)
	if heavy_b != null:
		check(_game.is_synergy_active("controlled_attack"))
		var target2 := _spawn("stormtrooper", 6.0)
		target2.apply_ion_weak(5.0)
		check_almost_eq(_game._apply_damage(target2, 10.0, "melee", anakin), 13.0, 0.001, "Bonus bleibt +30 % (kein Stapeln)")
		check_almost_eq(_game._apply_damage(target2, 10.0, "push", anakin), 15.5, 0.001, "Stoßbonus bleibt +25 % (nicht gestapelt)")


func test_controlled_attack_push_slows_ion_weakened_enemies_harder_and_longer() -> void:
	var d := _game.map.path.curve.get_baked_length() * 0.4
	var anakin := _build_near("anakin", d)
	check_not_null(anakin)
	if anakin == null:
		return
	var heavy := _build_near("clone_heavy", d, [[anakin, 5.8]])
	check_not_null(heavy, "212th in Reichweite von Anakin baubar")
	if heavy == null:
		return
	check(_game.is_synergy_active("controlled_attack"), "Kontrollierter Angriff aktiv")
	var ion_enemy := _spawn("stormtrooper", 5.0, d)  # 170 LP
	var plain_enemy := _spawn("stormtrooper", 5.0, d + 0.3)
	ion_enemy.apply_ion_weak(5.0)
	anakin._attack_cooldown = 10.0
	_game.set_selected_tower(anakin)
	check(_game.use_selected_ability(), "Machtstoß startet")
	# Ionengeschwächt: Schaden +55 % (30 % Kontrolle + 25 % Stoß), Slow 0,5 × (1 - 0,35) = 0,325 für 2,0 + 0,8 = 2,8 s.
	check_almost_eq(ion_enemy.health, 170.0 - 34.0 * 1.7 * 1.55, 0.01, "erhöhter Stoßschaden auf ionengeschwächte Gegner")
	check_almost_eq(ion_enemy.get_slow_factor(), 0.325, 0.002, "stärkere Verlangsamung")
	check_almost_eq(ion_enemy.get_slow_time_left(), 2.8, 0.001, "längere Verlangsamung")
	check(ion_enemy.get_current_speed() < ion_enemy.move_speed * 0.4, "deutlich langsamer als normal verlangsamt")
	# Normaler Gegner: Standardwirkung.
	check_almost_eq(plain_enemy.health, 170.0 - 34.0 * 1.7, 0.01, "normaler Stoßschaden")
	check_almost_eq(plain_enemy.get_slow_factor(), 0.5, 0.001, "Standard-Verlangsamung 50 %")
	check_almost_eq(plain_enemy.get_slow_time_left(), 2.0, 0.001, "Standarddauer 2,0 s")
	# Beide bleiben auf dem Pfad.
	check(ion_enemy is PathFollow3D and ion_enemy.get_parent() == _game.map.path)
	check(plain_enemy is PathFollow3D and plain_enemy.get_parent() == _game.map.path)
	check_almost_eq(ion_enemy.progress, d, 0.0001)
	check_almost_eq(plain_enemy.progress, d + 0.3, 0.0001)


func test_controlled_attack_slow_bonus_absent_without_synergy() -> void:
	var d := _game.map.path.curve.get_baked_length() * 0.4
	var anakin := _build_near("anakin", d)
	check_not_null(anakin)
	if anakin == null:
		return
	check(not _game.is_synergy_active("controlled_attack"), "ohne 212th keine Synergie")
	var ion_enemy := _spawn("stormtrooper", 5.0, d)
	ion_enemy.apply_ion_weak(5.0)
	anakin._attack_cooldown = 10.0
	_game.set_selected_tower(anakin)
	check(_game.use_selected_ability())
	check_almost_eq(ion_enemy.health, 170.0 - 34.0 * 1.7, 0.01, "ohne Synergie kein Zusatzschaden auf ionengeschwächte Gegner")
	check_almost_eq(ion_enemy.get_slow_factor(), 0.5, 0.001, "Standard-Verlangsamung")
	check_almost_eq(ion_enemy.get_slow_time_left(), 2.0, 0.001, "Standarddauer")


# --- Alle vier zusammen & Berechnungszeitpunkt ------------------------------------------------

func test_all_four_synergies_combine_without_stacking_and_recompute_only_on_changes() -> void:
	var d := _game.map.path.curve.get_baked_length() * 0.4
	var ahsoka := _build_near("ahsoka", d)
	check_not_null(ahsoka, "Ahsoka baubar")
	if ahsoka == null:
		return
	var anakin := _build_near("anakin", d, [[ahsoka, 5.4]])
	var trooper := _build_near("clone_trooper", d, [[ahsoka, 6.4]])
	check_not_null(anakin, "Anakin im Jedi-Radius baubar")
	check_not_null(trooper, "501st im Unterstützungsradius baubar")
	if anakin == null or trooper == null:
		return
	var heavy := _build_near("clone_heavy", d, [[trooper, 5.9], [anakin, 5.9]])
	check_not_null(heavy, "212th in Reichweite von 501st und Anakin baubar")
	if heavy == null:
		return
	check_eq(_game.get_active_synergies(), ["jedi_bond", "clone_coordination", "support_link", "controlled_attack"] as Array[String], "alle vier Synergien aktiv")
	# Boni je Einheit: jeder Bonus zählt genau einmal.
	check_almost_eq(float(ahsoka.stats["damage"]), float(GameData.tower_stats("ahsoka", 1)["damage"]) * 1.15, 0.001, "Ahsoka nur Jedi-Bonus")
	check_almost_eq(float(ahsoka.stats["range"]), float(GameData.tower_stats("ahsoka", 1)["range"]), 0.001)
	check_almost_eq(float(anakin.stats["damage"]), float(GameData.tower_stats("anakin", 1)["damage"]) * 1.15, 0.001, "Anakin nur Jedi-Bonus")
	check_almost_eq(float(trooper.stats["range"]), float(GameData.tower_stats("clone_trooper", 1)["range"]) * 1.12, 0.001, "501st nur Reichweitenbonus")
	check_almost_eq(float(trooper.stats["damage"]), float(GameData.tower_stats("clone_trooper", 1)["damage"]), 0.001, "501st kein Schadensbonus")
	check_almost_eq(float(trooper.stats["fire_rate"]), float(GameData.tower_stats("clone_trooper", 1)["fire_rate"]), 0.001)
	check_almost_eq(float(heavy.stats["range"]), float(GameData.tower_stats("clone_heavy", 1)["range"]) * 1.12, 0.001, "212th nur Reichweitenbonus")
	check_almost_eq(float(heavy.stats["damage"]), float(GameData.tower_stats("clone_heavy", 1)["damage"]), 0.001)
	# Panel des 212th listet alle drei möglichen Synergien als aktiv.
	_game.set_selected_tower(heavy)
	var text := _game.hud.get_tower_synergy_text()
	check(text.contains("● Klontruppen-Koordination"), "Koordination aktiv")
	check(text.contains("● Unterstützungsverbund"), "Unterstützungsverbund aktiv")
	check(text.contains("● Kontrollierter Angriff"), "Kontrollierter Angriff aktiv")
	# Keine Vollabfrage pro Frame: der Synergie-Zustand bleibt über Frames unverändert.
	var state := _game.get_synergy_state()
	state["__sentinel"] = true
	for i in 5:
		_game._process(0.016)
	_game._update_support_units(0.016)
	_game._refresh_ability_hud()
	check(_game.get_synergy_state().has("__sentinel"), "Synergien werden nicht in _process/_update_support_units neu berechnet")
	# Zustandsänderung (Verkauf) berechnet sofort neu.
	_sell(heavy)
	check(not _game.get_synergy_state().has("__sentinel"), "Verkauf löst Neuberechnung aus")
	check_eq(_game.get_active_synergies(), ["jedi_bond", "support_link"] as Array[String], "nach Verkauf des 212th bleiben Jedi-Bund und Unterstützungsverbund")
	check(_game.is_synergy_active("support_link"), "Unterstützungsverbund bleibt über Ahsoka + 501st bestehen")
	check(not _game.is_synergy_active("clone_coordination"), "Klontruppen-Koordination deaktiviert")
	check(not _game.is_synergy_active("controlled_attack"), "Kontrollierter Angriff deaktiviert")
	check_almost_eq(float(trooper.stats["range"]), float(GameData.tower_stats("clone_trooper", 1)["range"]) * 1.12, 0.001, "501st behält Reichweitenbonus")
	check_almost_eq(float(anakin.stats["damage"]), float(GameData.tower_stats("anakin", 1)["damage"]) * 1.15, 0.001, "Anakin behält Jedi-Bonus")
	_game.set_selected_tower(anakin)
	check(_game.hud.get_tower_synergy_text().contains("● Jedi-Kampfverbund"))
	check(_game.hud.get_tower_synergy_text().contains("○ Kontrollierter Angriff"), "Kontrollierter Angriff wieder inaktiv dargestellt")
