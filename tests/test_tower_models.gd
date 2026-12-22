extends TestCase
## Tests der Turmmodelle und Turmbedienung (Schritt 4.1): Typen und Stufen aus GameData,
## prozedurale 3D-Modelle, Schussanimation, weiche Zielverfolgung, Reichweitenanzeige,
## Upgrade und Verkauf im Spiel.

const TOWER_SCENE := preload("res://scenes/towers/tower_basic.tscn")
const ENEMY_SCENE := preload("res://scenes/enemies/enemy_basic.tscn")
const MAIN_SCENE := preload("res://scenes/main.tscn")
const TEST_SETTINGS_PATH := "user://test_tower_models_settings.cfg"

var _path: Path3D
var _tower: Tower
var _game: Game = null
var _extra: Array[Node] = []


func before_each() -> void:
	_path = Path3D.new()
	var curve := Curve3D.new()
	curve.add_point(Vector3(0, 0, 0))
	curve.add_point(Vector3(0, 0, 30))
	_path.curve = curve
	root.add_child(_path)
	_tower = TOWER_SCENE.instantiate() as Tower
	root.add_child(_tower)
	_tower.position = Vector3(0, 0, 2)
	_tower.set_physics_process(false)


func after_each() -> void:
	for node in _extra:
		if is_instance_valid(node):
			if node.get_parent() != null:
				node.get_parent().remove_child(node)
			node.free()
	_extra.clear()
	root.remove_child(_tower)
	_tower.free()
	root.remove_child(_path)
	_path.free()
	if _game != null:
		root.remove_child(_game)
		_game.free()
		_game = null
		GameSettings.release_actions()
		OS.set_environment("EB_SETTINGS_PATH", "")
		if FileAccess.file_exists(TEST_SETTINGS_PATH):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS_PATH))
	Engine.time_scale = 1.0


func _spawn_enemy_at(z: float) -> Enemy:
	var enemy := ENEMY_SCENE.instantiate() as Enemy
	_path.add_child(enemy)
	enemy.set_physics_process(false)
	enemy.activate()
	enemy.progress = z
	return enemy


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


func _build_in_game(spot_index: int, type: String) -> Tower:
	var spot: BuildSpot = _game.map.build_spots[spot_index]
	_game.hud.get_card(type).pressed.emit()
	_game.select_spot(spot)
	check(_game.try_build_selected_tower(), "Turm %s muss auf Bauplatz %d baubar sein" % [type, spot_index])
	return spot.tower


# --- Turmmodell und Werte ------------------------------------------------------

func test_configure_uses_original_stats_for_all_tower_types() -> void:
	for type in GameData.tower_types():
		var tower := TOWER_SCENE.instantiate() as Tower
		tower.configure(type)
		root.add_child(tower)
		tower.set_physics_process(false)
		_extra.append(tower)
		var stats := GameData.tower_stats(type, 1)
		check_eq(tower.get_type(), type)
		check_eq(tower.get_level(), 1)
		check_almost_eq(tower.attack_range, float(stats["range"]), 0.001)
		check_almost_eq(tower.damage, float(stats["damage"]), 0.001)
		check_almost_eq(tower.fire_rate, float(stats["fire_rate"]), 0.001)
		check_almost_eq(tower.min_range, float(stats["min_range"]), 0.001)
		check_eq(tower.spent, int(GameData.tower(type)["cost"]))
		check_not_null(tower.get_visual(), "jeder Turm hat ein 3D-Modell")
		check_eq(tower.get_visual().tower_type, type)
		check_not_null(tower.get_visual_head(), "schwenkbarer Turmkopf")
		check(tower.get_visual().get_barrels().size() >= 1, "mindestens ein Lauf")
		check(tower.get_visual().get_model_height() > 1.8)


