extends TestCase
## Tests for the original data set from the old config.js.
## The counts are verified here: exactly 3 tower types and 3 enemy types exist.


func test_only_the_three_original_tower_types_exist() -> void:
	check_eq(GameData.tower_count(), 3, "config.js defines exactly three towers")
	var types := GameData.tower_types()
	check_eq(types.size(), 3)
	check_eq(types[0], "blaster")
	check_eq(types[1], "ion")
	check_eq(types[2], "artillery")
	check_eq(GameData.tower("blaster")["name"], "Blaster")
	check_eq(GameData.tower("ion")["name"], "Ionenkanone")
	check_eq(GameData.tower("artillery")["name"], "Artillerie")
	check(not GameData.is_tower_type("laser"), "no invented tower types")
	check(not GameData.is_tower_type("missile"), "no invented tower types")


func test_tower_costs_colors_and_upgrade_names_match_the_original() -> void:
	check_eq(GameData.tower("blaster")["cost"], 60)
	check_eq(GameData.tower("ion")["cost"], 110)
	check_eq(GameData.tower("artillery")["cost"], 150)
	check_eq(GameData.tower_color("blaster"), Color("#f5d142"))
	check_eq(GameData.tower_color("ion"), Color("#58c7ff"))
	check_eq(GameData.tower_color("artillery"), Color("#ff7b4a"))
	check_eq(GameData.tower("blaster")["desc"], "Schnell, günstig, stark gegen Sturmtruppler.")
	check_eq(GameData.tower("ion")["desc"], "Bremst Gegner. Ideal gegen AT-AT und AT-ST.")
	check_eq(GameData.tower("artillery")["desc"], "Flächenschaden. Trifft langsam, aber hart.")

	var blaster_upgrades: Array = GameData.tower("blaster")["upgrades"]
	check_eq(blaster_upgrades.size(), 3)
	check_eq(blaster_upgrades[0]["name"], "Doppelblaster")
	check_eq(blaster_upgrades[0]["cost"], 70)
	check_eq(blaster_upgrades[1]["name"], "Schwerblaster")
	check_eq(blaster_upgrades[1]["cost"], 120)
	check_eq(blaster_upgrades[2]["name"], "Turmblaster")
	check_eq(blaster_upgrades[2]["cost"], 200)

	var ion_upgrades: Array = GameData.tower("ion")["upgrades"]
	check_eq(ion_upgrades[0]["name"], "Ionenemitter")
	check_eq(ion_upgrades[0]["cost"], 110)
	check_eq(ion_upgrades[1]["name"], "Ionenbatterie")
	check_eq(ion_upgrades[1]["cost"], 180)
	check_eq(ion_upgrades[2]["name"], "Schwerionenkanone")
	check_eq(ion_upgrades[2]["cost"], 280)

	var artillery_upgrades: Array = GameData.tower("artillery")["upgrades"]
	check_eq(artillery_upgrades[0]["name"], "Mörser")
	check_eq(artillery_upgrades[0]["cost"], 140)
	check_eq(artillery_upgrades[1]["name"], "Schwerer Mörser")
	check_eq(artillery_upgrades[1]["cost"], 230)
	check_eq(artillery_upgrades[2]["name"], "Sturmartillerie")
	check_eq(artillery_upgrades[2]["cost"], 350)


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
	var blaster := GameData.tower_stats("blaster", 1)
	check_almost_eq(blaster["range"], 4.875)
	check_almost_eq(blaster["damage"], 9.0)
	check_almost_eq(blaster["fire_rate"], 2.2)
	check_almost_eq(blaster["projectile_speed"], 16.5)
	check_almost_eq(blaster["min_range"], 0.0)
	check_almost_eq(blaster["splash"], 0.0)
	check_almost_eq(blaster["slow"], 0.0)
	check_almost_eq(blaster["ion_bonus"], 0.0)

	var ion := GameData.tower_stats("ion", 1)
	check_almost_eq(ion["range"], 5.625)
	check_almost_eq(ion["damage"], 8.0)
	check_almost_eq(ion["fire_rate"], 1.0)
	check_almost_eq(ion["projectile_speed"], 12.0)
	check_almost_eq(ion["slow"], 0.55)
	check_almost_eq(ion["slow_duration"], 2.0)
	check_almost_eq(ion["ion_bonus"], 2.0)

	var artillery := GameData.tower_stats("artillery", 1)
	check_almost_eq(artillery["range"], 9.0)
	check_almost_eq(artillery["damage"], 36.0)
	check_almost_eq(artillery["fire_rate"], 0.5)
	check_almost_eq(artillery["projectile_speed"], 9.75)
	check_almost_eq(artillery["min_range"], 2.25)
	check_almost_eq(artillery["splash"], 2.25)


func test_tower_stats_scale_over_three_upgrade_levels() -> void:
	check_eq(GameData.max_level_for("blaster"), 3)
	check_eq(GameData.tower_max_upgrades("blaster"), 2)

	var blaster_two := GameData.tower_stats("blaster", 2)
	check_almost_eq(blaster_two["range"], 5.4, 0.0001)
	check_almost_eq(blaster_two["damage"], 13.5, 0.0001)
	check_almost_eq(blaster_two["fire_rate"], 2.53, 0.0001)

	var blaster_three := GameData.tower_stats("blaster", 3)
	check_eq(blaster_three["level"], 3)
	check_almost_eq(blaster_three["range"], 5.925, 0.0001)
	check_almost_eq(blaster_three["damage"], 20.25, 0.0001)
	check_almost_eq(blaster_three["fire_rate"], 2.9095, 0.0001)
	var blaster_capped := GameData.tower_stats("blaster", 9)
	check_eq(blaster_capped["level"], 3)
	check_almost_eq(blaster_capped["range"], blaster_three["range"])

	var ion_three := GameData.tower_stats("ion", 3)
	check_almost_eq(ion_three["range"], 6.675, 0.0001)
	check_almost_eq(ion_three["slow"], 0.43, 0.0001)
	check_almost_eq(ion_three["slow_duration"], 2.6, 0.0001)
	check_almost_eq(ion_three["ion_bonus"], 4.5, 0.0001)

	var artillery_three := GameData.tower_stats("artillery", 3)
	check_almost_eq(artillery_three["range"], 10.05, 0.0001)
	check_almost_eq(artillery_three["splash"], 2.975625, 0.0001)
	check_almost_eq(artillery_three["min_range"], 2.25, 0.0001)
	check_almost_eq(artillery_three["damage"], 81.0, 0.0001)


func test_upgrade_info_and_max_level() -> void:
	var first := GameData.upgrade_info("blaster", 1)
	check_eq(first["name"], "Doppelblaster")
	check_eq(first["cost"], 70)
	check_eq(first["next_level"], 2)
	var second := GameData.upgrade_info("blaster", 2)
	check_eq(second["name"], "Schwerblaster")
	check_eq(second["cost"], 120)
	check_eq(second["next_level"], 3)
	check(GameData.upgrade_info("blaster", 3).is_empty(), "level 3 is the maximum")
	check(GameData.upgrade_info("artillery", 3).is_empty())
	check(GameData.upgrade_info("unknown", 1).is_empty())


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
