extends TestCase
## Tests for the original data set from the old config.js.
## The counts are verified here: exactly 4 tower types (2 clones, 2 Jedi) and 3 enemy types exist.


func test_four_tower_types_exist() -> void:
	check_eq(GameData.tower_count(), 4, "two clone troopers and two Jedi towers")
	var types := GameData.tower_types()
	check_eq(types.size(), 4)
	check_eq(types[0], "clone_trooper")
	check_eq(types[1], "clone_heavy")
	check_eq(types[2], "ahsoka")
	check_eq(types[3], "anakin")
	check_eq(GameData.tower("clone_trooper")["name"], "Klon-Soldat")
	check_eq(GameData.tower("clone_heavy")["name"], "Klon-Schwerer")
	check_eq(GameData.tower("ahsoka")["name"], "Ahsoka Tano")
	check_eq(GameData.tower("anakin")["name"], "Anakin Skywalker")
	check(not GameData.is_tower_type("blaster"), "old prototype towers are removed")
	check(not GameData.is_tower_type("ion"), "old prototype towers are removed")
	check(not GameData.is_tower_type("artillery"), "old prototype towers are removed")
	check(not GameData.is_tower_type("laser"), "no invented tower types")


func test_tower_costs_colors_and_skill_node_names() -> void:
	check_eq(GameData.tower("clone_trooper")["cost"], 60)
	check_eq(GameData.tower("clone_heavy")["cost"], 110)
	check_eq(GameData.tower("ahsoka")["cost"], 120)
	check_eq(GameData.tower("anakin")["cost"], 130)
	check_eq(GameData.tower_color("clone_trooper"), Color("#3b8cff"))
	check_eq(GameData.tower_color("clone_heavy"), Color("#ff9a2e"))
	check_eq(GameData.tower_color("ahsoka"), Color("#4fe3c1"))
	check_eq(GameData.tower_color("anakin"), Color("#4f8cff"))
	check_eq(GameData.tower("clone_trooper")["desc"], "Schnell, günstig, stark gegen Sturmtruppler.")
	check_eq(GameData.tower("clone_heavy")["desc"], "Ionenblaster bremst, stark gegen Fahrzeuge.")
	check_eq(GameData.tower("ahsoka")["desc"], "Nahkampf mit zwei Lichtschwertern. Wurf per Skill Tree.")
	check_eq(GameData.tower("anakin")["desc"], "Nahkampf mit blauem Lichtschwert. Wurf per Skill Tree.")
	check_eq(GameData.tower("ahsoka")["kind"], "melee")
	check_eq(GameData.tower("anakin")["kind"], "melee")

	# Skill-Tree-Overhaul: keine Ausbau-Stufen außerhalb des Skill Trees mehr in den Turmdaten.
	for type in GameData.tower_types():
		check(not GameData.tower(type).has("upgrades"), "%s: keine externen Upgrade-Stufen mehr" % type)
		check(not GameData.tower(type).has("throw_level"), "%s: Wurf kommt nur aus dem Skill Tree" % type)
		check(not GameData.tower(type).has("max_level"), "%s: keine Maximalstufe mehr" % type)

	# Die alten Upgrade-Namen leben als Skill-Tree-Knoten weiter.
	check_eq(SkillTrees.node_name("clone_trooper", "ct501_b2"), "Doppelschütze")
	check_eq(SkillTrees.node_name("clone_trooper", "ct501_b8"), "Veteranen-Trupp")
	check_eq(SkillTrees.node_name("clone_heavy", "ct212_b6"), "Ionenwerfer")
	check_eq(SkillTrees.node_name("clone_heavy", "ct212_c10"), "Schwerer Ionenblaster")
	check_eq(SkillTrees.node_name("ahsoka", "ahsoka_b1"), "Lichtschwertwurf")
	check_eq(SkillTrees.node_name("ahsoka", "ahsoka_a7"), "Meisterin der Klingen")
	check_eq(SkillTrees.node_name("anakin", "anakin_c1"), "Klingenwurf")
	check_eq(SkillTrees.node_name("anakin", "anakin_a10"), "Auserwählter")


