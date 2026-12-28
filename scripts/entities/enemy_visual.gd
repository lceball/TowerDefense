class_name EnemyVisual
extends Node3D
const SurfaceLibrary := preload("res://scripts/world/surface_library.gd")
## Laufzeitdarstellung eines Gegners: baut das prozedurale Modell aus dem Cache von
## EnemyModels auf, hält eigene Materialien (Trefferblitz, Pulsieren), spielt die
## Animationen Idle, Bewegung, Trefferreaktion und Tod.
## Zustände: "idle", "move", "death"; Trefferreaktion überlagert Idle/Bewegung als "hit".

const HIT_DURATION := 0.24
const HIT_FLASH_DURATION := 0.14
## Dauer des Schuss-Rückstoßes (Schulter kickt nach hinten, sammelt sich wieder).
const FIRE_DURATION := 0.24
const DEATH_DURATIONS := {"stormtrooper": 0.65, "scout": 0.55, "shield_bearer": 0.82, "technician": 0.68, "atSt": 1.0, "atAt": 1.55}
## Boss-Zerstörung (Phase 4): längere, mehrstufige Kollapsanimation des AT-AT.
const BOSS_DEATH_DURATION := 2.2
const STRIDE_RATES := {"stormtrooper": 9.6, "scout": 13.2, "shield_bearer": 7.4, "technician": 8.8, "atSt": 7.6, "atAt": 3.4}
## Übergangsgeschwindigkeit zwischen Idle und Lauf (1/s): schwere Läufer blenden weicher.
const MOVE_BLEND_RATES := {"stormtrooper": 8.0, "scout": 10.5, "shield_bearer": 6.0, "technician": 8.0, "atSt": 5.5, "atAt": 2.8}
## Schweißbrenner-Spitze des Technikers (Modellkoordinaten) für den Reparaturstrahl.
const REPAIR_EMITTERS := {"technician": Vector3(0.05, 1.07, -0.66)}
## Farbschema der Statusringe (Kampfsystem-Overhaul).
const COLOR_SHIELD_ACTIVE := Color(0.36, 0.80, 1.0)
const COLOR_SHIELD_WEAK := Color(1.0, 0.68, 0.28)
const COLOR_SHIELD_OFF := Color(1.0, 0.34, 0.26)
const COLOR_MARK_ION := Color(0.35, 0.80, 1.0)
const COLOR_MARK_SABRE := Color(0.45, 1.0, 0.72)
const COLOR_REPAIR := Color(1.0, 0.62, 0.26)
## Maximale Kopfdrehung des AT-AT (der Hals bleibt in diesem Bereich geschlossen).
const ATAT_HEAD_PITCH_MAX := EnemyModelAtAt.NECK_PITCH_LIMIT
const ATAT_HEAD_YAW_MAX := EnemyModelAtAt.NECK_YAW_LIMIT
const ATAT_HEAD_ROLL_MAX := EnemyModelAtAt.NECK_ROLL_LIMIT

var enemy_type: String = ""
var variant: int = 0

var _spec: Dictionary = {}
var _root: Node3D = null
var _parts: Dictionary = {}
var _rest: Dictionary = {}
var _solid_mat: ShaderMaterial = null
var _glow_mat: StandardMaterial3D = null
## Leuchtteile liegen über 1.0, damit Bloom sie erfasst (Glow-Schwelle der Szene 1.42).
const GLOW_HDR_BOOST := 2.3
var _base_speed: float = 2.0
var _slow_ring: MeshInstance3D = null
var _slow_mat: StandardMaterial3D = null
var _slowed: bool = false

# --- Kampfsystem-Overhaul: Fraktion, Schild, Aura, Marken, Reparatur, Ausweichen, Boss ---
var faction_id: String = ""
var _dome: MeshInstance3D = null
var _dome_mat: StandardMaterial3D = null
var _aura_ring: MeshInstance3D = null
var _aura_mat: StandardMaterial3D = null
var _shield_ring: MeshInstance3D = null
var _shield_mat: StandardMaterial3D = null
var _mark_ring: MeshInstance3D = null
var _mark_mat: StandardMaterial3D = null
var _repair_beam: MeshInstance3D = null
var _repair_beam_wide: MeshInstance3D = null
var _repair_spark: MeshInstance3D = null
var _repair_mat: StandardMaterial3D = null
var _shield_state: String = ""
var _shield_ratio: float = 1.0
var _boss_phase: int = 0
var _boss_resist_active: bool = false
var _boss_resist_ratio: float = 1.0
var _ion_marked: bool = false
var _sabre_marked: bool = false
var _repair_active: bool = false
var _repair_target: Vector3 = Vector3.ZERO
var _dodge_blend: float = 0.0
var _dodge_target: float = 0.0
var _dodge_dir: float = 1.0

var _state: String = "idle"
var _time: float = 0.0
var _phase: float = 0.0
var _walk_phase: float = 0.0
var _move_blend: float = 0.0
var _speed_ratio: float = 1.0
var _hit_time: float = 0.0
var _fire_time: float = 0.0
var _flash_time: float = 0.0
var _glow_mult: float = 1.0
var _death_time: float = 0.0
var _death_duration: float = 0.0
var _death_finished: bool = false
var _death_side: float = 1.0

# Fußkontakt: je Beinkette Hüft-/Knie-Drehpunkt und untere Kontaktpunkte des Fußes.
# Parallel-Arrays statt Wörterbücher: _apply_ground_contact läuft pro Gegner und Tick.
var _foot_chains: Array = []
var _chain_leg: Array[Node3D] = []
var _chain_shin: Array[Node3D] = []
var _chain_foot: Array[Node3D] = []
var _chain_hip: PackedVector3Array = PackedVector3Array()
var _chain_knee: PackedVector3Array = PackedVector3Array()
var _chain_ankle: PackedVector3Array = PackedVector3Array()
var _chain_points: Array[PackedVector2Array] = []
var _rest_ground_y: float = 0.0
var _last_hit_energy: float = -1.0
var _last_hit_color: Color = Color(-1.0, -1.0, -1.0, -1.0)
## Schritt-/Bodenkontaktzähler: Jede halbe Gangperiode (Halbkreis π) ist ein Fußkontakt.
var _last_step_index: int = 0
var _pending_steps: int = 0
var _step_total: int = 0
# Schatten-LOD: Mesh-Instanzen mit Schattenwurf + aktueller Zustand.
var _shadow_meshes: Array[MeshInstance3D] = []
var _shadow_lod_far: bool = false


# --- Aufbau -------------------------------------------------------------------

## Baut das Modell für einen Gegnertyp + Fraktion neu auf (nutzt den gemeinsamen Mesh-Cache).
func build(type: String, variant_id: int = 0, faction: String = "") -> void:
	var safe_type := type if GameData.is_enemy_type(type) else "stormtrooper"
	var safe_variant := clampi(variant_id, 0, 1)
	var safe_faction := faction if not EnemyFactionData.get_faction(faction).is_empty() else EnemyFactionData.DEFAULT_FACTION_ID
	if enemy_type == safe_type and variant == safe_variant and faction_id == safe_faction and _root != null:
		return
	_clear()
	enemy_type = safe_type
	variant = safe_variant
	faction_id = safe_faction
	_spec = EnemyModels.get_spec(enemy_type, safe_variant, safe_faction)
	# Grundtempo einmal je Modellaufbau lesen (vorher je Frame in advance()).
	_base_speed = GameData.px(float(GameData.enemy(enemy_type)["speed"]))
	_create_materials()
	_root = Node3D.new()
	_root.name = "Root"
	add_child(_root)
	for def in _spec["parts"]:
		var part_def: Dictionary = def
		var parent: Node3D = _root
		var parent_name := str(part_def["parent"])
		if parent_name != "" and _parts.has(parent_name):
			parent = _parts[parent_name] as Node3D
		var node := Node3D.new()
		node.name = str(part_def["name"])
		node.position = part_def["pivot"]
		parent.add_child(node)
		_parts[node.name] = node
		_rest[node.name] = part_def["pivot"]
		_add_mesh(node, "Solid", part_def.get("solid"), _solid_mat, true)
		_add_mesh(node, "Glow", part_def.get("glow"), _glow_mat, false)
	_setup_foot_contacts()
	_create_slow_fx()
	_create_combat_fx()
	reset()


func _clear() -> void:
	_parts.clear()
	_rest.clear()
	_foot_chains.clear()
	_chain_leg.clear()
	_chain_shin.clear()
	_chain_foot.clear()
	_chain_hip.clear()
	_chain_knee.clear()
	_chain_ankle.clear()
	_chain_points.clear()
	_shadow_meshes.clear()
	_shadow_lod_far = false
	_root = null
	_slow_ring = null
	_slow_mat = null
	_dome = null
	_dome_mat = null
	_aura_ring = null
	_aura_mat = null
	_shield_ring = null
	_shield_mat = null
	_mark_ring = null
	_mark_mat = null
	_repair_beam = null
	_repair_beam_wide = null
	_repair_spark = null
	_repair_mat = null
	for child in get_children():
		remove_child(child)
		child.free()


