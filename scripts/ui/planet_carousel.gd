class_name PlanetCarousel
extends Node3D
## Modul fuer das dreikoerperige holografische Planetensystem.
##
## Verwaltet die drei PlanetProjection-Instanzen (Hoth + zwei Platzhalter) auf
## einem horizontalen Karussell-Ring: der aktive Koerper steht vorne in der
## Mitte, der naechste (zyklisch) rechts, der vorherige links. Ein Wechsel
## dreht die Auswahl als Ganzes nach links oder rechts: der neue Koerper
## schwenkt von seiner Flanke ins Zentrum, der alte wandert zur Gegenseite und
## der dritte umlaeuft die Rueckseite des Rings. So wird nicht getauscht,
## sondern die Auswahl dreht sich sichtbar weiter.
## Die Klasse ist passiv: GalaxySelection ruft advance(delta) und steuert
## Aktivierungs-Reveal sowie den Zoomfaktor.

const PLANET_SCENE := preload("res://scenes/galaxy/planet_projection.tscn")

# Slots in Weltkoordinaten (Kamera blickt entlang -Z, leicht schraeg von oben).
const OVERVIEW_ACTIVE_POS := Vector3(0.0, 1.24, 0.30)
const OVERVIEW_LEFT_POS := Vector3(-2.22, 1.48, -0.85)
const OVERVIEW_RIGHT_POS := Vector3(2.22, 1.62, -0.95)
const OVERVIEW_FLANK_SCALE := 0.68
const OVERVIEW_WRAP_DEPTH := 1.35

const ZOOM_ACTIVE_POS := Vector3(0.0, 0.92, 0.0)
const ZOOM_LEFT_POS := Vector3(-2.34, 1.52, -1.25)
const ZOOM_RIGHT_POS := Vector3(2.14, 1.44, -1.20)
const ZOOM_FLANK_SCALE := 0.46
const ZOOM_WRAP_DEPTH := 1.55

## Der umlaufende Koerper schrumpft und dimmt auf der Rueckseite des Rings.
const WRAP_SHRINK := 0.42
## Leichte Anhebung auf dem vorderen Bogen (Flanke <-> Zentrum).
const FRONT_ARC_LIFT := 0.10
const WRAP_ARC_LIFT := 0.14

const SWITCH_REDUCE_FACTOR := 0.35

var _order: Array[String] = []
var _planets: Dictionary = {}
var _profiles: Dictionary = {}
var _current: Dictionary = {}
## Zielslot je Koerper: 0 = Zentrum, -1 = linke Flanke, +1 = rechte Flanke.
var _slot: Dictionary = {}
var _from_slot: Dictionary = {}
var _to_slot: Dictionary = {}
var _from_pose: Dictionary = {}
var _to_pose: Dictionary = {}
var _active_id := ""
var _zoom_mode := false
var _zoom_display := 1.0
var _global_reveal := 1.0
var _blend := 1.0
var _blend_duration := 0.0
var _blend_elapsed := 0.0
var _carousel_move := false
var _from_zoom := false
var _last_direction := 0


func setup(progress: CampaignProgress = null) -> void:
	for raw in GalaxyPlanetData.bodies():
		var def: Dictionary = raw
		var id := str(def.get("id", ""))
		var profile := GalaxyPlanetData.planet_profile(id)
		var planet := PLANET_SCENE.instantiate() as PlanetProjection
		planet.name = "Planet_%s" % id
		add_child(planet)
		planet.configure(id, profile)
		planet.set_process(true)
		if id == GalaxyPlanetData.PLANET_ID:
			planet.refresh_markers(progress)
		_order.append(id)
		_planets[id] = planet
		_profiles[id] = profile
	_active_id = _order[0] if not _order.is_empty() else ""
	_zoom_mode = false
	_blend = 1.0
	_global_reveal = 1.0
	_zoom_display = 1.0
	_last_direction = 0
	_carousel_move = false
	_current.clear()
	for id in _order:
		_slot[id] = _target_slot(id)
	for id in _order:
		_current[id] = _pose_for_slot(id, float(_slot[id]))
		_apply_pose(id)


func planet_ids() -> Array[String]:
	return _order.duplicate()


func get_planet(planet_id: String) -> PlanetProjection:
	return _planets.get(planet_id) as PlanetProjection


func active_id() -> String:
	return _active_id


func active_planet() -> PlanetProjection:
	return get_planet(_active_id)


func is_zoom_mode() -> bool:
	return _zoom_mode


func zoom_display() -> float:
	return _zoom_display


func is_transitioning() -> bool:
	return _blend < 0.999


## Letzte Drehrichtung der Auswahl: +1 = naechster Koerper kommt von rechts
## (Auswahl dreht nach links), -1 = vorheriger kommt von links, 0 = kein Wechsel.
func last_direction() -> int:
	return _last_direction


## Aktueller Slot eines Koerpers (0 = Zentrum, -1 = links, +1 = rechts).
func slot_of(planet_id: String) -> int:
	return int(_slot.get(planet_id, 0))


