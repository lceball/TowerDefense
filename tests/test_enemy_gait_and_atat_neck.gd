extends TestCase
## Tests der neu entwickelten Gegnerlaufanimationen (Compass-Gang mit flach aufgesetztem
## Standfuß, Knöchelausgleich, automatischem Bodenkontakt – geprüft an den echten
## Fuß-Mesh-Vertices) und der geschlossenen AT-AT-Halsverbindung (Geometrie + alle
## erlaubten Kopfdrehungen).

const EV := preload("res://scripts/entities/enemy_visual.gd")
const MODEL_ATAT := preload("res://scripts/entities/enemy_model_atat.gd")

## Beinketten je Typ: [Hüfte, Knie/Schienbein, Fuß].
const LEG_CHAINS := {
	"stormtrooper": [["LegL", "KneeL", "FootL"], ["LegR", "KneeR", "FootR"]],
	"atSt": [["LegL", "ShinL", "FootL"], ["LegR", "ShinR", "FootR"]],
	"atAt": [["LegFL", "ShinFL", "FootFL"], ["LegFR", "ShinFR", "FootFR"], ["LegBL", "ShinBL", "FootBL"], ["LegBR", "ShinBR", "FootBR"]],
}

var _nodes: Array[Node] = []


func after_each() -> void:
	for n in _nodes:
		if is_instance_valid(n):
			if n.get_parent() != null:
				n.get_parent().remove_child(n)
			n.free()
	_nodes.clear()


func _visual(type: String, variant: int = 0) -> EnemyVisual:
	var v := EV.new() as EnemyVisual
	root.add_child(v)
	v.build(type, variant)
	_nodes.append(v)
	return v


func _walk_speed(type: String) -> float:
	return GameData.px(float(GameData.enemy(type)["speed"]))


## Tiefster Punkt des Fuß-Meshes in Weltkoordinaten (Visual steht im Test bei y = 0).
func _foot_min_y(v: EnemyVisual, chain: Array) -> float:
	var node := v.get_part(str(chain[2]))
	var mi := node.get_node_or_null("Solid") as MeshInstance3D
	if mi == null:
		return INF
	var xf := mi.global_transform
	var verts: PackedVector3Array = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var lowest := INF
	for p in verts:
		lowest = minf(lowest, (xf * p).y)
	return lowest


## Fußneigung in der Welt (Hüftwinkel + Kniewinkel + Knöchelwinkel, alle um die X-Achse).
func _foot_pitch(v: EnemyVisual, chain: Array) -> float:
	return (v.get_part(str(chain[0])) as Node3D).rotation.x + (v.get_part(str(chain[1])) as Node3D).rotation.x + (v.get_part(str(chain[2])) as Node3D).rotation.x


# --- AT-AT-Halsverbindung ---------------------------------------------------------

func test_atat_neck_spans_body_socket_and_head_body() -> void:
	var spec := EnemyModels.get_spec("atAt")
	var head_pivot := Vector3.ZERO
	var body_pivot := Vector3.ZERO
	for def in spec["parts"]:
		if str(def["name"]) == "Head":
			head_pivot = def["pivot"]
		elif str(def["name"]) == "Body":
			body_pivot = def["pivot"]
	check(head_pivot.is_equal_approx(MODEL_ATAT.NECK_PIVOT_WORLD), "Kopfdrehpunkt liegt im Rumpfkragen")
	check(body_pivot.is_equal_approx(Vector3(0.0, 2.10, 0.10)), "Rumpf-Drehpunkt unverändert")
	# Der Hals reicht hinter den Drehpunkt bis tief in den Rumpfkragen (hinter den Kragenmund).
	var neck_rear_z := head_pivot.z + MODEL_ATAT.NECK_REAR_Z
	check(neck_rear_z > MODEL_ATAT.SOCKET_MOUTH_Z + 0.15, "Hals wurzelt im Rumpf (%.2f > %.2f)" % [neck_rear_z, MODEL_ATAT.SOCKET_MOUTH_Z])
	check(neck_rear_z > MODEL_ATAT.NECK_PIVOT_WORLD.z, "Hals reicht hinter den Drehpunkt")
	# Der Hals reicht vorwärts durch die Kopfwand hindurch in den Kopfkörper.
	var head_rear_world_z := head_pivot.z + MODEL_ATAT.HEAD_REAR_Z
	var neck_front_z := head_pivot.z + MODEL_ATAT.NECK_FRONT_Z
	check(neck_front_z < head_rear_world_z - 0.15, "Hals steckt tief im Kopfkörper (%.2f < %.2f)" % [neck_front_z, head_rear_world_z])
	# Der Kopfkragen umschließt den Hals am Hinterkopf.
	check(MODEL_ATAT.NECK_FRONT_Z < MODEL_ATAT.HEAD_REAR_Z, "Hals überlappt die Kopfwand")
	# Die dunkle Blende im Kragenmund ist mindestens so groß wie der Kragenring außen.
	check(MODEL_ATAT.SOCKET_MEMBRANE_HALF.x <= MODEL_ATAT.SOCKET_RING_HALF.x + 0.0001, "Blende verdeckt den Kragenmund")
	check(MODEL_ATAT.SOCKET_MEMBRANE_HALF.y <= MODEL_ATAT.SOCKET_RING_HALF.y + 0.0001)