func test_tower_models_have_distinct_type_specific_geometry() -> void:
	var blaster := TOWER_SCENE.instantiate() as Tower
	blaster.configure("blaster")
	root.add_child(blaster)
	blaster.set_physics_process(false)
	_extra.append(blaster)
	var ion := TOWER_SCENE.instantiate() as Tower
	ion.configure("ion")
	root.add_child(ion)
	ion.set_physics_process(false)
	_extra.append(ion)
	var artillery := TOWER_SCENE.instantiate() as Tower
	artillery.configure("artillery")
	root.add_child(artillery)
	artillery.set_physics_process(false)
	_extra.append(artillery)

	check_eq(blaster.get_visual().get_barrels().size(), 1, "Blaster Stufe 1 hat einen Lauf")
	check(ion.get_visual().get_model_height() > blaster.get_visual().get_model_height(), "Ionenkanone ist höher (Spulen + Emitter)")
	check(ion.get_visual().get_node("Head").get_child_count() >= 4, "Ionenkanone hat Kopf, Läufe und Mündungsfeuer")
	check(artillery.get_visual().get_barrels()[0].rotation.x > 0.18, "Artillerierohr ist geneigt")
	check_almost_eq(blaster.get_visual().get_barrels()[0].rotation.x, 0.0, 0.001, "Blasterlauf ist waagerecht")
	check(artillery.get_visual().get_glow_energy() > 0.4)
	check(ion.get_visual().get_glow_energy() > 0.4)
	# Jedes Modell besteht aus gebündelten Festkörper- und Leucht-Meshes.
	for tower in [blaster, ion, artillery]:
		var visual: TowerVisual = tower.get_visual()
		var base_solid := visual.get_node_or_null("BaseSolid") as MeshInstance3D
		var base_glow := visual.get_node_or_null("BaseGlow") as MeshInstance3D
		check_not_null(base_solid)
		check_not_null(base_glow)
		check(base_solid.mesh != null and base_solid.mesh.get_surface_count() > 0)
		check(base_glow.mesh != null and base_glow.mesh.get_surface_count() > 0)
		var glow_mat := base_glow.mesh.surface_get_material(0) as StandardMaterial3D
		check(glow_mat != null and glow_mat.emission_enabled, "Leuchtteile senden Licht aus")
		check_eq(visual.get_child_count() >= 3, true, "Sockel, Kopf und Läufe")
	# Leuchtteile pulsieren in der Animation.
	var before := blaster.get_visual().get_glow_energy()
	var changed := false
	for i in 30:
		blaster.get_visual().advance(1.0 / 60.0)
		if absf(blaster.get_visual().get_glow_energy() - before) > 0.02:
			changed = true
			break
	check(changed, "Glühen pulsiert")


func test_upgrade_raises_level_stats_and_changes_model() -> void:
	_tower.configure("blaster")
	check_eq(_tower.level, 1)
	var start_range := _tower.attack_range
	var start_damage := _tower.damage
	var start_rate := _tower.fire_rate
	check(_tower.upgrade(), "Upgrade auf Stufe 2")
	check_eq(_tower.level, 2)
	check_eq(_tower.get_visual().level, 2)
	check_eq(_tower.get_visual().get_barrels().size(), 2, "Doppelblaster hat zwei Läufe")
	check_almost_eq(_tower.damage, start_damage * GameData.UPGRADE_DAMAGE_MULT, 0.001)
	check_almost_eq(_tower.fire_rate, start_rate * GameData.UPGRADE_FIRE_RATE_MULT, 0.001)
	check_almost_eq(_tower.attack_range, start_range + GameData.UPGRADE_RANGE_BONUS_PX * GameData.PX, 0.001)
	check(_tower.upgrade(), "Upgrade auf Stufe 3")
	check_eq(_tower.level, 3)
	check_eq(_tower.get_visual().get_barrels().size(), 3, "Turmblaster hat drei Läufe")
	check(not _tower.upgrade(), "Stufe 3 ist die Maximalstufe (Original: höchstens 2 Upgrades)")
	check_eq(_tower.level, 3)
	check(_tower.get_upgrade_info().is_empty(), "kein weiteres Upgrade")

	var ion := TOWER_SCENE.instantiate() as Tower
	ion.configure("ion")
	root.add_child(ion)
	ion.set_physics_process(false)
	_extra.append(ion)
	check_almost_eq(ion.min_range, 0.0, 0.001)
	check(ion.upgrade() and ion.upgrade())
	check_eq(ion.level, 3)
	check_almost_eq(float(ion.stats["ion_bonus"]), GameData.ION_BASE_BONUS * pow(GameData.UPGRADE_ION_BONUS_MULT, 2), 0.001)

	var artillery := TOWER_SCENE.instantiate() as Tower
	artillery.configure("artillery")
	root.add_child(artillery)
	artillery.set_physics_process(false)
	_extra.append(artillery)
	var min_range_start := artillery.min_range
	check(min_range_start > 2.0, "Artillerie hat Mindestreichweite")
	check(artillery.upgrade() and artillery.upgrade())
	check_almost_eq(artillery.min_range, min_range_start, 0.001, "Mindestreichweite bleibt beim Upgrade gleich")
	check_almost_eq(float(artillery.stats["splash"]), GameData.px(60.0) * pow(GameData.UPGRADE_SPLASH_MULT, 2), 0.001)


