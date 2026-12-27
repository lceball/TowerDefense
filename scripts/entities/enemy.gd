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
## Bossphasenwechsel (1..4), jede Phase genau einmal.
signal boss_phase_changed(enemy: Enemy, phase: int)
## Schildzustand des Schildträgers ("active", "weakened", "disabled").
signal shield_state_changed(enemy: Enemy, state: String)

## Performance-LOD (nur echtes Fenster): Gegner außerhalb des Kamerakegels bewegen sich weiter,
## aber ihr Modell wird ausgeblendet und nicht animiert, bis sie wieder sichtbar sind.
## Headless (Tests) ist das LOD immer aus, damit Abläufe deterministisch bleiben.
static var visual_lod_enabled: bool = true
static var _lod_not_headless: int = -1
static var _lod_frame: int = -1
static var _lod_cam: Camera3D = null
static var _lod_planes: Array = []
static var _lod_cam_pos := Vector3.ZERO
## Ab dieser Entfernung zur Kamera: kein Schattenwurf, Animation mit 30 Hz (Schonung bei Massen).
const SHADOW_LOD_DISTANCE := 20.0

@export var base_health: float = 60.0
@export var base_speed: float = 2.2
@export var reward: int = 12
@export var damage_to_base: int = 1
@export var health_bar_height: float = 1.65

var health: float = 0.0
var max_health: float = 0.0
var move_speed: float = 0.0
var always_show_health_bar: bool = false

var enemy_type: String = ""
## Angriffsroute (RouteData-ID), auf deren Path3D dieser Gegner läuft.
var route_id: String = RouteData.DEFAULT_ROUTE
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

# --- Kampfsystem-Overhaul: Fraktion, Verhalten, Zustände ---------------------
var faction_id: String = EnemyFactionData.DEFAULT_FACTION_ID
var behavior: String = ""

# Späher: Ausweichmanöver (Tempo-Boost + laterale Visual-Auslenkung, Pfad unberührt).
var _dodge_time_left: float = 0.0
var _dodge_cooldown: float = 0.0
var _dodge_lock_left: float = 0.0
var _dodge_dir: float = 1.0
var _dodge_count: int = 0

# Schildträger: eigener Energieschild (puffert Schaden, überlastet bei 0).

var shield_state: String = ""
var shield_energy: float = 0.0
var shield_max_energy: float = 0.0
var _overload_time_left: float = 0.0

# Techniker: Reparaturreserve und Unterbrechungs-Timer.
var repair_reserve: float = 0.0
var repair_max_reserve: float = 0.0
var repairing: bool = false
var _repair_interrupt_left: float = 0.0

# Status-Timer (Ionen-Schwäche, Klon- und Klingenmarkierung).
var ion_weak_time: float = 0.0
var ion_mark_time: float = 0.0
var sabre_mark_time: float = 0.0

# Boss (AT-AT): Phase 1..4 und Verteidigungsschild in Phase 2.
var boss_phase: int = 1
var boss_shield_pool: float = 0.0
var boss_shield_max: float = 0.0
var boss_shield_active: bool = false
var _boss_shield_down_left: float = 0.0

const SHIELD_ABSORB_ACTIVE := 0.55
const SHIELD_ABSORB_WEAKENED := 0.25
const SHIELD_WEAKENED_RATIO := 0.35
const SHIELD_REGEN_ACTIVE := 6.0
const SHIELD_REGEN_WEAKENED := 11.0
const SHIELD_OVERLOAD_RESTORE_RATIO := 0.40

var _alive: bool = false
var _dying: bool = false
var _death_time: float = 0.0
var _death_duration: float = 0.0
var _path_length: float = 0.0
var _health_bar: Node3D
var _health_fill: MeshInstance3D
var _health_fill_width: float = 0.84
var _visual: EnemyVisual = null
var _lod_hidden: bool = false
var _lod_accum: float = 0.0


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