func test_atat_neck_stays_closed_for_all_allowed_head_rotations() -> void:
	var membrane_center_y := 2.10 + 0.45 - MODEL_ATAT.NECK_PIVOT_WORLD.y
	var t_mouth := (MODEL_ATAT.NECK_REAR_Z - MODEL_ATAT.NECK_MOUTH_Z) / (MODEL_ATAT.NECK_REAR_Z - MODEL_ATAT.NECK_FRONT_Z)
	var neck_center_y := -0.17 * t_mouth
	var limit_p := MODEL_ATAT.NECK_PITCH_LIMIT
	var limit_y := MODEL_ATAT.NECK_YAW_LIMIT
	var limit_r := MODEL_ATAT.NECK_ROLL_LIMIT
	for pitch in [-limit_p, -limit_p * 0.5, 0.0, limit_p * 0.5, limit_p]:
		for yaw in [-limit_y, 0.0, limit_y]:
			for roll in [-limit_r, 0.0, limit_r]:
				var basis := Basis.from_euler(Vector3(pitch, yaw, roll))
				for cx in [-1.0, 1.0]:
					for cy in [-1.0, 1.0]:
						var corner := Vector3(cx * MODEL_ATAT.NECK_MOUTH_SECTION.x, neck_center_y + cy * MODEL_ATAT.NECK_MOUTH_SECTION.y, MODEL_ATAT.NECK_MOUTH_Z)
						var rotated := basis * corner
						var membrane_y := membrane_center_y - neck_center_y
						check(absf(rotated.x) <= MODEL_ATAT.SOCKET_MEMBRANE_HALF.x, "Hals bleibt seitlich in der Blende (p=%.2f y=%.2f r=%.2f: %.3f)" % [pitch, yaw, roll, rotated.x])
						check(absf(rotated.y - membrane_y) <= MODEL_ATAT.SOCKET_MEMBRANE_HALF.y, "Hals bleibt vertikal in der Blende (p=%.2f y=%.2f r=%.2f: %.3f)" % [pitch, yaw, roll, rotated.y - membrane_y])


