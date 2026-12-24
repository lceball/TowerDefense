class_name Tower
extends Node3D
## Verteidigungsturm mit prozeduralem 3D-Modell (TowerVisual). Typ und Stufe kommen aus
## GameData (zwei Klonkrieger mit Blaster, zwei Jedi mit Lichtschwert; bis Stufe 3).
## Jedi kämpfen zuerst nur im Nahkampf; ab Stufe 2 werfen sie ihr Lichtschwert auf
## Distanz. Der Turm sucht Ziele im Angriffsbereich, dreht die Figur weich zum Ziel
## und feuert über fire_requested. Ohne configure() gelten die alten Exportwerte.

signal fire_requested(origin: Vector3, target: Enemy, damage: float)

@export var attack_range: float = 5.2
@export var fire_rate: float = 1.2
@export var damage: float = 20.0
@export var targeting_interval: float = 0.1
@export var turn_speed: float = 9.0
@export var enemy_group: StringName = &"enemies"

var tower_type: String = ""
var level: int = 1
var stats: Dictionary = {}
var spent: int = 0
var kills: int = 0
var shots: int = 0
var min_range: float = 0.0

var _think_timer: float = 0.0
var _attack_cooldown: float = 0.0
var _target: Enemy = null
var _visual: TowerVisual = null
var _head: Node3D = null
var _selected: bool = false
var _upgrade_flash: float = 0.0

# Reichweiten-, Mindestreichweiten- und Auswahlringe
var _ring_root: Node3D = null
var _range_ring: MeshInstance3D = null
var _min_ring: MeshInstance3D = null
var _range_fill: MeshInstance3D = null
var _select_ring: MeshInstance3D = null
var _upgrade_ring: MeshInstance3D = null
var _ring_mat: StandardMaterial3D = null
var _fill_mat: StandardMaterial3D = null
var _select_mat: StandardMaterial3D = null
var _upgrade_mat: StandardMaterial3D = null


func _ready() -> void:
	_ensure_visual()
	_ensure_rings()
	_refresh_rings()


## Legt Turmtyp und Startstufe fest und übernimmt die Werte aus GameData.
func configure(type: String) -> void:
	if not GameData.is_tower_type(type):
		return
	tower_type = type
	level = 1
	_apply_level_stats()
	spent = int(GameData.tower(type)["cost"])
	if _visual != null:
		_visual.build(tower_type, level)
	_head = _visual.get_head() if _visual != null else null
	if _ring_root != null:
		_refresh_rings()


## Erhöht die Stufe um eins (höchstens bis zur Maximalstufe) und baut das Modell um.
func upgrade() -> bool:
	if tower_type.is_empty() or level >= GameData.max_level_for(tower_type):
		return false
	level += 1
	_apply_level_stats()
	_ensure_visual()
	_visual.build(tower_type, level)
	_head = _visual.get_head()
	_visual.play_upgrade()
	_upgrade_flash = 1.0
	_think_timer = 0.0
	_refresh_rings()
	return true


## Zeigt oder blendet Reichweitenring, Mindestreichweite und Auswahlring ein/aus.
func set_selected(enabled: bool) -> void:
	_selected = enabled
	_refresh_rings()


func is_selected() -> bool:
	return _selected


func _apply_level_stats() -> void:
	if tower_type.is_empty():
		return
	stats = GameData.tower_stats(tower_type, level)
	attack_range = float(stats["range"])
	damage = float(stats["damage"])
	fire_rate = float(stats["fire_rate"])
	min_range = float(stats.get("min_range", 0.0))
	if _visual != null:
		_visual.set_attack_period(1.0 / maxf(fire_rate, 0.001))


func _ensure_visual() -> void:
	if _visual != null:
		return
	_visual = TowerVisual.new()
	_visual.name = "Visual"
	add_child(_visual)
	_visual.build(tower_type if not tower_type.is_empty() else "clone_trooper", level)
	_visual.set_attack_period(1.0 / maxf(fire_rate, 0.001))
	_head = _visual.get_head()