func test_only_the_three_original_enemy_types_exist() -> void:
	# Kampfsystem-Overhaul: Die drei Originale bleiben unverändert, dazu kommen drei neue
	# Gegnertypen (Schneespäher, Schildträger, Feldtechniker) für die Hoth-Fraktion.
	check_eq(GameData.enemy_count(), 6, "drei Original-Gegner plus drei neue Gegnertypen")
	var types := GameData.enemy_types()
	check_eq(types.size(), 6)
	check_eq(types[0], "stormtrooper")
	check_eq(types[1], "scout")
	check_eq(types[2], "shield_bearer")
	check_eq(types[3], "technician")
	check_eq(types[4], "atSt")
	check_eq(types[5], "atAt")
	check_eq(GameData.enemy("stormtrooper")["name"], "Sturmtruppler")
	check_eq(GameData.enemy("scout")["name"], "Schneespäher")
	check_eq(GameData.enemy("shield_bearer")["name"], "Schildträger")
	check_eq(GameData.enemy("technician")["name"], "Feldtechniker")
	check_eq(GameData.enemy("atSt")["name"], "AT-ST")
	check_eq(GameData.enemy("atAt")["name"], "AT-AT")
	check(not GameData.is_enemy_type("droideka"), "no invented enemy types")
	check(not GameData.is_enemy_type("tieFighter"), "no invented enemy types")

	check_eq(GameData.enemy("scout")["hp"], 24.0)
	check_eq(GameData.enemy("scout")["speed"], 76.0)
	check_eq(GameData.enemy("scout")["reward"], 11)
	check_eq(GameData.enemy("scout")["radius"], 9.0)
	check_eq(GameData.enemy("scout")["armor"], 0.0)
	check(not GameData.enemy("scout").get("boss", false))
	check_eq(GameData.enemy("shield_bearer")["hp"], 95.0)
	check_eq(GameData.enemy("shield_bearer")["speed"], 34.0)
	check_eq(GameData.enemy("shield_bearer")["reward"], 24)
	check_eq(GameData.enemy("shield_bearer")["radius"], 13.0)
	check_eq(GameData.enemy("shield_bearer")["armor"], 2.0)
	check(not GameData.enemy("shield_bearer").get("boss", false))
	check_eq(GameData.enemy("technician")["hp"], 58.0)
	check_eq(GameData.enemy("technician")["speed"], 40.0)
	check_eq(GameData.enemy("technician")["reward"], 22)
	check_eq(GameData.enemy("technician")["radius"], 11.0)
	check_eq(GameData.enemy("technician")["armor"], 1.0)
	check(not GameData.enemy("technician").get("boss", false))
	check_eq(str(GameData.enemy("scout")["behavior"]), "scout")
	check_eq(str(GameData.enemy("shield_bearer")["behavior"]), "shield")
	check_eq(str(GameData.enemy("technician")["behavior"]), "technician")
	check(GameData.is_mechanical("atSt") and GameData.is_mechanical("atAt"))
	check(not GameData.is_mechanical("scout") and not GameData.is_mechanical("technician") and not GameData.is_mechanical("shield_bearer"))

	check_eq(GameData.enemy("stormtrooper")["hp"], 34.0)
	check_eq(GameData.enemy("stormtrooper")["speed"], 46.0)
	check_eq(GameData.enemy("stormtrooper")["reward"], 12)
	check_eq(GameData.enemy("stormtrooper")["radius"], 11.0)
	check_eq(GameData.enemy("stormtrooper")["armor"], 0.0)
	check(not GameData.enemy("stormtrooper").get("boss", false))

	check_eq(GameData.enemy("atSt")["hp"], 150.0)
	check_eq(GameData.enemy("atSt")["speed"], 30.0)
	check_eq(GameData.enemy("atSt")["reward"], 35)
	check_eq(GameData.enemy("atSt")["radius"], 17.0)
	check_eq(GameData.enemy("atSt")["armor"], 3.0)
	check(not GameData.enemy("atSt").get("boss", false))

	check_eq(GameData.enemy("atAt")["hp"], 3600.0)
	check_eq(GameData.enemy("atAt")["speed"], 15.0)
	check_eq(GameData.enemy("atAt")["reward"], 300)
	check_eq(GameData.enemy("atAt")["radius"], 30.0)
	check_eq(GameData.enemy("atAt")["armor"], 6.0)
	check(GameData.enemy("atAt")["boss"])
	check_eq(GameData.enemy("atAt")["leak"], 20)


