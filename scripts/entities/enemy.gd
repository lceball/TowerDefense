class_name Enemy
extends PathFollow3D
## Gegner auf dem Pfad (PathFollow3D). Ohne configure() bleibt der bisherige Prototyp
## (60 LP, 2,2 m/s, 12 Credits). configure(type) übernimmt die Originalwerte aus
## GameData und baut das passende 3D-Modell (EnemyVisual). Pool-freundlich:
## activate() setzt allen Zustand zurück, deactivate() stoppt und leert die Animation.
##
## Tod: Bei konfigurierten Gegnern läuft nach tödlichem Schaden die Todesanimation
## (is_dying() == true). died wird sofort ausgelöst (Belohnung, Wellenfortschritt),
## death_finished nach Ablauf der Animation (dann Freigabe in den Pool).

signal died(enemy: Enemy)
signal death_finished(enemy: Enemy)
signal reached_goal(enemy: Enemy)
signal health_changed(enemy: Enemy, health: float, max_health: float)

@export var base_health: float = 60.0
@export var base_speed: float = 2.2
@export var reward: int = 12
@export var damage_to_base: int = 1
@export var health_bar_height: float = 1.65

var health: float = 0.0
var max_health: float = 0.0
var move_speed: float = 0.0
var always_show_health_bar: bool = false
## Einstellung "Lebensbalken anzeigen": aus blendet alle Gegner-Lebensbalken aus (die Bossleiste im HUD bleibt).
var show_health_bar: bool = true

var enemy_type: String = ""
var display_name: String = ""
var armor: float = 0.0
var boss: bool = false
var radius: float = 0.0
var variant: int = 0

var slow_factor: float = 1.0
var slow_time_left: float = 0.0

## Zuletzt tatsächlich vom Gegner verlorene Lebenspunkte (Basis für Schadens-XP;
## kein Überkill). Wird bei jedem take_damage() neu gesetzt.
var last_damage_taken: float = 0.0
## Zielmarkierung (501st-Skilltree): markierte Gegner nehmen mehr Schaden von allen Türmen.
var mark_time_left: float = 0.0
var mark_bonus: float = 0.0
var _mark_ring: MeshInstance3D = null
var _mark_ring_mat: StandardMaterial3D = null
var _mark_ring_phase: float = 0.0

var _alive: bool = false
var _dying: bool = false
var _death_time: float = 0.0
var _death_duration: float = 0.0
var _path_length: float = 0.0
var _health_bar: Node3D
var _health_fill: MeshInstance3D
var _health_fill_width: float = 0.84
var _visual: EnemyVisual = null

## Animations-Detail (Leistungseinstellung "Gegner-Animationen"): "full" aktualisiert die
## Laufpose in jedem Physik-Tick. "reduced"/"minimal" aktualisieren ferne Gegner nur jeden
## 2./3. Tick und sammeln die Delta-Zeit an (gleiche Gangphase, gleiche Schritte). Näher als
## 22/16 m an der Kamera bleibt die Animation voll. Bewegung und Spielwerte ändern sich nie.
const ANIM_LOD_LEVELS: Array[String] = ["full", "reduced", "minimal"]
const ANIM_LOD_PERIOD := {"reduced": 2, "minimal": 3}
const ANIM_LOD_NEAR_DISTANCE := {"reduced": 22.0, "minimal": 16.0}
var _anim_lod: String = "full"
var _anim_accum: float = 0.0
var _anim_ticks: int = 0
var _anim_updates: int = 0


func _ready() -> void:
	_ensure_nodes()
	deactivate()


func _ensure_nodes() -> void:
	if _health_bar == null:
		_health_bar = get_node_or_null("HealthBar") as Node3D
	if _health_fill == null:
		_health_fill = get_node_or_null("HealthBar/Fill") as MeshInstance3D
		if _health_fill != null and _health_fill.mesh is QuadMesh:
			_health_fill_width = (_health_fill.mesh as QuadMesh).size.x
	if _visual == null:
		_visual = get_node_or_null("Visual") as EnemyVisual


