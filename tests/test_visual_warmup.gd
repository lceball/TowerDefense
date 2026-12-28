extends TestCase
## Tests für den Turmmodell-Vorrat (TowerVisualPool) und das Pipeline-Warm-up (VisualWarmup):
## Vorlagen werden je Typ/Stufe nur einmal gebaut, jeder Turm bekommt eine schnelle Kopie mit
## eigenen animierten Materialien und Rigs, die Bauvorschau hält ihre Geister vor, und das
## Warm-up führt alle Aufträge aus und räumt danach auf.

const MAIN_SCENE := preload("res://scenes/main.tscn")
const TEST_SETTINGS_PATH := "user://test_visual_warmup_settings.cfg"

var _game: Game = null
var _pool: TowerVisualPool = null


func before_each() -> void:
	OS.set_environment("EB_SETTINGS_PATH", TEST_SETTINGS_PATH)
	_remove_test_settings()


func after_each() -> void:
	if _pool != null and is_instance_valid(_pool):
		if _pool.get_parent() != null:
			_pool.get_parent().remove_child(_pool)
		_pool.free()
		_pool = null
	if _game != null and is_instance_valid(_game):
		if _game.get_parent() != null:
			_game.get_parent().remove_child(_game)
		_game.free()
		_game = null
	Engine.time_scale = 1.0
	GameSettings.release_actions()
	OS.set_environment("EB_SETTINGS_PATH", "")
	_remove_test_settings()


func _remove_test_settings() -> void:
	if FileAccess.file_exists(TEST_SETTINGS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS_PATH))


func _spawn_game() -> void:
	_game = MAIN_SCENE.instantiate() as Game
	root.add_child(_game)


func _pick(panel: SettingsPanel, key: String, value: Variant) -> void:
	var select := panel.get_select(key)
	var values: Array = select.get_meta("values")
	var index := values.find(value)
	select.select(index)
	select.item_selected.emit(index)


## Führt einen angeforderten Warm-up-Lauf ohne Grafikkarte (headless) zu Ende.
func _run_warmup(warmup: VisualWarmup) -> void:
	warmup.force_headless_jobs = true
	warmup._process(0.2)  # Sammelpause überspringen
	var deadline := Time.get_ticks_msec() + 10000
	while not warmup.is_completed() and Time.get_ticks_msec() < deadline:
		await tree.process_frame


# --- Vorrat ---------------------------------------------------------------------

func test_pool_builds_each_template_once_and_reuses_released_clones() -> void:
	_pool = TowerVisualPool.new()
	root.add_child(_pool)
	check_eq(_pool.build_count, 0)
	_pool.prewarm()
	check_eq(_pool.build_count, 12, "vier Turmtypen in drei Ausführungen")
	check_eq(_pool.get_built_key_count(), 12)
	for type in GameData.tower_types():
		for lv in [1, 2, 3]:
			check(_pool.has_built(type, lv), "Vorlage für %s L%d fehlt" % [type, lv])
			check_not_null(_pool.ensure_built(type, lv))
	check_eq(_pool.build_count, 12, "zweites ensure_built baut nicht neu")

	var a := _pool.acquire("clone_trooper", 1)
	check_not_null(a)
	check_eq(_pool.build_count, 12, "Kopie baut kein neues Modell")
	check_eq(_pool.clone_count, 1)
	check_eq(_pool.reuse_count, 0)
	check_eq(a.name, "Visual")
	check_not_null(a.get_node_or_null("Head"))
	check(a != _pool.ensure_built("clone_trooper", 1), "Vorlage wird nie verliehen")
	var b := _pool.acquire("clone_trooper", 1)
	check(b != a, "jeder Turm bekommt eine eigene Kopie")
	check_eq(_pool.clone_count, 2)
	check_eq(_pool.get_available_count(), 0)

	_pool.release(a)
	check_eq(_pool.release_count, 1)
	check_eq(_pool.get_available_count("clone_trooper", 1), 1)
	var c := _pool.acquire("clone_trooper", 1)
	check(c == a, "zurückgegebene Kopie wird wiederverwendet")
	check_eq(_pool.reuse_count, 1)
	check_eq(_pool.clone_count, 2, "Wiederverwenden kostet keinen neuen Klon")

	var heavy2 := _pool.acquire("clone_heavy", 2)
	check_eq(_pool.clone_count, 3)
	check_eq(heavy2.tower_type, "clone_heavy")
	check_eq(heavy2.level, 2)
	_pool.release(b)
	_pool.release(c)
	_pool.release(heavy2)
	check_eq(_pool.get_available_count(), 3)

	# Ohne prewarm baut der Vorrat die Vorlage beim ersten Bedarf selbst.
	var lazy := TowerVisualPool.new()
	root.add_child(lazy)
	var lz := lazy.acquire("anakin", 3)
	check_eq(lazy.build_count, 1)
	check_eq(lazy.clone_count, 1)
	check(lazy.has_built("anakin", 3))
	lazy.release(lz)
	root.remove_child(lazy)
	lazy.free()