func _ensure_rings() -> void:
	if _ring_root != null:
		return
	_ring_root = Node3D.new()
	_ring_root.name = "Rings"
	add_child(_ring_root)
	var color := GameData.tower_color(tower_type) if not tower_type.is_empty() else Color(0.96, 0.82, 0.26)
	_ring_mat = _make_ring_material(color.lightened(0.10), 0.95, false)
	_fill_mat = _make_ring_material(color.lightened(0.25), 0.07, true)
	_select_mat = _make_ring_material(color.lightened(0.48), 0.98, false)
	_upgrade_mat = _make_ring_material(color.lightened(0.20), 0.9, true)
	_range_fill = _make_ring_node("RangeFill", HothGeometry.build_disc_mesh(72, 0.0), _fill_mat, 0.155)
	_range_ring = _make_ring_node("RangeRing", HothGeometry.build_range_ring_mesh(120), _ring_mat, 0.17)
	_min_ring = _make_ring_node("MinRangeRing", HothGeometry.build_ring_mesh(0.955, 1.0, 72, 0.0, 3), _ring_mat, 0.172)
	_select_ring = _make_ring_node("SelectRing", HothGeometry.build_ring_mesh(0.985, 1.085, 72), _select_mat, 0.185)
	_upgrade_ring = _make_ring_node("UpgradeRing", HothGeometry.build_ring_mesh(0.92, 1.0, 72), _upgrade_mat, 0.19)