func test_atat_head_rotation_in_every_animation_stays_within_neck_limits() -> void:
	var v := _visual("atAt")
	var head := v.get_part("Head")
	var limit_p := MODEL_ATAT.NECK_PITCH_LIMIT
	var limit_y := MODEL_ATAT.NECK_YAW_LIMIT
	var max_x := 0.0
	var max_y := 0.0
	var max_z := 0.0
	var scan_min := 9.0
	var scan_max := -9.0
	for i in 200:
		v.advance(1.0 / 60.0, 0.0, false)
		max_x = maxf(max_x, absf(head.rotation.x))
		max_y = maxf(max_y, absf(head.rotation.y))
		max_z = maxf(max_z, absf(head.rotation.z))
		scan_min = minf(scan_min, head.rotation.y)
		scan_max = maxf(scan_max, head.rotation.y)
	check(scan_max - scan_min > 0.03, "Kopf scannt in Idle")
	for i in 360:
		v.advance(1.0 / 60.0, _walk_speed("atAt"), true)
		max_x = maxf(max_x, absf(head.rotation.x))
		max_y = maxf(max_y, absf(head.rotation.y))
		max_z = maxf(max_z, absf(head.rotation.z))
	v.play_hit()
	for i in 20:
		v.advance(1.0 / 60.0, 0.0, false)
		max_x = maxf(max_x, absf(head.rotation.x))
		max_y = maxf(max_y, absf(head.rotation.y))
		max_z = maxf(max_z, absf(head.rotation.z))
	var duration := v.play_death()
	var frames := int(ceil(duration * 60.0)) + 2
	for i in frames:
		v.advance(1.0 / 60.0, 0.0, false)
		max_x = maxf(max_x, absf(head.rotation.x))
		max_y = maxf(max_y, absf(head.rotation.y))
		max_z = maxf(max_z, absf(head.rotation.z))
	check(max_x <= limit_p + 0.0005, "Neigung bleibt im Halsbereich (%.3f <= %.3f)" % [max_x, limit_p])
	check(max_z <= MODEL_ATAT.NECK_ROLL_LIMIT + 0.0005, "Kopfrollen bleibt im Halsbereich (%.3f <= %.3f)" % [max_z, MODEL_ATAT.NECK_ROLL_LIMIT])
	check(max_y <= limit_y + 0.0005, "Kopfdrehung bleibt im Halsbereich (%.3f <= %.3f)" % [max_y, limit_y])
	check(max_x > 0.04, "Kopf nickt sichtbar in den Animationen")


# --- Bodenkontakt aller Gegner -----------------------------------------------------

func test_all_enemy_feet_never_sink_and_stay_in_contact_while_walking() -> void:
	for type in ["stormtrooper", "atSt", "atAt"]:
		var v := _visual(type)
		var chains: Array = LEG_CHAINS[type]
		var speed := _walk_speed(type)
		# Idle: jeder Fuß steht exakt auf der Bodenebene.
		for i in 30:
			v.advance(1.0 / 60.0, 0.0, false)
		for chain in chains:
			check(absf(_foot_min_y(v, chain)) < 0.003, "%s: Fuß steht in Idle auf dem Boden (%.4f m)" % [type, _foot_min_y(v, chain)])
			check(absf(_foot_pitch(v, chain)) < 0.003, "%s: Fuß liegt in Idle flach" % type)
		# Über fünf volle Laufzyklen jeden Frame prüfen (echte Mesh-Vertices).
		var worst_penetration := 0.0
		var max_lowest := -INF
		var max_clearance := 0.0
		var on_ground_frames := 0
		var flat_frames := 0
		var total := 0
		for i in 420:
			v.advance(1.0 / 60.0, speed, true)
			var ys: Array[float] = []
			for chain in chains:
				ys.append(_foot_min_y(v, chain))
			var low: float = ys.min()
			var high: float = ys.max()
			worst_penetration = minf(worst_penetration, low)
			max_lowest = maxf(max_lowest, low)
			max_clearance = maxf(max_clearance, high - low)
			total += 1
			if low <= 0.008:
				on_ground_frames += 1
			# Standfuß flach? (tiefster Fuß mit Bodenkontakt und Neigung ≈ 0)
			for k in chains.size():
				if ys[k] <= low + 0.004 and absf(_foot_pitch(v, chains[k])) < 0.012:
					flat_frames += 1
					break
		check(worst_penetration >= -0.003, "%s: kein Fuß dringt in den Boden ein (tiefster Punkt %.4f m)" % [type, worst_penetration])
		check(max_lowest <= 0.02, "%s: beim Laufen steht immer ein Fuß auf dem Boden (max. %.4f m)" % [type, max_lowest])
		check_eq(on_ground_frames, total, "%s: Bodenkontakt in jedem Frame" % type)
		check(max_clearance > 0.06, "%s: Schwungfuß hebt deutlich ab (%.3f m)" % [type, max_clearance])
		check(flat_frames >= 120, "%s: Standfuß liegt über längere Phasen flach auf (%d von %d Frames)" % [type, flat_frames, total])
		# Anhalten: Füße kehren sauber und flach auf den Boden zurück.
		for i in 120:
			v.advance(1.0 / 60.0, 0.0, false)
		for chain in chains:
			check(absf(_foot_min_y(v, chain)) < 0.003, "%s: Fuß steht nach dem Anhalten wieder auf dem Boden" % type)
			check(absf(_foot_pitch(v, chain)) < 0.003, "%s: Fuß liegt nach dem Anhalten flach" % type)