## Übernimmt Typ, Originalwerte und Modell eines Gegnertypen aus GameData.
## variant = 1 wählt beim Sturmtruppler das orange Kommando-Schulterstück.
## faction wählt das visuelle Fraktionsprofil (EnemyFactionData); leer = Standard (Hoth).
func configure(type: String, variant_id: int = -1, faction: String = "", route: String = "") -> void:
	if not GameData.is_enemy_type(type):
		return
	_ensure_nodes()
	enemy_type = type
	route_id = RouteData.normalize(route) if not route.is_empty() else RouteData.DEFAULT_ROUTE
	var def: Dictionary = GameData.enemy(type)
	base_health = float(def["hp"])
	base_speed = GameData.px(float(def["speed"]))
	reward = int(def["reward"])
	damage_to_base = int(def.get("leak", 1))
	armor = float(def.get("armor", 0.0))
	boss = bool(def.get("boss", false))
	radius = GameData.px(float(def["radius"]))
	display_name = str(def["name"])
	behavior = str(def.get("behavior", ""))
	faction_id = faction if not EnemyFactionData.get_faction(faction).is_empty() else EnemyFactionData.DEFAULT_FACTION_ID
	variant = clampi(variant_id, 0, 1) if variant_id >= 0 else 0
	if enemy_type != "stormtrooper":
		variant = 0
	if _visual != null:
		_visual.build(enemy_type, variant, faction_id)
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
	visible = true
	# --- Zustand der neuen Mechaniken zurücksetzen (Pool-freundlich) ------------
	_dodge_time_left = 0.0
	_dodge_cooldown = GameData.SCOUT_DODGE_FIRST
	_dodge_lock_left = 0.0
	_dodge_dir = 1.0
	_dodge_count = 0
	shield_state = ""
	shield_energy = 0.0
	shield_max_energy = 0.0
	_overload_time_left = 0.0
	repairing = false
	_repair_interrupt_left = 0.0
	repair_reserve = GameData.REPAIR_RESERVE if behavior == "technician" else 0.0
	repair_max_reserve = repair_reserve
	ion_weak_time = 0.0
	ion_mark_time = 0.0
	sabre_mark_time = 0.0
	boss_phase = 1
	boss_shield_max = GameData.BOSS_SHIELD_POOL if boss else 0.0
	boss_shield_pool = boss_shield_max
	boss_shield_active = false
	_boss_shield_down_left = 0.0
	if behavior == "shield":
		shield_max_energy = GameData.SHIELD_ENERGY * health_multiplier
		shield_energy = shield_max_energy
		shield_state = "active"
	_lod_hidden = false
	_lod_accum = 0.0
	if _visual != null:
		_visual.visible = true
		if _visual.has_model():
			_visual.reset()
		if behavior == "shield" and _visual.has_model():
			_visual.set_energy_shield("active", 1.0)
		if boss:
			_visual.set_boss_phase(1)
			_visual.set_boss_resistance(false)
	set_physics_process(true)
	_update_health_bar()