func test_pool_clones_share_static_assets_but_own_animated_materials_and_rigs() -> void:
	_pool = TowerVisualPool.new()
	root.add_child(_pool)
	_pool.prewarm()
	# Klon-Soldat: geteilte Meshes/statische Materialien, eigene Leucht-/Feuermaterialien.
	var trooper_t := _pool.ensure_built("clone_trooper", 1)
	var trooper := _pool.acquire("clone_trooper", 1)
	check_eq(trooper.get_node("BaseSolid").mesh, trooper_t.get_node("BaseSolid").mesh, "Mesh wird geteilt")
	check(trooper._base_mat == trooper_t._base_mat, "statisches Material wird geteilt")
	check(trooper._glow_mat != trooper_t._glow_mat, "Leuchtmaterial ist eigen")
	check(trooper._flash_mat != trooper_t._flash_mat, "Mündungsfeuer-Material ist eigen")
	check((trooper.get_node("BaseGlow") as MeshInstance3D).material_override == trooper._glow_mat)
	check((trooper_t.get_node("BaseGlow") as MeshInstance3D).mesh.surface_get_material(0) == trooper_t._glow_mat, "Vorlage behält ihr Leuchtmaterial")
	check_eq(trooper.get_barrels().size(), trooper_t.get_barrels().size())
	check_eq(trooper._flash_nodes.size(), trooper.get_barrels().size())
	for flash in trooper._flash_nodes:
		check_not_null(flash)
		check(flash.material_override == trooper._flash_mat)
	check_eq(trooper._clone_rigs.size(), trooper.get_barrels().size())
	check(trooper._clone_rigs.size() > 0)
	for i in trooper._clone_rigs.size():
		var rig := trooper._clone_rigs[i]
		check(rig.skeleton != null, "Rig hat ein eigenes Skelett")
		check(trooper.is_ancestor_of(rig.skeleton), "Skelett hängt an der Kopie")
		check(rig.skeleton != trooper_t._clone_rigs[i].skeleton)
		check(rig.bone_ids.has("pelvis") and rig.bone_ids.has("hand_r"))
	_no_template_animated_material_leaks(trooper, trooper_t)
	_pool.release(trooper)

	# Schwerer Klon: gleiches Prinzip mit schwerem Modell.
	var heavy_t := _pool.ensure_built("clone_heavy", 1)
	var heavy := _pool.acquire("clone_heavy", 1)
	check_eq(heavy._clone_rigs.size(), heavy.get_barrels().size())
	check(heavy._clone_rigs[0].skeleton != heavy_t._clone_rigs[0].skeleton)
	check(heavy._glow_mat != heavy_t._glow_mat)
	_no_template_animated_material_leaks(heavy, heavy_t)
	_pool.release(heavy)

	# Ahsoka: eigenes Rig mit Klingen-Knoten am Klon, eigene Klingenspuren-Meshes.
	var ahsoka_t := _pool.ensure_built("ahsoka", 1)
	var ahsoka := _pool.acquire("ahsoka", 1)
	check(ahsoka._ahsoka_rig != null)
	check(ahsoka._ahsoka_rig != ahsoka_t._ahsoka_rig)
	check(ahsoka._ahsoka_rig._head == ahsoka.get_node("Head"))
	check(ahsoka._ahsoka_rig._nodes["PelvisSolid"] == ahsoka.get_node("Head/PelvisSolid"))
	check(ahsoka._ahsoka_rig._barrels[0] == ahsoka.get_node("Head/Barrel0"))
	check_eq(ahsoka._ahsoka_rig._trail_nodes.size(), 2)
	for i in 2:
		var trail := ahsoka.get_node("SabreTrail%d" % i) as MeshInstance3D
		check(ahsoka._ahsoka_rig._trail_nodes[i] == trail)
		check(ahsoka._ahsoka_rig._trail_meshes[i] == trail.mesh)
		check(trail.mesh != (ahsoka_t.get_node("SabreTrail%d" % i) as MeshInstance3D).mesh, "Klingenspur hat eigenes Mesh")
	check(ahsoka._ahsoka_rig._clips == ahsoka_t._ahsoka_rig._clips, "Animationsclips werden geteilt")
	check(ahsoka._blade_core_mat != ahsoka_t._blade_core_mat, "Klingenkern-Material ist eigen")
	check(ahsoka._glow_mat != ahsoka_t._glow_mat)
	check_eq(ahsoka._ahsoka_rig._sparks.size(), 2)
	_no_template_animated_material_leaks(ahsoka, ahsoka_t)
	_pool.release(ahsoka)

	# Anakin: eigenes Rig mit Umhang-Knochen, eigenes Leuchtmaterial.
	var anakin_t := _pool.ensure_built("anakin", 1)
	var anakin := _pool.acquire("anakin", 1)
	check(anakin._anakin_rig != null)
	check(anakin._anakin_rig != anakin_t._anakin_rig)
	check(anakin._anakin_rig.skeleton != null)
	check(anakin._anakin_rig.skeleton != anakin_t._anakin_rig.skeleton)
	check(anakin.is_ancestor_of(anakin._anakin_rig.skeleton), "Skelett hängt an der Kopie")
	check(anakin._anakin_rig.bone_ids.has("cape_l") and anakin._anakin_rig.bone_ids.has("cape_r"), "Umhang-Knochen vorhanden")
	check(anakin._anakin_rig.bone_ids.has("hand_r"))
	check(anakin._glow_mat != anakin_t._glow_mat)
	_no_template_animated_material_leaks(anakin, anakin_t)
	_pool.release(anakin)