func _create_materials() -> void:
	_last_hit_energy = -1.0
	_last_hit_color = Color(-1.0, -1.0, -1.0, -1.0)
	# Detail-Material je Gegnertyp: Sturmtruppler tragen feine Rüstungsnähte,
	# AT-ST/AT-AT schwere Paneele mit Schmutz, Frost und Schnee auf dem Dach.
	# Fraktionsprofil (EnemyFactionData): Material-Preset, Material-Overrides, Palette.
	var faction := EnemyFactionData.get_faction(faction_id)
	if faction.is_empty():
		faction = EnemyFactionData.default_faction()
	var preset_key := "walker_preset" if GameData.is_mechanical(enemy_type) else "material_preset"
	var preset := str(faction.get(preset_key, "trooper"))
	# Low-Poly-Figurenmaterial: klare Farbflächen, Facettentöne, harte Kanten statt Körnung.
	var figure_preset := preset
	if preset == "walker":
		figure_preset = "walker_lp"
	elif preset == "trooper":
		figure_preset = "trooper_lp"
	if not SurfaceLibrary.PRESETS.has(figure_preset):
		figure_preset = preset
	var seed_value := float(abs(hash(faction_id + ":" + enemy_type + ":" + str(variant))) % 11) * 0.37
	var mat_overrides: Dictionary = {"panel_seed": seed_value}
	var extra: Variant = faction.get("material_overrides", {})
	if extra is Dictionary:
		for key in (extra as Dictionary):
			mat_overrides[key] = (extra as Dictionary)[key]
	# Low-Poly-Rüstungen tragen nur Schneekappen: Fraktionswerte bleiben erhöht (Hoth),
	# werden aber gedeckelt, damit weißes Plastoid nicht unter Schnee verschwindet.
	if mat_overrides.has("snow_amount"):
		mat_overrides = mat_overrides.duplicate()
		var snow_cap := 0.62 if figure_preset == "walker_lp" else 0.48
		mat_overrides["snow_amount"] = minf(float(mat_overrides["snow_amount"]), snow_cap)
	_solid_mat = SurfaceLibrary.create(figure_preset, mat_overrides)
	_glow_mat = StandardMaterial3D.new()
	_glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow_mat.vertex_color_use_as_albedo = true
	_glow_mat.vertex_color_is_srgb = true
	_glow_mat.albedo_color = Color(1.0, 1.0, 1.0, 1.0)


func _add_mesh(parent: Node3D, node_name: String, mesh: Variant, material: Material, casts_shadow: bool) -> void:
	if mesh == null:
		return
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh as ArrayMesh
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if casts_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if casts_shadow:
		_shadow_meshes.append(mi)
	parent.add_child(mi)


## Zeigt einen pulsing Eisring am Boden, solange der Gegner verlangsamt ist.
func _create_slow_fx() -> void:
	_slow_mat = StandardMaterial3D.new()
	_slow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_slow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_slow_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_slow_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_slow_mat.disable_receive_shadows = true
	_slow_mat.albedo_color = Color(0.35, 0.78, 1.0, 0.0)
	_slow_ring = MeshInstance3D.new()
	_slow_ring.name = "SlowRing"
	_slow_ring.mesh = HothGeometry.build_ring_mesh(0.74, 1.0, 28)
	_slow_ring.material_override = _slow_mat
	_slow_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_slow_ring.visible = false
	add_child(_slow_ring)


func _make_fx_material(color: Color, additive: bool = true) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.disable_receive_shadows = true
	mat.albedo_color = color
	return mat


