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


func test_tower_costs_colors_and_upgrade_names() -> void:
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
	check_eq(GameData.tower("ahsoka")["desc"], "Nahkampf mit zwei Lichtschwertern. Ab Stufe 2 Wurf.")
	check_eq(GameData.tower("anakin")["desc"], "Nahkampf mit blauem Lichtschwert. Ab Stufe 2 Wurf.")
	check_eq(GameData.tower("ahsoka")["kind"], "melee")
	check_eq(GameData.tower("anakin")["kind"], "melee")

	var trooper_upgrades: Array = GameData.tower("clone_trooper")["upgrades"]
	check_eq(trooper_upgrades.size(), 2)
	check_eq(trooper_upgrades[0]["name"], "Doppelschütze")
	check_eq(trooper_upgrades[0]["cost"], 70)
	check_eq(trooper_upgrades[1]["name"], "Veteranen-Trupp")
	check_eq(trooper_upgrades[1]["cost"], 120)

	var heavy_upgrades: Array = GameData.tower("clone_heavy")["upgrades"]
	check_eq(heavy_upgrades.size(), 2)
	check_eq(heavy_upgrades[0]["name"], "Ionenwerfer")
	check_eq(heavy_upgrades[0]["cost"], 110)
	check_eq(heavy_upgrades[1]["name"], "Schwerer Ionenblaster")
	check_eq(heavy_upgrades[1]["cost"], 180)

	var ahsoka_upgrades: Array = GameData.tower("ahsoka")["upgrades"]
	check_eq(ahsoka_upgrades.size(), 2)
	check_eq(ahsoka_upgrades[0]["name"], "Lichtschwertwurf")
	check_eq(ahsoka_upgrades[0]["cost"], 140)
	check_eq(ahsoka_upgrades[1]["name"], "Meisterin der Klingen")
	check_eq(ahsoka_upgrades[1]["cost"], 230)

	var anakin_upgrades: Array = GameData.tower("anakin")["upgrades"]
	check_eq(anakin_upgrades.size(), 2)
	check_eq(anakin_upgrades[0]["name"], "Lichtschwertwurf")
	check_eq(anakin_upgrades[0]["cost"], 160)
	check_eq(anakin_upgrades[1]["name"], "Auserwählter")
	check_eq(anakin_upgrades[1]["cost"], 250)


func test_only_the_three_original_enemy_types_exist() -> void:
	check_eq(GameData.enemy_count(), 3, "config.js defines exactly three enemies")
	var types := GameData.enemy_types()
	check_eq(types.size(), 3)
	check_eq(types[0], "stormtrooper")
	check_eq(types[1], "atSt")
	check_eq(types[2], "atAt")
	check_eq(GameData.enemy("stormtrooper")["name"], "Sturmtruppler")
	check_eq(GameData.enemy("atSt")["name"], "AT-ST")
	check_eq(GameData.enemy("atAt")["name"], "AT-AT")
	check(not GameData.is_enemy_type("droideka"), "no invented enemy types")
	check(not GameData.is_enemy_type("tieFighter"), "no invented enemy types")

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
	check_eq(GameData.MAX_LEVEL, 3)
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
	var counts := [10, 14, 13, 18, 21, 26, 29, 36, 44, 29]
	for i in counts.size():
		check_eq(GameData.wave_enemy_count(i + 1), counts[i], "wave %d enemy count" % (i + 1))
	check(GameData.wave(0).is_empty())
	check(GameData.wave(11).is_empty())

	var wave_three: Array = GameData.wave(3)["spawn"]
	check_eq(wave_three.size(), 2)
	check_eq(wave_three[1]["type"], "atSt")
	check_eq(wave_three[1]["count"], 1)
	check_eq(wave_three[1]["delay"], 4.0)
	check_eq(wave_three[1]["interval"], 3.0)

	var boss_wave: Array = GameData.wave(10)["spawn"]
	check_eq(boss_wave.size(), 3)
	check_eq(boss_wave[0]["type"], "atAt")
	check_eq(boss_wave[0]["count"], 1)
	check_eq(boss_wave[1]["type"], "stormtrooper")
	check_eq(boss_wave[1]["count"], 24)
	check_eq(boss_wave[1]["delay"], 6.0)
	check_eq(boss_wave[2]["type"], "atSt")
	check_eq(boss_wave[2]["count"], 4)
	check_eq(boss_wave[2]["delay"], 10.0)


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
	check(not ahsoka["sabre_throw"], "Wurf erst ab Stufe 2")
	check_eq(ahsoka["weapon_kind"], "melee")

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