## Prüft, dass keine Kopie ein animiertes Material der Vorlage weiterbenutzt.
func _no_template_animated_material_leaks(clone: TowerVisual, template: TowerVisual) -> void:
	for node in clone.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		var mat := mi.material_override
		if mat == null:
			continue
		check(mat != template._glow_mat, "%s nutzt das Leuchtmaterial der Vorlage" % mi.name)
		check(mat != template._flash_mat, "%s nutzt das Feuermaterial der Vorlage" % mi.name)
		check(mat != template._blade_core_mat, "%s nutzt das Klingenkern-Material der Vorlage" % mi.name)
		check(mat != template._blade_halo_mat, "%s nutzt das Klingenschein-Material der Vorlage" % mi.name)


func test_clone_animation_behaves_like_fresh_model_and_stays_independent() -> void:
	_pool = TowerVisualPool.new()
	root.add_child(_pool)
	_pool.prewarm()
	var template := _pool.ensure_built("clone_trooper", 1)
	var clone := _pool.acquire("clone_trooper", 1)
	var fresh := TowerVisual.new()
	fresh.build("clone_trooper", 1)
	root.add_child(clone)
	root.add_child(fresh)

	check_eq(clone.get_barrels().size(), fresh.get_barrels().size())
	check_eq(clone.get_muzzles().size(), fresh.get_muzzles().size())
	check_eq(clone._flash_nodes.size(), fresh._flash_nodes.size())
	check_almost_eq(clone.get_model_height(), fresh.get_model_height(), 0.001)
	var muzzle_clone := clone.play_fire()
	var muzzle_fresh := fresh.play_fire()
	check_almost_eq(muzzle_clone.distance_to(muzzle_fresh), 0.0, 0.001, "Mündungsposition wie beim frischen Modell")
	check(clone.is_flash_visible(), "Kopie zeigt Mündungsfeuer")
	check(fresh.is_flash_visible())
	check(clone._flash_nodes[0].visible and clone._flash_nodes[0].material_override == clone._flash_mat)
	check(clone._flash_mat != fresh._flash_mat)
	clone.advance(0.04)
	fresh.advance(0.04)
	check_almost_eq(clone.get_glow_energy(), fresh.get_glow_energy(), 0.01, "Glühen wie beim frischen Modell")
	check_almost_eq(clone._barrels[0].rotation.z, fresh._barrels[0].rotation.z, 0.01, "Rückstoß wie beim frischen Modell")
	check_almost_eq(clone._head.position.z, fresh._head.position.z, 0.01)
	clone.advance(2.0)
	fresh.advance(2.0)
	check(not clone.is_flash_visible(), "Mündungsfeuer erlischt")
	check(not fresh.is_flash_visible())

	# Skill-Energie und Fähigkeitsanimation ändern nur die Kopie, nie die Vorlage.
	var template_glow_before: float = template._glow_mat.emission_energy_multiplier
	clone.set_skill_energy(0.8, Color(0.4, 0.8, 1.0))
	clone.play_ability("nova")
	clone.advance(0.05)
	check_almost_eq(clone.get_skill_energy(), 0.8, 0.0001)
	check_almost_eq(template.get_skill_energy(), 0.0, 0.0001, "Vorlage bleibt ohne Skill-Energie")
	check_almost_eq(template._glow_mat.emission_energy_multiplier, template_glow_before, 0.0001, "Vorlage leuchtet unverändert")
	check(not template.is_ability_animating())

	# Zurückgeben und erneut holen setzt den Animationszustand zurück.
	root.remove_child(clone)
	root.remove_child(fresh)
	fresh.free()
	_pool.release(clone)
	var reused := _pool.acquire("clone_trooper", 1)
	check(reused == clone)
	check_almost_eq(reused.get_skill_energy(), 0.0, 0.0001)
	check(not reused.is_ability_animating())
	check(not reused.is_flash_visible())
	_pool.release(reused)


