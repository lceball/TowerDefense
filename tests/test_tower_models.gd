extends TestCase
## Tests der Turmmodelle und Turmbedienung: vier Türme (zwei Klone, zwei Jedi) aus GameData,
## prozedurale 3D-Modelle, Schuss-/Klingenanimation, weiche Zielverfolgung,
## Reichweitenanzeige, Upgrade und Verkauf im Spiel.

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
		if is_instance_valid(node) and node != _tower:
			if node.get_parent() != null:
				node.get_parent().remove_child(node)
			node.free()
	_extra.clear()
	if is_instance_valid(_tower):
		if _tower.get_parent() != null:
			_tower.get_parent().remove_child(_tower)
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


## Freie Schneeflächen (x, z) mit genügend Abstand zueinander, zur Straße und zum Rand.
const FREE_POINTS: Array[Vector2] = [
	Vector2(-15.0, 2.0), Vector2(-12.0, 2.0), Vector2(-9.0, 2.0),
	Vector2(-4.0, 0.0), Vector2(3.0, 1.0), Vector2(-3.0, 5.5),
]


func _build_in_game(point: Vector2, type: String) -> Tower:
	_game.hud.get_card(type).pressed.emit()
	check(_game.place_tower_at(point, type), "Turm %s muss an (%.1f, %.1f) baubar sein" % [type, point.x, point.y])
	return _game.towers_root.get_child(_game.towers_root.get_child_count() - 1) as Tower


## Erzeugt einen Turm; unlock_throw >= 2 schaltet bei Jedi den Wurf-Skill frei
## (es gibt keine Ausbaustufen mehr, das Modell folgt dem Skill-Tree-Fortschritt).
func _make_tower(type: String, unlock_throw: int = 1) -> Tower:
	var tower := TOWER_SCENE.instantiate() as Tower
	tower.configure(type)
	root.add_child(tower)
	tower.position = Vector3(0, 0, 2)
	tower.set_physics_process(false)
	_extra.append(tower)
	if unlock_throw >= 2 and (type == "ahsoka" or type == "anakin"):
		tower.add_xp(60.0)
		var node_id := "ahsoka_b1" if type == "ahsoka" else "anakin_c1"
		check(tower.unlock_skill(node_id), "%s: Lichtschwertwurf-Skill freischalten" % type)
	return tower