func deactivate() -> void:
	_alive = false
	_dying = false
	# Keine alten Pfad-/Routenbezüge im Pool behalten.
	route_id = ""
	slow_factor = 1.0
	slow_time_left = 0.0
	last_damage_taken = 0.0
	mark_time_left = 0.0
	mark_bonus = 0.0
	_update_mark_ring()
	_death_time = 0.0
	_death_duration = 0.0
	visible = false
	_dodge_time_left = 0.0
	repairing = false
	ion_weak_time = 0.0
	ion_mark_time = 0.0
	sabre_mark_time = 0.0
	set_physics_process(false)
	if _visual != null and _visual.has_model():
		_visual.reset()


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
		# Zielmarkierung (501st): Bonus und Ring laufen mit der Restzeit ab.
		if mark_time_left > 0.0:
			mark_time_left = maxf(0.0, mark_time_left - delta)
			if mark_time_left <= 0.0:
				mark_bonus = 0.0
				_update_mark_ring()
			else:
				_animate_mark_ring(delta)
		# --- Status-Timer (Ionenschwäche, Markierungen, Reparatur-Unterbrechung) -----
		if ion_weak_time > 0.0:
			ion_weak_time = maxf(0.0, ion_weak_time - delta)
		if ion_mark_time > 0.0:
			ion_mark_time = maxf(0.0, ion_mark_time - delta)
		if sabre_mark_time > 0.0:
			sabre_mark_time = maxf(0.0, sabre_mark_time - delta)
		if _repair_interrupt_left > 0.0:
			_repair_interrupt_left = maxf(0.0, _repair_interrupt_left - delta)
		# --- Verhaltensspezifika (Späher, Schildträger, Bossphase 2/3) ------------
		var speed_mult := 1.0
		if behavior == "scout":
			speed_mult = _update_scout_dodge(delta)
		elif behavior == "shield":
			_update_personal_shield(delta)
		if boss and boss_phase == 2:
			_update_boss_shield(delta)
		if boss and boss_phase >= 3:
			speed_mult *= GameData.BOSS_CRITICAL_SPEED_FACTOR
		var current_speed := move_speed * factor * speed_mult
		progress += current_speed * delta
		if progress >= _path_length:
			progress = _path_length
			_reach_goal()
			return
		if _visual != null and _visual.has_model():
			if _lod_should_show_visual():
				var far := _lod_is_far()
				_visual.set_shadow_lod(far)
				var vis_delta := delta
				if _lod_hidden:
					_lod_hidden = false
					_visual.visible = true
					vis_delta += minf(_lod_accum, 0.12)
					_lod_accum = 0.0
				# Weit sichtbare Gegner animieren mit 30 Hz weiter (Bewegung bleibt bei 60 Hz).
				if far and Engine.is_in_physics_frame() and (Engine.get_physics_frames() & 1) == 0:
					_lod_accum = minf(_lod_accum + delta, 0.08)
				else:
					vis_delta += minf(_lod_accum, 0.08)
					_lod_accum = 0.0
					_visual.set_slowed(slow_time_left > 0.0 and slow_factor < 1.0)
					_visual.set_status_marks(ion_weak_time > 0.0, sabre_mark_time > 0.0)
					_visual.advance(vis_delta, current_speed, true)
					_emit_footsteps()
			else:
				if not _lod_hidden:
					_lod_hidden = true
					_visual.visible = false
					_lod_accum = 0.0
				_lod_accum = minf(_lod_accum + delta, 0.12)
		_update_health_bar_position()
	elif _dying:
		_death_time += delta
		if _visual != null and _visual.has_model() and not _lod_hidden:
			_visual.advance(delta, 0.0, false)
		_update_health_bar_position()
		if _death_time >= _death_duration:
			_finish_death()


## Prüft einmal pro Physik-Frame den Kamerakegel (Cache für alle Gegner) und meldet,
## ob das Modell dieses Gegners animiert und gezeichnet werden muss.
func _lod_should_show_visual() -> bool:
	if not visual_lod_enabled or not Engine.is_in_physics_frame():
		return true
	if _lod_not_headless < 0:
		_lod_not_headless = 1 if DisplayServer.get_name() != "headless" else 0
	if _lod_not_headless == 0:
		return true
	var frame := Engine.get_physics_frames()
	if frame != _lod_frame:
		_lod_frame = frame
		var vp := get_viewport()
		_lod_cam = vp.get_camera_3d() if vp != null else null
		_lod_planes = _lod_cam.get_frustum() if _lod_cam != null else []
		_lod_cam_pos = _lod_cam.global_position if _lod_cam != null else Vector3.ZERO
	if _lod_cam == null:
		return true
	# Etwas außerhalb des Kegels bleibt das Modell noch sichtbar (kein Flackern am Rand).
	var point := global_position + Vector3(0.0, 0.9, 0.0)
	for entry in _lod_planes:
		var plane: Plane = entry
		if plane.distance_to(point) > 0.6:
			return false
	return true