func test_artillery_respects_minimum_range_when_targeting() -> void:
	_tower.free()
	_tower = TOWER_SCENE.instantiate() as Tower
	_tower.configure("artillery")
	root.add_child(_tower)
	_tower.position = Vector3(0, 0, 2)
	_tower.set_physics_process(false)
	var close := _spawn_enemy_at(3.6)  # 1.6 m entfernt, unter der Mindestreichweite 2.25 m
	check_null(_tower.find_target(), "Gegner innerhalb der Mindestreichweite wird nicht beschossen")
	var far := _spawn_enemy_at(7.0)  # 5 m entfernt, in Reichweite
	check(_tower.find_target() == far)
	var fired := [0]
	_tower.fire_requested.connect(func(_o: Vector3, _t: Enemy, _d: float) -> void: fired[0] += 1)
	_tower.advance(1.0 / 60.0)
	check_eq(fired[0], 1)
	check(_tower.get_target() == far)
	far.take_damage(100000.0)
	close.progress = 4.0  # weiterhin zu nah
	for i in 20:
		_tower.advance(1.0 / 60.0)
	check_null(_tower.get_target(), "nur zu nahe Gegner: kein Ziel")


func test_tower_rotation_is_smooth_and_tracks_target() -> void:
	_tower.configure("blaster")
	var enemy := _spawn_enemy_at(6.5)  # 4,5 m entfernt, in Reichweite (4,875 m)
	var head := _tower.get_visual_head()
	check_not_null(head)
	check_almost_eq(head.rotation.y, 0.0, 0.001)
	_tower.advance(1.0 / 60.0)
	var first_yaw := head.rotation.y
	check(absf(first_yaw) > 0.15, "Kopf beginnt sich zum Ziel zu drehen")
	check(absf(first_yaw) < 1.2, "Drehung ist weich und nicht sprunghaft")
	for i in 40:
		_tower.advance(1.0 / 60.0)
	check(absf(absf(head.rotation.y) - PI) < 0.12, "Kopf richtet sich zum Ziel aus (Ziel im Süden)")
	enemy.progress = 29.0
	for i in 90:
		_tower.advance(1.0 / 60.0)
	check_null(_tower.get_target())


func test_tower_head_aims_correctly_with_rotated_root() -> void:
	# Game dreht den Turm-Stamm beim Bauen (rotation.y = atan2(x, z)).
	_tower.configure("blaster")
	_tower.rotation.y = 1.1
	var enemy := _spawn_enemy_at(6.5)
	for i in 20:
		_tower.advance(1.0 / 60.0)
	var head := _tower.get_visual_head()
	var forward := -head.global_transform.basis.z
	var to_target := enemy.global_position - _tower.global_position
	forward.y = 0.0
	to_target.y = 0.0
	check_not_null(_tower.get_target(), "Ziel bleibt erfasst")
	check(forward.normalized().dot(to_target.normalized()) > 0.98, "Waffe zeigt mit gedrehtem Stamm auf das Ziel")
	_tower.rotation.y = 0.0