## Übernimmt Typ, Originalwerte und Modell eines der drei Gegnertypen aus GameData.
## variant = 1 wählt beim Sturmtruppler das orange Kommando-Schulterstück.
func configure(type: String, variant_id: int = -1) -> void:
	if not GameData.is_enemy_type(type):
		return
	_ensure_nodes()
	enemy_type = type
	var def: Dictionary = GameData.enemy(type)
	base_health = float(def["hp"])
	base_speed = GameData.px(float(def["speed"]))
	reward = int(def["reward"])
	damage_to_base = int(def.get("leak", 1))
	armor = float(def.get("armor", 0.0))
	boss = bool(def.get("boss", false))
	radius = GameData.px(float(def["radius"]))
	display_name = str(def["name"])
	variant = clampi(variant_id, 0, 1) if variant_id >= 0 else 0
	if _visual != null:
		_visual.build(enemy_type, variant)
		health_bar_height = _visual.get_health_bar_y()
		if _health_bar != null:
			_health_bar.scale = Vector3.ONE * _visual.get_health_bar_scale()


## Prepares the enemy for a new run. Multipliers come from the wave manager.
func activate(health_multiplier: float = 1.0, speed_multiplier: float = 1.0) -> void:
	max_health = base_health * health_multiplier
	health = max_health
	move_speed = base_speed * speed_multiplier
	progress = 0.0
	_path_length = _get_path_length()
	_alive = true
	_dying = false
	slow_factor = 1.0
	slow_time_left = 0.0
	last_damage_taken = 0.0
	mark_time_left = 0.0
	mark_bonus = 0.0
	_mark_ring_phase = 0.0
	_update_mark_ring()
	_death_time = 0.0
	_death_duration = 0.0
	_anim_accum = 0.0
	_anim_ticks = 0
	_anim_updates = 0
	visible = true
	if _visual != null and _visual.has_model():
		_visual.reset()
	set_physics_process(true)
	_update_health_bar()


func deactivate() -> void:
	_alive = false
	_dying = false
	slow_factor = 1.0
	slow_time_left = 0.0
	last_damage_taken = 0.0
	mark_time_left = 0.0
	mark_bonus = 0.0
	_update_mark_ring()
	_death_time = 0.0
	_death_duration = 0.0
	_anim_accum = 0.0
	_anim_ticks = 0
	visible = false
	set_physics_process(false)
	if _visual != null and _visual.has_model():
		_visual.reset()


## Stellt die Animations-Detailstufe ein: "full" (jeder Tick), "reduced" oder "minimal".
func set_anim_lod(level: String) -> void:
	_anim_lod = level if level in ANIM_LOD_LEVELS else "full"
	_anim_accum = 0.0
	_anim_ticks = 0


func get_anim_lod() -> String:
	return _anim_lod


## Zählt, wie oft die Laufpose seit dem letzten Aktivieren wirklich aktualisiert wurde
## (für Tests und Leistungsmessung).
func get_anim_update_count() -> int:
	return _anim_updates


## Entscheidet, ob die Laufpose in diesem Tick aktualisiert wird. Ohne Kamera (Tests,
## Headless) und bei "full" immer; ferne Gegner nur jeden 2./3. Tick.
func _anim_should_update() -> bool:
	if _anim_lod == "full":
		return true
	var vp := get_viewport()
	var cam := vp.get_camera_3d() if vp != null else null
	if cam == null:
		return true
	var near: float = float(ANIM_LOD_NEAR_DISTANCE.get(_anim_lod, 0.0))
	if global_position.distance_squared_to(cam.global_position) <= near * near:
		return true
	_anim_ticks += 1
	return (_anim_ticks % int(ANIM_LOD_PERIOD.get(_anim_lod, 1))) == 0

func _enter_tree() -> void:
	# Pool-Nutzung ändert die Gruppe "enemies": gemeinsamen Ziel-Cache verwerfen.
	Targeting.invalidate_cache()


func _exit_tree() -> void:
	Targeting.invalidate_cache()


func _physics_process(delta: float) -> void:
	advance(delta)