# --- AT-AT-Gang --------------------------------------------------------------------

func test_atat_gait_is_coordinated_diagonal_trot_with_grounded_feet() -> void:
	var v := _visual("atAt")
	var speed := _walk_speed("atAt")
	var chains: Array = LEG_CHAINS["atAt"]
	var leg_fl := v.get_part("LegFL")
	var leg_fr := v.get_part("LegFR")
	var leg_bl := v.get_part("LegBL")
	var leg_br := v.get_part("LegBR")
	var shin_fl := v.get_part("ShinFL")
	var shin_br := v.get_part("ShinBR")
	var shin_fr := v.get_part("ShinFR")
	for i in 30:
		v.advance(1.0 / 60.0, speed, true)
	var min_fl := 9.0
	var max_fl := -9.0
	var min_shin := 9.0
	var max_shin := -9.0
	var max_roll := 0.0
	var min_root_y := 9.0
	var max_root_y := -9.0
	var min_head_pitch := 9.0
	var max_head_pitch := -9.0
	var body := v.get_part("Body")
	var head := v.get_part("Head")
	var max_pair_clearance := 0.0
	for i in 240:
		v.advance(1.0 / 60.0, speed, true)
		check(leg_fl.rotation.x == leg_br.rotation.x, "Diagonales Paar A (vorn links / hinten rechts) bewegt sich gemeinsam")
		check(leg_fr.rotation.x == leg_bl.rotation.x, "Diagonales Paar B (vorn rechts / hinten links) bewegt sich gemeinsam")
		check_almost_eq(leg_fl.rotation.x, -leg_fr.rotation.x, 0.0001, "Paar A und Paar B sind gegenphasig")
		check(shin_fl.rotation.x == shin_br.rotation.x, "Knie von Paar A heben gemeinsam ab")
		check(absf(v.get_root_node().position.x) < 0.0001 and absf(v.get_root_node().position.z) < 0.0001, "kein Root Motion in der Fläche")
		check(v.get_root_node().rotation.x == 0.0 and v.get_root_node().rotation.z == 0.0, "Wurzel bleibt aufrecht (nur Bodenhöhe wird gesetzt)")
		# Standfuß-Paar flach am Boden, anderes Paar angehoben oder ebenfalls am Boden.
		var ys: Array[float] = []
		for chain in chains:
			ys.append(_foot_min_y(v, chain))
		var pair_a: float = maxf(ys[0], ys[3])
		var pair_b: float = maxf(ys[1], ys[2])
		max_pair_clearance = maxf(max_pair_clearance, absf(pair_a - pair_b))
		for k in 4:
			if ys[k] <= ys.min() + 0.004:
				check(absf(_foot_pitch(v, chains[k])) <= 0.10, "Standfuß liegt flach (Neigung %.3f rad)" % _foot_pitch(v, chains[k]))
		min_fl = minf(min_fl, leg_fl.rotation.x)
		max_fl = maxf(max_fl, leg_fl.rotation.x)
		min_shin = minf(min_shin, shin_fl.rotation.x)
		max_shin = maxf(max_shin, shin_fl.rotation.x)
		max_roll = maxf(max_roll, absf(body.rotation.z))
		min_root_y = minf(min_root_y, v.get_root_node().position.y)
		max_root_y = maxf(max_root_y, v.get_root_node().position.y)
		min_head_pitch = minf(min_head_pitch, head.rotation.x)
		max_head_pitch = maxf(max_head_pitch, head.rotation.x)
	check(max_fl - min_fl > 0.25, "Beinschwung ausreichend groß (%.2f rad)" % (max_fl - min_fl))
	check(max_fl - min_fl < 0.45, "Beinschwung bleibt schwer und kontrolliert (%.2f rad)" % (max_fl - min_fl))
	check(max_shin - min_shin > 0.35, "Knie hebt das Schwungbein deutlich ab (%.2f rad)" % (max_shin - min_shin))
	check(min_shin < -0.35, "Schienbein beugt sich kräftig (%.2f rad)" % min_shin)
	check(max_pair_clearance > 0.04, "angehobenes Beinpaar löst sich sichtbar vom Boden (%.3f m)" % max_pair_clearance)
	check(max_roll > 0.03, "Rumpf verlagert Gewicht seitlich (%.3f rad)" % max_roll)
	check(max_root_y - min_root_y > 0.02, "Rumpf hebt und senkt sich mit dem Schritt (%.3f m)" % (max_root_y - min_root_y))
	check(max_head_pitch - min_head_pitch > 0.03, "Kopf nickt kontrolliert mit (%.3f rad)" % (max_head_pitch - min_head_pitch))
	check(shin_fr.rotation.x < -0.2 or shin_fl.rotation.x < -0.2, "mindestens ein Schwungbein ist angehoben")
	# Übergang in Idle: alles kehrt weich in die Ruhelage zurück.
	for i in 120:
		v.advance(1.0 / 60.0, 0.0, false)
	check_eq(v.get_animation_state(), "idle")
	check(absf(leg_fl.rotation.x) < 0.01, "Beine ruhen in Idle")
	check(absf(v.get_root_node().position.y) < 0.002, "Körper steht in Idle wieder auf voller Höhe")
	check(absf(shin_fl.rotation.x) < 0.001, "Knie gestreckt in Idle")
	for chain in chains:
		check(absf(_foot_min_y(v, chain)) < 0.003, "alle vier Füße stehen in Idle auf dem Boden")
		check(absf(_foot_pitch(v, chain)) < 0.003, "alle vier Füße liegen in Idle flach")


