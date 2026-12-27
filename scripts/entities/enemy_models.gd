class_name EnemyModels
extends RefCounted
## Modell-Cache der Gegnertypen. Jedes Mesh wird pro Fraktion, Typ und Variante genau
## einmal gebaut und danach von allen gepoolten Gegnern gemeinsam genutzt. Die Gegner-
## Instanzen erhalten nur eigene Materialien (für Trefferblitz und Pulsieren) und Knoten.
##
## Welcher Modell-Builder für einen Gegnertyp zuständig ist, legt die Fraktion fest
## (EnemyFactionData.roster[type].builder). So kann derselbe Gameplay-Typ auf einem
## anderen Planeten ein völlig anderes Modell erhalten, ohne Gameplay-Code zu ändern.

static var _cache: Dictionary = {}


## Liefert den Bauplan { parts, height, radius, bar_y, bar_scale, triangles, type, variant, faction, model }.
static func get_spec(type: String, variant: int = 0, faction_id: String = "") -> Dictionary:
	var safe_type := type if GameData.is_enemy_type(type) else "stormtrooper"
	var faction := faction_id if not EnemyFactionData.get_faction(faction_id).is_empty() else EnemyFactionData.DEFAULT_FACTION_ID
	var kind := EnemyFactionData.builder_kind(faction, safe_type)
	var safe_variant := clampi(variant, 0, 1) if (safe_type == "stormtrooper" and kind == "trooper") else 0
	var key := "%s:%s:%d" % [faction, safe_type, safe_variant]
	if _cache.has(key):
		return _cache[key]
	var spec: Dictionary
	match kind:
		"scout":
			spec = EnemyModelScout.build()
		"shield_bearer":
			spec = EnemyModelShieldBearer.build()
		"technician":
			spec = EnemyModelTechnician.build()
		"atSt":
			spec = EnemyModelAtSt.build()
		"atAt":
			spec = EnemyModelAtAt.build()
		_:
			spec = EnemyModelTrooper.build(safe_variant)
	spec["type"] = safe_type
	spec["variant"] = safe_variant
	spec["faction"] = faction
	spec["model"] = EnemyFactionData.model_name(faction, safe_type, safe_variant)
	spec["triangles"] = EnemyGeo.count_triangles(spec["parts"])
	_cache[key] = spec
	return spec


static func cache_size() -> int:
	return _cache.size()


## Modellname (Fraktion + Typ + Variante) für Anzeige/Tests.
static func model_name_for(type: String, variant: int = 0, faction_id: String = "") -> String:
	return str(get_spec(type, variant, faction_id).get("model", ""))
