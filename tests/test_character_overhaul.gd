extends TestCase
## Tests des Character-Overhauls: Skelett-Rig (CharacterRig), neue Klon-/Anakin-Modelle,
## Waffenbindung an die Hand, Klon-Anschlag und Rückstoß, Anakins Hieb-/Wurfkombinationen,
## Sturmtruppler-Helm/Kommandant/Schussanimation, Ahsoka-Referenz (Drehbewegung, Spuren)
## sowie Upgrade-Sichtbarkeit und Wiederverwendung.

const TOWER_SCENE := preload("res://scenes/towers/tower_basic.tscn")
const VISUAL_SCRIPT := preload("res://scripts/entities/tower_visual.gd")
const EV_SCRIPT := preload("res://scripts/entities/enemy_visual.gd")

var _nodes: Array[Node] = []


func after_each() -> void:
	for n in _nodes:
		if is_instance_valid(n):
			if n.get_parent() != null:
				n.get_parent().remove_child(n)
			n.free()
	_nodes.clear()


func _visual(type: String, lvl: int) -> TowerVisual:
	var v := VISUAL_SCRIPT.new() as TowerVisual
	root.add_child(v)
	v.build(type, lvl)
	_nodes.append(v)
	return v


func _head_triangles(visual: TowerVisual) -> int:
	var total := 0
	var stack: Array[Node] = [visual.get_head()]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D and (n as MeshInstance3D).mesh is ArrayMesh:
			var mesh := (n as MeshInstance3D).mesh as ArrayMesh
			for s in mesh.get_surface_count():
				var arrays := mesh.surface_get_arrays(s)
				var idx = arrays[Mesh.ARRAY_INDEX]
				if idx != null and (idx as PackedInt32Array).size() > 0:
					total += (idx as PackedInt32Array).size() / 3
				else:
					total += (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
		for c in n.get_children():
			stack.append(c)
	return total


func _head_vertices(visual: TowerVisual) -> int:
	var total := 0
	var stack: Array[Node] = [visual.get_head()]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D and (n as MeshInstance3D).mesh is ArrayMesh:
			var arrays := ((n as MeshInstance3D).mesh as ArrayMesh).surface_get_arrays(0)
			total += (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		for c in n.get_children():
			stack.append(c)
	return total


# --- Rig ---------------------------------------------------------------------------

func test_character_rig_builds_humanoid_skeleton_with_bind_poses() -> void:
	var rig := CharacterRig.new()
	root.add_child(rig)
	_nodes.append(rig)
	rig.setup([["cape_l", "chest", Vector3(-0.10, 0.26, 0.12)]])
	check_eq(rig.count, 21, "20 Standardknochen + ein Extra-Knochen")
	check_not_null(rig.skeleton)
	check_eq(rig.skeleton.get_bone_count(), 21)
	check_eq(rig.skeleton.get_bone_name(int(rig.bone_ids["head"])), "head")
	check_eq(rig.skeleton.get_bone_parent(int(rig.bone_ids["head"])), int(rig.bone_ids["neck"]))
	check_eq(rig.skeleton.get_bone_parent(int(rig.bone_ids["shin_l"])), int(rig.bone_ids["thigh_l"]))
	check_eq(rig.skeleton.get_bone_parent(int(rig.bone_ids["hand_r"])), int(rig.bone_ids["farm_r"]))
	check_eq(rig.skeleton.get_bone_parent(int(rig.bone_ids["cape_l"])), int(rig.bone_ids["chest"]), "Extra-Knochen hängt am Brustkorb")
	# Ruhelage: Kopf auf 1,63 m, Hände auf 0,89 m, Knie auf 0,48 m
	rig.reset_pose()
	check_almost_eq(rig.bone_position("head").y, 1.63, 0.001)
	check_almost_eq(rig.bone_position("hand_r").y, 0.89, 0.001)
	check_almost_eq(rig.bone_position("hand_l").x, -0.22, 0.001)
	check_almost_eq(rig.bone_position("shin_l").y, 0.48, 0.001)
	check_almost_eq(rig.bone_position("foot_r").y, 0.08, 0.001)
	# Skin: ein Bind je Knochen, Bind-Pose = inverse globale Ruhelage
	check_not_null(rig.skin)
	check_eq(rig.skin.get_bind_count(), 21)
	var head_idx: int = int(rig.bone_ids["head"])
	var expected := Transform3D(Basis.IDENTITY, Vector3(0.0, 1.63, 0.0)).affine_inverse()
	var bind_index := -1
	for b in rig.skin.get_bind_count():
		if rig.skin.get_bind_bone(b) == head_idx:
			bind_index = b
	check(bind_index >= 0, "Kopfknochen hat einen Skin-Bind")
	check(rig.skin.get_bind_pose(bind_index).is_equal_approx(expected), "Bind-Pose ist die inverse Ruhelage")


func test_character_rig_pose_moves_limbs_and_resets_exactly() -> void:
	var rig := CharacterRig.new()
	root.add_child(rig)
	_nodes.append(rig)
	rig.setup([])
	rig.reset_pose()
	var rest_hand := rig.bone_position("hand_r")
	# Oberarm 90° nach vorn: Unterarm und Hand folgen als starre Kette
	rig.set_bone("uarm_r", Vector3(PI * 0.5, 0.0, 0.0))
	rig.apply()
	var raised := rig.bone_position("hand_r")
	check(raised.z < rest_hand.z - 0.45, "Hand schwingt bei gebeugter Schulter nach vorn")
	check_almost_eq(raised.y, 1.45, 0.02, "ausgestreckter Arm bleibt auf Schulterhöhe")
	# Knie beugt negativ (Ferse nach hinten) und Becken-Offset hebt die Figur
	rig.reset_pose()
	rig.set_bone("shin_r", Vector3(-1.2, 0.0, 0.0))
	rig.offset_bone("pelvis", Vector3(0.0, 0.10, 0.0))
	rig.apply()
	check(rig.bone_position("foot_r").z > 0.2, "Fuß schwingt beim Beugen des Knies nach hinten")
	check_almost_eq(rig.bone_position("head").y, 1.73, 0.001, "Becken-Offset hebt die gesamte Kette")
	rig.reset_pose()
	check_almost_eq(rig.bone_position("hand_r").distance_to(rest_hand), 0.0, 0.0001, "reset_pose stellt die Ruhelage exakt her")
	check_almost_eq(rig.bone_position("head").y, 1.63, 0.0001)


# --- Klone -------------------------------------------------------------------------

func test_clones_use_skinned_rig_and_distinct_models() -> void:
	for type in ["clone_trooper", "clone_heavy"]:
		var v := _visual(type, 1)
		var rig := v.get_node_or_null("Head/Rig0")
		check_not_null(rig, "%s: Klon hängt am Skelett-Rig" % type)
		check(rig is CharacterRig, "%s: Rig ist ein CharacterRig" % type)
		var skel := rig.get_node_or_null("Skeleton") as Skeleton3D
		check_not_null(skel, "%s: Skeleton3D vorhanden" % type)
		check_eq(skel.get_bone_count(), 20, "%s: vollständiges Humanoid-Skelett" % type)
		for mesh_name in ["HeadSolid", "DetailSolid", "HeadGlow"]:
			var mi := v.get_node_or_null("Head/" + mesh_name) as MeshInstance3D
			check_not_null(mi, "%s: %s vorhanden" % [type, mesh_name])
			check(mi.skin != null, "%s: %s ist geskinnt" % [type, mesh_name])
			check(mi.skeleton != NodePath(""), "%s: %s verweist auf ein Skelett" % [type, mesh_name])
			var target := mi.get_node_or_null(mi.skeleton) as Skeleton3D
			check(target == skel, "%s: %s findet das Rig-Skelett" % [type, mesh_name])
		check(v.get_node_or_null("Head/SkinSolid") == null, "%s: Klon trägt Helm (kein Haut-Mesh)" % type)
	var trooper := _visual("clone_trooper", 1)
	var heavy := _visual("clone_heavy", 1)
	check(_head_vertices(trooper) != _head_vertices(heavy), "Klon-Soldat und Klon-Schwerer haben unterschiedliche Geometrie")
	check(_head_vertices(heavy) > 12000, "Klon-Schwerer ist deutlich detaillierter als ein Platzhalter")
	check(_head_vertices(trooper) > 6000, "Klon-Soldat hat detalldichte Rüstung")
	check(_head_triangles(trooper) <= 9000, "Klon-Soldat bleibt im Dreiecksbudget (%d)" % _head_triangles(trooper))
	check(_head_triangles(heavy) <= 13000, "Klon-Schwerer bleibt im Dreiecksbudget (%d)" % _head_triangles(heavy))


func test_clone_group_grows_with_level_and_rebuilds_cleanly() -> void:
	var v := _visual("clone_trooper", 1)
	check(v.get_node_or_null("Head/Rig0") != null)
	check(v.get_node_or_null("Head/Rig1") == null, "Stufe 1: ein Klon")
	check_eq(v.get_barrels().size(), 1)
	v.build("clone_trooper", 2)
	check(v.get_node_or_null("Head/Rig0") != null and v.get_node_or_null("Head/Rig1") != null, "Stufe 2: zwei Klone")
	check_eq(v.get_barrels().size(), 2, "zwei Blaster")
	v.build("clone_trooper", 3)
	check(v.get_node_or_null("Head/Rig2") != null, "Stufe 3: drei Klone")
	check_eq(v.get_barrels().size(), 3, "drei Blaster")
	check(v.get_node_or_null("Head/Rig0/Skeleton") != null)
	# Pool-Wiederverwendung: Wechsel auf den schweren Werfer entfernt alle alten Rigs/Blaster
	v.build("clone_heavy", 1)
	check(v.get_node_or_null("Head/Rig0") != null, "neues Rig für den schweren Werfer")
	check(v.get_node_or_null("Head/Rig1") == null, "alte Klon-Rigs werden entfernt")
	check_eq(v.get_barrels().size(), 1, "nur ein schwerer Blaster bleibt übrig")
	for i in v.get_muzzles().size():
		check_not_null(v.get_muzzles()[i].get_node_or_null("MuzzleFlash"), "Mündungsfeuer sitzt an der neuen Mündung")


func test_clone_rifles_sit_in_the_hands_and_aim_forward() -> void:
	for type in ["clone_trooper", "clone_heavy"]:
		var v := _visual(type, 1)
		var rig := v.get_node("Head/Rig0") as CharacterRig
		var hand: Transform3D = rig.bone_transform("hand_r")
		var barrel: Node3D = v.get_barrels()[0]
		check(barrel.position.distance_to(hand.origin) < 0.2, "%s: Blaster sitzt an der rechten Hand" % type)
		check(barrel.position.y > 1.1 and barrel.position.y < 1.6, "%s: Waffe liegt auf Brusthöhe" % type)
		# Waffe zeigt nach vorn (-Z), Mündung liegt vor dem Körper
		var muzzle: Marker3D = v.get_muzzles()[0]
		check(barrel.position.z - muzzle.position.z > 0.4, "%s: Lauf zeigt in Blickrichtung" % type)
		check(barrel.position.x > 0.02, "%s: Blaster wird rechts getragen" % type)
		# Zielhaltung: rechter Oberarm/Unterarm angehoben, linke Hand stützt vorn
		check(rig.get_bone_rot("farm_r").x > 1.2, "%s: rechter Ellbogen angewinkelt" % type)
		check(rig.get_bone_rot("uarm_l").x > 0.5, "%s: linker Arm stützt den Lauf" % type)


func test_clone_idle_scans_and_rifle_stays_steady_while_body_survives_recoil() -> void:
	var v := _visual("clone_trooper", 1)
	var rig := v.get_node("Head/Rig0") as CharacterRig
	var barrel: Node3D = v.get_barrels()[0]
	var rest_pos := barrel.position
	var head_a := rig.get_bone_rot("head").y
	var min_head := head_a
	var max_head := head_a
	for i in 90:
		v.advance(1.0 / 60.0)
		min_head = minf(min_head, rig.get_bone_rot("head").y)
		max_head = maxf(max_head, rig.get_bone_rot("head").y)
	check(max_head - min_head > 0.05, "Klon scannt in Bereitschaft mit dem Helm")
	check_almost_eq(barrel.position.distance_to(rest_pos), 0.0, 0.0001, "Blaster bleibt im Anschlag ruhig (kein Waffendrift)")
	# Zielerfassung: Kopf richtet sich aus, Haltung wird ruhiger
	v.set_engaged(true)
	for i in 36:
		v.advance(1.0 / 60.0)
	var steady_a := rig.get_bone_rot("head").y
	for i in 24:
		v.advance(1.0 / 60.0)
	check(absf(rig.get_bone_rot("head").y - steady_a) < 0.03, "bei Zielerfassung bleibt der Kopf ruhig")
	check_almost_eq(barrel.position.distance_to(rest_pos), 0.0, 0.0001, "Anschlag bleibt auch bei Zielerfassung unverändert")
	# Schuss: Rückstoß + Waffenhalter kehrt exakt in die Ruhelage zurück
	var rot_rest := barrel.rotation.x
	v.play_fire()
	v.advance(1.0 / 60.0)
	check(barrel.position.z - rest_pos.z > 0.02, "Gewehr fährt nach dem Schuss zurück")
	check(barrel.rotation.x > rot_rest + 0.01, "Lauf schlägt nach dem Schuss hoch")
	for i in 90:
		v.advance(1.0 / 60.0)
	check_almost_eq(barrel.position.distance_to(rest_pos), 0.0, 0.002, "Gewehr kehrt exakt in die Ruhelage zurück")
	check_almost_eq(barrel.rotation.x, rot_rest, 0.002)


# --- Anakin ------------------------------------------------------------------------

func test_anakin_uses_rig_with_cape_bones_and_distinct_upgrade_geometry() -> void:
	var v1 := _visual("anakin", 1)
	var rig := v1.get_node_or_null("Head/Rig") as CharacterRig
	check_not_null(rig, "Anakin hängt am CharacterRig")
	check_not_null(v1.get_node_or_null("Head/SkinSolid"), "Haut- und Haar-Mesh vorhanden")
	check(rig.bone_ids.has("cape_l"), "Umhang-Knochen sind im Rig angelegt")
	var v1_verts := _head_vertices(v1)
	var v2 := _visual("anakin", 2)
	var rig2 := v2.get_node("Head/Rig") as CharacterRig
	check(rig2.bone_ids.has("cape_l") and rig2.bone_ids.has("cape_r"), "Stufe 2: Umhang-Knochen")
	check_eq(rig2.count, 22, "20 Knochen + zwei Umhangbahnen")
	check(_head_vertices(v2) > v1_verts, "Stufe 2 ergänzt den Umhang sichtbar")
	var v3 := _visual("anakin", 3)
	check(_head_vertices(v3) > _head_vertices(v2), "Stufe 3 ergänzt Rüstung und Schließe sichtbar")
	# Umhang weht (Knochen rotieren in der Animation)
	var cape_a := rig2.get_bone_rot("cape_l").x
	for i in 20:
		v2.advance(1.0 / 30.0)
	check(absf(rig2.get_bone_rot("cape_l").x - cape_a) > 0.004, "Umhang bewegt sich mit der Animation")
	check(_head_triangles(v3) <= 14000, "Anakin bleibt im Dreiecksbudget (%d)" % _head_triangles(v3))


func test_anakin_attacks_run_as_distinct_combo_and_return_to_guard() -> void:
	var v := _visual("anakin", 3)
	var rig := v.get_node("Head/Rig") as CharacterRig
	var barrel: Node3D = v.get_barrels()[0]
	check(v.get_node_or_null("Head/Barrel0/Blade") != null)
	check(v.get_node_or_null("Head/Barrel0/Hilt") != null, "neuer detaillierter Lichtschwertgriff")
	# Ruhehaltung
	for i in 30:
		v.advance(1.0 / 60.0)
	var idle_arm := rig.get_bone_rot("uarm_r").x
	# Kampfhaltung (Ziel erfasst): Schwertarm geht hoch, Klinge folgt der Hand
	v.set_engaged(true)
	for i in 45:
		v.advance(1.0 / 60.0)
	var guard_arm := rig.get_bone_rot("uarm_r").x
	check(guard_arm > idle_arm + 0.2, "Kampfhaltung hebt den Schwertarm")
	check(barrel.transform.origin.distance_to(rig.bone_transform("hand_r").origin) < 0.25, "Lichtschwert sitzt in der rechten Hand")
	var tip_guard: Vector3 = v.get_muzzles()[0].position
	check(rig.get_bone_rot("farm_r").x > 1.0, "Ellbogen gebeugt in der Kampfhaltung")
	# Drei Hiebe im Wechsel: jeder startet mit einer anderen Ausholbewegung
	v.set_attack_period(0.8)
	var windups: Array[float] = []
	for hit in 3:
		var origin := v.play_fire(false)
		check(origin.y > 0.8, "Klingenspitze liegt auf Kampfhöhe")
		for k in 7:
			v.advance(1.0 / 60.0)
		windups.append(rig.get_bone_rot("uarm_r").x)
		for k in 70:
			v.advance(1.0 / 60.0)
		# Nach dem Hieb: zurück in der Kampfhaltung
		check(absf(rig.get_bone_rot("uarm_r").x - guard_arm) < 0.12, "Hieb %d endet in der Kampfhaltung" % (hit + 1))
	check(windups[0] < guard_arm - 0.5, "Hieb 1 holt über den Kopf aus (%.2f)" % windups[0])
	check(absf(windups[0] - windups[1]) > 0.25, "Hieb 2 nutzt einen anderen Ausholer (Rückhand)")
	check(absf(windups[1] - windups[2]) > 0.15, "Hieb 3 (Stich) unterscheidet sich erneut (%.2f / %.2f)" % [windups[1], windups[2]])
	# Wurf: Klinge verschwindet kurz, Arm stößt vor, Klinge kehrt zurück
	v.play_fire(true)
	v.advance(0.05)
	check(not barrel.visible, "geworfenes Lichtschwert ist ausgeblendet")
	for k in 30:
		v.advance(1.0 / 60.0)
	check(rig.get_bone_rot("uarm_r").x > guard_arm + 0.2, "Wurfarm stößt nach vorn (%.2f)" % rig.get_bone_rot("uarm_r").x)
	for k in 45:
		v.advance(1.0 / 60.0)
	check(barrel.visible, "Lichtschwert ist wieder in der Hand")
	check(barrel.transform.origin.distance_to(rig.bone_transform("hand_r").origin) < 0.25, "Lichtschwert bleibt an der Hand")
	# Ziel verloren: Rückkehr in die Ruhehaltung
	v.set_engaged(false)
	for i in 60:
		v.advance(1.0 / 60.0)
	check(absf(rig.get_bone_rot("uarm_r").x - idle_arm) < 0.12, "ohne Ziel kehrt Anakin in die Ruhehaltung zurück")
	check(tip_guard.length() > 0.5)


# --- Sturmtruppler --------------------------------------------------------------------

func test_stormtrooper_redesign_commander_variant_and_fire_animation() -> void:
	var normal := EV_SCRIPT.new() as EnemyVisual
	var commander := EV_SCRIPT.new() as EnemyVisual
	root.add_child(normal)
	root.add_child(commander)
	_nodes.append(normal)
	_nodes.append(commander)
	normal.build("stormtrooper", 0)
	commander.build("stormtrooper", 1)
	check(normal.has_model() and commander.has_model())
	var normal_tris := normal.get_triangle_count()
	var commander_tris := commander.get_triangle_count()
	check(normal_tris > 1200, "Sturmtruppler bleibt detailliert (%d Dreiecke)" % normal_tris)
	check(commander_tris > normal_tris, "Kommandant trägt zusätzliche Ausrüstung (%d > %d)" % [commander_tris, normal_tris])
	var head: Node3D = normal.get_part("Head")
	normal.advance(0.1, 0.0, false)
	var scan_a := head.rotation.y
	normal.advance(1.6, 0.0, false)
	check(absf(head.rotation.y - scan_a) > 0.02, "Helm scannt in Idle")
	check_almost_eq((normal.get_part("LegL") as Node3D).rotation.x, 0.0, 0.001)
	# Schussanimation
	check(not normal.is_firing())
	normal.play_fire()
	check(normal.is_firing())
	var arm_before: float = (normal.get_part("ArmR") as Node3D).rotation.x
	normal.advance(0.02, 0.0, false)
	check(normal.get_root_node().position.z > 0.01, "Rückstoß drückt den Schützen nach hinten")
	check((normal.get_part("ArmR") as Node3D).rotation.x < arm_before - 0.02, "Waffenarm schlägt beim Schuss hoch")
	check((normal.get_part("Torso") as Node3D).rotation.x < -0.01, "Rumpf federt mit")
	normal.advance(0.30, 0.0, false)
	check(not normal.is_firing(), "Rückstoß klingt ab")
	check(absf(normal.get_root_node().position.z) < 0.003, "Schütze kehrt in die Ruhelage zurück")
	check_eq(normal.get_animation_state(), "idle")


func test_stormtrooper_walk_animates_torso_hip_and_returns_to_rest() -> void:
	var trooper := EV_SCRIPT.new() as EnemyVisual
	root.add_child(trooper)
	_nodes.append(trooper)
	trooper.build("stormtrooper", 0)
	var leg_l: Node3D = trooper.get_part("LegL")
	var leg_r: Node3D = trooper.get_part("LegR")
	var knee_l: Node3D = trooper.get_part("KneeL")
	var torso: Node3D = trooper.get_part("Torso")
	var min_yaw := 0.0
	var max_yaw := 0.0
	var min_knee := 0.0
	var min_bob := 0.0
	var max_bob := -1.0
	for i in 120:
		trooper.advance(1.0 / 60.0, trooper.get_model_height() * 0.9, true)
		min_yaw = minf(min_yaw, torso.rotation.y)
		max_yaw = maxf(max_yaw, torso.rotation.y)
		min_knee = minf(min_knee, knee_l.rotation.x)
		min_bob = minf(min_bob, trooper.get_root_node().position.y)
		max_bob = maxf(max_bob, trooper.get_root_node().position.y)
	check_eq(trooper.get_animation_state(), "move")
	check(max_yaw - min_yaw > 0.06, "Rumpf dreht beim Gehen gegen die Beine (%.2f rad)" % (max_yaw - min_yaw))
	check(min_knee < -0.5, "Knie beugt kräftig (%.2f rad)" % min_knee)
	check(max_bob - min_bob > 0.03, "Körper hebt und senkt sich beim Schritt (%.3f m)" % (max_bob - min_bob))
	check(absf(leg_l.rotation.x + leg_r.rotation.x) < 0.02, "Gegenbeine schwingen gegenphasig")
	# Zurück in Idle: alles ruht
	trooper.advance(1.6, 0.0, false)
	check_eq(trooper.get_animation_state(), "idle")
	check(absf(leg_l.rotation.x) < 0.01, "Beine ruhen in Idle")
	check(absf(torso.rotation.y) < 0.01, "Rumpf dreht in Idle nicht mehr")
	check_almost_eq(torso.rotation.x, 0.0, 0.001)


func test_stormtrooper_death_and_hit_still_work_with_new_animation() -> void:
	var trooper := EV_SCRIPT.new() as EnemyVisual
	root.add_child(trooper)
	_nodes.append(trooper)
	trooper.build("stormtrooper", 1)
	trooper.play_fire()
	trooper.advance(0.05, 0.0, false)
	trooper.play_hit()
	trooper.advance(0.03, 0.0, false)
	check(trooper.is_hit_reacting())
	check(trooper.get_root_node().position.z > 0.01, "Treffer drückt zurück")
	check(trooper.get_root_node().scale.x > 1.005 and trooper.get_root_node().scale.y < 0.998)
	trooper.advance(0.3, 0.0, false)
	check(not trooper.is_hit_reacting())
	check(not trooper.is_firing(), "Tod bricht laufenden Rückstoß ab")
	var duration := trooper.play_death()
	check(duration > 0.3)
	trooper.advance(duration * 0.45)
	check_eq(trooper.get_animation_state(), "death")
	check(trooper.get_root_node().rotation.x > 0.3, "fällt nach hinten")
	check((trooper.get_part("LegL") as Node3D).rotation.x > 0.05, "Beine knicken ein")
	trooper.advance(duration * 0.6)
	check(trooper.get_death_progress() >= 0.999, "Todesanimation läuft bis zum Ende")
	trooper.reset()
	check_eq(trooper.get_animation_state(), "idle")
	check_almost_eq(trooper.get_root_node().rotation.x, 0.0, 0.001, "Reset stellt das Modell für den Pool wieder her")


# --- Ahsoka (Referenz erhalten) -------------------------------------------------------

func test_ahsoka_keeps_spinning_right_sabre_and_trails_with_upgraded_model() -> void:
	var v := _visual("ahsoka", 2)
	check_eq(v.get_barrels().size(), 2, "zwei Lichtschwerter")
	check(v.get_node_or_null("Head/Barrel0/Hilt") != null and v.get_node_or_null("Head/Barrel1/Hilt") != null)
	check(v.get_node_or_null("SabreTrail0") != null and v.get_node_or_null("SabreTrail1") != null, "Lichtspuren vorhanden")
	check(v.get_node_or_null("Head/JediRig") != null or v.get_node("Head").get_child_count() > 6, "Ahsoka-Rig mit vielen Einzelteilen")
	for i in 40:
		v.advance(1.0 / 60.0)
	v.set_engaged(true)
	for i in 40:
		v.advance(1.0 / 60.0)
	var barrel: Node3D = v.get_barrels()[0]
	var tip: Marker3D = v.get_muzzles()[0]
	var head := v.get_head()
	var prev_dir := (head.global_transform.affine_inverse() * tip.global_position).normalized()
	var swept := 0.0
	var saw_trail := false
	v.play_fire(false)
	for i in 45:
		v.advance(1.0 / 60.0)
		var dir := (head.global_transform.affine_inverse() * tip.global_position).normalized()
		swept += prev_dir.angle_to(dir)
		prev_dir = dir
		var trail := v.get_node_or_null("SabreTrail0") as MeshInstance3D
		if trail != null and trail.visible:
			saw_trail = true
	check(swept > 1.8, "rechte Klinge fegt in weitem Bogen um den Körper (%.2f rad)" % swept)
	check(saw_trail, "Lichtspur erscheint während des Schlags")
	check(v.get_barrels()[0] == barrel, "Klingenhalter bleibt stabil")


func test_ahsoka_and_anakin_use_different_rig_and_animation_systems() -> void:
	var ahsoka := _visual("ahsoka", 1)
	var anakin := _visual("anakin", 1)
	check(ahsoka.get_node_or_null("Head/Rig") == null, "Ahsoka nutzt ihr eigenes Rig")
	check_not_null(anakin.get_node_or_null("Head/Rig"), "Anakin nutzt das CharacterRig")
	check(ahsoka.get_barrels()[0].get_node_or_null("Hilt") != null)
	check(ahsoka.get_barrels().size() == 2 and anakin.get_barrels().size() == 1)
	check(ahsoka.get_model_height() != anakin.get_model_height())