## Wahr, wenn der Gegner weiter als SHADOW_LOD_DISTANCE von der Kamera entfernt ist.
func _lod_is_far() -> bool:
	if _lod_cam == null or _lod_not_headless != 1:
		return false
	return _lod_cam_pos.distance_squared_to(global_position) > SHADOW_LOD_DISTANCE * SHADOW_LOD_DISTANCE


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


## Aktuelle Bewegungsgeschwindigkeit inklusive Verlangsamung, Ausweichschub und
## Bossphase 3 (kritischer Zustand) in m/s.
func get_current_speed() -> float:
	var mult := 1.0
	if behavior == "scout" and _dodge_time_left > 0.0:
		mult = GameData.SCOUT_DODGE_BOOST
	if boss and boss_phase >= 3:
		mult *= GameData.BOSS_CRITICAL_SPEED_FACTOR
	return move_speed * get_slow_factor() * mult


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
	if boss:
		# Phasenwechsel anhand der LP-Schwelle (66 % / 33 % / 0 %), jede Phase einmal.
		_advance_boss_phase()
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


# =====================================================================================
#  Neue Gegnermechaniken (Kampfsystem-Overhaul)
# =====================================================================================

func get_behavior() -> String:
	return behavior


func get_faction_id() -> String:
	return faction_id


# --- Späher -------------------------------------------------------------------------

func _update_scout_dodge(delta: float) -> float:
	if _dodge_lock_left > 0.0:
		# Durch Machtstoß unterbrochen: kein neuer Ausweichschub, laufender klingt aus.
		_dodge_lock_left = maxf(0.0, _dodge_lock_left - delta)
		_dodge_cooldown = maxf(_dodge_cooldown, 0.3)
	if _dodge_time_left > 0.0:
		_dodge_time_left = maxf(0.0, _dodge_time_left - delta)
		if _dodge_time_left <= 0.0 and _visual != null and _visual.has_model():
			_visual.set_dodge(false)
		return GameData.SCOUT_DODGE_BOOST
	if _dodge_lock_left <= 0.0:
		_dodge_cooldown -= delta
		if _dodge_cooldown <= 0.0:
			_start_dodge()
			return GameData.SCOUT_DODGE_BOOST
	return 1.0


func _start_dodge() -> void:
	_dodge_count += 1
	_dodge_time_left = GameData.SCOUT_DODGE_DURATION
	_dodge_cooldown = GameData.SCOUT_DODGE_INTERVAL
	# Richtung alterniert; Variante dreht das Muster (Gruppen laufen nicht synchron).
	_dodge_dir = (1.0 if _dodge_count % 2 == 1 else -1.0) * (1.0 if variant % 2 == 0 else -1.0)
	if _visual != null and _visual.has_model():
		_visual.set_dodge(true, _dodge_dir)
	var audio := AudioManager.instance
	if audio != null:
		audio.play("scout_dash", global_position)


func is_dodging() -> bool:
	return _alive and _dodge_time_left > 0.0


func get_dodge_count() -> int:
	return _dodge_count


func get_dodge_time_left() -> float:
	return _dodge_time_left


func get_action_lock_left() -> float:
	return _dodge_lock_left


# --- Schildträger -------------------------------------------------------------------

func get_shield_state() -> String:
	return shield_state


func get_shield_energy() -> float:
	return shield_energy


func get_shield_max_energy() -> float:
	return shield_max_energy


func get_overload_time_left() -> float:
	return _overload_time_left


func _set_shield_state(state: String) -> void:
	if shield_state == state:
		return
	shield_state = state
	shield_state_changed.emit(self, state)