func test_tower_stats_scale_over_three_upgrade_levels() -> void:
	check_eq(GameData.max_level_for("clone_trooper"), 3)
	check_eq(GameData.tower_max_upgrades("clone_trooper"), 2)
	for type in GameData.tower_types():
		check_eq(GameData.max_level_for(type), 3, "jeder Turm hat drei Stufen")

	var trooper_two := GameData.tower_stats("clone_trooper", 2)
	check_almost_eq(trooper_two["range"], 5.4, 0.0001)
	check_almost_eq(trooper_two["damage"], 13.5, 0.0001)
	check_almost_eq(trooper_two["fire_rate"], 2.53, 0.0001)

	var trooper_three := GameData.tower_stats("clone_trooper", 3)
	check_eq(trooper_three["level"], 3)
	check_almost_eq(trooper_three["range"], 5.925, 0.0001)
	check_almost_eq(trooper_three["damage"], 20.25, 0.0001)
	check_almost_eq(trooper_three["fire_rate"], 2.9095, 0.0001)
	var trooper_capped := GameData.tower_stats("clone_trooper", 9)
	check_eq(trooper_capped["level"], 3)
	check_almost_eq(trooper_capped["range"], trooper_three["range"])

	var heavy_three := GameData.tower_stats("clone_heavy", 3)
	check_almost_eq(heavy_three["range"], 6.675, 0.0001)
	check_almost_eq(heavy_three["slow"], 0.43, 0.0001)
	check_almost_eq(heavy_three["slow_duration"], 2.6, 0.0001)
	check_almost_eq(heavy_three["ion_bonus"], 4.5, 0.0001)
	check_eq(heavy_three["weapon_kind"], "ion")

	var ahsoka_two := GameData.tower_stats("ahsoka", 2)
	check_almost_eq(ahsoka_two["range"], 6.1875, 0.0001, "Stufe 2 wirft auf Wurfreichweite")
	check_almost_eq(ahsoka_two["melee_range"], 2.925, 0.0001, "Nahkampfreichweite bleibt")
	check_almost_eq(ahsoka_two["min_range"], 2.925, 0.0001)
	check_almost_eq(ahsoka_two["damage"], 39.0, 0.0001)
	check_almost_eq(ahsoka_two["fire_rate"], 1.955, 0.0001)
	check_almost_eq(ahsoka_two["splash"], 1.575, 0.0001)
	check(ahsoka_two["sabre_throw"])
	check(ahsoka_two["melee"])
	check_eq(ahsoka_two["weapon_kind"], "sabre")

	var ahsoka_three := GameData.tower_stats("ahsoka", 3)
	check_almost_eq(ahsoka_three["range"], 6.1875, 0.0001)
	check_almost_eq(ahsoka_three["damage"], 58.5, 0.0001)
	check_almost_eq(ahsoka_three["splash"], 1.81125, 0.0001, "Fläche wächst ×1,15")
	check(ahsoka_three["sabre_throw"])

	var anakin_two := GameData.tower_stats("anakin", 2)
	check_almost_eq(anakin_two["range"], 6.5625, 0.0001)
	check_almost_eq(anakin_two["melee_range"], 3.15, 0.0001)
	check_almost_eq(anakin_two["damage"], 51.0, 0.0001)
	check_almost_eq(anakin_two["splash"], 1.8, 0.0001)
	check(anakin_two["sabre_throw"])
	check_eq(anakin_two["weapon_kind"], "sabre")

	var anakin_three := GameData.tower_stats("anakin", 3)
	check_almost_eq(anakin_three["damage"], 76.5, 0.0001)
	check_almost_eq(anakin_three["splash"], 2.07, 0.0001)
	check_almost_eq(anakin_three["fire_rate"], 1.653125, 0.0001)


func test_upgrade_info_and_max_level() -> void:
	var first := GameData.upgrade_info("clone_trooper", 1)
	check_eq(first["name"], "Doppelschütze")
	check_eq(first["cost"], 70)
	check_eq(first["next_level"], 2)
	var second := GameData.upgrade_info("clone_trooper", 2)
	check_eq(second["name"], "Veteranen-Trupp")
	check_eq(second["cost"], 120)
	check_eq(second["next_level"], 3)
	check(GameData.upgrade_info("clone_trooper", 3).is_empty(), "level 3 is the maximum")
	check(GameData.upgrade_info("anakin", 3).is_empty())
	check(GameData.upgrade_info("unknown", 1).is_empty())

	var ahsoka_unlock := GameData.upgrade_info("ahsoka", 1)
	check_eq(ahsoka_unlock["name"], "Lichtschwertwurf")
	check_eq(ahsoka_unlock["cost"], 140)
	var anakin_unlock := GameData.upgrade_info("anakin", 1)
	check_eq(anakin_unlock["name"], "Lichtschwertwurf")
	check_eq(anakin_unlock["cost"], 160)
	check_eq(GameData.upgrade_info("anakin", 2)["name"], "Auserwählter")
	check_eq(GameData.upgrade_info("anakin", 2)["cost"], 250)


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