## Drehrichtung, in der planet_id am kuerzesten ins Zentrum kommt:
## +1 = weiter (von rechts), -1 = zurueck (von links), 0 = bereits aktiv.
func direction_to(planet_id: String) -> int:
	if planet_id == _active_id or not _planets.has(planet_id):
		return 0
	var n := _order.size()
	if n <= 1:
		return 0
	var a := _order.find(_active_id)
	var t := _order.find(planet_id)
	if a < 0 or t < 0:
		return 0
	var fwd := posmod(t - a, n)
	var back := posmod(a - t, n)
	if fwd == back:
		return 0
	return 1 if fwd < back else -1


## Setzt das Layout (Systemansicht oder Fokusansicht) mit weichem Uebergang.
## direction: +1/-1 erzwingt die Drehrichtung des Karussells (z. B. Pfeiltasten,
## Rad, Weiter/Zurueck); 0 waehlt bei aktivem Wechsel den kuerzesten Weg.
## duration <= 0 oder reduce_motion springt sofort in den Zielzustand.
func set_layout(active_id_value: String, zoomed: bool, duration: float, reduce_motion: bool = false, direction: int = 0) -> void:
	if not _planets.has(active_id_value):
		return
	if _blend < 0.999:
		snap()
	var active_changed := active_id_value != _active_id
	var dir := 0
	if active_changed:
		dir = signi(direction)
		if dir == 0:
			dir = direction_to(active_id_value)
		if dir == 0:
			dir = 1
	_last_direction = dir
	_from_zoom = _zoom_mode
	_active_id = active_id_value
	_zoom_mode = zoomed
	_zoom_display = 1.0
	var old_slots := {}
	for id in _order:
		old_slots[id] = int(_slot.get(id, _target_slot(id)))
	_from_slot.clear()
	_to_slot.clear()
	_from_pose.clear()
	_to_pose.clear()
	for id in _order:
		var from_s := float(old_slots[id])
		var to_s := from_s - float(dir)
		_from_pose[id] = (_current.get(id, {}) as Dictionary).duplicate(true)
		_from_slot[id] = from_s
		_to_slot[id] = to_s
		_to_pose[id] = _pose_for_slot(id, to_s)
		_slot[id] = int(round(to_s))
	_carousel_move = dir != 0
	if duration <= 0.0 or reduce_motion:
		snap()
		return
	_blend = 0.0
	_blend_duration = duration
	_blend_elapsed = 0.0


## Zoomfaktor (1.0..1.3) fuer den aktiven Planeten in der Fokusansicht.
## Wird weich von GalaxySelection vorgegeben; Marker und Verbindungslinie
## folgen automatisch, weil alles im Planeten-Pivot skaliert ist.
func set_zoom_display(value: float) -> void:
	_zoom_display = clampf(value, 1.0, 1.32)
	if _blend >= 0.999 and _zoom_mode:
		for id in _order:
			var pose := _pose_for_slot(id, float(_slot.get(id, _target_slot(id))))
			_current[id] = pose
			_apply_pose(id)


## Aktivierungs-Reveal (Projektor baut die Planeten auf): 0..1.
func set_global_reveal(value: float) -> void:
	_global_reveal = clampf(value, 0.0, 1.0)
	for id in _order:
		_apply_pose(id)


## Springt in den Endzustand der laufenden Wechselanimation (Tests/QA).
func snap() -> void:
	_blend = 1.0
	_blend_elapsed = _blend_duration
	_carousel_move = false
	for id in _order:
		_slot[id] = _target_slot(id)
	for id in _order:
		_current[id] = _pose_for_slot(id, float(_slot[id]))
		_apply_pose(id)


func advance(delta: float) -> void:
	if _blend >= 0.999:
		return
	_blend_elapsed += delta
	var t := clampf(_blend_elapsed / maxf(_blend_duration, 0.001), 0.0, 1.0)
	_blend = t
	var e := t * t * (3.0 - 2.0 * t)
	var arc := sin(e * PI)
	for id in _order:
		var pose: Dictionary
		if _carousel_move:
			# Alle Koerper wandern gleichsinnig um den Ring; der umlaufende
			# Koerper passiert die Rueckseite hinter dem Zentrum.
			var s := lerpf(float(_from_slot.get(id, 0.0)), float(_to_slot.get(id, 0.0)), e)
			pose = _pose_for_slot(id, s)
			if absf(s) <= 1.0 and int(round(float(_to_slot.get(id, 0)))) == 0:
				var p: Vector3 = pose.get("pos", Vector3.ZERO)
				p.y += arc * 0.08
				pose["pos"] = p
		else:
			var from_pose: Dictionary = _from_pose.get(id, _to_pose.get(id, {}))
			var to_pose: Dictionary = _to_pose.get(id, {})
			var f_pos: Vector3 = from_pose.get("pos", Vector3.ZERO)
			var t_pos: Vector3 = to_pose.get("pos", Vector3.ZERO)
			var pos := f_pos.lerp(t_pos, e)
			var became_zoom := _zoom_mode and not _from_zoom and id == _active_id
			var left_zoom := not _zoom_mode and _from_zoom and id == _active_id
			if became_zoom:
				pos.y += arc * 0.26
				pos.z += arc * 0.30
			elif left_zoom or (_zoom_mode != _from_zoom and id != _active_id):
				pos.y -= arc * 0.20
				pos.z -= arc * 0.34
			pose = {
				"pos": pos,
				"scale": lerpf(float(from_pose.get("scale", 0.8)), float(to_pose.get("scale", 0.8)), e),
				"focus": lerpf(float(from_pose.get("focus", 0.0)), float(to_pose.get("focus", 0.0)), e),
				"energy": lerpf(float(from_pose.get("energy", 0.6)), float(to_pose.get("energy", 1.0)), e),
				"reveal": lerpf(float(from_pose.get("reveal", 1.0)), float(to_pose.get("reveal", 1.0)), e),
			}
		_current[id] = pose
		_apply_pose(id)
	if t >= 1.0:
		snap()


