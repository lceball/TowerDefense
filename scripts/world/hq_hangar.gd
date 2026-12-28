class_name HQHangar
extends Node3D
## Interaktive Venator-Kommandobrücke des HQ-Hubs (Phase 5).
## Die komplette 3D-Welt kommt aus `VenatorWindow` – derselben Klasse, die auch das
## Hauptmenü bebildert. `HQHangar` ergänzt die vier bestehenden Einheitenmodelle auf den
## Podesten, die Stationsanker, Hover-/Aktiv-Hervorhebung und die Kamera-Fokussierung.
## Keine Physics, keine zweite Planetenauswahl; alle Daten liefert weiterhin das HQ.

const STATION_IDS: Array[String] = ["strategy_table", "briefing", "units", "ship"]
const UNIT_ORDER: Array[String] = ["ahsoka", "anakin", "clone_trooper", "clone_heavy"]
const CAMERA_POS := Vector3(0.0, 4.7, 9.9)
const CAMERA_LOOK := Vector3(0.0, 2.15, -5.0)
const CAMERA_FOV := 60.0
const SHIP_POS := Vector3(7.2, 3.4, -88.0)
const STATION_ANCHORS := {
	"strategy_table": Vector3(0.0, 2.35, -2.45),
	"briefing": Vector3(-8.05, 2.15, -4.35),
	"units": Vector3(8.45, 1.95, -3.45),
	"ship": Vector3(4.45, 2.25, -8.15),
}
const STATION_ANCHORS_FALLBACK := {
	"strategy_table": Vector3(0.0, 2.35, -2.45),
	"briefing": Vector3(-8.05, 2.15, -4.35),
	"units": Vector3(8.45, 1.95, -3.45),
	"ship": Vector3(4.45, 2.25, -8.15),
}

var _bridge: VenatorWindow
var _unit_models: Array[TowerVisual] = []
var _unit_holders: Array[Node3D] = []
var _hover_station: String = ""
var _active_station: String = ""
var _reduce_motion: bool = false
var _glow_enabled: bool = true
var _particles_enabled: bool = true
var _built: bool = false


func _ready() -> void:
	_ensure_built()


func _ensure_built() -> void:
	if _built:
		return
	_built = true
	_bridge = VenatorWindow.new()
	_bridge.name = "VenatorBridge"
	add_child(_bridge)
	_bridge.set_reduce_motion(_reduce_motion)
	_bridge.set_glow_enabled(_glow_enabled)
	_bridge.set_effects_enabled(_particles_enabled)
	_bridge.set_hover_station("")
	_bridge.set_active_station("")
	_build_units()


## Vier bestehende TowerVisual-Modelle auf den Einheiten-Sockeln der Brücke.
func _build_units() -> void:
	_ensure_bridge()
	var pedestals := _bridge.get_unit_pedestals()
	var yaws := _bridge.get_unit_pedestal_yaws()
	for i in UNIT_ORDER.size():
		if i >= pedestals.size():
			break
		var type_id := UNIT_ORDER[i]
		var holder := Node3D.new()
		holder.name = "Unit_%s" % type_id
		holder.position = pedestals[i]
		holder.rotation.y = deg_to_rad(yaws[i] if i < yaws.size() else 140.0)
		add_child(holder)
		var visual := TowerVisual.new()
		visual.name = "Model"
		holder.add_child(visual)
		visual.scale = Vector3(0.82, 0.82, 0.82)
		visual.build(type_id, 1)
		visual.advance(0.0)
		_unit_holders.append(holder)
		_unit_models.append(visual)


func _ensure_bridge() -> void:
	if _bridge == null:
		_ensure_built()


func get_bridge() -> VenatorWindow:
	_ensure_bridge()
	return _bridge


func get_camera() -> Camera3D:
	_ensure_bridge()
	return _bridge.get_camera()


func get_environment() -> Environment:
	_ensure_bridge()
	return _bridge.get_environment()


func get_ship() -> HQShip:
	_ensure_bridge()
	return _bridge.get_ship()


func get_unit_models() -> Array[TowerVisual]:
	_ensure_bridge()
	return _unit_models


func get_unit_holders() -> Array[Node3D]:
	return _unit_holders


func get_unit_type_for_order(index: int) -> String:
	if index < 0 or index >= UNIT_ORDER.size():
		return ""
	return UNIT_ORDER[index]


func get_static_triangle_count() -> int:
	_ensure_bridge()
	return _bridge.get_static_triangle_count()


func get_light_count() -> int:
	_ensure_bridge()
	return _bridge.get_light_count()


func get_multimesh_count() -> int:
	_ensure_bridge()
	return _bridge.get_multimesh_count()


func get_crew_count() -> int:
	_ensure_bridge()
	return _bridge.get_crew_count()


func get_audio_emitters_hint() -> Dictionary:
	_ensure_bridge()
	return _bridge.get_audio_emitters_hint()


func get_station_anchor(station_id: String) -> Vector3:
	if STATION_ANCHORS.has(station_id):
		return STATION_ANCHORS[station_id]
	return Vector3.ZERO


func set_hover_station(station_id: String) -> void:
	_hover_station = station_id
	_ensure_bridge()
	_bridge.set_hover_station(station_id)


func set_active_station(station_id: String) -> void:
	_active_station = station_id
	_ensure_bridge()
	_bridge.set_active_station(station_id)


## Führt die HQ-Kamera zu einer Station oder zurück zur Übersicht.
func fly_to_station(station_id: String, animated: bool = true, duration: float = 0.7) -> void:
	_ensure_bridge()
	var anchor := "overview"
	match station_id:
		"strategy_table":
			anchor = "projector"
		"briefing":
			anchor = "briefing"
		"units":
			anchor = "units"
		"ship":
			anchor = "ship"
	var headless := DisplayServer.get_name() == "headless"
	_bridge.fly_to(anchor, duration, animated and not headless and not _reduce_motion)


func set_reduce_motion(enabled: bool) -> void:
	_reduce_motion = enabled
	_ensure_bridge()
	_bridge.set_reduce_motion(enabled)


func set_glow_enabled(enabled: bool) -> void:
	_glow_enabled = enabled
	_ensure_bridge()
	_bridge.set_glow_enabled(enabled)


func set_effects_enabled(enabled: bool) -> void:
	_particles_enabled = enabled
	_ensure_bridge()
	_bridge.set_effects_enabled(enabled)


func set_process_enabled(enabled: bool) -> void:
	set_process(enabled)
	_ensure_bridge()
	_bridge.set_process_enabled(enabled)
	if enabled and _bridge.get_ship() != null:
		_bridge.get_ship().advance(0.0)


func update_markers() -> void:
	pass