## Moves the enemy along the path and drives the visual animation.
## Public so tests can drive it deterministically.
func advance(delta: float) -> void:
	if _alive:
		# Verlangsamung wie im Original (spiel.js): Faktor gilt bis slow_time_left abläuft.
		# Mehrfaches Treffen stapelt nicht, sondern setzt die Dauer zurück (apply_slow).
		var factor := 1.0
		if slow_time_left > 0.0:
			factor = slow_factor
			slow_time_left = maxf(0.0, slow_time_left - delta)
			if slow_time_left <= 0.0:
				slow_factor = 1.0
		if mark_time_left > 0.0:
			mark_time_left = maxf(0.0, mark_time_left - delta)
			if mark_time_left <= 0.0:
				mark_bonus = 0.0
				_update_mark_ring()
			else:
				_animate_mark_ring(delta)
		var current_speed := move_speed * factor
		progress += current_speed * delta
		if progress >= _path_length:
			progress = _path_length
			_reach_goal()
			return
		if _visual != null and _visual.has_model():
			_visual.set_slowed(slow_time_left > 0.0 and slow_factor < 1.0)
			if _anim_should_update():
				_anim_accum += delta
				_visual.advance(_anim_accum, current_speed, true)
				_anim_accum = 0.0
				_anim_updates += 1
				_emit_footsteps()
		# Leistung: Ausgeblendete Lebensbalken (unverletzte Gegner, Einstellung "aus") brauchen
		# keine Transform-Aktualisierung pro Frame; beim Einblenden richtet _update_health_bar() sie aus.
		if _health_bar != null and _health_bar.visible:
			_update_health_bar_position()
	elif _dying:
		_death_time += delta
		if _visual != null and _visual.has_model():
			_visual.advance(delta, 0.0, false)
		if _health_bar != null and _health_bar.visible:
			_update_health_bar_position()
		if _death_time >= _death_duration:
			_finish_death()


## Spielt fällige Schrittgeräusche an der Fußposition (an Fußkontakte der Ganganimation
## gekoppelt, nicht pro Frame). Sturmtruppen setzen im Schnee auf; AT-ST/AT-AT lassen
## schwere mechanische Schritte hören. Gelegentlich klirrt die Rüstung eines Trupplers.
func _emit_footsteps() -> void:
	var audio := AudioManager.instance
	if audio == null or _visual == null:
		return
	var steps := _visual.consume_steps()
	if steps <= 0:
		return
	for i in steps:
		match enemy_type:
			"atSt":
				audio.play("step_atst", global_position)
			"atAt":
				audio.play("step_atat", global_position)
			_:
				audio.play("step_snow", global_position + Vector3(0.0, 0.06, 0.0))
				if randf() < 0.22:
					audio.play("armor_clank", global_position + Vector3(0.0, 0.85, 0.0))


## Wendet die Original-Verlangsamung an: Faktor 0..1 und Dauer in Sekunden.
## Erneutes Treffen mit demselben Effekt stapelt nicht, sondern frischt die Dauer auf.
func apply_slow(factor: float, duration: float) -> void:
	if not _alive or duration <= 0.0 or factor >= 1.0:
		return
	slow_factor = clampf(factor, 0.05, 1.0)
	slow_time_left = duration


func is_slowed() -> bool:
	return _alive and slow_time_left > 0.0 and slow_factor < 1.0


## Aktueller Verlangsamungsfaktor (1.0, wenn nicht verlangsamt).
func get_slow_factor() -> float:
	return slow_factor if slow_time_left > 0.0 else 1.0


func get_slow_time_left() -> float:
	return slow_time_left


## Aktuelle Bewegungsgeschwindigkeit inklusive Verlangsamung (m/s).
func get_current_speed() -> float:
	return move_speed * get_slow_factor()


## Punkt auf dem Pfad bei der angegebenen Entfernung (für vorhergesagte Ziele).
func get_path_point_at(distance: float) -> Vector3:
	var path := get_parent() as Path3D
	if path == null or path.curve == null:
		return global_position
	var local := path.curve.sample_baked(clampf(distance, 0.0, path.curve.get_baked_length()), true)
	return path.global_transform * local