# --- AT-ST-Gang ----------------------------------------------------------------------

func test_atst_gait_is_mechanical_compass_walk_with_grounded_feet() -> void:
	var v := _visual("atSt")
	var speed := _walk_speed("atSt")
	var chains: Array = LEG_CHAINS["atSt"]
	var leg_l := v.get_part("LegL")
	var leg_r := v.get_part("LegR")
	var shin_l := v.get_part("ShinL")
	var shin_r := v.get_part("ShinR")
	var cockpit := v.get_part("Cockpit")
	var rest_y: float = (v._rest["Cockpit"] as Vector3).y
	for i in 30:
		v.advance(1.0 / 60.0, speed, true)
	var min_leg := 9.0
	var max_leg := -9.0
	var min_shin := 9.0
	var max_shin := -9.0
	var max_roll := 0.0
	var min_cockpit_y := 9.0
	var max_cockpit_y := -9.0
	var min_pitch := 9.0
	var max_pitch := -9.0
	var max_foot_pitch := 0.0
	var max_clearance := 0.0
	for i in 180:
		v.advance(1.0 / 60.0, speed, true)
		check_almost_eq(leg_l.rotation.x, -leg_r.rotation.x, 0.0001, "Beine schwingen exakt gegenphasig")
		check_almost_eq(v.get_root_node().position.y, 0.0, 6.0 * 0.06, "Wurzel bleibt in der Ruhehöhe; die Standfüße tragen den Körper")
		check(absf(v.get_root_node().position.x) < 0.0001 and absf(v.get_root_node().position.z) < 0.0001, "kein Root Motion in der Fläche")
		var ys: Array[float] = []
		for chain in chains:
			ys.append(_foot_min_y(v, chain))
		max_clearance = maxf(max_clearance, ys.max() - ys.min())
		for k in 2:
			var pitch := _foot_pitch(v, chains[k])
			max_foot_pitch = maxf(max_foot_pitch, absf(pitch))
			if ys[k] <= ys.min() + 0.004:
				check(absf(pitch) <= 0.11, "Standfuß bleibt nahezu flach (Neigung %.3f rad)" % pitch)
		min_leg = minf(min_leg, leg_l.rotation.x)
		max_leg = maxf(max_leg, leg_l.rotation.x)
		min_shin = minf(min_shin, shin_l.rotation.x)
		max_shin = maxf(max_shin, shin_l.rotation.x)
		max_roll = maxf(max_roll, absf(cockpit.rotation.z))
		min_cockpit_y = minf(min_cockpit_y, cockpit.position.y)
		max_cockpit_y = maxf(max_cockpit_y, cockpit.position.y)
		min_pitch = minf(min_pitch, cockpit.rotation.x)
		max_pitch = maxf(max_pitch, cockpit.rotation.x)
	check(max_leg - min_leg > 0.35, "Beinschwung kräftig (%.2f rad)" % (max_leg - min_leg))
	check(max_leg - min_leg < 0.65, "Beinschwung bleibt kontrolliert (%.2f rad)" % (max_leg - min_leg))
	check(max_shin - min_shin > 0.6, "Schienbein klappt das Schwungbein hoch (%.2f rad)" % (max_shin - min_shin))
	check(shin_r.rotation.x < -0.05, "auch das rechte Schienbein beugt sich")
	check(max_foot_pitch <= 0.11, "Fuß kippt nie stark (max. %.3f rad)" % max_foot_pitch)
	check(max_clearance > 0.06, "Schwungfuß hebt deutlich ab (%.3f m)" % max_clearance)
	check(max_roll > 0.05, "Cockpit rollt mit der Gewichtsverlagerung (%.3f rad)" % max_roll)
	check(max_cockpit_y - min_cockpit_y > 0.02, "Cockpit federt beim Schritt (%.3f m)" % (max_cockpit_y - min_cockpit_y))
	check(max_pitch - min_pitch > 0.03, "Cockpit nickt mechanisch mit (%.3f rad)" % (max_pitch - min_pitch))
	for i in 90:
		v.advance(1.0 / 60.0, 0.0, false)
	check(absf(leg_l.rotation.x) < 0.01, "Beine ruhen in Idle")
	check(absf(cockpit.position.y - rest_y) < 0.02, "Cockpit kehrt in die Ruhelage zurück")
	for chain in chains:
		check(absf(_foot_min_y(v, chain)) < 0.003, "Füße stehen in Idle auf dem Boden")
		check(absf(_foot_pitch(v, chain)) < 0.003, "Füße liegen in Idle flach")