func test_economy_and_speed_constants() -> void:
	check_eq(GameData.START_CREDITS, 200)
	check_eq(GameData.START_LIVES, 20)
	check_almost_eq(GameData.SELL_RATIO, 0.6)
	check_almost_eq(GameData.AUTOSTART_DELAY, 2.5)
	check(not GameData.new().has_method("upgrade_info"), "kein Credit-Upgrade mehr in GameData")
	check_eq(GameData.SPEEDS.size(), 4)
	check_eq(GameData.SPEEDS[0], 1)
	check_eq(GameData.SPEEDS[3], 4)


func test_ten_original_named_waves() -> void:
	check_eq(GameData.total_waves(), 10)
	var labels := [
		"Aufklärung", "Vorstoß", "Scout-Fahrzeuge", "Sturmangriff", "Läuferangriff",
		"Zermürbung", "Schwere Kolonne", "Blitzvorstoß", "Letzte Welle vor dem Boss", "AT-AT",
	]
	for i in labels.size():
		check_eq(GameData.wave(i + 1)["label"], labels[i])
	# Neuzusammensetzung (Kampfsystem-Overhaul): Späher ab W2, Schildträger ab W4, Techniker ab W5.
	var counts := [10, 16, 17, 21, 23, 28, 32, 40, 47, 34]
	for i in counts.size():
		check_eq(GameData.wave_enemy_count(i + 1), counts[i], "wave %d enemy count" % (i + 1))
	check(GameData.wave(0).is_empty())
	check(GameData.wave(11).is_empty())
	check_eq(packed_counts(counts), 268, "Gesamtzahl aller Wellen")

	var wave_three: Array = GameData.wave(3)["spawn"]
	check_eq(wave_three.size(), 3)
	check_eq(wave_three[0]["type"], "stormtrooper")
	check_eq(wave_three[0]["count"], 10)
	check_eq(wave_three[1]["type"], "scout")
	check_eq(wave_three[1]["count"], 6)
	check_eq(wave_three[1]["delay"], 1.5)
	check_eq(wave_three[1]["interval"], 0.9)
	check_eq(wave_three[2]["type"], "atSt")
	check_eq(wave_three[2]["count"], 1)
	check_eq(wave_three[2]["delay"], 4.5)
	check_eq(wave_three[2]["interval"], 3.0)

	# Einführung neuer Mechaniken: Späher zuerst in Welle 2, Schildträger in Welle 4, Techniker in Welle 5.
	check(not _wave_has_type(1, "scout") and _wave_has_type(2, "scout"), "Späher-Einführung in Welle 2")
	check(not _wave_has_type(3, "shield_bearer") and _wave_has_type(4, "shield_bearer"), "Schildträger-Einführung in Welle 4")
	check(not _wave_has_type(4, "technician") and _wave_has_type(5, "technician"), "Techniker-Einführung in Welle 5")
	for w in range(5, 11):
		check(_wave_has_type(w, "technician") and _wave_has_type(w, "shield_bearer") and _wave_has_type(w, "scout"), "Welle %d kombiniert alle neuen Gegnertypen" % w)

	var boss_wave: Array = GameData.wave(10)["spawn"]
	check_eq(boss_wave.size(), 6)
	check_eq(boss_wave[0]["type"], "atAt")
	check_eq(boss_wave[0]["count"], 1)
	check_eq(boss_wave[1]["type"], "stormtrooper")
	check_eq(boss_wave[1]["count"], 18)
	check_eq(boss_wave[1]["delay"], 6.0)
	check_eq(boss_wave[2]["type"], "scout")
	check_eq(boss_wave[2]["count"], 6)
	check_eq(boss_wave[2]["delay"], 9.0)
	check_eq(boss_wave[3]["type"], "shield_bearer")
	check_eq(boss_wave[3]["count"], 2)
	check_eq(boss_wave[3]["delay"], 14.0)
	check_eq(boss_wave[4]["type"], "technician")
	check_eq(boss_wave[4]["count"], 3)
	check_eq(boss_wave[4]["delay"], 8.0)
	check_eq(boss_wave[5]["type"], "atSt")
	check_eq(boss_wave[5]["count"], 4)
	check_eq(boss_wave[5]["delay"], 11.0)