func _vertex_count(visual: TowerVisual, node_path: String) -> int:
	var mi := visual.get_node_or_null(node_path) as MeshInstance3D
	if mi == null or mi.mesh == null or mi.mesh.get_surface_count() == 0:
		return 0
	var arrays := mi.mesh.surface_get_arrays(0)
	if arrays.size() <= Mesh.ARRAY_VERTEX:
		return 0
	return (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()


# --- Turmmodell und Werte ------------------------------------------------------

func test_configure_uses_stats_for_all_four_tower_types() -> void:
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
		check_not_null(tower.get_visual_head(), "drehbare Figur")
		check(tower.get_visual().get_barrels().size() >= 1, "mindestens ein Lauf bzw. eine Klinge")
		check(tower.get_visual().get_model_height() > 1.8)


func test_tower_models_have_distinct_type_specific_geometry_and_materials() -> void:
	var clone := _make_tower("clone_trooper")
	var heavy := _make_tower("clone_heavy")
	var ahsoka := _make_tower("ahsoka")
	var anakin := _make_tower("anakin")

	check_eq(clone.get_visual().get_barrels().size(), 1, "Klon-Soldat Stufe 1 hat ein Gewehr")
	check_eq(heavy.get_visual().get_barrels().size(), 1, "Klon-Schwerer hat seinen Ionenblaster")
	check_eq(ahsoka.get_visual().get_barrels().size(), 2, "Ahsoka kämpft mit zwei Lichtschwertern")
	check_eq(anakin.get_visual().get_barrels().size(), 1, "Anakin hat ein Lichtschwert")
	check(ahsoka.get_visual().get_model_height() > clone.get_visual().get_model_height(), "Ahsoka mit Montrals ist größer als ein Klon")
	check(anakin.get_visual().get_model_height() > clone.get_visual().get_model_height(), "Anakin ist größer als ein Klon")

	# Jedes Modell besteht aus Plattform, Figur und Materialien.
	for tower in [clone, heavy, ahsoka, anakin]:
		var visual: TowerVisual = tower.get_visual()
		var base_solid := visual.get_node_or_null("BaseSolid") as MeshInstance3D
		var base_glow := visual.get_node_or_null("BaseGlow") as MeshInstance3D
		check_not_null(base_solid)
		check_not_null(base_glow)
		check(base_solid.mesh != null and base_solid.mesh.get_surface_count() > 0)
		check(base_glow.mesh != null and base_glow.mesh.get_surface_count() > 0)
		check_eq(base_solid.material_override, null, "Material liegt auf der Mesh-Oberfläche")
		var base_mat := base_solid.mesh.surface_get_material(0) as ShaderMaterial
		check(base_mat != null and base_mat.shader.resource_path.ends_with("hardsurface.gdshader"), "Plattform nutzt das Detail-Material")
		check(float(base_mat.get_shader_parameter("panel_scale")) > 0.0, "Plattform hat Platten und Nieten")
		check(float(base_mat.get_shader_parameter("snow_amount")) > 0.3, "Plattform bekommt Schnee")
		var glow_mat := (base_glow.mesh.surface_get_material(0) as StandardMaterial3D)
		check(glow_mat != null and glow_mat.emission_enabled, "Leuchtteile senden Licht aus")
		check_not_null(visual.get_node_or_null("Head"), "Figur-Knoten vorhanden")
		check_not_null(visual.get_node_or_null("Head/HeadSolid"))
		check_not_null(visual.get_node_or_null("Head/DetailSolid"))
		var head_glow := visual.get_node_or_null("Head/HeadGlow") as MeshInstance3D
		check_not_null(head_glow)
		var hg_mat := head_glow.mesh.surface_get_material(0) as StandardMaterial3D
		check(hg_mat != null and hg_mat.emission_enabled)
		check(visual.get_child_count() >= 3, "Plattform und Figur")

	# Klone: Klonrüstung mit feinen Platten, Gewehr mit Mündung und Mündungsfeuer.
	for tower in [clone, heavy]:
		var visual: TowerVisual = tower.get_visual()
		var armor := visual.get_node("Head/HeadSolid") as MeshInstance3D
		var armor_mat := armor.mesh.surface_get_material(0) as ShaderMaterial
		check(armor_mat != null and armor_mat.shader.resource_path.ends_with("hardsurface.gdshader"), "Klonrüstung nutzt das Detail-Material")
		check(float(armor_mat.get_shader_parameter("panel_scale")) > 1.0, "Rüstung hat kleine Paneele")
		check(float(armor_mat.get_shader_parameter("snow_amount")) > 0.2, "Schnee auf den Schultern")
		check_not_null(visual.get_node_or_null("Head/Barrel0/Rifle"))
		check_not_null(visual.get_node_or_null("Head/Barrel0/Muzzle"))
		check_not_null(visual.get_node_or_null("Head/Barrel0/Muzzle/MuzzleFlash"))
		check(visual.get_node_or_null("Head/SkinSolid") == null, "Klone tragen Helme")

	# Jedi: Stoff und Haut als eigene Detail-Materialien, Klingen mit Leuchtkern.
	for tower in [ahsoka, anakin]:
		var visual: TowerVisual = tower.get_visual()
		var cloth := visual.get_node("Head/HeadSolid") as MeshInstance3D
		var cloth_mat := cloth.mesh.surface_get_material(0) as ShaderMaterial
		check(cloth_mat != null and cloth_mat.shader.resource_path.ends_with("hardsurface.gdshader"), "Gewand nutzt das Detail-Material")
		check_almost_eq(float(cloth_mat.get_shader_parameter("panel_scale")), 0.0, 0.001, "Stoff hat keine Paneele")
		check(float(cloth_mat.get_shader_parameter("roughness_base")) > 0.8, "Stoff ist matt")
		var skin := visual.get_node_or_null("Head/SkinSolid") as MeshInstance3D
		check_not_null(skin, "Haut/Schmuck als eigenes Mesh")
		var skin_mat := skin.mesh.surface_get_material(0) as ShaderMaterial
		check(skin_mat != null and skin_mat.shader.resource_path.ends_with("hardsurface.gdshader"))
		for barrel in visual.get_barrels():
			var blade := barrel.get_node_or_null("Blade") as MeshInstance3D
			check_not_null(blade, "Lichtschwertklinge vorhanden")
			var blade_mat := blade.material_override as StandardMaterial3D
			check(blade_mat != null and blade_mat.emission_enabled, "Klinge leuchtet")
		var marker := visual.get_node_or_null("Head/Barrel0/Muzzle") as Marker3D
		check_not_null(marker, "Klingenspitze als Mündungspunkt")

	# Leuchtteile pulsieren in der Animation.
	var before := clone.get_visual().get_glow_energy()
	var changed := false
	for i in 30:
		clone.get_visual().advance(1.0 / 60.0)
		if absf(clone.get_visual().get_glow_energy() - before) > 0.02:
			changed = true
			break
	check(changed, "Glühen pulsiert")


func test_skill_nodes_change_stats_and_visual_tier() -> void:
	_tower.configure("clone_trooper")
	check_eq(_tower.level, 1)
	var start_range := _tower.attack_range
	var start_damage := _tower.damage
	var start_rate := _tower.fire_rate
	check_eq(_tower.get_visual().get_barrels().size(), 1, "Basisausführung: ein Klon")
	check_eq(_tower.get_shot_count(), 1)
	# Sturmfeuer-Zweig: Schneller Finger, Doppelschütze, Feuerwand (4 Punkte, Stufe 5).
	_tower.add_xp(450.0)
	check(_tower.unlock_skill("ct501_b1"), "Schneller Finger freischalten")
	check(_tower.unlock_skill("ct501_b2"), "Doppelschütze freischalten")
	check_eq(_tower.get_shot_count(), 2, "Doppelschütze: zwei Schüsse je Salve")
	check_eq(_tower.get_visual().level, 1, "Ausführung bleibt bis zum Capstone bei 1")
	check_eq(_tower.get_visual().get_barrels().size(), 1, "weiterhin ein Klon")
	check_almost_eq(_tower.damage, start_damage, 0.001)
	check_almost_eq(_tower.fire_rate, start_rate * 1.10, 0.001)
	check(_tower.unlock_skill("ct501_b3"), "Feuerwand freischalten")
	check(not _tower.unlock_skill("ct501_b4"), "zu wenig Punkte für den Capstone")
	# Dauerfeuer (Capstone, 3 P.) braucht 7 Punkte: Stufe 8.
	_tower.add_xp(730.0)
	check(_tower.unlock_skill("ct501_b4"), "Dauerfeuer (Capstone) freischalten")
	check_eq(_tower.visual_tier(), 2)
	check_eq(_tower.get_visual().level, 2)
	check_eq(_tower.get_visual().get_barrels().size(), 2, "Ausführung 2: zwei Klone")
	check_eq(_tower.get_shot_count(), 3, "Dauerfeuer: drei Schüsse je Salve")
	check_almost_eq(_tower.damage, start_damage * 1.06, 0.001)
	check_almost_eq(_tower.fire_rate, start_rate * 1.20, 0.001)
	check_almost_eq(_tower.attack_range, start_range * 1.06, 0.001, "Feuerwand: Reichweite +6 %")
	# Schockmunition (Meister, 2 P.) braucht 9 Punkte: Stufe 10.
	_tower.add_xp(720.0)
	check(_tower.unlock_skill("ct501_b5"), "Schockmunition (Meister) freischalten")
	check_eq(_tower.visual_tier(), 3)
	check_eq(_tower.get_visual().level, 3)
	check_eq(_tower.get_visual().get_barrels().size(), 3, "Ausführung 3: drei Klone")

	var heavy := _make_tower("clone_heavy")
	check_almost_eq(heavy.min_range, 0.0, 0.001)
	check_almost_eq(float(heavy.stats["ion_bonus"]), GameData.ION_BASE_BONUS, 0.001, "Ionenbonus der Basisausführung")
	check_almost_eq(heavy.attack_range, GameData.px(150.0), 0.001)
	check_eq(heavy.get_visual().level, 1)
	# Ionenwerfer (Capstone, Abzweig) ist ein Skill-Knoten im Ionensturm-Zweig.
	heavy.add_xp(1180.0)
	for sid in ["ct212_b1", "ct212_b2", "ct212_b3", "ct212_b6"]:
		check(heavy.unlock_skill(sid), "Klon-Schwerer: %s freischalten" % sid)
	check_eq(heavy.visual_tier(), 2)
	check_eq(heavy.get_visual().get_barrels().size(), 1, "Klon-Schwerer behält einen schweren Blaster")
	check_almost_eq(float(heavy.stats["ion_bonus"]), GameData.ION_BASE_BONUS * 1.4, 0.001, "Ionenwerfer: Ionenbonus +40 % (Obergrenze)")

	# Jedi: Basis nur Nahkampf; Lichtschwertwurf ist ein Knoten (Ahsoka b1, Anakin c1).
	var ahsoka := _make_tower("ahsoka")
	check(ahsoka.stats["melee"] == true)
	check(ahsoka.stats["sabre_throw"] == false, "Basisausführung wirft nicht")
	check_almost_eq(float(ahsoka.stats["splash"]), 0.0, 0.001, "Basisausführung hat keinen Flächenschaden")
	check_almost_eq(ahsoka.attack_range, GameData.px(78.0), 0.001)
	check_almost_eq(ahsoka.min_range, GameData.px(78.0), 0.001, "Nahkampfreichweite ist die Mindestreichweite")
	var melee_start := float(ahsoka.stats["melee_range"])
	var vertices_before := _vertex_count(ahsoka.get_visual(), "Head/HeadSolid")
	ahsoka.add_xp(60.0)
	check(ahsoka.unlock_skill("ahsoka_b1"), "Lichtschwertwurf freischalten")
	check(ahsoka.stats["sabre_throw"] == true, "Der Skill schaltet den Wurf frei")
	check_eq(str(ahsoka.stats["weapon_kind"]), "sabre")
	check_almost_eq(ahsoka.attack_range, GameData.px(165.0), 0.001, "Wurfreichweite")
	check_almost_eq(ahsoka.min_range, melee_start, 0.001, "Nahkampfreichweite bleibt")
	check_almost_eq(float(ahsoka.stats["splash"]), GameData.px(42.0), 0.001)
	check_almost_eq(ahsoka.damage, 26.0, 0.001, "Basis-Schaden bleibt 26")
	check_eq(ahsoka.get_visual().level, 1, "Wurf-Skill ändert die Ausführung nicht")
	# Pfad bis Sturmwurf (Capstone, 7 Punkte): Ausführung 2.
	ahsoka.add_xp(1120.0)
	for sid in ["ahsoka_b2", "ahsoka_b3", "ahsoka_b4"]:
		check(ahsoka.unlock_skill(sid), "Ahsoka: %s freischalten" % sid)
	check_eq(ahsoka.visual_tier(), 2)
	check_almost_eq(float(ahsoka.stats["splash"]), GameData.px(42.0) * 1.5, 0.001, "Sturmwurf: +50 % Radius")
	check(_vertex_count(ahsoka.get_visual(), "Head/HeadSolid") > vertices_before, "Capstone verändert das Modell sichtbar")
	# Wirbeljäger (Meister, 2 P.) braucht 9 Punkte.
	ahsoka.add_xp(720.0)
	check(ahsoka.unlock_skill("ahsoka_b5"), "Wirbeljäger (Meister) freischalten")
	check_eq(ahsoka.visual_tier(), 3)

	var anakin := _make_tower("anakin")
	var anakin_before := _vertex_count(anakin.get_visual(), "Head/HeadSolid")
	anakin.add_xp(1900.0)
	check(anakin.unlock_skill("anakin_c1"), "Klingenwurf freischalten")
	check(anakin.stats["sabre_throw"] == true)
	check_almost_eq(anakin.attack_range, GameData.px(175.0), 0.001)
	check_almost_eq(float(anakin.stats["splash"]), GameData.px(48.0), 0.001)
	check_eq(anakin.get_visual().level, 1)
	for sid in ["anakin_c2", "anakin_c3", "anakin_c4"]:
		check(anakin.unlock_skill(sid), "Anakin: %s freischalten" % sid)
	check_eq(anakin.visual_tier(), 2)
	check(_vertex_count(anakin.get_visual(), "Head/HeadSolid") > anakin_before, "Anakins Ausführung 2 ergänzt sichtbare Ausrüstung")


func test_jedi_melee_only_at_level_one_and_finds_targets_in_reach() -> void:
	_tower.free()
	_tower = _make_tower("ahsoka")
	var close := _spawn_enemy_at(3.6)  # 1,6 m entfernt, in Nahkampfreichweite (2,925 m)
	check(_tower.find_target() == close)
	var far := _spawn_enemy_at(7.0)  # 5 m entfernt: Stufe 1 kann nicht werfen
	var fired := [0]
	_tower.fire_requested.connect(func(_o: Vector3, _t: Enemy, _d: float) -> void: fired[0] += 1)
	_tower.advance(1.0 / 60.0)
	check_eq(fired[0], 1)
	check(_tower.get_target() == close, "nächster Gegner im Nahkampf hat Vorrang")
	close.take_damage(100000.0)
	for i in 20:
		_tower.advance(1.0 / 60.0)
	check_null(_tower.get_target(), "außerhalb der Nahkampfreichweite: Stufe 1 findet kein Ziel")
	check(far.is_alive())


func test_jedi_throw_respects_melee_and_throw_range() -> void:
	_tower.free()
	_tower = _make_tower("anakin", 2)
	check_almost_eq(_tower.attack_range, GameData.px(175.0), 0.001)
	var close := _spawn_enemy_at(3.6)      # 1,6 m: Nahkampf
	var in_throw := _spawn_enemy_at(7.0)   # 5 m: Wurfreichweite (3,15 m bis 6,56 m)
	var too_far := _spawn_enemy_at(11.0)   # 9 m: außer Reichweite
	check(_tower.find_target() == close, "Gegner in Nahkampfreichweite hat Vorrang")
	var fired := [0]
	_tower.fire_requested.connect(func(_o: Vector3, _t: Enemy, _d: float) -> void: fired[0] += 1)
	_tower.advance(1.0 / 60.0)
	check_eq(fired[0], 1)
	close.take_damage(100000.0)
	_tower.set_think_phase(0.0)
	_tower.advance(1.0 / 60.0)
	check(_tower.get_target() == in_throw, "Stufe 2 wirft auf Gegner in Wurfreichweite")
	in_throw.take_damage(100000.0)
	_tower.set_think_phase(0.0)
	_tower.advance(1.0 / 60.0)
	check_null(_tower.get_target(), "Gegner außerhalb der Wurfreichweite wird nicht beschossen")
	check(too_far.is_alive())


func test_tower_rotation_is_smooth_and_tracks_target() -> void:
	_tower.configure("clone_trooper")
	var enemy := _spawn_enemy_at(6.5)  # 4,5 m entfernt, in Reichweite (4,875 m)
	var head := _tower.get_visual_head()
	check_not_null(head)
	check_almost_eq(head.rotation.y, 0.0, 0.001)
	_tower.advance(1.0 / 60.0)
	var first_yaw := head.rotation.y
	check(absf(first_yaw) > 0.15, "Figur beginnt sich zum Ziel zu drehen")
	check(absf(first_yaw) < 1.2, "Drehung ist weich und nicht sprunghaft")
	for i in 40:
		_tower.advance(1.0 / 60.0)
	check(absf(absf(head.rotation.y) - PI) < 0.12, "Figur richtet sich zum Ziel aus (Ziel im Süden)")
	enemy.progress = 29.0
	for i in 90:
		_tower.advance(1.0 / 60.0)
	check_null(_tower.get_target())


func test_tower_head_aims_correctly_with_rotated_root() -> void:
	# Game dreht den Turm-Stamm beim Bauen (rotation.y = atan2(x, z)).
	_tower.configure("clone_trooper")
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
	check(forward.normalized().dot(to_target.normalized()) > 0.98, "Figur zeigt mit gedrehtem Stamm auf das Ziel")
	_tower.rotation.y = 0.0


func test_clone_fire_shows_recoil_and_muzzle_flash() -> void:
	_tower.free()
	_tower = _make_tower("clone_heavy")
	var visual := _tower.get_visual()
	var barrel: Node3D = visual.get_barrels()[0]
	var rest_position := barrel.position
	var rest_rotation := barrel.rotation.x
	_spawn_enemy_at(7.0)  # 5 m entfernt, in Reichweite (5,625 m)
	var shots: Array[Vector3] = []
	_tower.fire_requested.connect(func(origin: Vector3, _t: Enemy, _d: float) -> void: shots.append(origin))
	_tower.advance(1.0 / 60.0)
	check_eq(shots.size(), 1)
	check(shots[0].y > 0.9, "Mündung liegt auf Brusthöhe")
	check(barrel.position.z - rest_position.z > 0.02, "Gewehr fährt nach dem Schuss zurück")
	check(barrel.rotation.x > rest_rotation + 0.01, "Lauf schlägt nach dem Schuss hoch")
	check(visual.is_flash_visible(), "Mündungsfeuer ist sichtbar")
	var flash := visual.get_node_or_null("Head/Barrel0/Muzzle/MuzzleFlash") as MeshInstance3D
	check_not_null(flash)
	check(flash.visible)
	for i in 90:
		_tower.advance(1.0 / 60.0)
	check(not visual.is_flash_visible(), "Mündungsfeuer verschwindet wieder")
	check_almost_eq(barrel.position.z, rest_position.z, 0.002, "Gewehr kehrt in Ruhelage zurück")
	check_almost_eq(barrel.rotation.x, rest_rotation, 0.002)


func test_towers_fire_at_their_rates_with_multiple_muzzles() -> void:
	var clone_shots := [0]
	var clone_origins: Array[Vector3] = []
	_tower.configure("clone_trooper")
	# Sturmfeuer-Meisterpfad (9 Punkte, Stufe 10): Ausführung 3 mit drei Klonen.
	_tower.add_xp(1900.0)
	for sid in ["ct501_b1", "ct501_b2", "ct501_b3", "ct501_b4", "ct501_b5"]:
		check(_tower.unlock_skill(sid), "Klon-Soldat: %s freischalten" % sid)
	check_eq(_tower.get_visual().get_muzzles().size(), 3)
	_tower.fire_requested.connect(func(origin: Vector3, _t: Enemy, _d: float) -> void:
		clone_shots[0] += 1
		clone_origins.append(origin)
	)
	_spawn_enemy_at(6.5)
	for i in 180:
		_tower.advance(1.0 / 60.0)
	var clone_rate := _tower.fire_rate
	# Ausführung 3: drei Klone feuern je Salve ein Geschoss (Dauerfeuer: 3 Schüsse je Salve).
	check_eq(_tower.get_shot_count(), 3)
	check_eq(clone_shots[0] % 3, 0, "Klon-Soldat Ausführung 3 feuert je Salve drei Geschosse")
	var cycles: int = int(clone_shots[0]) / 3
	check(cycles >= int(clone_rate * 3.0) - 1 and cycles <= int(clone_rate * 3.0) + 1, "Klon-Soldat Ausführung 3 feuert mit erhöhter Rate")
	check(clone_origins[0].distance_to(clone_origins[1]) > 0.05, "mehrere Klone feuern nacheinander")
	check(clone_origins[1].distance_to(clone_origins[2]) > 0.05, "drei Klone feuern nacheinander")

	var heavy := _make_tower("clone_heavy")
	heavy.position = Vector3(0, 0, 2)
	_spawn_enemy_at(7.0)
	var heavy_shots := [0]
	heavy.fire_requested.connect(func(_o: Vector3, _t: Enemy, _d: float) -> void: heavy_shots[0] += 1)
	for i in 180:
		heavy.advance(1.0 / 60.0)
	check_eq(heavy_shots[0], 3, "Klon-Schwerer feuert 1,0-mal pro Sekunde (3 Schüsse in 3 s)")
	check_eq(heavy.shots, 3)

	# Jedi: Nahkampfrate auf Stufe 1 (1,7 Schläge pro Sekunde).
	var jedi := _make_tower("ahsoka")
	jedi.position = Vector3(0, 0, 2)
	_spawn_enemy_at(3.6)
	var jedi_hits := [0]
	jedi.fire_requested.connect(func(_o: Vector3, _t: Enemy, _d: float) -> void: jedi_hits[0] += 1)
	jedi.fire_requested.connect(func(_o: Vector3, t: Enemy, _d: float) -> void: t.take_damage(1.0))
	for i in 180:
		jedi.advance(1.0 / 60.0)
	check(jedi_hits[0] >= 5 and jedi_hits[0] <= 7, "Ahsoka schlägt etwa 1,7-mal pro Sekunde zu")


func test_selection_reveals_range_ring_fill_and_minimum_range() -> void:
	_tower.configure("ahsoka")
	check(not _tower.is_range_visible(), "ohne Auswahl kein Reichweitenring")
	_tower.set_selected(true)
	check(_tower.is_selected())
	check(_tower.is_range_visible(), "bei Auswahl ist der Reichweitenring sichtbar")
	check(_tower.is_min_range_visible(), "Jedi zeigen ihre Nahkampfreichweite als Mindestreichweite")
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
	_tower.add_xp(60.0)
	check(_tower.unlock_skill("ahsoka_b1"), "Lichtschwertwurf freischalten")
	check_almost_eq(_tower.get_range_ring_radius(), _tower.attack_range, 0.001, "Ring wächst mit dem Wurf-Skill")
	check_almost_eq(_tower.get_range_ring_radius(), GameData.px(165.0), 0.001)
	_tower.set_selected(false)
	check(not _tower.is_range_visible(), "nach Abwahl kein Ring")
	check(not _tower.is_min_range_visible())

	_tower.configure("clone_heavy")
	_tower.set_selected(true)
	check(_tower.is_range_visible())
	check(not _tower.is_min_range_visible(), "Klon-Schwerer hat keine Mindestreichweite")


func test_jedi_melee_only_at_level_one_and_sabre_throw_in_game() -> void:
	_start_game()
	_game.economy.earn(300)
	# Turm dicht an der Straße: Pfad bei z = -5,25, Turm bei z = -3,6 (1,65 m Abstand).
	var spot := Vector2(-15.0, -2.05)
	check(_game.can_place_at(spot), "Platz neben der Straße ist frei")
	var jedi := _build_in_game(spot, "ahsoka")
	jedi.set_physics_process(false)
	var enemy := _game.spawn_enemy("stormtrooper", 1, 1.0, 1.0, 0)
	enemy.set_physics_process(false)
	enemy.max_health = 100.0
	enemy.health = 100.0
	enemy.progress = 0.5  # auf dem Pfad direkt vor dem Turm (x = -15, z = -3,5)
	_game.projectile_pool.cancel_all()
	jedi.set_think_phase(0.0)
	jedi.advance(1.0 / 60.0)
	check_almost_eq(enemy.health, 100.0 - 26.0, 0.001, "Ahsoka trifft im Nahkampf sofort mit 26 Schaden")
	check_eq(_game.projectile_pool.active_count(), 0, "Basisausführung wirft kein Lichtschwert")
	var fx := _game.get_combat_fx()
	check_eq(fx.hits_played, 1, "Nahkampftreffer erzeugt einen Treffereffekt")

	jedi.add_xp(60.0)
	check(jedi.unlock_skill("ahsoka_b1"), "Lichtschwertwurf über den Skill Tree freischalten")
	enemy.progress = 5.0  # 4,7 m vom Turm entfernt: in Wurfreichweite, außerhalb des Nahkampfs
	jedi._attack_cooldown = 0.0
	jedi.set_think_phase(0.0)
	jedi.advance(1.0 / 60.0)
	check_eq(_game.projectile_pool.active_count(), 1, "Mit Lichtschwertwurf-Skill wirft Ahsoka")
	var shot: Projectile = null
	for node in _game.projectile_pool.get_node("Projectiles").get_children():
		var p := node as Projectile
		if p != null and p.is_active():
			shot = p
	check_not_null(shot)
	check(shot.is_sabre(), "geworfenes Lichtschwert ist ein Sabre-Projektil")
	check_eq(shot.get_sabre_color(), Color(0.72, 1.0, 0.40), "Ahsokas Klinge ist grün")
	check_almost_eq(enemy.health, 74.0, 0.001, "der Wurf trifft erst am Einschlagpunkt")
	for i in 240:
		if not shot.is_active():
			break
		shot.advance(1.0 / 60.0)
	check(not shot.is_active(), "Lichtschwert kommt an")
	check_almost_eq(enemy.health, 74.0 - 26.0, 0.001, "Wurf: 26 Basisschaden")
	check_eq(fx.explosions_played, 1)
	check_eq(fx.get_last_explosion().get_kind(), "sabre", "Lichtschwert-Einschlag statt Granatenexplosion")
	check_eq(fx.scorches_played, 0, "kein Brandfleck")


func test_jedi_melee_pierces_armor_and_credits_kills() -> void:
	_start_game()
	_game.economy.earn(300)
	var spot := Vector2(-15.0, -2.05)
	check(_game.can_place_at(spot))
	var jedi := _build_in_game(spot, "anakin")
	jedi.set_physics_process(false)
	var walker := _game.spawn_enemy("atSt", 1, 1.0, 1.0, 0)
	walker.set_physics_process(false)
	walker.max_health = 150.0
	walker.health = 150.0
	walker.progress = 0.5
	var credits_before := _game.economy.resources
	jedi.set_think_phase(0.0)
	jedi.advance(1.0 / 60.0)
	# Anakin Stufe 1: 34 Schaden, Panzerung 3 * (1 - 0,6) = 1,2 -> 32,8.
	check_almost_eq(walker.health, 150.0 - 32.8, 0.001, "Lichtschwert durchdringt 60 % der Panzerung")
	check_eq(jedi.kills, 0)
	walker.health = 20.0
	jedi._attack_cooldown = 0.0
	jedi.advance(1.0 / 60.0)
	check(not walker.is_alive(), "AT-ST stirbt am Lichtschwert")
	check_eq(jedi.kills, 1, "Nahkampf-Abschuss wird dem Jedi gutgeschrieben")
	check_eq(_game.economy.resources, credits_before + 35, "Belohnung für den AT-ST genau einmal")


# --- Spielintegration: Bauen, Auswahl, Upgrade, Verkauf -------------------------

func test_all_four_types_build_with_their_costs() -> void:
	_start_game()
	_game.economy.earn(300)
	check_eq(_game.get_available_tower_types().size(), 4)
	var clone := _build_in_game(FREE_POINTS[0], "clone_trooper")
	var heavy := _build_in_game(FREE_POINTS[1], "clone_heavy")
	var ahsoka := _build_in_game(FREE_POINTS[2], "ahsoka")
	var anakin := _build_in_game(FREE_POINTS[3], "anakin")
	check_eq(clone.get_type(), "clone_trooper")
	check_eq(heavy.get_type(), "clone_heavy")
	check_eq(ahsoka.get_type(), "ahsoka")
	check_eq(anakin.get_type(), "anakin")
	check_eq(_game.economy.resources, 500 - 60 - 110 - 120 - 130, "Kosten 60 / 110 / 120 / 130")
	check_eq(_game.hud.get_towers_value(), "4")
	check_almost_eq(clone.attack_range, GameData.px(130.0), 0.001)
	check_almost_eq(heavy.attack_range, GameData.px(150.0), 0.001)
	check_almost_eq(ahsoka.attack_range, GameData.px(78.0), 0.001)
	check_almost_eq(anakin.attack_range, GameData.px(84.0), 0.001)
	check_eq(_game.towers_root.get_child_count(), 4)


func test_clicking_tower_selects_it_and_tower_dock_shows_info() -> void:
	_start_game()
	_game.economy.earn(100)
	var tower := _build_in_game(FREE_POINTS[0], "clone_heavy")
	_game.hud.get_card("clone_heavy").pressed.emit()  # Bauauswahl aufheben
	_game.set_selected_tower(null)
	await tree.physics_frame
	await tree.physics_frame
	var screen := _game.camera.unproject_position(tower.global_position + Vector3(0.0, 1.2, 0.0))
	_game._handle_world_click(screen)
	check(_game.get_selected_tower() == tower, "Klick auf den Turm wählt ihn aus")
	check(tower.is_selected())
	check(tower.is_range_visible(), "Reichweitenanzeige erscheint bei Auswahl")
	var info := _game.hud.get_tower_info_text()
	check(info.contains("Klon-Schwerer"), "Name im Turm-Dock")
	check(info.contains("★ Basisausführung"), "Basisausführung im Turm-Dock")
	check(not info.contains("Stufe"), "keine Ausbaustufen mehr im Turm-Dock")
	check(info.contains("Schaden: 8"), "Schaden")
	check(info.contains("RW: 150"), "Reichweite in Originalpixeln wie auf der Baukarte")
	check(info.contains("Feuerrate: 1 / s"), "Feuerrate")
	check(info.contains("Tempo: 55% für 2 s"), "Verlangsamung")
	check(info.contains("×2 gegen Panzer"), "Bonus gegen Panzerung")
	check(info.contains("Verkauf: +66"), "Verkaufserlös 60 % von 110")
	check(not _game.hud.has_method("get_upgrade_button"), "kein Upgrade-Knopf mehr")
	var skill_button := _game.hud.get_skill_button()
	var sell_button := _game.hud.get_sell_button()
	check(not skill_button.disabled, "Skill-Tree-Knopf ist bei Auswahl aktiv")
	check_eq(skill_button.text, "SKILL TREE")
	check(not sell_button.disabled)
	check_eq(sell_button.text, "Verkaufen (+66)")


func test_skill_unlock_spends_points_and_updates_model_hud_and_ring() -> void:
	_start_game()
	_game.economy.earn(100)
	var tower := _build_in_game(FREE_POINTS[0], "clone_heavy")
	_game.set_selected_tower(tower)
	check(not _game.hud.has_method("get_upgrade_button"), "kein Upgrade-Knopf mehr")
	var skill_button := _game.hud.get_skill_button()
	check(not skill_button.disabled, "Skill-Tree-Knopf ist aktiv")
	check_eq(skill_button.text, "SKILL TREE")
	# 7 Skillpunkte (Stufe 8) für den Pfad bis Ionenwerfer (Capstone, Stufe 4).
	tower.add_xp(1180.0)
	_game._refresh_tower_dock()
	check_eq(_game.hud.get_skill_button().text, "SKILL TREE · 7")
	check_eq(_game.economy.resources, 190, "Skills kosten keine Credits")
	check(_game.open_skill_tree(tower), "Skill Tree öffnet sich")
	var panel := _game.get_skill_tree_panel()
	for sid in ["ct212_b1", "ct212_b2", "ct212_b3", "ct212_b6"]:
		panel.unlock_requested.emit(sid)
	_game.close_skill_tree()
	check(tower.get_progress().has_skill("ct212_b6"), "Ionenwerfer freigeschaltet")
	check_eq(tower.visual_tier(), 2)
	check_eq(tower.get_visual().level, 2, "Capstone hebt die Ausführung auf 2")
	check_almost_eq(tower.damage, 8.0 * 1.06, 0.001, "Resonanzspule: Schaden +6 %")
	check_almost_eq(float(tower.stats["ion_bonus"]), 2.8, 0.001, "Ionenwerfer-Pfad: Ionenbonus ×1,4 (Obergrenze)")
	check_almost_eq(tower.get_range_ring_radius(), tower.attack_range, 0.001, "Reichweitenring bleibt synchron")
	var info := _game.hud.get_tower_info_text()
	check(info.contains("★ Basisausführung"), "Ausbaustufen gibt es nur im Skill Tree")
	check(info.contains("×2.8 gegen Panzer"), "Ionenbonus erscheint im Dock")
	check(info.contains("Schaden: 8.5"), "tatsächlicher Schaden 8,48 wird gerundet angezeigt")
	check(info.contains("Verkauf: +66"), "Verkauf bleibt 60 % der Baukosten")
	check_eq(_game.hud.get_skill_button().text, "SKILL TREE", "alle Punkte verbraucht")
	_game._on_sell_pressed()
	check_eq(_game.towers_root.get_child_count(), 0)
	check_eq(_game.economy.resources, 190 + 66, "Verkauf erstattet 60 % der Baukosten")


func test_sell_button_refunds_sixty_percent_and_frees_the_spot() -> void:
	_start_game()
	_game.economy.earn(50)
	var tower := _build_in_game(FREE_POINTS[0], "clone_trooper")  # 60
	_game.set_selected_tower(tower)
	check_eq(tower.spent, 60, "Bauen kostet 60 Credits")
	check_eq(_game.economy.resources, 250 - 60)
	check(not _game.can_place_at(FREE_POINTS[0]), "unter dem Turm ist kein Platz frei")
	var sell_button := _game.hud.get_sell_button()
	check_eq(sell_button.text, "Verkaufen (+36)")
	sell_button.pressed.emit()
	check_eq(_game.economy.resources, 190 + 36, "60 % von 60 Credits zurück")
	check_eq(_game.hud.get_toast_text(), "Turm verkauft: +36 Credits")
	check(_game.can_place_at(FREE_POINTS[0]), "Platz ist nach dem Verkauf wieder frei")
	check_null(_game.get_selected_tower())
	check_eq(_game.hud.get_towers_value(), "0")
	check_eq(_game.hud.get_tower_info_text(), HUD.TOWER_IDLE_TEXT)
	check(not _game.hud._tower_buttons_box.visible, "im Leerzustand keine Turmknöpfe")
	check(_game.hud.get_sell_button().disabled)
	await tree.process_frame
	check_eq(_game.towers_root.get_child_count(), 0, "Turm wurde entfernt")
	var again := _build_in_game(FREE_POINTS[0], "ahsoka")
	check_eq(again.get_type(), "ahsoka", "freier Platz lässt sich neu bebauen")


func test_build_selection_clears_tower_selection_and_escape_deselects() -> void:
	_start_game()
	_game.economy.earn(200)
	var tower := _build_in_game(FREE_POINTS[0], "clone_trooper")
	_game.set_selected_tower(tower)
	check(tower.is_selected())
	_game.hud.get_card("clone_heavy").pressed.emit()
	check_eq(_game.get_build_type(), "clone_heavy")
	check_null(_game.get_selected_tower(), "Bauauswahl hebt die Turmauswahl auf")
	check(not tower.is_selected())
	check_eq(_game.hud.get_tower_info_text(), HUD.TOWER_IDLE_TEXT)
	_game.hud.get_card("clone_heavy").pressed.emit()
	check_eq(_game.get_build_type(), "")
	_game.set_selected_tower(tower)
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	_game._unhandled_input(esc)
	check_null(_game.get_selected_tower(), "Esc hebt die Turmauswahl auf")
	check(not tower.is_selected())


func test_new_game_resets_selection_and_tower_dock() -> void:
	_start_game()
	_game.economy.earn(100)
	var tower := _build_in_game(FREE_POINTS[0], "clone_heavy")
	_game.set_selected_tower(tower)
	check(not _game.hud.get_skill_button().disabled, "Skill-Tree-Knopf ist bei Auswahl aktiv")
	_game.start_new_game()
	_game.main_menu.close_instant()
	check_null(_game.get_selected_tower())
	check_eq(_game.hud.get_tower_info_text(), HUD.TOWER_IDLE_TEXT)
	check(_game.hud.get_skill_button().disabled)
	check(_game.hud.get_sell_button().disabled)
	check_eq(_game.towers_root.get_child_count(), 0)