func _add_fx_ring(node_name: String, inner: float, outer: float, segments: int, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = HothGeometry.build_ring_mesh(inner, outer, segments)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	add_child(mi)
	return mi


## Erzeugt die Effekt-Meshes des Kampfsystem-Overhauls (Dome, Aura-/Schild-/Markenring,
## Reparaturstrahl). Alle sind leichte, additive Meshes ohne Lichtquellen und werden nur
## bei Bedarf sichtbar geschaltet; Materialien sind je Instanz einmalig angelegt.
func _create_combat_fx() -> void:
	_dome_mat = _make_fx_material(Color(0.36, 0.80, 1.0, 0.0), false)
	_dome = MeshInstance3D.new()
	_dome.name = "ShieldDome"
	_dome.mesh = HothGeometry.build_icosphere_mesh(1.0, 2)
	_dome.material_override = _dome_mat
	_dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dome.visible = false
	add_child(_dome)
	_aura_mat = _make_fx_material(Color(0.36, 0.80, 1.0, 0.0))
	_aura_ring = _add_fx_ring("AuraRing", 0.86, 1.0, 32, _aura_mat)
	_shield_mat = _make_fx_material(Color(0.36, 0.80, 1.0, 0.0))
	_shield_ring = _add_fx_ring("ShieldRing", 0.82, 1.0, 26, _shield_mat)
	_mark_mat = _make_fx_material(Color(0.35, 0.80, 1.0, 0.0))
	_mark_ring = _add_fx_ring("MarkRing", 0.78, 0.95, 22, _mark_mat)
	_repair_mat = _make_fx_material(Color(1.0, 0.62, 0.26, 0.55))
	var beam_mesh := BoxMesh.new()
	beam_mesh.size = Vector3.ONE
	_repair_beam_wide = MeshInstance3D.new()
	_repair_beam_wide.name = "RepairBeamWide"
	_repair_beam_wide.mesh = beam_mesh
	_repair_beam_wide.material_override = _make_fx_material(Color(1.0, 0.55, 0.20, 0.16))
	_repair_beam_wide.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_repair_beam_wide.visible = false
	add_child(_repair_beam_wide)
	_repair_beam = MeshInstance3D.new()
	_repair_beam.name = "RepairBeam"
	_repair_beam.mesh = beam_mesh
	_repair_beam.material_override = _repair_mat
	_repair_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_repair_beam.visible = false
	add_child(_repair_beam)
	_repair_spark = MeshInstance3D.new()
	_repair_spark.name = "RepairSpark"
	_repair_spark.mesh = HothGeometry.build_icosphere_mesh(0.5, 0)
	_repair_spark.material_override = _make_fx_material(Color(1.0, 0.86, 0.50, 0.85), false)
	_repair_spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_repair_spark.visible = false
	add_child(_repair_spark)


## Schaltet den sichtbaren Verlangsamungseffekt ein oder aus (vom Gegner gesteuert).
## Schatten-LOD: Weit entfernte Gegner werfen keinen Schatten mehr (spart Draw-Calls im
## Shadow-Pass, Modell und Animation bleiben unverändert). Der Aufruf ist idempotent.
func set_shadow_lod(far: bool) -> void:
	if far == _shadow_lod_far:
		return
	_shadow_lod_far = far
	var mode := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if far else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for mi in _shadow_meshes:
		mi.cast_shadow = mode


func set_slowed(active: bool) -> void:
	if _slowed == active:
		return
	_slowed = active
	_update_slow_ring()
	_update_materials()


func _update_slow_ring() -> void:
	if _slow_ring == null:
		return
	var show := _slowed and _state != "death"
	_slow_ring.visible = show
	if not show:
		return
	var radius := maxf(get_model_radius() * 1.55, 0.75)
	var pulse := 0.5 + 0.5 * sin(_time * 5.2 + _phase)
	var sc := radius * (0.94 + 0.10 * pulse)
	_slow_ring.scale = Vector3(sc, 1.0, sc)
	_slow_ring.position = Vector3(0.0, 0.07, 0.0)
	_slow_ring.rotation.y = _time * 1.6 + _phase
	_slow_mat.albedo_color = Color(0.38, 0.80, 1.0, 0.42 + 0.30 * pulse)


## Setzt Modell, Animation und Materialien in den Ausgangszustand (für Pool-Nutzung).
func reset() -> void:
	set_shadow_lod(false)
	_state = "idle"
	_time = 0.0
	_phase = float(variant) * 1.37 + float(enemy_type.length()) * 0.53
	_walk_phase = 0.0
	_last_step_index = 0
	_pending_steps = 0
	_step_total = 0
	_move_blend = 0.0
	_speed_ratio = 1.0
	_hit_time = 0.0
	_fire_time = 0.0
	_flash_time = 0.0
	_death_time = 0.0
	_death_duration = 0.0
	_death_finished = false
	_death_side = -1.0 if variant % 2 == 1 else 1.0
	_slowed = false
	_dodge_blend = 0.0
	_dodge_target = 0.0
	_dodge_dir = 1.0
	_repair_active = false
	_shield_state = ""
	_shield_ratio = 1.0
	_boss_phase = 0
	_boss_resist_active = false
	_boss_resist_ratio = 1.0
	_ion_marked = false
	_sabre_marked = false
	_hide_combat_fx()
	if _slow_ring != null:
		_slow_ring.visible = false
	if _root != null:
		_root.position = Vector3.ZERO
		_root.rotation = Vector3.ZERO
		_root.scale = Vector3.ONE
	for part_name in _parts:
		var node: Node3D = _parts[part_name]
		node.position = _rest[part_name]
		node.rotation = Vector3.ZERO
		node.scale = Vector3.ONE
	_update_materials()


# --- Animation ------------------------------------------------------------------

## Trefferreaktion auslösen (bleibt als kurze Überlagerung aktiv).
func play_hit() -> void:
	if _state == "death" or _root == null:
		return
	_hit_time = HIT_DURATION
	_flash_time = HIT_FLASH_DURATION


## Schussanimation für Sturmtruppler: kurzer Rückstoß in Schulter, Arm und Rumpf.
func play_fire() -> void:
	if _state == "death" or _root == null or enemy_type != "stormtrooper":
		return
	_fire_time = FIRE_DURATION


func is_firing() -> bool:
	return _fire_time > 0.0


## Startet die Todesanimation und liefert ihre Dauer in Sekunden.
func play_death() -> float:
	if _root == null:
		return 0.0
	if _state == "death":
		return _death_duration
	_state = "death"
	_death_time = 0.0
	_death_finished = false
	_hit_time = 0.0
	_fire_time = 0.0
	_flash_time = 0.0
	# Boss (AT-AT in Phase 1..3): mehrstufige Zerstörungsanimation (Phase 4).
	if enemy_type == "atAt" and _boss_phase >= 1:
		_death_duration = BOSS_DEATH_DURATION
	else:
		_death_duration = float(DEATH_DURATIONS.get(enemy_type, 0.65))
	_slowed = false
	_repair_active = false
	_dodge_target = 0.0
	_dodge_blend = 0.0
	if _slow_ring != null:
		_slow_ring.visible = false
	_hide_combat_fx()
	_apply_death_pose()
	_update_materials()
	return _death_duration


## Bewegt die Animation weiter. move_speed in m/s; moving = Gegner läuft gerade.
func advance(delta: float, move_speed: float = 0.0, moving: bool = false) -> void:
	if _root == null or delta <= 0.0:
		return
	_time += delta
	_hit_time = maxf(0.0, _hit_time - delta)
	_fire_time = maxf(0.0, _fire_time - delta)
	_flash_time = maxf(0.0, _flash_time - delta)
	if _state == "death":
		_death_time += delta
		_apply_death_pose()
		if _death_time >= _death_duration:
			_death_finished = true
		_update_materials()
		return
	if _slowed:
		_update_slow_ring()
	_dodge_blend = move_toward(_dodge_blend, _dodge_target, delta * 9.0)
	_update_shield_fx()
	_update_mark_fx()
	if _repair_active:
		_update_repair_fx()
	var is_moving := moving and move_speed > 0.001
	_state = "move" if is_moving else "idle"
	var blend_rate := float(MOVE_BLEND_RATES.get(enemy_type, 7.0))
	_move_blend = move_toward(_move_blend, 1.0 if is_moving else 0.0, delta * blend_rate)
	if is_moving:
		_speed_ratio = clampf(move_speed / maxf(_base_speed, 0.01), 0.35, 1.6)
		_walk_phase += delta * get_stride_rate() * _speed_ratio
		_track_steps()
	_apply_locomotion_pose()
	_update_materials()


## Zählt Fußkontakte anhand der Gangphase (jede halbe Periode setzt der nächste Fuß auf).
func _track_steps() -> void:
	var step_index := int(floor(_walk_phase / PI))
	if step_index != _last_step_index:
		var diff := step_index - _last_step_index
		if diff > 0:
			_pending_steps = mini(_pending_steps + diff, 3)
			_step_total += diff
		_last_step_index = step_index


## Liefert die seit dem letzten Aufruf fälligen Fußkontakte (maximal 3) und leert den Zähler.
func consume_steps() -> int:
	var n := _pending_steps
	_pending_steps = 0
	return n


## Gesamtzahl der seit reset() registrierten Fußkontakte (für Tests).
func get_step_count() -> int:
	return _step_total


func _apply_locomotion_pose() -> void:
	var blend := _move_blend
	var ph := _walk_phase
	var breath := sin(_time * 2.1 + _phase)
	_root.position = Vector3.ZERO
	_root.rotation = Vector3.ZERO
	_root.scale = Vector3.ONE
	match enemy_type:
		"atSt":
			_pose_at_st(blend, ph, breath)
		"atAt":
			_pose_at_at(blend, ph, breath)
			_apply_boss_pose()
		"scout":
			_pose_scout(blend, ph, breath)
		"shield_bearer":
			_pose_shield_bearer(blend, ph, breath)
		"technician":
			_pose_technician(blend, ph, breath)
		_:
			_pose_trooper(blend, ph, breath)
	_apply_dodge_pose()
	_apply_repair_pose()
	# Bodenkontakt zuletzt: der tiefste Fußpunkt liegt immer exakt auf dem Boden.
	# Im ruhenden Stand (Beine gestreckt, Wurzel unbewegt) ist der Kontakt exakt Null.
	if blend > 0.0 or _hit_time > 0.0 or _fire_time > 0.0 or _dodge_blend > 0.001 or _repair_active or _root.position.y != 0.0 or _root.rotation.x != 0.0:
		_apply_ground_contact()
		_apply_fire_pose()
		_apply_hit_pose()


## Laterale Ausweichbewegung des Spähers: nur die Darstellung wird seitlich ausgelenkt
## (Wurzel-X/Z, Rollen, Arme). Der PathFollow3D-Fortschritt und die Pfadposition des
## Gegners bleiben unverändert; die Bewegung läuft über _dodge_blend weich aus.
func _apply_dodge_pose() -> void:
	if _dodge_blend <= 0.001 or _root == null:
		return
	var k := _dodge_blend
	_root.position.x += _dodge_dir * GameData.SCOUT_DODGE_WEAVE_M * k
	_root.position.z += 0.04 * k
	_root.rotation.z += -_dodge_dir * 0.24 * k
	_root.rotation.y += _dodge_dir * 0.20 * k
	if _parts.has("ArmL"):
		(_parts["ArmL"] as Node3D).rotation.z -= _dodge_dir * 0.32 * k
	if _parts.has("ArmR"):
		(_parts["ArmR"] as Node3D).rotation.z -= _dodge_dir * 0.16 * k
	if _parts.has("Shield"):
		(_parts["Shield"] as Node3D).rotation.z -= _dodge_dir * 0.10 * k


## Reparaturhaltung des Technikers: Schweißarm zittert leicht vorgestreckt, Kopf nickt
## zur Reparaturstelle. Wird nur überlagert, solange er tatsächlich repariert.
func _apply_repair_pose() -> void:
	if not _repair_active or enemy_type != "technician" or _root == null:
		return
	var pulse := sin(_time * 14.0 + _phase)
	var arm_r: Node3D = _parts["ArmR"]
	var arm_l: Node3D = _parts["ArmL"]
	arm_r.rotation.x = -0.34 + 0.035 * pulse
	arm_r.rotation.z = 0.10 * sin(_time * 7.0)
	arm_l.rotation.x = -0.22
	(_parts["Head"] as Node3D).rotation.x += 0.06
	(_parts["Torso"] as Node3D).rotation.x -= 0.04


## Boss Phase 3 (kritischer Zustand): hängender Rumpf, schiefe Ganglage, leicht
## abgesenkter Kopf (bleibt in den Halsgrenzen) und ruckelnde Zuckungen.
func _apply_boss_pose() -> void:
	if _boss_phase < 3 or _root == null:
		return
	var body: Node3D = _parts["Body"]
	body.position += Vector3(0.0, -0.055, 0.0)
	body.rotation.z += 0.04 + 0.025 * sin(_walk_phase) * _move_blend
	body.rotation.x += 0.022
	var head: Node3D = _parts["Head"]
	head.rotation.x = clampf(head.rotation.x + 0.085, -ATAT_HEAD_PITCH_MAX, ATAT_HEAD_PITCH_MAX)
	head.rotation.z = clampf(head.rotation.z + 0.025, -ATAT_HEAD_ROLL_MAX, ATAT_HEAD_ROLL_MAX)
	_root.rotation.z += 0.010 * sin(_time * 17.0)


## Überlagerter Schuss-Rückstoß: Schulter und Waffe schlagen kurz nach hinten oben.
func _apply_fire_pose() -> void:
	if _fire_time <= 0.0 or enemy_type != "stormtrooper":
		return
	var k := clampf(_fire_time / FIRE_DURATION, 0.0, 1.0)
	var kick := k * k
	_root.position += Vector3(0.0, 0.0, 0.045 * kick)
	(_parts["ArmR"] as Node3D).rotation.x -= 0.11 * kick
	(_parts["ArmL"] as Node3D).rotation.x -= 0.065 * kick
	# Rumpf federt mit (vorher zusätzlich über die Wurzel: kippte die Füße in den Boden).
	(_parts["Torso"] as Node3D).rotation.x -= 0.10 * kick
	(_parts["Head"] as Node3D).rotation.x -= 0.04 * kick


# =====================================================================================
#  Laufanimationen – Compass-Gang mit bodengenauem Standfuß
#  Grundsatz: In der Standphase bleibt der Fuß flach auf dem Boden (Fußneigung =
#  Hüftwinkel + Kniewinkel), das Schwungbein hebt über die Kniebeuge ab. Nach jeder
#  Pose wird der Körper so verschoben, dass der tiefste Punkt irgendeines Fußes exakt
#  auf der Bodenebene (y = 0) liegt: kein Fuß dringt in den Boden ein, und beim Laufen
#  steht immer mindestens ein Fuß auf dem Boden.
# =====================================================================================

## Hüftamplitude (rad), 3. Harmonische (AT-AT, gegenphasig zu cos), Kniehub im Schwung,
## Fußneigung beim Aufsetzen und beim Abstoßen sowie Vorlauf des Abrollens über die Spitze.
const GAIT_HIP_AMP := {"stormtrooper": 0.30, "atSt": 0.205, "atAt": 0.175}
const GAIT_HIP_THIRD := {"stormtrooper": 0.0, "atSt": 0.0, "atAt": 0.035}
const GAIT_KNEE_LIFT := {"stormtrooper": 0.95, "atSt": 0.80, "atAt": 0.62}
const GAIT_HEEL_STRIKE := {"stormtrooper": 0.16, "atSt": 0.04, "atAt": 0.04}
const GAIT_TOE_OFF := {"stormtrooper": 0.36, "atSt": 0.10, "atAt": 0.09}
const GAIT_ROLL_LEAD := {"stormtrooper": 0.85, "atSt": 0.70, "atAt": 0.70}


func _setup_foot_contacts() -> void:
	# Kontaktpunkte (untere Hülle der Fuß-Meshes) je Beinkette in Fuß-Koordinaten.
	_foot_chains.clear()
	_chain_leg.clear()
	_chain_shin.clear()
	_chain_foot.clear()
	_chain_hip.clear()
	_chain_knee.clear()
	_chain_ankle.clear()
	_chain_points.clear()
	_rest_ground_y = 0.0
	var pairs: Array = [["LegL", "KneeL", "FootL"], ["LegR", "KneeR", "FootR"]]
	if enemy_type == "atSt":
		pairs = [["LegL", "ShinL", "FootL"], ["LegR", "ShinR", "FootR"]]
	elif enemy_type == "atAt":
		pairs = [["LegFL", "ShinFL", "FootFL"], ["LegFR", "ShinFR", "FootFR"], ["LegBL", "ShinBL", "FootBL"], ["LegBR", "ShinBR", "FootBR"]]
	var rest_min := INF
	for pair in pairs:
		var leg: Node3D = _parts.get(pair[0]) as Node3D
		var shin: Node3D = _parts.get(pair[1]) as Node3D
		var foot: Node3D = _parts.get(pair[2]) as Node3D
		if leg == null or shin == null or foot == null:
			continue
		var hull := _contact_points(foot)
		if hull.is_empty():
			continue
		var hip: Vector3 = leg.position
		var knee: Vector3 = shin.position
		var ankle: Vector3 = foot.position
		_chain_leg.append(leg)
		_chain_shin.append(shin)
		_chain_foot.append(foot)
		_chain_hip.append(hip)
		_chain_knee.append(knee)
		_chain_ankle.append(ankle)
		_chain_points.append(hull)
		for p in hull:
			rest_min = minf(rest_min, hip.y + knee.y + ankle.y + p.y)
	if is_finite(rest_min):
		_rest_ground_y = rest_min


## Untere Kontaktpunkte eines Schienbein-/Fuß-Meshes: tiefste Vertex-Schicht, reduziert
## auf ihre konvexe Hülle in der (z, y)-Ebene. Bei Drehung um die X-Achse liegt der
## tiefste Punkt des Fußes immer auf dieser Hülle.
func _contact_points(shin: Node3D) -> PackedVector2Array:
	var mi := shin.get_node_or_null("Solid") as MeshInstance3D
	if mi == null or mi.mesh == null or mi.mesh.get_surface_count() == 0:
		return PackedVector2Array()
	var verts: PackedVector3Array = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	if verts.is_empty():
		return PackedVector2Array()
	var min_y := INF
	for v in verts:
		min_y = minf(min_y, v.y)
	var band := min_y + 0.16
	var pts: Array[Vector2] = []
	for v in verts:
		if v.y <= band:
			var p := Vector2(v.z, v.y)
			if not pts.has(p):
				pts.append(p)
	return _convex_hull(pts)


func _convex_hull(points: Array[Vector2]) -> PackedVector2Array:
	if points.size() <= 2:
		return PackedVector2Array(points)
	var sorted: Array[Vector2] = points.duplicate()
	sorted.sort_custom(func(a: Vector2, b: Vector2) -> bool:
		if not is_equal_approx(a.x, b.x):
			return a.x < b.x
		return a.y < b.y)
	var lower: Array[Vector2] = []
	for p in sorted:
		while lower.size() >= 2 and _cross2(lower[lower.size() - 2], lower[lower.size() - 1], p) <= 0.0:
			lower.pop_back()
		lower.append(p)
	var upper: Array[Vector2] = []
	for i in range(sorted.size() - 1, -1, -1):
		var p2: Vector2 = sorted[i]
		while upper.size() >= 2 and _cross2(upper[upper.size() - 2], upper[upper.size() - 1], p2) <= 0.0:
			upper.pop_back()
		upper.append(p2)
	lower.pop_back()
	upper.pop_back()
	return PackedVector2Array(lower + upper)


func _cross2(o: Vector2, a: Vector2, b: Vector2) -> float:
	return (a.x - o.x) * (b.y - o.y) - (a.y - o.y) * (b.x - o.x)


## Setzt den Körper so, dass der tiefste Punkt aller Füße auf der Bodenebene liegt.
## Berücksichtigt Fuß-, Schienbein-, Hüft- und Wurzelneigung (X-Achse) sowie die
## Kettendrehpunkte (Knöchel, Knie, Hüfte).
func _apply_ground_contact() -> void:
	var chain_count := _chain_leg.size()
	if chain_count == 0:
		return
	var lowest := INF
	var rx := _root.rotation.x
	var srx := sin(rx)
	var crx := cos(rx)
	for i in chain_count:
		var a := _chain_leg[i].rotation.x
		var b := _chain_shin[i].rotation.x
		var c := _chain_foot[i].rotation.x
		var hip := _chain_hip[i]
		var knee := _chain_knee[i]
		var ankle := _chain_ankle[i]
		# Gelenkversatz bis zur Wurzel (Fußpunkt = 0): ergibt den konstanten Anteil.
		var sb := sin(b)
		var cb := cos(b)
		var sa := sin(a)
		var ca := cos(a)
		var y1 := ankle.y * cb - ankle.z * sb + knee.y
		var z1 := ankle.y * sb + ankle.z * cb + knee.z
		var y2 := y1 * ca - z1 * sa + hip.y
		var z2 := y1 * sa + z1 * ca + hip.z
		var offset_y := y2 * crx - z2 * srx
		# Alle vier Drehungen (Fuß, Schienbein, Hüfte, Wurzel) wirken als eine Drehung
		# um die Gesamtneigung auf den Fußpunkt: y3 = cos(theta)*p.y - sin(theta)*p.x + offset.
		var theta := rx + a + b + c
		var up := cos(theta)
		var vp := -sin(theta)
		var points := _chain_points[i]
		for j in points.size():
			var p := points[j]
			var y3 := up * p.y + vp * p.x + offset_y
			if y3 < lowest:
				lowest = y3
	if is_finite(lowest):
		_root.position.y = _rest_ground_y - lowest


## Beinphase p (0…2π): 0…π Standphase (Fuß flach), π…2π Schwungphase (Knie hebt ab).
func _gait_hip(phase: float) -> float:
	var amp := float(GAIT_HIP_AMP.get(enemy_type, 0.3))
	var third := float(GAIT_HIP_THIRD.get(enemy_type, 0.0))
	return amp * cos(phase) + third * cos(3.0 * phase)


func _gait_foot_pitch(phase: float) -> float:
	var q := fposmod(phase, TAU)
	var hs := float(GAIT_HEEL_STRIKE.get(enemy_type, 0.1))
	var toe := float(GAIT_TOE_OFF.get(enemy_type, 0.2))
	var lead := float(GAIT_ROLL_LEAD.get(enemy_type, 0.75))
	if q <= PI:
		# Standphase: Ferse/Zehen setzen leicht auf, dann flach, zum Abstoßen Ferse heben.
		if q < 0.45:
			return hs * (1.0 - smoothstep(0.0, 0.45, q))
		if q < PI - lead:
			return 0.0
		return -toe * smoothstep(PI - lead, PI, q)
	# Schwungphase: Fuß kommt vom Abstoßen, steht flach und landet mit leichter Zehenstellung.
	var u := (q - PI) / PI
	if u < 0.40:
		return lerpf(-toe, 0.0, smoothstep(0.0, 0.40, u))
	return hs * smoothstep(0.65, 1.0, u)


## Kniebeugung im Schwung (0 in der Standphase): 0 am Aufsetzen/Abheben, Maximum in
## der Schwungmitte. Der Knöchel gleicht die Beugung aus, damit der Fuß waagerecht bleibt.
func _gait_knee(phase: float) -> float:
	var q := fposmod(phase, TAU)
	if q <= PI:
		return 0.0
	var u := (q - PI) / PI
	return pow(sin(PI * u), 1.2) * float(GAIT_KNEE_LIFT.get(enemy_type, 0.8))


func _apply_gait_leg(leg_name: String, shin_name: String, foot_name: String, phase: float, blend: float) -> void:
	var hip := _gait_hip(phase)
	var bend := _gait_knee(phase)
	var pitch := _gait_foot_pitch(phase)
	(_parts[leg_name] as Node3D).rotation = Vector3(hip * blend, 0.0, 0.0)
	(_parts[shin_name] as Node3D).rotation = Vector3(-bend * blend, 0.0, 0.0)
	# Fußneigung = Hüftwinkel + Kniewinkel + Knöchelwinkel → der Fuß folgt exakt der
	# Profilkurve (Standphase flach, Abrollen über Ferse/Spitze, im Schwung waagerecht).
	(_parts[foot_name] as Node3D).rotation = Vector3((pitch - hip + bend) * blend, 0.0, 0.0)


## Sturmtruppler-Gang: Ferse setzt auf, dann steht der Fuß flach auf dem Boden, zum
## Abstoßen hebt sich die Ferse über die Fußspitze; das Schwungbein klappt über die
## Kniebeuge hoch. Becken/Brustkorb drehen gegen, der Waffenarm bleibt ruhig am E-11,
## der Helm gleicht aus. In Idle ruhen die Beine (rotation.x = 0); der Helm scannt.
func _pose_trooper(blend: float, ph: float, breath: float) -> void:
	var t := blend
	_apply_gait_leg("LegL", "KneeL", "FootL", ph, t)
	_apply_gait_leg("LegR", "KneeR", "FootR", ph + PI, t)
	_root.position = Vector3.ZERO
	_root.rotation = Vector3(-0.075 * t, 0.045 * sin(ph) * t, 0.0)
	var swing := sin(ph) * t
	# Arme: Hände bleiben am Blaster, die Schultern gleichen Rumpfdrehung und Schritt aus.
	var arm_l: Node3D = _parts["ArmL"]
	var arm_r: Node3D = _parts["ArmR"]
	arm_l.rotation = Vector3(-0.085 * swing - 0.02 * sin(2.0 * ph) * t + breath * 0.028 * (1.0 - t), 0.07 * swing, -0.03 * t)
	arm_r.rotation = Vector3(0.04 * swing + breath * 0.022 * (1.0 - t), 0.035 * swing, 0.015 * t)
	var torso: Node3D = _parts["Torso"]
	var torso_rest: Vector3 = _rest["Torso"]
	torso.position = torso_rest + Vector3(0.0, breath * 0.012 * (1.0 - 0.5 * t) - 0.006 * t, 0.0)
	torso.rotation = Vector3(-0.02 * t, -0.12 * swing, 0.03 * swing)
	# Kopf stabilisiert den Blick (gleicht Rumpfdrehung und Nicken aus) + Helm-Scan in Idle.
	var head: Node3D = _parts["Head"]
	head.rotation = Vector3(
		0.03 * breath * (1.0 - t) + 0.05 * t + 0.022 * sin(2.0 * ph) * t,
		0.18 * sin(_time * 0.65 + _phase) * (1.0 - 0.85 * t) + 0.085 * sin(ph) * t,
		-0.02 * sin(ph) * t)


## AT-ST-Gang: mechanischer Zweibein-Compass-Gang. Das Schwungbein klappt über das
## Schienbein hoch, der Standfuß steht flach auf dem Boden; das Cockpit federt leicht,
## rollt, gierte gegen und nickt mechanisch mit; in Idle scannt und wippt es.
func _pose_at_st(blend: float, ph: float, breath: float) -> void:
	var t := blend
	_apply_gait_leg("LegL", "ShinL", "FootL", ph, t)
	_apply_gait_leg("LegR", "ShinR", "FootR", ph + PI, t)
	var cockpit: Node3D = _parts["Cockpit"]
	var rest_c: Vector3 = _rest["Cockpit"]
	cockpit.position = rest_c + Vector3(
		0.018 * sin(ph) * t,
		breath * 0.014 * (1.0 - t) + 0.012 * sin(2.0 * ph + 0.4) * t,
		0.0)
	cockpit.rotation = Vector3(
		-0.030 * t + 0.038 * sin(2.0 * ph + 0.5) * t + 0.012 * breath * (1.0 - t),
		0.24 * sin(_time * 0.55 + _phase) * (1.0 - 0.75 * t) + 0.055 * sin(ph + 0.4) * t,
		0.070 * sin(ph) * t + 0.014 * sin(_time * 1.3 + _phase) * (1.0 - t))


## AT-AT-Gang: schwerer Vierschritt im Diagonaltrott. Paar A (vorn links / hinten rechts)
## und Paar B (vorn rechts / hinten links) setzen gegenphasig auf und ab; die Standfüße
## bleiben flach am Boden, der Rumpf wankt und nickt träge, der Kopf wird im Halsbereich
## begrenzt stabil gehalten.
func _pose_at_at(blend: float, ph: float, breath: float) -> void:
	var t := blend
	_apply_gait_leg("LegFL", "ShinFL", "FootFL", ph, t)
	_apply_gait_leg("LegBR", "ShinBR", "FootBR", ph, t)
	_apply_gait_leg("LegFR", "ShinFR", "FootFR", ph + PI, t)
	_apply_gait_leg("LegBL", "ShinBL", "FootBL", ph + PI, t)
	_root.position = Vector3.ZERO
	var body: Node3D = _parts["Body"]
	var body_rest: Vector3 = _rest["Body"]
	body.position = body_rest + Vector3(0.0, (0.014 * sin(2.0 * ph + 0.6) - 0.008) * t + breath * 0.014 * (1.0 - t), 0.0)
	var roll := 0.042 * sin(ph) * t + 0.008 * sin(_time * 0.8 + _phase) * (1.0 - t)
	body.rotation = Vector3(
		0.016 * sin(ph + 0.4) * t + 0.008 * sin(_time * 1.1 + _phase) * (1.0 - t),
		0.012 * sin(ph) * t,
		roll)
	var head: Node3D = _parts["Head"]
	var head_rest: Vector3 = _rest["Head"]
	head.position = head_rest + Vector3(0.0, 0.016 * sin(2.0 * ph + 1.1) * t + 0.012 * sin(_time * 1.1 + _phase + 0.7) * (1.0 - t), 0.0)
	var head_pitch := 0.045 * sin(ph + 1.0) * t + 0.03 * breath * (1.0 - t)
	var head_yaw := 0.13 * sin(_time * 0.42 + _phase) * (1.0 - 0.85 * t) + 0.05 * sin(ph) * t
	var head_roll := -0.5 * roll
	head.rotation = Vector3(
		clampf(head_pitch, -ATAT_HEAD_PITCH_MAX, ATAT_HEAD_PITCH_MAX),
		clampf(head_yaw, -ATAT_HEAD_YAW_MAX, ATAT_HEAD_YAW_MAX),
		clampf(head_roll, -ATAT_HEAD_ROLL_MAX, ATAT_HEAD_ROLL_MAX))


## Schneespäher-Gang: schneller, federnder Sprint mit starker Vorlage, weiten Schritten
## über die langen Schneeschuhe, pumpenden Armen (rechte Hand mit Spähblaster tief)
## und ruhigem Blick. In Idle federt er leicht in den Knien.
func _pose_scout(blend: float, ph: float, breath: float) -> void:
	var t := blend
	_apply_gait_leg("LegL", "KneeL", "FootL", ph, t)
	_apply_gait_leg("LegR", "KneeR", "FootR", ph + PI, t)
	_root.position = Vector3.ZERO
	_root.rotation = Vector3(-0.20 * t - 0.02 * breath * (1.0 - t), 0.06 * sin(ph) * t, 0.0)
	var swing := sin(ph) * t
	var arm_l: Node3D = _parts["ArmL"]
	var arm_r: Node3D = _parts["ArmR"]
	arm_l.rotation = Vector3(0.62 * swing - 0.12 * t + breath * 0.03 * (1.0 - t), 0.05 * swing, -0.07 * t)
	arm_r.rotation = Vector3(-0.20 * swing - 0.52 * t + breath * 0.025 * (1.0 - t), -0.05 * swing, 0.04 * t)
	var torso: Node3D = _parts["Torso"]
	var torso_rest: Vector3 = _rest["Torso"]
	torso.position = torso_rest + Vector3(0.0, breath * 0.012 * (1.0 - 0.5 * t) + 0.012 * sin(2.0 * ph) * t, 0.0)
	torso.rotation = Vector3(-0.05 * t, -0.20 * swing, 0.07 * swing)
	var head: Node3D = _parts["Head"]
	head.rotation = Vector3(0.16 * t + 0.022 * sin(2.0 * ph) * t + 0.03 * breath * (1.0 - t), 0.22 * sin(_time * 0.9 + _phase) * (1.0 - 0.8 * t) - 0.06 * sin(ph) * t, -0.03 * sin(ph) * t)


## Schildträger-Gang: schwerer, stampfender Schritt mit breitem Stand, Rumpf wankt
## seitlich, der Schild wird leicht vorgedrückt und schwingt mit. Bei Überlast
## (disabled) sackt der Schild nach unten/ hinten ab und zittert; bei Schwäche kippt er.
## Ruhehaltung des Schilds: schräg nach innen gedreht und leicht nach hinten geneigt,
## damit der Träger dahinter sichtbar bleibt.
const SHIELD_REST_YAW := -0.30
const SHIELD_REST_PITCH := 0.07
const SHIELD_REST_ROLL := -0.05


func _pose_shield_bearer(blend: float, ph: float, breath: float) -> void:
	var t := blend
	_apply_gait_leg("LegL", "KneeL", "FootL", ph, t)
	_apply_gait_leg("LegR", "KneeR", "FootR", ph + PI, t)
	_root.position = Vector3.ZERO
	_root.rotation = Vector3(-0.035 * t, 0.03 * sin(ph) * t, 0.03 * sin(ph) * t)
	var swing := sin(ph) * t
	var arm_l: Node3D = _parts["ArmL"]
	var arm_r: Node3D = _parts["ArmR"]
	arm_l.rotation = Vector3(-0.03 * swing + breath * 0.02 * (1.0 - t), 0.02 * swing, -0.05 * t)
	arm_r.rotation = Vector3(0.17 * swing + breath * 0.02 * (1.0 - t), 0.04 * swing, 0.06 * t)
	var torso: Node3D = _parts["Torso"]
	var torso_rest: Vector3 = _rest["Torso"]
	torso.position = torso_rest + Vector3(0.0, breath * 0.012 * (1.0 - 0.5 * t) - 0.010 * t, 0.0)
	torso.rotation = Vector3(-0.015 * t, -0.07 * swing, 0.03 * swing)
	var shield: Node3D = _parts.get("Shield") as Node3D
	if shield != null:
		var rest_s: Vector3 = _rest["Shield"]
		var sway := Vector3(0.0, 0.02 * breath * (1.0 - t) + 0.018 * sin(2.0 * ph + 0.6) * t, 0.0)
		var tilt_x := 0.022 * sin(ph + 0.5) * t + 0.02 * breath * (1.0 - t)
		var tilt_z := 0.0
		if _shield_state == "weakened":
			shield.position = rest_s + sway + Vector3(0.0, -0.055, 0.035)
			shield.rotation = Vector3(SHIELD_REST_PITCH + 0.06 + tilt_x, SHIELD_REST_YAW + 0.02 * swing, SHIELD_REST_ROLL - 0.02)
		elif _shield_state == "disabled":
			var jitter := sin(_time * 43.0 + _phase) * 0.012
			shield.position = rest_s + Vector3(0.025 + jitter, -0.17, 0.095)
			shield.rotation = Vector3(SHIELD_REST_PITCH + 0.16 + jitter * 2.0, SHIELD_REST_YAW - 0.03, SHIELD_REST_ROLL - 0.08)
		else:
			shield.position = rest_s + sway
			shield.rotation = Vector3(SHIELD_REST_PITCH + tilt_x, SHIELD_REST_YAW + 0.025 * swing, SHIELD_REST_ROLL + tilt_z)
	var head: Node3D = _parts["Head"]
	head.rotation = Vector3(0.02 * breath * (1.0 - t) + 0.03 * t + 0.015 * sin(2.0 * ph) * t, 0.12 * sin(_time * 0.5 + _phase) * (1.0 - 0.85 * t) + 0.04 * sin(ph) * t, -0.015 * sin(ph) * t)


## Feldtechniker-Gang: leicht vorgebeugter, zügiger Schritt mit langem Parkaschoß;
## linke Hand schwingt den Schraubenschlüssel, rechte Hand hält den Schweißbrenner
## tief und ruhig vor dem Körper. In Idle wiegt er den Kopf prüfend hin und her.
func _pose_technician(blend: float, ph: float, breath: float) -> void:
	var t := blend
	_apply_gait_leg("LegL", "KneeL", "FootL", ph, t)
	_apply_gait_leg("LegR", "KneeR", "FootR", ph + PI, t)
	_root.position = Vector3.ZERO
	_root.rotation = Vector3(-0.085 * t, 0.04 * sin(ph) * t, 0.0)
	var swing := sin(ph) * t
	var arm_l: Node3D = _parts["ArmL"]
	var arm_r: Node3D = _parts["ArmR"]
	arm_l.rotation = Vector3(-0.20 * swing - 0.06 * t + breath * 0.03 * (1.0 - t), 0.06 * swing, -0.04 * t)
	arm_r.rotation = Vector3(0.05 * swing - 0.18 * t + breath * 0.025 * (1.0 - t), 0.03 * swing, 0.03 * t)
	var torso: Node3D = _parts["Torso"]
	var torso_rest: Vector3 = _rest["Torso"]
	torso.position = torso_rest + Vector3(0.0, breath * 0.012 * (1.0 - 0.5 * t) - 0.008 * t, 0.0)
	torso.rotation = Vector3(-0.05 * t, -0.10 * swing, 0.03 * swing)
	var head: Node3D = _parts["Head"]
	head.rotation = Vector3(0.06 * t + 0.03 * breath * (1.0 - t) + 0.02 * sin(2.0 * ph) * t, 0.17 * sin(_time * 0.7 + _phase) * (1.0 - 0.85 * t) + 0.06 * sin(ph) * t, -0.015 * sin(ph) * t)


func _recoil_factor() -> float:
	match enemy_type:
		"atSt":
			return 0.55
		"atAt":
			return 0.30
		"scout":
			return 1.3
		"shield_bearer":
			return 0.6
		"technician":
			return 0.95
		_:
			return 1.0


func _apply_hit_pose() -> void:
	if _hit_time <= 0.0:
		return
	var k := clampf(_hit_time / HIT_DURATION, 0.0, 1.0)
	var kick := k * k * _recoil_factor()
	_root.position += Vector3(0.0, 0.0, 0.075 * kick)
	_root.rotation.x += 0.07 * kick
	_root.scale = Vector3(1.0 + 0.05 * kick, 1.0 - 0.055 * kick, 1.0 + 0.05 * kick)


func _apply_death_pose() -> void:
	if _root == null:
		return
	var t := clampf(_death_time / maxf(_death_duration, 0.001), 0.0, 1.0)
	_root.position = Vector3.ZERO
	_root.rotation = Vector3.ZERO
	_root.scale = Vector3.ONE
	# Füße für die Todespose gerade ausrichten (unabhängig von der letzten Laufpose).
	for foot_name in ["FootL", "FootR", "FootFL", "FootFR", "FootBL", "FootBR"]:
		if _parts.has(foot_name):
			(_parts[foot_name] as Node3D).rotation = Vector3.ZERO
	match enemy_type:
		"atSt":
			_death_at_st(t)
		"atAt":
			if _boss_phase >= 1:
				_death_at_at_boss(t)
			else:
				_death_at_at(t)
		"scout":
			_death_scout(t)
		"shield_bearer":
			_death_shield_bearer(t)
		"technician":
			_death_technician(t)
		_:
			_death_trooper(t)


func _death_trooper(t: float) -> void:
	var fall := smoothstep(0.08, 0.72, t)
	var bounce := sin(clampf((t - 0.66) / 0.34, 0.0, 1.0) * PI) * 0.06
	_root.rotation = Vector3(1.44 * fall + bounce, 0.35 * fall, 0.12 * fall * _death_side)
	_root.position = Vector3(0.0, 0.05 * fall, 0.10 * fall)
	(_parts["LegL"] as Node3D).rotation.x = 0.28 * fall
	(_parts["LegR"] as Node3D).rotation.x = -0.14 * fall
	(_parts["KneeL"] as Node3D).rotation.x = -0.62 * fall
	(_parts["KneeR"] as Node3D).rotation.x = -0.38 * fall
	(_parts["ArmL"] as Node3D).rotation.x = -0.95 * fall
	(_parts["ArmR"] as Node3D).rotation.x = -0.55 * fall
	(_parts["Head"] as Node3D).rotation.x = -0.35 * fall
	(_parts["Torso"] as Node3D).position = _rest["Torso"]


func _death_at_st(t: float) -> void:
	var fall := smoothstep(0.10, 0.74, t)
	var settle := sin(clampf((t - 0.70) / 0.30, 0.0, 1.0) * PI) * 0.05
	var jitter := sin(t * 46.0) * (1.0 - t) * 0.02
	var side := _death_side
	_root.rotation = Vector3(0.10 * fall + 0.03 * jitter, 0.0, side * 0.50 * fall + jitter + side * settle)
	_root.position = Vector3(0.0, -0.26 * fall, 0.0)
	for side_sign: float in [-1.0, 1.0]:
		var leg: Node3D = _parts["LegL" if side_sign < 0.0 else "LegR"]
		var shin: Node3D = _parts["ShinL" if side_sign < 0.0 else "ShinR"]
		leg.rotation = Vector3(0.26 * fall, 0.0, side_sign * 0.32 * fall)
		shin.rotation = Vector3(-0.58 * fall, 0.0, 0.0)
	var cockpit: Node3D = _parts["Cockpit"]
	var rest_c: Vector3 = _rest["Cockpit"]
	cockpit.position = rest_c + Vector3(0.0, -0.15 * fall, 0.0)
	cockpit.rotation = Vector3(0.24 * fall, 0.20 * sin(t * 2.2) * (1.0 - t), side * 0.18 * fall)


func _death_at_at(t: float) -> void:
	var fall := smoothstep(0.15, 0.84, t)
	var settle := sin(clampf((t - 0.80) / 0.20, 0.0, 1.0) * PI) * 0.035
	var groan := sin(t * 24.0) * (1.0 - t) * 0.014
	var side := _death_side
	_root.rotation = Vector3(0.05 * fall, 0.0, side * 0.29 * fall + groan + side * settle)
	_root.position = Vector3(0.0, -0.40 * fall, 0.0)
	for leg_id in ["FL", "FR", "BL", "BR"]:
		var id := str(leg_id)
		var side_sign := -1.0 if (id == "FL" or id == "BL") else 1.0
		var front := id.begins_with("F")
		(_parts["Leg" + id] as Node3D).rotation = Vector3((0.24 if front else -0.16) * fall, 0.0, side_sign * 0.26 * fall)
		(_parts["Shin" + id] as Node3D).rotation = Vector3(-(0.52 if front else 0.30) * fall, 0.0, 0.0)
	var body: Node3D = _parts["Body"]
	var body_rest: Vector3 = _rest["Body"]
	body.position = body_rest + Vector3(0.0, -0.12 * fall, 0.0)
	body.rotation = Vector3(0.09 * fall, 0.0, side * 0.06 * fall)
	var head: Node3D = _parts["Head"]
	var head_rest: Vector3 = _rest["Head"]
	head.position = head_rest + Vector3(0.0, -0.16 * fall, 0.0)
	# Kopfdrehung bleibt innerhalb der Halsgrenzen (NECK_PITCH_LIMIT/NECK_YAW_LIMIT),
	# damit der Kragen während der ganzen Todesanimation geschlossen bleibt.
	head.rotation = Vector3(ATAT_HEAD_PITCH_MAX * fall, clampf(side * -0.20 * fall, -ATAT_HEAD_YAW_MAX, ATAT_HEAD_YAW_MAX), 0.0)


## Boss-Zerstörung (Phase 4): erst heftiges Rütteln und Rauchstöße, dann schwerer
## Kollaps (Rumpf sinkt tiefer ein als im normalen Tod, Kopf erschlafft in den
## Halsgrenzen). Die Explosionen/Partikel kommen aus Game/CombatFX und boss_destroy.
func _death_at_at_boss(t: float) -> void:
	if t < 0.26:
		var k := t / 0.26
		_root.rotation = Vector3(0.03 * sin(t * 60.0), 0.0, _death_side * (0.03 + 0.02 * sin(t * 75.0)) * k)
		_root.position = Vector3(0.0, 0.02 * sin(t * 50.0) * k, 0.0)
		var shake := 0.045 * sin(t * 70.0) * k
		for leg_id in ["FL", "FR", "BL", "BR"]:
			var id := str(leg_id)
			var side_sign := -1.0 if (id == "FL" or id == "BL") else 1.0
			(_parts["Leg" + id] as Node3D).rotation = Vector3(0.0, 0.0, side_sign * shake)
			(_parts["Shin" + id] as Node3D).rotation = Vector3(-absf(shake) * 0.6, 0.0, 0.0)
		var body: Node3D = _parts["Body"]
		var body_rest: Vector3 = _rest["Body"]
		body.position = body_rest + Vector3(0.0, 0.03 * absf(sin(t * 55.0)) * k, 0.0)
		body.rotation = Vector3(0.022 * sin(t * 65.0) * k, 0.025 * sin(t * 55.0) * k, 0.035 * sin(t * 60.0) * k)
		var head: Node3D = _parts["Head"]
		head.position = _rest["Head"]
		head.rotation = Vector3(
			clampf(0.10 * sin(t * 58.0) * k, -ATAT_HEAD_PITCH_MAX, ATAT_HEAD_PITCH_MAX),
			clampf(0.10 * sin(t * 47.0) * k, -ATAT_HEAD_YAW_MAX, ATAT_HEAD_YAW_MAX),
			clampf(0.025 * sin(t * 66.0) * k, -ATAT_HEAD_ROLL_MAX, ATAT_HEAD_ROLL_MAX))
		return
	var u := (t - 0.26) / 0.74
	_death_at_at(u)
	var sink := smoothstep(0.0, 0.85, u)
	var body2: Node3D = _parts["Body"]
	body2.position += Vector3(0.0, -0.17 * sink, 0.0)
	body2.rotation.x += 0.05 * sink
	var head2: Node3D = _parts["Head"]
	head2.position += Vector3(0.0, -0.12 * sink, 0.0)


## Schneespäher: schneller Vorwärtssturz mit Drehung über die Schulter, Ski schleifen nach.
func _death_scout(t: float) -> void:
	var fall := smoothstep(0.04, 0.62, t)
	var slide := smoothstep(0.40, 1.0, t)
	var bounce := sin(clampf((t - 0.58) / 0.42, 0.0, 1.0) * PI) * 0.07
	_root.rotation = Vector3(1.48 * fall + bounce, 0.24 * fall * _death_side, 0.42 * fall * _death_side)
	_root.position = Vector3(0.0, 0.04 * fall, 0.20 * slide)
	(_parts["LegL"] as Node3D).rotation.x = 0.50 * fall
	(_parts["LegR"] as Node3D).rotation.x = -0.28 * fall
	(_parts["KneeL"] as Node3D).rotation.x = -0.85 * fall
	(_parts["KneeR"] as Node3D).rotation.x = -0.30 * fall
	(_parts["ArmL"] as Node3D).rotation.x = -1.25 * fall
	(_parts["ArmR"] as Node3D).rotation.x = -0.75 * fall
	(_parts["Head"] as Node3D).rotation.x = -0.30 * fall
	(_parts["Torso"] as Node3D).position = _rest["Torso"]


## Schildträger: schwerer Rückwärtssturz, der Turmschild kippt zur Seite und schlägt auf.
func _death_shield_bearer(t: float) -> void:
	var fall := smoothstep(0.10, 0.78, t)
	var bounce := sin(clampf((t - 0.72) / 0.28, 0.0, 1.0) * PI) * 0.05
	var side := _death_side
	_root.rotation = Vector3(-1.22 * fall + bounce, 0.26 * fall * side, 0.22 * fall * side)
	_root.position = Vector3(0.0, 0.05 * fall, 0.08 * fall)
	(_parts["LegL"] as Node3D).rotation.x = 0.38 * fall
	(_parts["LegR"] as Node3D).rotation.x = 0.22 * fall
	(_parts["KneeL"] as Node3D).rotation.x = -0.55 * fall
	(_parts["KneeR"] as Node3D).rotation.x = -0.40 * fall
	(_parts["ArmL"] as Node3D).rotation.x = -1.10 * fall
	(_parts["ArmR"] as Node3D).rotation.x = -0.80 * fall
	(_parts["Head"] as Node3D).rotation.x = 0.26 * fall
	(_parts["Torso"] as Node3D).position = _rest["Torso"]
	var shield: Node3D = _parts.get("Shield") as Node3D
	if shield != null:
		shield.position = _rest["Shield"] + Vector3(0.06 * side, -0.28 * fall, 0.24 * fall)
		shield.rotation = Vector3(0.55 * fall, SHIELD_REST_YAW + 0.28 * fall * side, SHIELD_REST_ROLL + 0.42 * fall * side)


## Feldtechniker: kippt wie ein Truppler nach vorn, der Schweißarm knickt zusätzlich ein.
func _death_technician(t: float) -> void:
	_death_trooper(t)
	var fall := smoothstep(0.15, 0.75, t)
	(_parts["ArmR"] as Node3D).rotation.x -= 0.28 * fall
	(_parts["Head"] as Node3D).rotation.x -= 0.10 * fall


func _update_materials() -> void:
	var flash := clampf(_flash_time / HIT_FLASH_DURATION, 0.0, 1.0)
	var slow_tint := _slowed and _state != "death"
	if _solid_mat != null:
		# Shader-Parameter nur schreiben, wenn sich der Wert wirklich ändert: der Aufruf
		# aktualisiert das Material und läuft sonst bei jedem Gegner und Tick umsonst.
		var energy := 0.0
		var tint := _last_hit_color
		if flash > 0.001:
			tint = Color(0.50, 0.74, 1.0)
			energy = 0.42 * flash + (0.0 if not slow_tint else 0.12)
		elif _state != "death" and enemy_type == "atAt" and _boss_phase >= 3:
			# Kritischer Zustand: glühende Schadstellen, die unruhig flackern.
			tint = Color(1.0, 0.42, 0.20)
			energy = 0.12 + 0.08 * (0.5 + 0.5 * sin(_time * 9.0 + _phase)) + 0.04 * sin(_time * 27.0)
		elif _state != "death" and enemy_type == "atAt" and _boss_phase == 2 and _boss_resist_active:
			# Phase 2: Verteidigungsschild liegt als blauschimmernde Hülle auf dem Rumpf.
			tint = Color(0.36, 0.80, 1.0)
			energy = 0.06 + 0.05 * (0.5 + 0.5 * sin(_time * 4.0 + _phase))
		elif _state != "death" and enemy_type == "shield_bearer" and _shield_state == "weakened":
			tint = Color(1.0, 0.66, 0.26)
			energy = 0.07 + 0.05 * (0.5 + 0.5 * sin(_time * 18.0 + _phase))
		elif slow_tint:
			# Eisiger Überzug: dezentes blaues Glühen, das langsam pulsiert (Modellstruktur bleibt sichtbar).
			tint = Color(0.25, 0.68, 1.0)
			energy = 0.055 + 0.035 * (0.5 + 0.5 * sin(_time * 5.2 + _phase))
		if tint != _last_hit_color:
			_last_hit_color = tint
			_solid_mat.set_shader_parameter("hit_color", tint)
		if energy != _last_hit_energy:
			_last_hit_energy = energy
			_solid_mat.set_shader_parameter("hit_energy", energy)
	var mult := 0.88 + 0.16 * (0.5 + 0.5 * sin(_time * 2.6 + _phase)) + flash * 0.55
	if _state == "death" and _death_duration > 0.0:
		var t := clampf(_death_time / _death_duration, 0.0, 1.0)
		mult *= (0.55 + 0.45 * absf(sin(_time * 31.0 + _phase))) * (1.0 - 0.55 * t)
	_glow_mult = mult
	if _glow_mat != null:
		# HDR-Anteil: helle Leuchtstreifen steigen über die Glow-Schwelle und werfen Schein.
		var hdr := mult * GLOW_HDR_BOOST
		_glow_mat.albedo_color = Color(hdr, hdr, hdr, 1.0)


# --- Kampfsystem-Overhaul: Zustände & Effekte (vom Gegner/Game gesteuert) --------

## Schildträger: Zustand des Energieschilds ("active", "weakened", "disabled" oder "").
func set_energy_shield(state: String, ratio: float = 1.0) -> void:
	_shield_state = state
	_shield_ratio = clampf(ratio, 0.0, 1.0)


func get_shield_state() -> String:
	return _shield_state


## Boss: Phase 1..4 (0 = kein Boss). Steuert Material- und Posen-Effekte.
func set_boss_phase(phase: int) -> void:
	_boss_phase = clampi(phase, 0, 4)
	if _boss_phase != 2:
		_boss_resist_active = false


func get_boss_phase() -> int:
	return _boss_phase


## Boss Phase 2: Verteidigungsschild aktiv (Dome sichtbar) und Restanteil des Pools.
func set_boss_resistance(active: bool, ratio: float = 1.0) -> void:
	_boss_resist_active = active
	_boss_resist_ratio = clampf(ratio, 0.0, 1.0)


func is_boss_resistance_active() -> bool:
	return _boss_phase == 2 and _boss_resist_active


## Statusmarken (Ionen-Schwäche / Klingenmarkierung) als Bodenring.
func set_status_marks(ion_weak: bool, sabre_mark: bool) -> void:
	_ion_marked = ion_weak
	_sabre_marked = sabre_mark


## Techniker: Schweißstrahl zum Reparaturziel ein-/ausschalten.
func set_repairing(active: bool, target_pos: Vector3 = Vector3.ZERO) -> void:
	_repair_active = active
	_repair_target = target_pos
	if active:
		_update_repair_fx()
	else:
		_hide_repair_fx()


## Späher-Ausweichbewegung: rein visuelle laterale Auslenkung (Pfad bleibt unberührt).
func set_dodge(active: bool, dir: float = 1.0) -> void:
	_dodge_target = 1.0 if active else 0.0
	if active and absf(dir) > 0.001:
		_dodge_dir = signf(dir)


func _hide_repair_fx() -> void:
	if _repair_beam != null:
		_repair_beam.visible = false
	if _repair_beam_wide != null:
		_repair_beam_wide.visible = false
	if _repair_spark != null:
		_repair_spark.visible = false


func _hide_combat_fx() -> void:
	for node in [_dome, _aura_ring, _shield_ring, _mark_ring, _repair_beam, _repair_beam_wide, _repair_spark]:
		var mi := node as MeshInstance3D
		if mi != null:
			mi.visible = false


## Schild-Dome, Aura-Ring und Schildring passend zu Schildzustand bzw. Bossphase.
func _update_shield_fx() -> void:
	var alive := _state != "death"
	var is_bearer := enemy_type == "shield_bearer"
	var is_boss := enemy_type == "atAt" and _boss_phase == 2
	if _dome != null:
		var show_dome := alive and ((is_bearer and (_shield_state == "active" or _shield_state == "weakened")) or (is_boss and _boss_resist_active))
		_dome.visible = show_dome
		if show_dome:
			if is_boss:
				_dome.position = Vector3(0.0, 2.05, 0.0)
				_dome.scale = Vector3(3.45, 1.98, 3.45)
				_dome.rotation.y = _time * 0.25
				var pulse_b := 0.5 + 0.5 * sin(_time * 3.4)
				_dome_mat.albedo_color = Color(0.36, 0.80, 1.0, (0.10 + 0.05 * pulse_b) * (0.35 + 0.65 * _boss_resist_ratio))
			else:
				var h := get_model_height()
				_dome.position = Vector3(0.0, h * 0.50, -0.05)
				_dome.scale = Vector3(1.12, h * 0.60, 1.12)
				if _shield_state == "active":
					var pulse := 0.5 + 0.5 * sin(_time * 3.0 + _phase)
					_dome_mat.albedo_color = Color(0.36, 0.80, 1.0, (0.13 + 0.07 * pulse) * (0.5 + 0.5 * _shield_ratio))
				else:
					# geschwächt: flackert hektisch, dünner und wärmer getönt
					var flick := 0.5 + 0.5 * sin(_time * 23.0 + _phase * 3.0)
					_dome_mat.albedo_color = Color(0.92, 0.62, 0.30, 0.05 + 0.09 * flick)
	if _aura_ring != null:
		var show_aura := alive and is_bearer and (_shield_state == "active" or _shield_state == "weakened")
		_aura_ring.visible = show_aura
		if show_aura:
			var r := maxf(GameData.SHIELD_AURA_RADIUS, 1.0)
			_aura_ring.position = Vector3(0.0, 0.045, 0.0)
			_aura_ring.rotation.y = _time * 0.35
			if _shield_state == "active":
				var p2 := 0.5 + 0.5 * sin(_time * 2.6 + _phase)
				var rs := r * (0.985 + 0.03 * p2)
				_aura_ring.scale = Vector3(rs, 1.0, rs)
				_aura_mat.albedo_color = Color(COLOR_SHIELD_ACTIVE.r, COLOR_SHIELD_ACTIVE.g, COLOR_SHIELD_ACTIVE.b, 0.20 + 0.10 * p2)
			else:
				_aura_ring.scale = Vector3(r, 1.0, r)
				var fk := 0.5 + 0.5 * sin(_time * 19.0 + _phase)
				_aura_mat.albedo_color = Color(COLOR_SHIELD_WEAK.r, COLOR_SHIELD_WEAK.g, COLOR_SHIELD_WEAK.b, 0.08 + 0.10 * fk)
	if _shield_ring != null:
		var show_ring := alive and is_bearer and _shield_state != ""
		_shield_ring.visible = show_ring
		if show_ring:
			var rr := maxf(get_model_radius() * 1.75, 0.9)
			_shield_ring.position = Vector3(0.0, 0.06, 0.0)
			_shield_ring.scale = Vector3(rr, 1.0, rr)
			_shield_ring.rotation.y = -_time * 1.2
			match _shield_state:
				"active":
					_shield_mat.albedo_color = Color(COLOR_SHIELD_ACTIVE.r, COLOR_SHIELD_ACTIVE.g, COLOR_SHIELD_ACTIVE.b, 0.30 + 0.30 * _shield_ratio)
				"weakened":
					var fl := 0.5 + 0.5 * sin(_time * 21.0 + _phase)
					_shield_mat.albedo_color = Color(COLOR_SHIELD_WEAK.r, COLOR_SHIELD_WEAK.g, COLOR_SHIELD_WEAK.b, 0.16 + 0.22 * fl)
				_:
					var fl2 := 0.5 + 0.5 * sin(_time * 9.0 + _phase)
					_shield_mat.albedo_color = Color(COLOR_SHIELD_OFF.r, COLOR_SHIELD_OFF.g, COLOR_SHIELD_OFF.b, 0.22 + 0.16 * fl2)


## Statusringe: Ionenschwäche (blau), Klingenmarkierung (grünlich), beides (hellblau).
func _update_mark_fx() -> void:
	if _mark_ring == null:
		return
	var show := (_ion_marked or _sabre_marked) and _state != "death"
	_mark_ring.visible = show
	if not show:
		return
	var r := maxf(get_model_radius() * 1.35, 0.55)
	var pulse := 0.5 + 0.5 * sin(_time * 6.0 + _phase)
	var rs := r * (0.95 + 0.06 * pulse)
	_mark_ring.position = Vector3(0.0, 0.055, 0.0)
	_mark_ring.scale = Vector3(rs, 1.0, rs)
	_mark_ring.rotation.y = _time * 1.1
	var col := COLOR_MARK_ION
	if _sabre_marked and not _ion_marked:
		col = COLOR_MARK_SABRE
	elif _sabre_marked and _ion_marked:
		col = Color(0.72, 0.88, 1.0)
	_mark_mat.albedo_color = Color(col.r, col.g, col.b, 0.40 + 0.25 * pulse)


## Reparaturstrahl: vom Schweißbrenner des Technikers zum reparierten Fahrzeug.
func _update_repair_fx() -> void:
	var active := _repair_active and _state != "death"
	if _repair_beam == null or _repair_beam_wide == null or _repair_spark == null:
		return
	if not active:
		_hide_repair_fx()
		return
	_repair_beam.visible = true
	_repair_beam_wide.visible = true
	_repair_spark.visible = true
	if not is_inside_tree():
		return
	var emitter_local: Vector3 = REPAIR_EMITTERS.get(enemy_type, Vector3(0.0, 1.05, -0.5))
	var from := to_global(emitter_local)
	var to := _repair_target
	var diff := to - from
	var length := diff.length()
	if length < 0.05:
		_hide_repair_fx()
		return
	var dir := diff / length
	var mid := from + diff * 0.5
	var flick := 0.75 + 0.25 * sin(_time * 31.0 + _phase)
	var up := Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT
	var basis := Basis.looking_at(dir, up)
	_repair_beam.global_transform = Transform3D(basis.scaled(Vector3(0.045 * flick, 0.045 * flick, length)), mid)
	_repair_beam_wide.global_transform = Transform3D(basis.scaled(Vector3(0.16 * flick, 0.16 * flick, length)), mid)
	var spark_scale := 0.15 + 0.09 * flick
	_repair_spark.global_transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * spark_scale), to + Vector3(0.0, 0.10 * sin(_time * 26.0), 0.0))
	_repair_mat.albedo_color = Color(COLOR_REPAIR.r, COLOR_REPAIR.g, COLOR_REPAIR.b, 0.45 + 0.35 * flick)