func test_fire_shows_recoil_and_muzzle_flash() -> void:
	_tower.free()
	_tower = TOWER_SCENE.instantiate() as Tower
	_tower.configure("artillery")
	root.add_child(_tower)
	_tower.position = Vector3(0, 0, 2)
	_tower.set_physics_process(false)
	var visual := _tower.get_visual()
	var barrel: Node3D = visual.get_barrels()[0]
	var rest_position := barrel.position
	var rest_rotation := barrel.rotation.x
	_spawn_enemy_at(7.0)
	var shots: Array[Vector3] = []
	_tower.fire_requested.connect(func(origin: Vector3, _t: Enemy, _d: float) -> void: shots.append(origin))
	_tower.advance(1.0 / 60.0)
	check_eq(shots.size(), 1)
	check(shots[0].y > 1.4, "Mündung liegt über dem Sockel")
	check(absf(barrel.position.z - rest_position.z) > 0.02, "Lauf fährt nach dem Schuss zurück")
	check(barrel.rotation.x > rest_rotation + 0.01, "Artillerierohr schlägt nach dem Schuss hoch")
	check(visual.is_flash_visible(), "Mündungsfeuer ist sichtbar")
	var flash := visual.get_node_or_null("Head/MuzzleFlash") as MeshInstance3D
	check_not_null(flash)
	check(flash.visible)
	for i in 90:
		_tower.advance(1.0 / 60.0)
	check(not visual.is_flash_visible(), "Mündungsfeuer verschwindet wieder")
	check_almost_eq(barrel.position.z, rest_position.z, 0.002, "Lauf kehrt in Ruhelage zurück")
	check_almost_eq(barrel.rotation.x, rest_rotation, 0.002)


func test_towers_fire_at_original_rates_with_multiple_muzzles() -> void:
	var blaster_shots := [0]
	var blaster_origins: Array[Vector3] = []
	_tower.configure("blaster")
	_tower.upgrade()
	_tower.upgrade()
	check_eq(_tower.get_visual().get_muzzles().size(), 3)
	_tower.fire_requested.connect(func(origin: Vector3, _t: Enemy, _d: float) -> void:
		blaster_shots[0] += 1
		blaster_origins.append(origin)
	)
	_spawn_enemy_at(6.5)
	for i in 180:
		_tower.advance(1.0 / 60.0)
	var blaster_rate := float(GameData.tower_stats("blaster", 3)["fire_rate"])
	# Original (fireTower): Stufe 3 feuert je Feuerstoß 3 Geschosse aus den 3 Läufen.
	check_eq(blaster_shots[0] % 3, 0, "Blaster Stufe 3 feuert je Feuerstoß drei Geschosse")
	var cycles: int = int(blaster_shots[0]) / 3
	check(cycles >= int(blaster_rate * 3.0) - 1 and cycles <= int(blaster_rate * 3.0) + 1, "Blaster Stufe 3 feuert mit erhöhter Originalrate")
	check(blaster_origins[0].distance_to(blaster_origins[1]) > 0.05, "mehrere Läufe feuern abwechselnd")
	check(blaster_origins[1].distance_to(blaster_origins[2]) > 0.05, "drei Läufe feuern nacheinander")

	var ion := TOWER_SCENE.instantiate() as Tower
	ion.configure("ion")
	root.add_child(ion)
	ion.position = Vector3(0, 0, 2)
	ion.set_physics_process(false)
	_extra.append(ion)
	var ion_shots := [0]
	ion.fire_requested.connect(func(_o: Vector3, _t: Enemy, _d: float) -> void: ion_shots[0] += 1)
	for i in 180:
		ion.advance(1.0 / 60.0)
	check_eq(ion_shots[0], 3, "Ionenkanone feuert 1,0-mal pro Sekunde (3 Schüsse in 3 s)")
	check_eq(ion.shots, 3)


