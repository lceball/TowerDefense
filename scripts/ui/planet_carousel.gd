class_name PlanetCarousel
extends Node3D
## Modul fuer das dreikoerperige holografische Planetensystem.
##
## Verwaltet die drei PlanetProjection-Instanzen (Hoth + zwei Platzhalter),
## ihre raeumlichen Slots in System- und Fokusansicht und die cineastische
## Wechselanimation: der alte Aktive sinkt zurueck, der neue steigt aus der
## Tiefe ins Zentrum, waechst und erhaelt volle Projektionsenergie.
## Die Klasse ist passiv: GalaxySelection ruft advance(delta) und steuert
## Aktivierungs-Reveal sowie den Zoomfaktor.

const PLANET_SCENE := preload("res://scenes/galaxy/planet_projection.tscn")

# Slots in Weltkoordinaten (Kamera blickt entlang -Z, leicht schraeg von oben).
const OVERVIEW_ACTIVE_POS := Vector3(0.0, 1.24, 0.30)
const OVERVIEW_LEFT_POS := Vector3(-2.22, 1.48, -0.85)
const OVERVIEW_RIGHT_POS := Vector3(2.22, 1.62, -0.95)
const OVERVIEW_FLANK_SCALE := 0.82

const ZOOM_ACTIVE_POS := Vector3(0.0, 0.92, 0.0)
const ZOOM_LEFT_POS := Vector3(-2.34, 1.52, -1.25)
const ZOOM_RIGHT_POS := Vector3(2.14, 1.44, -1.20)
const ZOOM_FLANK_SCALE := 0.46

const SWITCH_REDUCE_FACTOR := 0.35

var _order: Array[String] = []
var _planets: Dictionary = {}
var _profiles: Dictionary = {}
var _current: Dictionary = {}
var _from: Dictionary = {}
var _active_id := ""
var _zoom_mode := false
var _zoom_display := 1.0
var _global_reveal := 1.0
var _blend := 1.0
var _blend_duration := 0.0
var _blend_elapsed := 0.0
var _switching_from := ""
var _was_active_in_zoom := false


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
	_current.clear()
	for id in _order:
		_current[id] = _target_pose(id)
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


## Setzt das Layout (Systemansicht oder Fokusansicht) mit weichem Uebergang.
## duration <= 0 oder reduce_motion sprungt sofort in den Zielzustand.
func set_layout(active_id_value: String, zoomed: bool, duration: float, reduce_motion: bool = false) -> void:
	if not _planets.has(active_id_value):
		return
	var prev_active := _active_id
	var prev_zoom := _zoom_mode
	_switching_from = prev_active
	_was_active_in_zoom = prev_zoom
	_active_id = active_id_value
	_zoom_mode = zoomed
	_zoom_display = 1.0
	_from.clear()
	for id in _order:
		_from[id] = (_current.get(id, _target_pose(id)) as Dictionary).duplicate(true)
	if duration <= 0.0 or reduce_motion:
		_blend = 1.0
		_blend_duration = 0.0
		_blend_elapsed = 0.0
		for id in _order:
			_current[id] = _target_pose(id)
			_apply_pose(id)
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
			var pose := _target_pose(id)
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
	for id in _order:
		_current[id] = _target_pose(id)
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
		var from_pose: Dictionary = _from.get(id, _target_pose(id))
		var to_pose: Dictionary = _target_pose(id)
		var f_pos: Vector3 = from_pose.get("pos", Vector3.ZERO)
		var t_pos: Vector3 = to_pose.get("pos", Vector3.ZERO)
		var pos := f_pos.lerp(t_pos, e)
		var became_active := id == _active_id and _switching_from != _active_id
		var left_active := id == _switching_from and _switching_from != _active_id
		var became_zoom := _zoom_mode and not _was_active_in_zoom and id == _active_id
		if became_active or became_zoom:
			pos.y += arc * 0.26
			pos.z += arc * 0.30
		elif left_active or (_zoom_mode != _was_active_in_zoom and id != _active_id):
			pos.y -= arc * 0.20
			pos.z -= arc * 0.34
		var pose := {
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


func _target_pose(id: String) -> Dictionary:
	var profile: Dictionary = _profiles.get(id, {})
	var overview_scale := float(profile.get("overview_scale", 0.84))
	var zoom_scale := float(profile.get("zoom_scale", 1.40))
	# Reihenfolge der Nebenplaneten untereinander: der erste nicht-aktive Koerper
	# liegt links, der zweite rechts (unabhaengig davon, wo der aktive steht).
	var flank_index := 0
	for other in _order:
		if other == id:
			break
		if other != _active_id:
			flank_index += 1
	var is_active := id == _active_id
	if not _zoom_mode:
		if is_active:
			return {
				"pos": OVERVIEW_ACTIVE_POS,
				"scale": overview_scale,
				"focus": 1.0,
				"energy": 1.0,
				"reveal": 1.0,
			}
		var left := flank_index == 0
		return {
			"pos": OVERVIEW_LEFT_POS if left else OVERVIEW_RIGHT_POS,
			"scale": overview_scale * OVERVIEW_FLANK_SCALE,
			"focus": 0.30,
			"energy": 0.52,
			"reveal": 0.82,
		}
	if is_active:
		return {
			"pos": ZOOM_ACTIVE_POS,
			"scale": zoom_scale * _zoom_display,
			"focus": 1.0,
			"energy": 1.26,
			"reveal": 1.0,
		}
	var left_z := flank_index == 0
	return {
		"pos": ZOOM_LEFT_POS if left_z else ZOOM_RIGHT_POS,
		"scale": overview_scale * ZOOM_FLANK_SCALE,
		"focus": 0.16,
		"energy": 0.36,
		"reveal": 0.72,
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
