class_name TowerVisualPool
extends Node
## Vorrat für Turmmodelle (TowerVisual), getrennt nach Turmtyp und Ausführung (1–3).
## Das prozedurale Modell eines Turms kostet 30–75 ms Bauzeit; ohne Vorrat ruckelt
## deshalb jede Bauauswahl (Vorschaumodell) und jedes Platzieren.
## Pro Typ und Ausführung wird einmal eine Vorlage gebaut (Warm-up). Jeder Turm erhält
## eine schnelle Kopie davon (clone_from: teilt Meshes und statische Materialien, nur
## animierte Materialien und Rigs sind eigen). Zurückgegebene Kopien werden wiederverwendet.

var build_count: int = 0
var clone_count: int = 0
var reuse_count: int = 0
var release_count: int = 0

## Vorlagen je Schlüssel: nie im Baum, nie verliehen.
var _templates: Dictionary = {}
## Freie Kopien je Schlüssel (zurückgegeben von verkauften/neu konfigurierten Türmen).
var _free: Dictionary = {}
var _shutdown: bool = false


static func key(type: String, level: int) -> String:
	return "%s:%d" % [type, clampi(level, 1, 3)]


func _enter_tree() -> void:
	_shutdown = false


func _exit_tree() -> void:
	_shutdown = true
	_clear()


func _clear() -> void:
	for k in _free:
		for visual in _free[k]:
			if is_instance_valid(visual):
				visual.free()
	_free.clear()
	for k in _templates:
		var template: TowerVisual = _templates[k]
		if is_instance_valid(template):
			template.free()
	_templates.clear()


## Baut die Vorlage für Typ und Ausführung, falls sie noch fehlt, und gibt sie zurück.
func ensure_built(type: String, level: int) -> TowerVisual:
	var safe_type := type if GameData.is_tower_type(type) else "clone_trooper"
	var safe_level := clampi(level, 1, 3)
	var k := key(safe_type, safe_level)
	var existing: TowerVisual = _templates.get(k)
	if existing != null and is_instance_valid(existing):
		return existing
	var template := TowerVisual.new()
	template.name = "Template_%s_%d" % [safe_type, safe_level]
	template.build(safe_type, safe_level)
	build_count += 1
	_templates[k] = template
	return template


## Liefert ein fertiges Turmmodell für Typ und Ausführung: zuerst aus dem Vorrat freier
## Kopien, sonst als frische Kopie der Vorlage. Die Vorlage wird nie verliehen.
func acquire(type: String, level: int) -> TowerVisual:
	var safe_type := type if GameData.is_tower_type(type) else "clone_trooper"
	var safe_level := clampi(level, 1, 3)
	var k := key(safe_type, safe_level)
	var list: Array = _free.get(k, [])
	if not list.is_empty():
		var pooled: TowerVisual = list.pop_back()
		_free[k] = list
		reuse_count += 1
		pooled.reset_for_reuse()
		return pooled
	var template := ensure_built(safe_type, safe_level)
	var visual := TowerVisual.new()
	visual.name = "Visual"
	visual.clone_from(template)
	clone_count += 1
	return visual


## Nimmt eine nicht mehr benutzte Kopie zurück in den Vorrat.
func release(visual: TowerVisual) -> void:
	if visual == null or not is_instance_valid(visual):
		return
	if visual.get_parent() != null:
		visual.get_parent().remove_child(visual)
	if _shutdown or not is_inside_tree():
		visual.free()
		return
	release_count += 1
	var k := key(visual.tower_type, visual.level)
	var list: Array = _free.get(k, [])
	if not list.has(visual):
		list.append(visual)
	_free[k] = list


## Anzahl der freien Kopien im Vorrat, optional nur für einen Typ/Stufe.
func get_available_count(type: String = "", level: int = 0) -> int:
	if not type.is_empty():
		var list: Array = _free.get(key(type, level), [])
		return list.size()
	var total := 0
	for k in _free:
		total += (_free[k] as Array).size()
	return total


## Anzahl der gebauten Vorlagen (Typ/Stufen-Kombinationen).
func get_built_key_count() -> int:
	return _templates.size()


func has_built(type: String, level: int) -> bool:
	return _templates.has(key(type, level))


## Baut alle vier Turmtypen in allen drei Ausführungen vor.
func prewarm() -> void:
	for type in GameData.tower_types():
		for lv in range(1, 4):
			ensure_built(type, lv)