func get_path_length() -> float:
	return _path_length if _path_length > 0.0 else _get_path_length()


## Fügt Schaden zu (Zielmarkierung erhöht den Schaden). Gibt die tatsächlich
## verlorenen Lebenspunkte zurück (ohne Überkill) – Grundlage für Schadens-XP.
func take_damage(amount: float) -> float:
	last_damage_taken = 0.0
	if not _alive or amount <= 0.0:
		return 0.0
	if mark_time_left > 0.0 and mark_bonus > 0.0:
		amount *= 1.0 + mark_bonus
	var dealt := minf(amount, health)
	health = maxf(0.0, health - amount)
	last_damage_taken = dealt
	_update_health_bar()
	health_changed.emit(self, health, max_health)
	if health <= 0.0:
		_die()
	elif _visual != null and _visual.has_model():
		_visual.play_hit()
	return dealt


## Markiert den Gegner: er nimmt für die Dauer mehr Schaden von allen Türmen.
## Mehrfaches Markieren stapelt nicht – der stärkste Bonus und die längste Dauer zählen.
func apply_mark(bonus: float, duration: float) -> void:
	if not _alive or duration <= 0.0 or bonus <= 0.0:
		return
	if mark_time_left > 0.0:
		mark_bonus = maxf(mark_bonus, bonus)
		mark_time_left = maxf(mark_time_left, duration)
	else:
		mark_bonus = bonus
		mark_time_left = duration
	_update_mark_ring()


func is_marked() -> bool:
	return _alive and mark_time_left > 0.0 and mark_bonus > 0.0


func get_mark_bonus() -> float:
	return mark_bonus if mark_time_left > 0.0 else 0.0


func get_mark_time_left() -> float:
	return mark_time_left


## Stößt den Gegner auf dem Pfad zurück (Bosse nur halb so weit).
## Der Fortschritt fällt nie unter den Pfadanfang.
func push_back(distance: float) -> float:
	if not _alive or distance <= 0.0:
		return 0.0
	var usable := distance * (0.5 if boss else 1.0)
	var before := progress
	progress = maxf(0.0, progress - usable)
	return before - progress


## Lähmung: kurze, sehr starke Verlangsamung (Tempo 5 %).
func stun(duration: float) -> void:
	if not _alive or duration <= 0.0:
		return
	apply_slow(0.05, duration)


## Zeigt den Markierungsring (faul erzeugt, nur solange der Gegner markiert ist).
func _update_mark_ring() -> void:
	var show := is_marked()
	if show and _mark_ring == null:
		_ensure_mark_ring()
	if _mark_ring != null:
		_mark_ring.visible = show
		if show:
			_mark_ring_phase = 0.0
			_animate_mark_ring(0.0)


func _ensure_mark_ring() -> void:
	_mark_ring = MeshInstance3D.new()
	_mark_ring.name = "MarkRing"
	_mark_ring.mesh = HothGeometry.build_ring_mesh(0.82, 1.0, 24, 0.0, 2)
	_mark_ring_mat = StandardMaterial3D.new()
	_mark_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mark_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mark_ring_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_mark_ring_mat.albedo_color = Color(0.35, 0.88, 1.0, 0.80)
	_mark_ring_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mark_ring_mat.disable_receive_shadows = true
	_mark_ring.material_override = _mark_ring_mat
	_mark_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var r := maxf(radius, 0.32) * 1.55
	_mark_ring.scale = Vector3(r, 1.0, r)
	_mark_ring.position = Vector3(0.0, 0.12, 0.0)
	add_child(_mark_ring)


func _animate_mark_ring(delta: float) -> void:
	if _mark_ring == null or _mark_ring_mat == null or not _mark_ring.visible:
		return
	_mark_ring_phase += delta
	var pulse := 0.5 + 0.5 * sin(_mark_ring_phase * 9.0)
	_mark_ring_mat.albedo_color = Color(0.35, 0.88, 1.0, 0.55 + 0.35 * pulse)
	var base := maxf(radius, 0.32) * 1.55
	var sc := base * (1.0 + 0.06 * pulse)
	_mark_ring.scale = Vector3(sc, 1.0, sc)