func test_selection_reveals_range_ring_fill_and_minimum_range() -> void:
	_tower.configure("artillery")
	check(not _tower.is_range_visible(), "ohne Auswahl kein Reichweitenring")
	_tower.set_selected(true)
	check(_tower.is_selected())
	check(_tower.is_range_visible(), "bei Auswahl ist der Reichweitenring sichtbar")
	check(_tower.is_min_range_visible(), "Artillerie zeigt zusätzlich die Mindestreichweite")
	check_almost_eq(_tower.get_range_ring_radius(), _tower.attack_range, 0.001)
	check_almost_eq(_tower.get_min_range_ring_radius(), _tower.min_range, 0.001)
	var ring_root := _tower.get_node_or_null("Rings") as Node3D
	check_not_null(ring_root)
	for ring_name in ["RangeRing", "RangeFill", "MinRangeRing", "SelectRing"]:
		var ring := ring_root.get_node_or_null(ring_name) as MeshInstance3D
		check_not_null(ring, "%s vorhanden" % ring_name)
		check(ring.visible, "%s sichtbar" % ring_name)
	var mat := (ring_root.get_node("RangeRing") as MeshInstance3D).material_override as StandardMaterial3D
	check_not_null(mat)
	check_eq(mat.shading_mode, BaseMaterial3D.SHADING_MODE_UNSHADED)
	check_eq(mat.blend_mode, BaseMaterial3D.BLEND_MODE_MIX, "gestrichelter Reichweitenring")
	check(_tower.upgrade())
	check_almost_eq(_tower.get_range_ring_radius(), _tower.attack_range, 0.001, "Ring wächst mit dem Upgrade")
	_tower.set_selected(false)
	check(not _tower.is_range_visible(), "nach Abwahl kein Ring")
	check(not _tower.is_min_range_visible())

	_tower.configure("ion")
	_tower.set_selected(true)
	check(_tower.is_range_visible())
	check(not _tower.is_min_range_visible(), "Ionenkanone hat keine Mindestreichweite")


# --- Spielintegration: Bauen, Auswahl, Upgrade, Verkauf -------------------------

func test_all_three_types_build_with_original_costs() -> void:
	_start_game()
	_game.economy.earn(200)
	check_eq(_game.get_available_tower_types().size(), 3)
	var blaster := _build_in_game(0, "blaster")
	var ion := _build_in_game(1, "ion")
	var artillery := _build_in_game(2, "artillery")
	check_eq(blaster.get_type(), "blaster")
	check_eq(ion.get_type(), "ion")
	check_eq(artillery.get_type(), "artillery")
	check_eq(_game.economy.resources, 400 - 60 - 110 - 150, "Originalkosten 60 / 110 / 150")
	check_eq(_game.hud.get_towers_value(), "3")
	check_almost_eq(blaster.attack_range, GameData.px(130.0), 0.001)
	check_almost_eq(ion.attack_range, GameData.px(150.0), 0.001)
	check_almost_eq(artillery.attack_range, GameData.px(240.0), 0.001)
	check_eq(_game.towers_root.get_child_count(), 3)