func packed_counts(values: Array) -> int:
	var total := 0
	for v in values:
		total += int(v)
	return total


func _wave_has_type(wave_number: int, enemy_type: String) -> bool:
	for group in GameData.wave(wave_number)["spawn"]:
		if str(group["type"]) == enemy_type and int(group["count"]) > 0:
			return true
	return false


func test_wave_bonuses_and_sell_refund() -> void:
	check_eq(GameData.wave_start_bonus(1), 10)
	check_eq(GameData.wave_start_bonus(2), 12)
	check_eq(GameData.wave_start_bonus(10), 28)
	check_eq(GameData.wave_clear_bonus(1), 30)
	check_eq(GameData.wave_clear_bonus(5), 50)
	check_eq(GameData.wave_clear_bonus(10), 75)
	check_eq(GameData.sell_refund(60), 36)
	check_eq(GameData.sell_refund(130), 78)
	check_eq(GameData.sell_refund(100), 60)
	check_eq(GameData.sell_refund(65), 39, "refund is rounded down")


func test_tower_stats_level_one_in_godot_units() -> void:
	var trooper := GameData.tower_stats("clone_trooper", 1)
	check_almost_eq(trooper["range"], 4.875)
	check_almost_eq(trooper["damage"], 9.0)
	check_almost_eq(trooper["fire_rate"], 2.2)
	check_almost_eq(trooper["projectile_speed"], 16.5)
	check_almost_eq(trooper["min_range"], 0.0)
	check_almost_eq(trooper["splash"], 0.0)
	check_almost_eq(trooper["slow"], 0.0)
	check_almost_eq(trooper["ion_bonus"], 0.0)
	check_eq(trooper["weapon_kind"], "blaster")
	check(not trooper["melee"])
	check(not trooper["sabre_throw"])

	var heavy := GameData.tower_stats("clone_heavy", 1)
	check_almost_eq(heavy["range"], 5.625)
	check_almost_eq(heavy["damage"], 8.0)
	check_almost_eq(heavy["fire_rate"], 1.0)
	check_almost_eq(heavy["projectile_speed"], 12.0)
	check_almost_eq(heavy["slow"], 0.55)
	check_almost_eq(heavy["slow_duration"], 2.0)
	check_almost_eq(heavy["ion_bonus"], 2.0)
	check_eq(heavy["weapon_kind"], "ion")
	check(not heavy["melee"])

	var ahsoka := GameData.tower_stats("ahsoka", 1)
	check_almost_eq(ahsoka["range"], 2.925)
	check_almost_eq(ahsoka["melee_range"], 2.925)
	check_almost_eq(ahsoka["min_range"], 2.925)
	check_almost_eq(ahsoka["damage"], 26.0)
	check_almost_eq(ahsoka["fire_rate"], 1.7)
	check_almost_eq(ahsoka["projectile_speed"], 11.25)
	check_almost_eq(ahsoka["splash"], 0.0)
	check_almost_eq(ahsoka["armor_pierce"], 0.6)
	check(ahsoka["melee"], "Jedi startet als Nahkämpfer")
	check(not ahsoka["sabre_throw"], "Basis: nur Nahkampf, Wurf erst per Skill Tree")
	check_eq(ahsoka["weapon_kind"], "melee")
	check_almost_eq(ahsoka["throw_range"], 6.1875, 0.0001, "Wurfweite für den Skill Lichtschwertwurf")
	check_almost_eq(ahsoka["throw_splash"], 1.575, 0.0001, "Wurfradius für den Skill Lichtschwertwurf")

	var anakin := GameData.tower_stats("anakin", 1)
	check_almost_eq(anakin["range"], 3.15)
	check_almost_eq(anakin["melee_range"], 3.15)
	check_almost_eq(anakin["min_range"], 3.15)
	check_almost_eq(anakin["damage"], 34.0)
	check_almost_eq(anakin["fire_rate"], 1.25)
	check_almost_eq(anakin["projectile_speed"], 11.625)
	check_almost_eq(anakin["splash"], 0.0)
	check(anakin["melee"])
	check(not anakin["sabre_throw"])
	check_eq(anakin["weapon_kind"], "melee")
	check_almost_eq(anakin["throw_range"], 6.5625, 0.0001)
	check_almost_eq(anakin["throw_splash"], 1.8, 0.0001)