func test_jedi_clones_play_attacks_without_errors() -> void:
	_pool = TowerVisualPool.new()
	root.add_child(_pool)
	_pool.prewarm()
	for type in ["ahsoka", "anakin"]:
		var clone := _pool.acquire(type, 2)
		root.add_child(clone)
		clone.set_attack_period(1.2)
		clone.advance(0.1)
		var tip := clone.play_fire(false)
		check(tip.is_finite(), "%s: Klingenspitze ist gültig" % type)
		clone.advance(0.05)
		var throw_tip := clone.play_fire(true)
		check(throw_tip.is_finite(), "%s: geworfene Klinge hat gültige Position" % type)
		clone.play_ability("nova")
		for i in 30:
			clone.advance(0.05)
		check(not clone.is_ability_animating(), "%s: Fähigkeitsanimation endet" % type)
		root.remove_child(clone)
		_pool.release(clone)


# --- Spiel: Vorschau, Platzieren, Warm-up ---------------------------------------

func test_game_prewarms_pool_and_preview_ghosts_avoid_rebuilds() -> void:
	_spawn_game()
	var pool := _game.get_tower_visual_pool()
	check_not_null(pool)
	check_eq(pool.build_count, 12, "alle Vorlagen stehen beim Laden der Szene bereit")
	var preview := _game.get_placement_preview()
	check_eq(preview.get_ghost_cache_size(), 0, "Geister entstehen erst mit prewarm()")
	preview.prewarm()
	check_eq(preview.get_ghost_cache_size(), 4, "ein Geist je Turmtyp")
	check_eq(pool.build_count, 12, "Vorschaumodelle sind nicht Teil des Turm-Vorrats")
	for type in GameData.tower_types():
		check(preview.has_ghost_model(type))
		preview.configure(type)
		check_eq(preview.get_ghost_cache_size(), 4, "Umschalten auf %s baut keinen Geist" % type)
		var ghost := preview.get_node_or_null("Ghost") as TowerVisual
		check_not_null(ghost)
		check_eq(ghost.tower_type, type)
		check(ghost.visible)
		check(preview.get_ghost_visual(type) == ghost)
		var outline_meshes := 0
		for node in ghost.find_children("*", "MeshInstance3D", true, false):
			var mi := node as MeshInstance3D
			if mi.name == "MuzzleFlash":
				check(not mi.visible, "Mündungsfeuer bleibt in der Vorschau aus")
				continue
			var mat := mi.material_override as ShaderMaterial
			check(mat != null, "Geistteil %s nutzt ein Umriss-Material" % mi.name)
			outline_meshes += 1
		check(outline_meshes > 0)
		for other in GameData.tower_types():
			if other != type:
				check(not preview.get_ghost_visual(other).visible, "nur der gewählte Geist ist sichtbar")
	check_eq(pool.build_count, 12, "Auswählen und Umschalten baut kein Modell neu")