func test_clicking_tower_selects_it_and_tower_dock_shows_original_info() -> void:
	_start_game()
	_game.economy.earn(100)
	var tower := _build_in_game(0, "ion")
	_game.hud.get_card("ion").pressed.emit()  # Bauauswahl aufheben
	_game.select_spot(null)
	_game.set_selected_tower(null)
	await tree.physics_frame
	await tree.physics_frame
	var spot: BuildSpot = _game.map.build_spots[0]
	var screen := _game.camera.unproject_position(spot.global_position + Vector3(0.0, 1.5, 0.0))
	_game._handle_world_click(screen)
	check(_game.get_selected_tower() == tower, "Klick auf den Turm wählt ihn aus")
	check(tower.is_selected())
	check(tower.is_range_visible(), "Reichweitenanzeige erscheint bei Auswahl")
	check(not spot.get_node("Highlight").visible, "kein Bauplatz-Highlight unter dem Turm")
	var info := _game.hud.get_tower_info_text()
	check(info.contains("Ionenkanone"), "Name im Turm-Dock")
	check(info.contains("Stufe 1"), "Stufe im Turm-Dock")
	check(info.contains("★☆☆"), "Sterne zeigen die Stufe")
	check(info.contains("Schaden: 8"), "Schaden")
	check(info.contains("RW: 150"), "Reichweite in Originalpixeln wie auf der Baukarte")
	check(info.contains("Feuerrate: 1 / s"), "Feuerrate")
	check(info.contains("Tempo: 55% für 2 s"), "Verlangsamung")
	check(info.contains("×2 gegen Panzer"), "Bonus gegen Panzerung")
	check(info.contains("Verkauf: +66"), "Verkaufserlös 60 % von 110")
	var upgrade_button := _game.hud.get_upgrade_button()
	var sell_button := _game.hud.get_sell_button()
	check(not upgrade_button.disabled, "Upgrade ist mit 190 Credits bezahlbar")
	check_eq(upgrade_button.text, "Upgrade: Ionenemitter (110)")
	check(not sell_button.disabled)
	check_eq(sell_button.text, "Verkaufen (+66)")


func test_upgrade_button_spends_credits_and_updates_model_hud_and_ring() -> void:
	_start_game()
	_game.economy.earn(100)
	var tower := _build_in_game(0, "ion")
	_game.set_selected_tower(tower)
	var upgrade_button := _game.hud.get_upgrade_button()
	check_eq(upgrade_button.text, "Upgrade: Ionenemitter (110)")
	upgrade_button.pressed.emit()
	check_eq(tower.get_level(), 2)
	check_eq(_game.economy.resources, 300 - 110 - 110)
	check_eq(tower.spent, 220)
	check_eq(tower.get_visual().level, 2)
	check_almost_eq(tower.attack_range, GameData.px(164.0), 0.001)
	check_almost_eq(tower.get_range_ring_radius(), tower.attack_range, 0.001, "Reichweitenring wächst mit")
	check_eq(_game.hud.get_toast_text(), "Ionenemitter – Stufe 2 erreicht!")
	var info := _game.hud.get_tower_info_text()
	check(info.contains("★★☆"), "zwei Sterne für Stufe 2")
	check(info.contains("Ionenemitter"), "Upgradename erscheint")
	check(info.contains("Schaden: 12"), "Schaden ×1,5")
	check(info.contains("RW: 164"), "+14 Pixel Reichweite")
	check(info.contains("×3 gegen Panzer"), "Ionenbonus ×1,5")
	check(info.contains("Verkauf: +132"), "60 % von 220")
	check_eq(upgrade_button.text, "Upgrade: Ionenbatterie (180)")
	check(upgrade_button.disabled, "80 Credits reichen nicht für das nächste Upgrade")
	_game._on_upgrade_pressed()
	check_eq(tower.get_level(), 2, "ohne genug Credits kein Upgrade")
	check_eq(_game.hud.get_toast_text(), "Nicht genug Credits für Ionenbatterie.")
	_game.economy.earn(100)
	check(not upgrade_button.disabled, "mit 180 Credits ist das Upgrade wieder wählbar")
	upgrade_button.pressed.emit()
	check_eq(tower.get_level(), 3)
	check_eq(_game.economy.resources, 0)
	check_eq(tower.spent, 400)
	check_eq(_game.hud.get_toast_text(), "Ionenbatterie – Stufe 3 erreicht!")
	check(info_belongs_to_level_3(_game.hud.get_tower_info_text()))
	check_eq(upgrade_button.text, "Maximale Stufe erreicht")
	check(upgrade_button.disabled)
	check_eq(_game.hud.get_sell_button().text, "Verkaufen (+240)")
	_game._on_upgrade_pressed()
	check_eq(_game.hud.get_toast_text(), "Maximale Stufe erreicht.")
	check_eq(tower.get_level(), 3)