func test_tower_stats_have_no_external_upgrade_levels() -> void:
	# tower_stats liefert immer die Basisausführung; der level-Parameter wird ignoriert.
	for type in GameData.tower_types():
		var base := GameData.tower_stats(type, 1)
		check_eq(int(base["level"]), 1, "%s: Basisstufe" % type)
		check_eq(GameData.tower_stats(type, 2), base, "%s: Stufe 2 ändert nichts" % type)
		check_eq(GameData.tower_stats(type, 3), base, "%s: Stufe 3 ändert nichts" % type)
		check_eq(GameData.tower_stats(type, 9), base, "%s: höhere Stufe ändert nichts" % type)
		check(not base["sabre_throw"], "%s: Lichtschwertwurf ist kein Basiswert" % type)

	var trooper := GameData.tower_stats("clone_trooper", 3)
	check_almost_eq(trooper["range"], 4.875, 0.0001)
	check_almost_eq(trooper["damage"], 9.0, 0.0001)
	check_almost_eq(trooper["fire_rate"], 2.2, 0.0001)

	var heavy := GameData.tower_stats("clone_heavy", 3)
	check_almost_eq(heavy["range"], 5.625, 0.0001)
	check_almost_eq(heavy["damage"], 8.0, 0.0001)
	check_almost_eq(heavy["slow"], 0.55, 0.0001)
	check_almost_eq(heavy["slow_duration"], 2.0, 0.0001)
	check_almost_eq(heavy["ion_bonus"], 2.0, 0.0001)
	check_eq(heavy["weapon_kind"], "ion")

	var ahsoka := GameData.tower_stats("ahsoka", 2)
	check_almost_eq(ahsoka["range"], 2.925, 0.0001, "Jedi bleiben auf Basis im Nahkampf")
	check_almost_eq(ahsoka["melee_range"], 2.925, 0.0001)
	check_almost_eq(ahsoka["throw_range"], 6.1875, 0.0001)
	check_almost_eq(ahsoka["throw_splash"], 1.575, 0.0001)
	check(not ahsoka["sabre_throw"])
	check_eq(ahsoka["weapon_kind"], "melee")

	var anakin := GameData.tower_stats("anakin", 2)
	check_almost_eq(anakin["range"], 3.15, 0.0001)
	check_almost_eq(anakin["throw_range"], 6.5625, 0.0001)
	check_almost_eq(anakin["throw_splash"], 1.8, 0.0001)
	check(not anakin["sabre_throw"])


## Das alte kaufbare Credit-Upgrade-System ist aus GameData entfernt: keine
## Upgrade-Listen, keine Stufenrechnung, keine Upgrade-Infos mehr – die Effekte und
## Namen leben ausschließlich als Skill-Tree-Knoten weiter.
func test_credit_upgrade_api_removed_from_game_data() -> void:
	var gd := GameData.new()
	for method in ["tower_max_upgrades", "max_level_for", "upgrade_info", "blaster_shot_count"]:
		check(not gd.has_method(method), "GameData.%s existiert nicht mehr" % method)
	for type in GameData.tower_types():
		check(not GameData.tower(type).has("upgrades"), "%s: keine Upgrade-Liste" % type)
		check(not GameData.tower(type).has("throw_level"), "%s: kein Wurf ab Stufe" % type)
	var refund := GameData.sell_refund(60)
	check_eq(refund, 36, "Verkauf erstattet weiterhin 60 %")
	for type in GameData.tower_types():
		check(SkillTrees.has_tree(type), "%s: Verbesserungen laufen über den Skill Tree" % type)
		check_eq(SkillTrees.node_ids(type).size(), 30, "%s: 30 Knoten" % type)