# --- Sturmtruppler-Gang ---------------------------------------------------------------

func test_trooper_gait_rolls_heel_to_toe_with_flat_stance() -> void:
	var v := _visual("stormtrooper")
	var speed := _walk_speed("stormtrooper")
	var chains: Array = LEG_CHAINS["stormtrooper"]
	var leg_l := v.get_part("LegL")
	var leg_r := v.get_part("LegR")
	var knee_l := v.get_part("KneeL")
	var knee_r := v.get_part("KneeR")
	var torso := v.get_part("Torso") as Node3D
	var arm_r := v.get_part("ArmR") as Node3D
	for i in 60:
		v.advance(1.0 / 60.0, speed, true)
	var saw_left_lift := false
	var saw_right_lift := false
	var stance_leg_straight := true
	var swing_foot_level := true
	var flat_stance_frames := 0
	var max_abs_leg := 0.0
	var max_yaw := 0.0
	var min_yaw := 0.0
	var arm_r_max := 0.0
	var min_pitch := 9.0
	var max_pitch := -9.0
	var min_y := 9.0
	var max_y := -9.0
	for i in 180:
		v.advance(1.0 / 60.0, speed, true)
		check_almost_eq(leg_l.rotation.x, -leg_r.rotation.x, 0.0001, "Beine schwingen gegenphasig")
		check(absf(v.get_root_node().rotation.z) < 0.0001, "kein seitliches Kippen der Wurzel")
		var ys: Array[float] = [_foot_min_y(v, chains[0]), _foot_min_y(v, chains[1])]
		var pitch_l := _foot_pitch(v, chains[0])
		var pitch_r := _foot_pitch(v, chains[1])
		min_pitch = minf(min_pitch, minf(pitch_l, pitch_r))
		max_pitch = maxf(max_pitch, maxf(pitch_l, pitch_r))
		# Standbein: Knie gestreckt, solange der Fuß flach auf dem Boden steht.
		var low: float = ys.min()
		for k in 2:
			var pitch: float = pitch_l if k == 0 else pitch_r
			var knee: Node3D = knee_l if k == 0 else knee_r
			if ys[k] <= low + 0.004 and absf(pitch) < 0.02:
				flat_stance_frames += 1
				if knee.rotation.x < -0.02:
					stance_leg_straight = false
			# In der Schwungmitte (Knie tief gebeugt) steht der angehobene Fuß waagerecht.
			if ys[k] > 0.05 and knee.rotation.x < -0.75 and absf(pitch) > 0.06:
				swing_foot_level = false
		if knee_l.rotation.x < -0.8:
			saw_left_lift = true
			check(knee_r.rotation.x > -0.05, "Standbein bleibt beim Abheben des anderen Beins gestreckt")
		if knee_r.rotation.x < -0.8:
			saw_right_lift = true
			check(knee_l.rotation.x > -0.05, "Standbein bleibt beim Abheben des anderen Beins gestreckt")
		max_abs_leg = maxf(max_abs_leg, absf(leg_l.rotation.x))
		arm_r_max = maxf(arm_r_max, absf(arm_r.rotation.x))
		max_yaw = maxf(max_yaw, torso.rotation.y)
		min_yaw = minf(min_yaw, torso.rotation.y)
		min_y = minf(min_y, v.get_root_node().position.y)
		max_y = maxf(max_y, v.get_root_node().position.y)
	check(saw_left_lift and saw_right_lift, "beide Knie heben das Schwungbein ab")
	check(stance_leg_straight, "in der Standphase bleibt das Standbein ohne Kniebeuge")
	check(swing_foot_level, "der angehobene Schwungfuß bleibt waagerecht")
	check(flat_stance_frames >= 80, "Standfuß steht über längere Phasen flach auf (%d Frames)" % flat_stance_frames)
	check(max_pitch >= 0.12, "Ferse setzt mit angehobener Fußspitze auf (%.2f rad)" % max_pitch)
	check(min_pitch <= -0.28, "Abstoßen rollt über die Fußspitze (%.2f rad)" % min_pitch)
	check(max_abs_leg > 0.25 and max_abs_leg < 0.40, "Schrittwinkel natürlich (%.2f rad)" % max_abs_leg)
	check(max_yaw - min_yaw > 0.15, "Becken/Brustkorb dreht gegen (%.2f rad)" % (max_yaw - min_yaw))
	check(arm_r_max < 0.10, "Waffenarm bleibt ruhig am Blaster (%.3f rad)" % arm_r_max)
	check(max_y - min_y > 0.03, "Körper hebt und senkt sich mit dem Schritt (%.3f m)" % (max_y - min_y))