func is_alive() -> bool:
	return _alive


## True, solange die Todesanimation läuft (Gegner ist nicht mehr angreifbar).
func is_dying() -> bool:
	return _dying


func get_type() -> String:
	return enemy_type


func get_display_name() -> String:
	return display_name


func get_armor() -> float:
	return armor


func is_boss() -> bool:
	return boss


func get_radius() -> float:
	return radius


func get_variant() -> int:
	return variant


func get_visual() -> EnemyVisual:
	return _visual


func get_death_duration() -> float:
	return _death_duration


## Einstellung "Lebensbalken immer anzeigen": auch unverletzte Gegner zeigen ihren Balken.
func set_always_show_health_bar(enabled: bool) -> void:
	always_show_health_bar = enabled
	if _alive:
		_update_health_bar()


## Einstellung "Lebensbalken anzeigen": aus = kein Balken über dem Gegner.
func set_show_health_bar(enabled: bool) -> void:
	show_health_bar = enabled
	if _alive:
		_update_health_bar()


func _die() -> void:
	if not _alive:
		return
	_alive = false
	var duration := 0.0
	if _visual != null and _visual.has_model():
		duration = _visual.play_death()
	_update_health_bar()
	if _mark_ring != null:
		_mark_ring.visible = false
	if duration <= 0.0:
		deactivate()
		died.emit(self)
		return
	_dying = true
	_death_time = 0.0
	_death_duration = duration
	set_physics_process(true)
	died.emit(self)


func _finish_death() -> void:
	if not _dying:
		return
	_dying = false
	deactivate()
	death_finished.emit(self)


func _reach_goal() -> void:
	if not _alive:
		return
	deactivate()
	reached_goal.emit(self)


func _get_path_length() -> float:
	var path := get_parent() as Path3D
	if path == null or path.curve == null:
		return 0.0
	return path.curve.get_baked_length()


func _update_health_bar() -> void:
	if _health_bar != null:
		_health_bar.visible = _alive and show_health_bar and (always_show_health_bar or health < max_health)
	if _health_fill != null:
		var ratio: float = clampf(health / max_health, 0.0, 1.0) if max_health > 0.0 else 0.0
		_health_fill.scale.x = maxf(ratio, 0.0001)
		_health_fill.position.x = -_health_fill_width * 0.5 * (1.0 - ratio)
		_health_fill.position.z = 0.02
	_update_health_bar_position()


## Kamera-Basis für die Lebensbalken-Ausrichtung, einmal je Physik-Tick berechnet.
static var _bar_basis_frame: int = -1
static var _bar_basis: Basis = Basis.IDENTITY
static var _bar_has_cam: bool = false


func _update_health_bar_position() -> void:
	if _health_bar == null:
		return
	var pos := global_position + Vector3(0.0, health_bar_height, 0.0)
	if _health_bar.visible and is_inside_tree():
		if Engine.is_in_physics_frame():
			var frame := Engine.get_physics_frames()
			if frame != _bar_basis_frame:
				_bar_basis_frame = frame
				var cam0 := get_viewport().get_camera_3d()
				_bar_has_cam = cam0 != null
				if cam0 != null:
					_bar_basis = cam0.global_transform.basis.orthonormalized()
			if _bar_has_cam:
				var s0 := _health_bar.scale
				_health_bar.global_transform = Transform3D(_bar_basis.scaled(s0), pos)
				return
		else:
			var cam := get_viewport().get_camera_3d()
			if cam != null:
				# Der Balken zeigt zur Kamera, damit die Füllung (Billboard, +Z-Versatz) auch bei
				# gedrehter Orbitkamera vor dem dunklen Hintergrund liegt.
				var s := _health_bar.scale
				_health_bar.global_transform = Transform3D(cam.global_transform.basis.orthonormalized().scaled(s), pos)
				return
	_health_bar.global_position = pos