func test_placing_and_selling_towers_uses_clones_not_new_builds() -> void:
	_spawn_game()
	_game.start_new_game()
	_game.main_menu.close_instant()
	_game.camera.snap_to_gameplay()
	var pool := _game.get_tower_visual_pool()
	_game.economy.earn(430)
	var types := ["clone_trooper", "clone_heavy", "ahsoka", "anakin"]
	var points: Array[Vector2] = [Vector2(-15.0, 2.0), Vector2(-12.0, 2.0), Vector2(-9.0, 2.0), Vector2(-4.0, 0.0)]
	check_eq(pool.build_count, 12)
	check_eq(pool.clone_count, 0)
	var visuals: Array[TowerVisual] = []
	for i in types.size():
		check(_game.place_tower_at(points[i], types[i]), "%s muss baubar sein" % types[i])
		var tower := _game.towers_root.get_child(_game.towers_root.get_child_count() - 1) as Tower
		var visual := tower.get_node_or_null("Visual") as TowerVisual
		check_not_null(visual)
		check_eq(visual.tower_type, types[i])
		visuals.append(visual)
		check_eq(pool.build_count, 12, "Platzieren von %s baut nichts neu" % types[i])
		check_eq(pool.clone_count, i + 1)
	check(visuals[0]._glow_mat != visuals[1]._glow_mat)
	check(visuals[2]._glow_mat != visuals[3]._glow_mat)

	# Gleicher Typ ein zweites Mal: neue Kopie, kein Neubau (vorher 49–81 ms Bauzeit).
	check(_game.place_tower_at(Vector2(-15.0, 4.0), "clone_trooper"))
	check_eq(pool.build_count, 12)
	check_eq(pool.clone_count, types.size() + 1)
	var second := _game.towers_root.get_child(_game.towers_root.get_child_count() - 1) as Tower
	var second_visual := second.get_node_or_null("Visual") as TowerVisual
	check(second_visual != null and second_visual != visuals[0])
	check(second_visual._glow_mat != visuals[0]._glow_mat)

	# Verkaufen gibt die Kopie in den Vorrat zurück; der nächste Bau nutzt sie wieder.
	var first := _game.towers_root.get_child(0) as Tower
	_game.set_selected_tower(first)
	_game._on_sell_pressed()
	await tree.process_frame
	check_eq(pool.release_count, 1, "verkaufter Turm gibt sein Modell zurück")
	check_eq(pool.get_available_count("clone_trooper", 1), 1)
	var clones_before := pool.clone_count
	check(_game.place_tower_at(points[0], "clone_trooper"), "verkaufte Fläche ist wieder bebaubar")
	check_eq(pool.reuse_count, 1, "Wiedereinbau nutzt die zurückgegebene Kopie")
	check_eq(pool.clone_count, clones_before, "Wiedereinbau erzeugt keinen neuen Klon")
	check_eq(pool.build_count, 12)
	var rebuilt := _game.towers_root.get_child(_game.towers_root.get_child_count() - 1) as Tower
	check(rebuilt.get_node_or_null("Visual") == visuals[0], "derselbe Modellknoten kehrt zurück")
	# Der zurückgeholte Klon bringt seine eigenen Rigs wieder mit.
	check_eq(visuals[0]._clone_rigs.size(), visuals[0].get_barrels().size())
	check(visuals[0].is_ancestor_of(visuals[0]._clone_rigs[0].skeleton))