func test_gait_speed_adapts_to_actual_enemy_speed() -> void:
	for type in ["stormtrooper", "atSt", "atAt"]:
		var v := _visual(type)
		var speed := _walk_speed(type)
		for i in 10:
			v.advance(1.0 / 60.0, speed, true)
		var phase_slow_a := v.get_walk_phase()
		for i in 30:
			v.advance(1.0 / 60.0, speed * 0.5, true)
		var slow_step := (v.get_walk_phase() - phase_slow_a) / 0.5
		for i in 10:
			v.advance(1.0 / 60.0, speed, true)
		var phase_fast_a := v.get_walk_phase()
		for i in 30:
			v.advance(1.0 / 60.0, speed * 1.5, true)
		var fast_step := (v.get_walk_phase() - phase_fast_a) / 0.5
		check(fast_step > slow_step * 2.2, "%s: Schrittfrequenz folgt der Geschwindigkeit (%.2f vs %.2f)" % [type, fast_step, slow_step])


func test_blend_between_idle_and_walk_is_soft_per_type() -> void:
	var v := _visual("atAt")
	var leg := v.get_part("LegFL")
	var speed := _walk_speed("atAt")
	v.advance(0.1, speed, true)
	check(absf(leg.rotation.x) < 0.08, "schwerer Läufer startet weich (noch kein voller Schritt)")
	for i in 100:
		v.advance(1.0 / 60.0, speed, true)
	check(v._move_blend > 0.99, "nach ~1,7 s voller Lauf")
	v.advance(0.3, 0.0, false)
	check(v._move_blend > 0.1 and v._move_blend < 0.9, "Übergang zurück in Idle läuft weich")
	check_eq(v.get_animation_state(), "idle")
