class_name EnemyModels
extends RefCounted
## Modell-Cache der Gegnertypen. Jedes Mesh wird pro Typ (und Variante) genau einmal
## gebaut und danach von allen gepoolten Gegnern gemeinsam genutzt. Die Gegner-Instanzen
## erhalten nur eigene Materialien (für Trefferblitz und Pulsieren) und Knoten.

static var _cache: Dictionary = {}


## Liefert den Bauplan { parts, height, radius, bar_y, bar_scale, triangles, ... }.
static func get_spec(type: String, variant: int = 0) -> Dictionary:
	var safe_type := type if GameData.is_enemy_type(type) else "stormtrooper"
	var safe_variant := clampi(variant, 0, 1) if safe_type == "stormtrooper" else 0
	var key := "%s:%d" % [safe_type, safe_variant]
	if _cache.has(key):
		return _cache[key]
	var spec: Dictionary
	match safe_type:
		"atSt":
			spec = EnemyModelAtSt.build()
		"atAt":
			spec = EnemyModelAtAt.build()
		_:
			spec = EnemyModelTrooper.build(safe_variant)
	spec["type"] = safe_type
	spec["variant"] = safe_variant
	spec["triangles"] = EnemyGeo.count_triangles(spec["parts"])
	_cache[key] = spec
	return spec


static func cache_size() -> int:
	return _cache.size()


static func clear_cache() -> void:
	_cache.clear()