func _make_ring_node(node_name: String, mesh: Mesh, material: Material, y: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.material_override = material
	mi.position = Vector3(0.0, y, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	_ring_root.add_child(mi)
	return mi


func _make_ring_material(color: Color, alpha: float, additive: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(color.r, color.g, color.b, alpha)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_receive_shadows = true
	if additive:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return m


func _refresh_rings() -> void:
	if _range_ring == null:
		return
	_range_ring.visible = _selected
	_range_fill.visible = _selected
	_min_ring.visible = _selected and min_range > 0.0
	_select_ring.visible = _selected
	_range_ring.scale = Vector3(attack_range, 1.0, attack_range)
	_range_fill.scale = Vector3(attack_range, 1.0, attack_range)
	_min_ring.scale = Vector3(maxf(min_range, 0.001), 1.0, maxf(min_range, 0.001))
	_upgrade_ring.visible = _upgrade_flash > 0.0


func _physics_process(delta: float) -> void:
	advance(delta)


## Aktualisiert Abklingzeit, Zielsuche, Zielverfolgung, Schuss und Animationen.
## Öffentlich, damit Tests ihn direkt antreiben können.
func advance(delta: float) -> void:
	_attack_cooldown = maxf(0.0, _attack_cooldown - delta)

	_think_timer -= delta
	if _think_timer <= 0.0:
		_think_timer = targeting_interval
		_target = find_target()
	elif not _is_target_valid(_target):
		_target = null

	if _target != null:
		_aim_at(_target, delta)
		if _attack_cooldown <= 0.0:
			_attack_cooldown = 1.0 / maxf(fire_rate, 0.001)
			_ensure_visual()
			shots += 1
			if _uses_sabre():
				# Jedi: Nahkampf, wenn das Ziel in Reichweite der Klinge ist; sonst Wurf.
				var throw := _should_throw(_target)
				var origin := _visual.play_fire(throw)
				fire_requested.emit(origin, _target, damage)
			else:
				# Klon-Soldat: 1 / 2 / 3 Blasterschüsse je Salve auf Stufe 1 / 2 / 3,
				# jeweils aus dem Lauf mit leichter seitlicher Streuung.
				var count := GameData.blaster_shot_count(level) if tower_type == "clone_trooper" else 1
				var side := _fire_side_vector()
				for i in count:
					var origin := _visual.play_fire()
					if count > 1:
						var offset := (float(i) - float(count - 1) * 0.5) * 0.11
						origin += side * offset
					fire_requested.emit(origin, _target, damage)

	if _visual != null:
		if _uses_sabre():
			_visual.set_engaged(_target != null)
		_visual.advance(delta)
	_update_upgrade_flash(delta)


func _update_upgrade_flash(delta: float) -> void:
	if _upgrade_ring == null:
		return
	if _upgrade_flash > 0.0:
		_upgrade_flash = maxf(0.0, _upgrade_flash - delta * 1.8)
		var t := 1.0 - _upgrade_flash
		_upgrade_ring.visible = true
		var sc := 1.0 + t * 1.9
		_upgrade_ring.scale = Vector3(sc, 1.0, sc)
		_upgrade_mat.albedo_color.a = _upgrade_flash * 0.95
	else:
		_upgrade_ring.visible = false


func find_target() -> Enemy:
	if not is_inside_tree():
		return null
	var candidates := Targeting.candidates(get_tree(), enemy_group)
	if _uses_sabre():
		var melee := float(stats.get("melee_range", 0.0))
		# Zuerst Nahkampf: Gegner direkt an der Klinge haben Vorrang vor dem Wurf.
		var near := Targeting.select_first(candidates, global_position, melee)
		if near != null:
			return near
		if bool(stats.get("sabre_throw", false)):
			return Targeting.select_first(candidates, global_position, attack_range, melee)
		return null
	return Targeting.select_first(candidates, global_position, attack_range, min_range)


func _uses_sabre() -> bool:
	return bool(stats.get("melee", false))


## True, wenn das Ziel außerhalb der Nahkampfreichweite liegt und der Wurf freigeschaltet ist.
func _should_throw(enemy: Enemy) -> bool:
	if not bool(stats.get("sabre_throw", false)):
		return false
	if enemy == null or not is_instance_valid(enemy):
		return false
	var offset := enemy.global_position - global_position
	offset.y = 0.0
	return offset.length() > float(stats.get("melee_range", 0.0))


func get_target() -> Enemy:
	return _target


## Versetzt den ersten Zielsuchlauf (streut die Zielerfassung mehrerer Türme über die Frames).
func set_think_phase(offset: float) -> void:
	_think_timer = maxf(0.0, offset)


## Querrichtung zur Zielachse, für die seitliche Streuung der Blasterschüsse.
func _fire_side_vector() -> Vector3:
	if _target == null or not is_instance_valid(_target):
		return Vector3.ZERO
	var to := _target.global_position - global_position
	to.y = 0.0
	if to.length_squared() < 0.0001:
		return Vector3.ZERO
	to = to.normalized()
	return Vector3(-to.z, 0.0, to.x)


func get_muzzle_position() -> Vector3:
	if _visual != null:
		return _visual.get_next_muzzle_global()
	return global_position + Vector3(0.0, 1.4, 0.0)


func _is_target_valid(target: Variant) -> bool:
	if target == null or not is_instance_valid(target):
		return false
	var enemy := target as Enemy
	if enemy == null or not enemy.is_alive():
		return false
	if _uses_sabre():
		var offset := enemy.global_position - global_position
		offset.y = 0.0
		var distance_squared := offset.length_squared()
		var melee := float(stats.get("melee_range", 0.0))
		if distance_squared <= melee * melee:
			return true
		if not bool(stats.get("sabre_throw", false)):
			return false
		return distance_squared <= attack_range * attack_range and distance_squared >= melee * melee
	return Targeting.is_in_range(enemy, global_position, attack_range, min_range)


func _aim_at(enemy: Enemy, delta: float) -> void:
	if _head == null:
		return
	var to_target := enemy.global_position - global_position
	to_target.y = 0.0
	if to_target.length_squared() < 0.0001:
		return
	# Der Turm-Stamm kann gedreht sein (Game platziert ihn mit rotation.y).
	# Die Kopfneigung wird lokal gesetzt, daher den Zielvektor in den Stammraum drehen.
	to_target = global_transform.basis.inverse() * to_target
	to_target.y = 0.0
	if to_target.length_squared() < 0.0001:
		return
	var desired_yaw := atan2(-to_target.x, -to_target.z)
	_head.rotation.y = lerp_angle(_head.rotation.y, desired_yaw, 1.0 - exp(-turn_speed * delta))


# --- Abfragen (auch für HUD und Tests) ----------------------------------------

func get_type() -> String:
	return tower_type


func get_level() -> int:
	return level


func get_visual() -> TowerVisual:
	return _visual


func get_visual_head() -> Node3D:
	return _head


func get_sell_value() -> int:
	return GameData.sell_refund(spent)


func get_upgrade_info() -> Dictionary:
	if tower_type.is_empty():
		return {}
	return GameData.upgrade_info(tower_type, level)


func is_range_visible() -> bool:
	return _range_ring != null and _range_ring.visible


func is_min_range_visible() -> bool:
	return _min_ring != null and _min_ring.visible


func get_range_ring_radius() -> float:
	return _range_ring.scale.x if _range_ring != null else 0.0


func get_min_range_ring_radius() -> float:
	return _min_ring.scale.x if _min_ring != null else 0.0