# --- Abfragen (auch für Tests) --------------------------------------------------

func has_model() -> bool:
	return _root != null


func get_animation_state() -> String:
	if _state == "death":
		return "death"
	if _hit_time > 0.0:
		return "hit"
	return _state


func is_hit_reacting() -> bool:
	return _hit_time > 0.0


func get_death_progress() -> float:
	if _state != "death" or _death_duration <= 0.0:
		return 0.0
	return clampf(_death_time / _death_duration, 0.0, 1.0)


func get_death_duration() -> float:
	return _death_duration


func get_stride_rate() -> float:
	return float(STRIDE_RATES.get(enemy_type, 8.0))


func get_walk_phase() -> float:
	return _walk_phase


func get_model_height() -> float:
	return float(_spec.get("height", 1.8))


func get_model_radius() -> float:
	return float(_spec.get("radius", 0.4))


func get_health_bar_y() -> float:
	return float(_spec.get("bar_y", 2.0))


func get_health_bar_scale() -> float:
	return float(_spec.get("bar_scale", 1.0))


func get_triangle_count() -> int:
	return int(_spec.get("triangles", 0))


func get_part_names() -> Array[String]:
	var names: Array[String] = []
	for part_name in _parts:
		names.append(str(part_name))
	names.sort()
	return names