## Zielslot relativ zum aktiven Koerper: naechster rechts (+1), vorheriger links (-1).
func _target_slot(id: String) -> int:
	var n := _order.size()
	if n <= 1:
		return 0
	var a := _order.find(_active_id)
	var i := _order.find(id)
	if a < 0 or i < 0:
		return 0
	return wrapi(i - a, -1, n - 1)


## Pose fuer einen (auch gebrochenen) Karussell-Slot s. Der Ring ist periodisch
## mit drei Plaetzen: s in [-1, 1] liegt auf dem vorderen Bogen, |s| in (1, 2]
## beschreibt den Umlauf ueber die Rueckseite zur gegenueberliegenden Flanke.
func _pose_for_slot(id: String, s: float) -> Dictionary:
	var profile: Dictionary = _profiles.get(id, {})
	var overview_scale := float(profile.get("overview_scale", 0.84))
	var zoom_scale := float(profile.get("zoom_scale", 1.40))
	var flank_factor := ZOOM_FLANK_SCALE if _zoom_mode else OVERVIEW_FLANK_SCALE
	var flank_scale := overview_scale * flank_factor
	var active_pos := ZOOM_ACTIVE_POS if _zoom_mode else OVERVIEW_ACTIVE_POS
	var left_pos := ZOOM_LEFT_POS if _zoom_mode else OVERVIEW_LEFT_POS
	var right_pos := ZOOM_RIGHT_POS if _zoom_mode else OVERVIEW_RIGHT_POS
	var wrap_depth := ZOOM_WRAP_DEPTH if _zoom_mode else OVERVIEW_WRAP_DEPTH
	var active_scale := zoom_scale * _zoom_display if _zoom_mode else overview_scale
	var active_energy := 1.26 if _zoom_mode else 1.0
	var flank_focus := 0.16 if _zoom_mode else 0.30
	var flank_energy := 0.36 if _zoom_mode else 0.52
	var flank_reveal := 0.72 if _zoom_mode else 0.82

	if absf(s) > 1.0:
		# Rueckseite des Karussells: von der Flanke zur gegenueberliegenden Flanke,
		# nach hinten abgesenkt, kleiner und dimmer.
		var side := signf(s)
		var w := clampf(absf(s) - 1.0, 0.0, 1.0)
		var start_pos := left_pos if side < 0.0 else right_pos
		var end_pos := right_pos if side < 0.0 else left_pos
		var dip := sin(w * PI)
		var pos := start_pos.lerp(end_pos, w)
		pos.y += WRAP_ARC_LIFT * dip
		pos.z -= wrap_depth * dip
		return {
			"pos": pos,
			"scale": flank_scale * (1.0 - WRAP_SHRINK * dip),
			"focus": flank_focus * (1.0 - 0.55 * dip),
			"energy": flank_energy * (1.0 - 0.50 * dip),
			"reveal": flank_reveal,
		}

	# Vorderer Bogen: Flanke (-1/+1) <-> Zentrum (0).
	var e := clampf(absf(s), 0.0, 1.0)
	var center_w := 1.0 - e
	var flank_pos := left_pos if s < 0.0 else right_pos
	var pos := flank_pos.lerp(active_pos, center_w)
	pos.y += FRONT_ARC_LIFT * sin(e * PI)
	return {
		"pos": pos,
		"scale": lerpf(flank_scale, active_scale, center_w),
		"focus": lerpf(flank_focus, 1.0, center_w),
		"energy": lerpf(flank_energy, active_energy, center_w),
		"reveal": lerpf(flank_reveal, 1.0, center_w),
	}


func _apply_pose(id: String) -> void:
	var planet: PlanetProjection = _planets.get(id) as PlanetProjection
	if planet == null:
		return
	var pose: Dictionary = _current.get(id, {})
	var grow := 0.86 + 0.14 * _global_reveal
	planet.position = pose.get("pos", Vector3.ZERO)
	planet.scale = Vector3.ONE * float(pose.get("scale", 1.0)) * grow
	planet.set_focus(float(pose.get("focus", 0.0)))
	planet.set_energy(float(pose.get("energy", 0.6)))
	planet.set_reveal(float(pose.get("reveal", 1.0)) * _global_reveal)