## Schildträger: Energieschild puffert einen Teil des Schadens (aktiv 55 %, geschwächt
## 25 %). Ionenangriffe ziehen das Vielfache an Energie (ion_drain_mult) und überlasten
## den Schild schnell. Rückgabe: { "absorbed", "through", "overloaded" }.
func absorb_personal_shield(raw_damage: float, ion_drain_mult: float = 1.0) -> Dictionary:
	if behavior != "shield" or shield_state == "" or shield_state == "disabled" or raw_damage <= 0.0:
		return {"absorbed": 0.0, "through": raw_damage, "overloaded": false}
	var ratio := SHIELD_ABSORB_ACTIVE if shield_state == "active" else SHIELD_ABSORB_WEAKENED
	var absorbed := raw_damage * ratio
	shield_energy = maxf(0.0, shield_energy - raw_damage * maxf(ion_drain_mult, 1.0))
	var overloaded := false
	if shield_energy <= 0.0:
		overloaded = _overload_personal_shield()
	elif shield_state == "active" and shield_energy <= shield_max_energy * SHIELD_WEAKENED_RATIO:
		_set_shield_state("weakened")
		if _visual != null and _visual.has_model():
			_visual.set_energy_shield("weakened", shield_energy / maxf(shield_max_energy, 1.0))
	else:
		if _visual != null and _visual.has_model():
			_visual.set_energy_shield(shield_state, shield_energy / maxf(shield_max_energy, 1.0))
	return {"absorbed": absorbed, "through": raw_damage - absorbed, "overloaded": overloaded}


## Zusätzlicher Schildentzug (z. B. Ionen-EMP). True, wenn der Schild überlastet wird.
func drain_personal_shield(amount: float) -> bool:
	if behavior != "shield" or shield_state == "" or shield_state == "disabled" or amount <= 0.0:
		return false
	shield_energy = maxf(0.0, shield_energy - amount)
	if shield_energy <= 0.0:
		return _overload_personal_shield()
	if shield_state == "active" and shield_energy <= shield_max_energy * SHIELD_WEAKENED_RATIO:
		_set_shield_state("weakened")
		if _visual != null and _visual.has_model():
			_visual.set_energy_shield("weakened", shield_energy / maxf(shield_max_energy, 1.0))
	else:
		if _visual != null and _visual.has_model():
			_visual.set_energy_shield(shield_state, shield_energy / maxf(shield_max_energy, 1.0))
	return false


func _overload_personal_shield() -> bool:
	_overload_time_left = GameData.SHIELD_OVERLOAD_TIME
	shield_energy = 0.0
	_set_shield_state("disabled")
	if _visual != null and _visual.has_model():
		_visual.set_energy_shield("disabled", 0.0)
	var audio := AudioManager.instance
	if audio != null:
		audio.play("shield_overload", global_position)
	return true


func _update_personal_shield(delta: float) -> void:
	if behavior != "shield" or shield_max_energy <= 0.0:
		return
	if shield_state == "disabled":
		_overload_time_left = maxf(0.0, _overload_time_left - delta)
		if _overload_time_left <= 0.0:
			shield_energy = shield_max_energy * SHIELD_OVERLOAD_RESTORE_RATIO
			_set_shield_state("active")
			if _visual != null and _visual.has_model():
				_visual.set_energy_shield("active", shield_energy / shield_max_energy)
			var audio := AudioManager.instance
			if audio != null:
				audio.play("shield_activate", global_position)
		return
	var regen := SHIELD_REGEN_ACTIVE if shield_state == "active" else SHIELD_REGEN_WEAKENED
	if shield_energy < shield_max_energy:
		shield_energy = minf(shield_max_energy, shield_energy + regen * delta)
		if shield_state == "weakened" and shield_energy >= shield_max_energy * SHIELD_WEAKENED_RATIO:
			_set_shield_state("active")
	if _visual != null and _visual.has_model():
		_visual.set_energy_shield(shield_state, shield_energy / maxf(shield_max_energy, 1.0))


# --- Techniker ----------------------------------------------------------------------

func get_repair_reserve() -> float:
	return repair_reserve


func get_repair_max_reserve() -> float:
	return repair_max_reserve


func is_repairing() -> bool:
	return repairing


func is_repair_interrupted() -> bool:
	return _repair_interrupt_left > 0.0


func get_repair_interrupt_left() -> float:
	return _repair_interrupt_left


## True, wenn der Techniker aktuell reparieren darf (lebt, Reserve, nicht unterbrochen).
func can_repair() -> bool:
	return _alive and behavior == "technician" and repair_reserve > 0.5 and _repair_interrupt_left <= 0.0