func get_part(part_name: String) -> Node3D:
	return _parts.get(part_name) as Node3D


func get_root_node() -> Node3D:
	return _root


func is_slow_effect_visible() -> bool:
	return _slow_ring != null and _slow_ring.visible


func get_slow_ring() -> MeshInstance3D:
	return _slow_ring


func get_glow_multiplier() -> float:
	return _glow_mult


func get_solid_emission_energy() -> float:
	if _solid_mat == null:
		return 0.0
	var value: Variant = _solid_mat.get_shader_parameter("hit_energy")
	return float(value) if value != null else 0.0


func get_faction_id() -> String:
	return faction_id


func is_shield_dome_visible() -> bool:
	return _dome != null and _dome.visible


func is_aura_visible() -> bool:
	return _aura_ring != null and _aura_ring.visible


func is_shield_ring_visible() -> bool:
	return _shield_ring != null and _shield_ring.visible


func is_mark_fx_visible() -> bool:
	return _mark_ring != null and _mark_ring.visible


func is_repair_fx_visible() -> bool:
	return _repair_beam != null and _repair_beam.visible


func get_repair_target() -> Vector3:
	return _repair_target


## Aktuelle laterale Ausweichauslenkung der Darstellung (Meter, 0 = keine).
func get_dodge_offset() -> float:
	return _dodge_dir * GameData.SCOUT_DODGE_WEAVE_M * _dodge_blend


func is_dodge_pose_active() -> bool:
	return _dodge_blend > 0.001


func get_shield_ring() -> MeshInstance3D:
	return _shield_ring


func get_aura_ring() -> MeshInstance3D:
	return _aura_ring


func get_dome() -> MeshInstance3D:
	return _dome


func get_mark_ring() -> MeshInstance3D:
	return _mark_ring


func is_boss_shield_visible() -> bool:
	return enemy_type == "atAt" and _boss_phase == 2 and _boss_resist_active and _dome != null and _dome.visible