func info_belongs_to_level_3(info: String) -> bool:
	return info.contains("★★★") and info.contains("Stufe 3") and info.contains("Schaden: 18") and info.contains("RW: 178")


func test_sell_button_refunds_sixty_percent_and_frees_the_spot() -> void:
	_start_game()
	_game.economy.earn(50)
	var tower := _build_in_game(0, "blaster")  # 60
	_game.set_selected_tower(tower)
	_game.hud.get_upgrade_button().pressed.emit()  # +70 → ausgegeben 130
	check_eq(tower.get_level(), 2)
	check_eq(_game.economy.resources, 250 - 60 - 70)
	var spot: BuildSpot = _game.map.build_spots[0]
	check(spot.is_occupied())
	var sell_button := _game.hud.get_sell_button()
	check_eq(sell_button.text, "Verkaufen (+78)")
	sell_button.pressed.emit()
	check_eq(_game.economy.resources, 120 + 78, "60 % von 130 Credits zurück")
	check_eq(_game.hud.get_toast_text(), "Turm verkauft: +78 Credits")
	check(not spot.is_occupied(), "Bauplatz ist wieder frei")
	check_null(spot.tower)
	check_null(_game.get_selected_tower())
	check_eq(_game.hud.get_towers_value(), "0")
	check_eq(_game.hud.get_tower_info_text(), HUD.TOWER_IDLE_TEXT)
	check(_game.hud.get_upgrade_button().disabled)
	check(_game.hud.get_sell_button().disabled)
	await tree.process_frame
	check_eq(_game.towers_root.get_child_count(), 0, "Turm wurde entfernt")
	check(not _game.try_build_selected_tower(), "ohne Auswahl kein Bau")
	var again := _build_in_game(0, "artillery")
	check_eq(again.get_type(), "artillery", "freier Platz lässt sich neu bebauen")
	check(spot.is_occupied())


func test_build_selection_clears_tower_selection_and_escape_deselects() -> void:
	_start_game()
	_game.economy.earn(200)
	var tower := _build_in_game(0, "blaster")
	_game.set_selected_tower(tower)
	check(tower.is_selected())
	_game.hud.get_card("ion").pressed.emit()
	check_eq(_game.get_build_type(), "ion")
	check_null(_game.get_selected_tower(), "Bauauswahl hebt die Turmauswahl auf")
	check(not tower.is_selected())
	check_eq(_game.hud.get_tower_info_text(), HUD.TOWER_IDLE_TEXT)
	_game.hud.get_card("ion").pressed.emit()
	check_eq(_game.get_build_type(), "")
	_game.set_selected_tower(tower)
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	_game._unhandled_input(esc)
	check_null(_game.get_selected_tower(), "Esc hebt die Turmauswahl auf")
	check(not tower.is_selected())
	check_eq(_game.get_selected_spot(), null)


func test_new_game_resets_selection_and_tower_dock() -> void:
	_start_game()
	_game.economy.earn(100)
	var tower := _build_in_game(0, "ion")
	_game.set_selected_tower(tower)
	check(_game.hud.get_upgrade_button().text.begins_with("Upgrade"))
	_game.start_new_game()
	_game.main_menu.close_instant()
	check_null(_game.get_selected_tower())
	check_eq(_game.hud.get_tower_info_text(), HUD.TOWER_IDLE_TEXT)
	check(_game.hud.get_upgrade_button().disabled)
	check(_game.hud.get_sell_button().disabled)
	check_eq(_game.towers_root.get_child_count(), 0)