## Reparatur aktivieren/deaktivieren (Darstellung: Schweißstrahl + Reparaturhaltung).
func set_repairing(active: bool, target_pos: Vector3 = Vector3.ZERO) -> void:
	repairing = active and _alive
	if _visual != null and _visual.has_model():
		_visual.set_repairing(repairing, target_pos)


## Heilt ein Fahrzeug (nie über die maximalen LP hinaus). Rückgabe: geheilte LP.
func heal_from_repair(amount: float) -> float:
	if not _alive or amount <= 0.0:
		return 0.0
	var missing := max_health - health
	if missing <= 0.0:
		return 0.0
	var applied := minf(amount, missing)
	health += applied
	_update_health_bar()
	health_changed.emit(self, health, max_health)
	return applied


## Unterbricht laufende Aktionen: Reparaturen (repair_lock s) und Ausweichmanöver
## von Spähern (dodge_lock s).
func interrupt_actions(repair_lock: float, dodge_lock: float) -> void:
	if repair_lock > 0.0:
		_repair_interrupt_left = maxf(_repair_interrupt_left, repair_lock)
		if repairing:
			repairing = false
			if _visual != null and _visual.has_model():
				_visual.set_repairing(false)
	if dodge_lock > 0.0 and behavior == "scout":
		_dodge_lock_left = maxf(_dodge_lock_left, dodge_lock)
		_dodge_time_left = 0.0
		# Nach der Sperre nur kurze Erholung, damit der Späher nicht ewig passiv bleibt.
		_dodge_cooldown = minf(_dodge_cooldown, 0.35)
		if _visual != null and _visual.has_model():
			_visual.set_dodge(false)


# --- Status-Timer (Marken) ------------------------------------------------------------

func apply_ion_weak(duration: float) -> void:
	if _alive and duration > 0.0:
		ion_weak_time = maxf(ion_weak_time, duration)


func apply_ion_mark(duration: float) -> void:
	if _alive and duration > 0.0:
		ion_mark_time = maxf(ion_mark_time, duration)


func apply_sabre_mark(duration: float) -> void:
	if _alive and duration > 0.0:
		sabre_mark_time = maxf(sabre_mark_time, duration)


func is_ion_weak() -> bool:
	return _alive and ion_weak_time > 0.0


func has_ion_mark() -> bool:
	return _alive and ion_mark_time > 0.0


func has_sabre_mark() -> bool:
	return _alive and sabre_mark_time > 0.0


func get_ion_weak_left() -> float:
	return ion_weak_time


# --- Boss (AT-AT) ---------------------------------------------------------------------

func get_boss_phase() -> int:
	return boss_phase


func get_boss_shield_pool() -> float:
	return boss_shield_pool


func get_boss_shield_max() -> float:
	return boss_shield_max


func is_boss_shield_active() -> bool:
	return boss and boss_phase == 2 and boss_shield_active


func get_boss_shield_down_left() -> float:
	return _boss_shield_down_left


## Prüft die LP-Schwellen (66 % / 33 % / 0 %) und wechselt höchstens eine Phase je Aufruf.
## Jede Phase wird genau einmal ausgelöst (boss_phase steigt monoton 1 -> 2 -> 3 -> 4).
func _advance_boss_phase() -> void:
	if not boss or max_health <= 0.0:
		return
	var ratio := health / max_health
	if health <= 0.0:
		_set_boss_phase(4)
	elif boss_phase == 1 and ratio <= GameData.BOSS_PHASE2_RATIO:
		_set_boss_phase(2)
	elif boss_phase == 2 and ratio <= GameData.BOSS_PHASE3_RATIO:
		_set_boss_phase(3)