func test_warmup_plan_runs_all_jobs_and_cleans_up() -> void:
	_spawn_game()
	var warmup := _game.get_visual_warmup()
	check_not_null(warmup)
	var pool := _game.get_tower_visual_pool()
	check_eq(pool.build_count, 12)
	warmup.force_headless_jobs = true
	var gen_before := warmup.get_generation()
	var runs_before := warmup.get_runs()
	warmup.request_warmup("test")
	check(not warmup.is_completed(), "angeforderter Lauf ist noch offen")
	check_eq(warmup.get_generation(), gen_before + 1)
	await _run_warmup(warmup)
	check(warmup.is_completed(), "Lauf endet in headless mit force_headless_jobs")
	check_eq(warmup.get_completed_generation(), warmup.get_generation())
	check_eq(warmup.get_last_reason(), "test")
	check_eq(warmup.get_runs(), runs_before + 1)
	check(warmup.get_planned_jobs() > 0)
	check_eq(warmup.get_completed_jobs(), warmup.get_planned_jobs())
	check_eq(warmup.get_pending_jobs(), 0)
	check_eq(pool.build_count, 12, "Warm-up nutzt die vorhandenen Vorlagen")
	var labels := warmup.get_job_labels()
	var expected := 1 + 2 * GameData.tower_types().size() + GameData.enemy_types().size() + 1
	check_eq(labels.size(), expected, "Ringe, je Typ Geist + 3 Ausführungen, alle Gegner + Kommandant")
	check(labels.has("rings"))
	for type in GameData.tower_types():
		check(labels.has("ghost_%s" % type), "Geist-Auftrag für %s fehlt" % type)
		check(labels.has("tower_%s" % type), "Turm-Auftrag für %s fehlt" % type)
	for type in GameData.enemy_types():
		check(labels.has("enemy_%s_0" % type), "Gegner-Auftrag für %s fehlt" % type)
	check(labels.has("enemy_stormtrooper_1"), "Kommandanten-Variante wird mit vorgeheizt")
	# Warm-up-Modelle liegen auf eigener Ebene; die Spielkamera blendet sie aus.
	check_eq(_game.camera.cull_mask & VisualWarmup.WARM_LAYER_BIT, 0)
	check_eq(_game.camera.cull_mask, 0xFFFFF & ~VisualWarmup.WARM_LAYER_BIT)
	var sub := warmup.get_warm_viewport()
	check_not_null(sub)
	check(not sub.own_world_3d, "Warm-up teilt die Welt der Hauptszene")
	check_eq(sub.render_target_update_mode, SubViewport.UPDATE_DISABLED, "nach dem Lauf rendert der Unter-Viewport nicht weiter")
	check_eq(warmup.get_warm_camera().cull_mask, VisualWarmup.WARM_LAYER_BIT)
	var stage := warmup.get_warm_stage()
	check(stage.position.y <= -1000.0, "Warm-up-Bühne liegt weit unter der Karte")
	check_eq(stage.get_child_count(), 1, "nur die Warm-up-Lampe bleibt auf der Bühne")


func test_graphics_change_requests_new_warmup() -> void:
	_spawn_game()
	var warmup := _game.get_visual_warmup()
	warmup.force_headless_jobs = true
	await _run_warmup(warmup)
	var gen0 := warmup.get_generation()
	var runs0 := warmup.get_runs()
	_game.open_settings()
	var panel := _game.settings_panel
	_pick(panel, "quality", "ultra")
	panel.press_apply()
	check_eq(warmup.get_generation(), gen0 + 1, "Grafikwechsel fordert neues Warm-up an")
	await _run_warmup(warmup)
	check(warmup.is_completed())
	check_eq(warmup.get_completed_generation(), gen0 + 1)
	check_eq(warmup.get_last_reason(), "graphics")
	check(warmup.get_runs() > runs0)
	check_eq(_game.get_viewport().msaa_3d, Viewport.MSAA_4X, "Ultra stellt MSAA 4x ein")