func test_enemy_stats_and_wave_scaling() -> void:
	var trooper := GameData.enemy_stats("stormtrooper", 1)
	check_eq(trooper["name"], "Sturmtruppler")
	check_almost_eq(trooper["hp"], 34.0)
	check_almost_eq(trooper["speed"], 1.725)
	check_almost_eq(trooper["radius"], 0.4125)
	check_eq(trooper["reward"], 12)
	check_almost_eq(trooper["armor"], 0.0)
	check_eq(trooper["leak"], 1)
	check(not trooper["boss"])

	var trooper_late := GameData.enemy_stats("stormtrooper", 4)
	check_almost_eq(trooper_late["hp"], 39.0, 0.001, "34 * 1.15 = 39.1, rounded like the original")

	var walker := GameData.enemy_stats("atSt", 1)
	check_almost_eq(walker["hp"], 150.0)
	check_almost_eq(walker["speed"], 1.125)
	check_almost_eq(walker["radius"], 0.6375)
	check_eq(walker["reward"], 35)
	check_almost_eq(walker["armor"], 3.0)
	check_eq(walker["leak"], 1)

	var boss := GameData.enemy_stats("atAt", 10)
	check_almost_eq(boss["hp"], 3600.0, 0.001, "the boss is never scaled")
	check_almost_eq(boss["speed"], 0.5625)
	check_almost_eq(boss["radius"], 1.125)
	check_eq(boss["reward"], 300)
	check_almost_eq(boss["armor"], 6.0)
	check_eq(boss["leak"], 20)
	check(boss["boss"])

	check_almost_eq(GameData.enemy_health_multiplier(5, false), 1.2)
	check_almost_eq(GameData.enemy_health_multiplier(5, true), 1.0)
	check(GameData.enemy_stats("unknown", 1).is_empty())


func test_armor_reduces_damage_but_never_below_one() -> void:
	check_almost_eq(GameData.damage_after_armor(9.0, 0.0), 9.0)
	check_almost_eq(GameData.damage_after_armor(9.0, 3.0), 6.0)
	check_almost_eq(GameData.damage_after_armor(36.0, 6.0), 30.0)
	check_almost_eq(GameData.damage_after_armor(2.0, 6.0), 1.0)
	check_almost_eq(GameData.damage_after_armor(1.0, 6.0), 1.0)


func test_map_layout_matches_the_original_960_by_640_board() -> void:
	var corners_px := GameData.path_corners_px()
	check_eq(corners_px.size(), 8)
	check_eq(corners_px[0], Vector2(20.0, 180.0))
	check_eq(corners_px[1], Vector2(340.0, 180.0))
	check_eq(corners_px[7], Vector2(940.0, 540.0))
	check_almost_eq(GameData.path_length_px(), 2000.0)

	check_eq(GameData.BOARD_HALF, Vector2(18.0, 12.0))
	var corners := GameData.path_corners_world()
	check_eq(corners.size(), 8)
	check_almost_eq(corners[0].x, -17.25)
	check_almost_eq(corners[0].y, -5.25)
	check_almost_eq(corners[1].x, -5.25)
	check_almost_eq(corners[1].y, -5.25)
	check_almost_eq(corners[7].x, 17.25)
	check_almost_eq(corners[7].y, 8.25)
	check_almost_eq(GameData.path_length_world(), 75.0)
	check_eq(GameData.base_point_world(), corners[7])

	check_almost_eq(GameData.PLACE_RADIUS, 0.675)
	check_almost_eq(GameData.PATH_CLEARANCE, 1.3125)
	check_almost_eq(GameData.TOWER_SPACING, 1.425)
	check_almost_eq(GameData.BASE_CLEARANCE, 1.95)
	check_almost_eq(GameData.EDGE_MARGIN, 0.9)
	check_almost_eq(GameData.PICK_RADIUS, 1.0125)

	var point := GameData.world_from_px(Vector2(420.0, 300.0))
	check_almost_eq(point.x, -2.25)
	check_almost_eq(point.y, -0.75)
	var back := GameData.px_from_world(point)
	check_almost_eq(back.x, 420.0)
	check_almost_eq(back.y, 300.0)