func _set_boss_phase(phase: int) -> void:
	if phase <= boss_phase:
		return
	boss_phase = clampi(phase, 1, 4)
	if boss_phase == 2:
		boss_shield_active = true
		boss_shield_pool = boss_shield_max
		_boss_shield_down_left = 0.0
	elif boss_phase >= 3:
		boss_shield_active = false
		boss_shield_pool = 0.0
		_boss_shield_down_left = 0.0
	if _visual != null and _visual.has_model():
		_visual.set_boss_phase(boss_phase)
		_visual.set_boss_resistance(boss_shield_active, 1.0 if boss_shield_active else 0.0)
	boss_phase_changed.emit(self, boss_phase)


## Boss Phase 2: Verteidigungsschild reduziert Schaden um 45 % und verbraucht Pool.
## Rückgabe: { "absorbed", "through", "broke" }.
func absorb_boss_shield(raw_damage: float, ion_drain_mult: float = 1.0) -> Dictionary:
	if not boss or boss_phase != 2 or not boss_shield_active or raw_damage <= 0.0:
		return {"absorbed": 0.0, "through": raw_damage, "broke": false}
	var absorbed := raw_damage * GameData.BOSS_SHIELD_REDUCTION
	boss_shield_pool = maxf(0.0, boss_shield_pool - raw_damage * maxf(ion_drain_mult, 1.0) * 0.85)
	var broke := false
	if boss_shield_pool <= 0.0:
		broke = true
		_break_boss_shield()
	if _visual != null and _visual.has_model():
		_visual.set_boss_resistance(boss_shield_active, boss_shield_pool / maxf(boss_shield_max, 1.0))
	return {"absorbed": absorbed, "through": raw_damage - absorbed, "broke": broke}


## Zusätzlicher Schildentzug am Boss (Ionen-EMP). True, wenn das Schild zusammenbricht.
func drain_boss_shield(amount: float) -> bool:
	if not boss or boss_phase != 2 or not boss_shield_active or amount <= 0.0:
		return false
	boss_shield_pool = maxf(0.0, boss_shield_pool - amount)
	if boss_shield_pool <= 0.0:
		_break_boss_shield()
		return true
	if _visual != null and _visual.has_model():
		_visual.set_boss_resistance(true, boss_shield_pool / maxf(boss_shield_max, 1.0))
	return false


func _break_boss_shield() -> void:
	boss_shield_active = false
	boss_shield_pool = 0.0
	_boss_shield_down_left = GameData.BOSS_SHIELD_DOWN_TIME
	if _visual != null and _visual.has_model():
		_visual.set_boss_resistance(false, 0.0)


func _update_boss_shield(delta: float) -> void:
	if boss_shield_active:
		return
	if _boss_shield_down_left > 0.0:
		_boss_shield_down_left = maxf(0.0, _boss_shield_down_left - delta)
		var progress := 1.0 - clampf(_boss_shield_down_left / GameData.BOSS_SHIELD_DOWN_TIME, 0.0, 1.0)
		boss_shield_pool = GameData.BOSS_SHIELD_RECHARGE_POOL * progress
		if _boss_shield_down_left <= 0.0:
			boss_shield_active = true
			boss_shield_pool = GameData.BOSS_SHIELD_RECHARGE_POOL
	if _visual != null and _visual.has_model():
		_visual.set_boss_resistance(boss_shield_active, boss_shield_pool / maxf(boss_shield_max, 1.0))


func is_alive() -> bool:
	return _alive


## True, solange die Todesanimation läuft (Gegner ist nicht mehr angreifbar).
func is_dying() -> bool:
	return _dying


func get_type() -> String:
	return enemy_type


## Route (RouteData-ID), der dieser Gegner zugewiesen ist.
func get_route_id() -> String:
	return route_id


## Setzt die Route vor dem Aktivieren (nach configure/acquirte, vor activate).
func set_route(route: String) -> void:
	route_id = RouteData.normalize(route)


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


func _die() -> void:
	if not _alive:
		return
	# Boss: Phase 4 (Zerstörung) auslösen, bevor die Todesanimation startet.
	if boss:
		_advance_boss_phase()
	_alive = false
	repairing = false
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
		_health_bar.visible = _alive and (always_show_health_bar or health < max_health)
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
	if _health_bar == null or not _health_bar.visible:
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
