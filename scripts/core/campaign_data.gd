class_name CampaignData
extends RefCounted
## Multi-Planeten- und Levelarchitektur der Kampagne (Stylized Low-Poly Sci-Fi).
##
## Trennt streng zwischen:
##  1. globalen spielbaren Einheiten (gleiche Identität, Werte und Systeme auf allen Planeten),
##  2. planetenspezifischen kosmetischen Varianten dieser Einheiten (nur vorbereitet, keine aktiv),
##  3. planetenspezifischen Gegnern (Roster je Planet; aktuell nur die Eiswelt-Typen),
##  4. planetenspezifischen Wellen und Levelkonfigurationen,
##  5. Kampagnenfortschritt (CampaignProgress).
##
## Aktuell registriert ist ausschließlich der erste, vollständig spielbare Planet Hoth
## mit dem Level Echo Base. Weitere Planeten oder Level werden hier nicht als Platzhalter
## angelegt; ein neuer Planet wird später als eigener Eintrag in PLANETS/LEVELS ergänzt.
##
## Aufbau eines Planeteneintrags:
##   id, name, biome, subtitle, seed, icon_kind, palette{}, lighting{}, atmosphere{},
##   weather, enemy_types[], levels[], cosmetic_theme{} (pro Einheit Farb-/Ausrüstungs-
##   überschreibungen, leer = Standarddesign der Einheit).
## Aufbau eines Levelentwurfs (Schlüssel "planet_id/level_id"):
##   id, planet_id, name, subtitle, seed, biome, waves[], objectives{}, map.

const GLOBAL_STYLE_NAME := "Stylized Low-Poly Sci-Fi"
const DEFAULT_PLANET_ID := "hoth"
const DEFAULT_LEVEL_ID := "echo_base"

## Globale spielbare Verteidigungseinheiten: auf jedem Planeten dieselben vier Einheiten
## mit denselben Gameplay-Daten (GameData.TOWER_ORDER). Reihenfolge = Bau-Dock-Reihenfolge.
const GLOBAL_UNITS: Array[String] = GameData.TOWER_ORDER

const PLANETS: Array[Dictionary] = [
	{
		"id": "hoth",
		"name": "Hoth",
		"biome": "ice",
		"subtitle": "Eiswelt · Äußerer Rand",
		"seed": 11,
		"icon_kind": "ice",
		"palette": {
			"snow": Color(0.86, 0.91, 0.97),
			"snow_shade": Color(0.56, 0.68, 0.84),
			"ice": Color(0.42, 0.68, 0.95),
			"ice_deep": Color(0.10, 0.24, 0.48),
			"rock": Color(0.30, 0.36, 0.48),
			"sky_dusk": Color(0.36, 0.46, 0.66),
			"sky_zenith": Color(0.06, 0.12, 0.28),
			"fog": Color(0.62, 0.74, 0.90),
		},
		"lighting": {
			"sun_direction": Vector3(-0.55, 0.45, 0.70),
			"sun_color": Color(1.0, 0.96, 0.90),
			"fill_color": Color(0.55, 0.68, 0.92),
			"ambient": 0.42,
		},
		"atmosphere": {
			"fog_density": 0.0045,
			"snowfall": true,
			"snow_flakes": 130,
			"rim_color": Color(0.52, 0.78, 1.0),
		},
		"weather": "snow",
		## Gegner der Eiswelt (planetenspezifischer Roster, Originaltypen aus GameData).
		"enemy_types": ["stormtrooper", "atSt", "atAt"],
		## Reihenfolge der Level auf diesem Planeten.
		"levels": ["echo_base"],
		## Kosmetische Varianten der globalen Einheiten: leer = Standarddesign (Eiswelt).
		"cosmetic_theme": {},
	},
]

const LEVELS: Dictionary = {
	"hoth/echo_base": {
		"id": "echo_base",
		"planet_id": "hoth",
		"name": "Echo Base",
		"subtitle": "Schildgenerator verteidigen · 10 Wellen",
		"seed": 7,
		"biome": "ice",
		"map": "echo_base",
		"waves": GameData.WAVES,
		"objectives": {
			"type": "defend_base",
			"lives": 20,
			"waves": 10,
		},
	},
}


## Alle registrierten Planeten (Reihenfolge der Auswahl).
static func planets() -> Array[Dictionary]:
	return PLANETS


static func planet_ids() -> Array[String]:
	var ids: Array[String] = []
	for def in PLANETS:
		ids.append(str(def["id"]))
	return ids


static func has_planet(planet_id: String) -> bool:
	return not get_planet(planet_id).is_empty()


static func get_planet(planet_id: String) -> Dictionary:
	for def in PLANETS:
		if str(def["id"]) == planet_id:
			return def
	return {}


static func level_key(planet_id: String, level_id: String) -> String:
	return "%s/%s" % [planet_id, level_id]


static func level_ids_for(planet_id: String) -> Array[String]:
	var ids: Array[String] = []
	for id in get_planet(planet_id).get("levels", []):
		ids.append(str(id))
	return ids


static func get_level(planet_id: String, level_id: String) -> Dictionary:
	var def: Dictionary = LEVELS.get(level_key(planet_id, level_id), {})
	if def.is_empty() or str(def.get("planet_id", "")) != planet_id:
		return {}
	return def


## Levelentwürfe eines Planeten in Registrierungsreihenfolge (für die Kartenauswahl).
static func levels_for(planet_id: String) -> Array:
	var out: Array = []
	for level_id in level_ids_for(planet_id):
		var def := get_level(planet_id, level_id)
		if not def.is_empty():
			out.append(def)
	return out


## Globaler Einheitenkatalog (Identität und Werte kommen aus GameData).
static func global_unit_ids() -> Array[String]:
	return GLOBAL_UNITS.duplicate()


## Planetenspezifische Gegnerliste; leer für unbekannte Planeten.
static func enemy_types_for(planet_id: String) -> Array[String]:
	var types: Array[String] = []
	for type in get_planet(planet_id).get("enemy_types", []):
		types.append(str(type))
	return types


static func waves_for(planet_id: String, level_id: String) -> Array:
	return get_level(planet_id, level_id).get("waves", [])


static func objective_for(planet_id: String, level_id: String) -> Dictionary:
	return get_level(planet_id, level_id).get("objectives", {})


## Kosmetische Variante einer globalen Einheit auf einem Planeten.
## Leeres Wörterbuch = Standarddesign der Einheit (so auf Hoth). Künftige Planeten können
## hier z. B. Farben, Material-Überschreibungen oder angehängte Ausrüstungsteile eintragen.
static func unit_cosmetic(planet_id: String, unit_id: String) -> Dictionary:
	var planet := get_planet(planet_id)
	if planet.is_empty() or not GLOBAL_UNITS.has(unit_id):
		return {}
	var theme: Dictionary = planet.get("cosmetic_theme", {})
	var variant: Variant = theme.get(unit_id, {})
	return variant if variant is Dictionary else {}


static func cosmetic_theme(planet_id: String) -> Dictionary:
	return get_planet(planet_id).get("cosmetic_theme", {})


## Prüft die Registrierung auf Konsistenz. Leeres Ergebnis = alles gültig.
static func validate() -> Array[String]:
	var problems: Array[String] = []
	var seen_planets: Dictionary = {}
	for def in PLANETS:
		var pid := str(def.get("id", ""))
		if pid.is_empty():
			problems.append("Planet ohne id")
			continue
		if seen_planets.has(pid):
			problems.append("Doppelte Planeten-id: %s" % pid)
		seen_planets[pid] = true
		for field in ["name", "biome", "subtitle", "palette", "lighting", "atmosphere", "weather"]:
			if not def.has(field) or (def[field] is String and str(def[field]).is_empty()):
				problems.append("%s: Feld %s fehlt" % [pid, field])
		var roster: Array = def.get("enemy_types", [])
		if roster.is_empty():
			problems.append("%s: keine Gegner zugeordnet" % pid)
		for type in roster:
			if not GameData.is_enemy_type(str(type)):
				problems.append("%s: unbekannter Gegnertyp %s" % [pid, str(type)])
		var theme: Dictionary = def.get("cosmetic_theme", {})
		for unit_id in theme:
			if not GLOBAL_UNITS.has(str(unit_id)):
				problems.append("%s: kosmetische Variante für unbekannte Einheit %s" % [pid, str(unit_id)])
		for level_id in def.get("levels", []):
			if get_level(pid, str(level_id)).is_empty():
				problems.append("%s: Level %s fehlt in LEVELS" % [pid, str(level_id)])
	for key in LEVELS:
		var level: Dictionary = LEVELS[key]
		var pid2 := str(level.get("planet_id", ""))
		if not seen_planets.has(pid2):
			problems.append("Level %s verweist auf nicht registrierten Planeten %s" % [str(key), pid2])
		if str(level.get("id", "")) != str(key).get_slice("/", 1):
			problems.append("Levelschlüssel %s passt nicht zur id" % str(key))
		var waves: Array = level.get("waves", [])
		if waves.is_empty():
			problems.append("Level %s hat keine Wellen" % str(key))
		if str(level.get("name", "")).is_empty() or level.get("objectives", {}).is_empty():
			problems.append("Level %s: Name oder Ziel fehlt" % str(key))
		if not def_has_level(pid2, str(level.get("id", ""))):
			problems.append("Level %s ist beim Planeten %s nicht eingetragen" % [str(key), pid2])
	for unit_id in GLOBAL_UNITS:
		if not GameData.tower_types().has(unit_id):
			problems.append("Globale Einheit %s fehlt in GameData" % unit_id)
	return problems


static func def_has_level(planet_id: String, level_id: String) -> bool:
	for id in get_planet(planet_id).get("levels", []):
		if str(id) == level_id:
			return true
	return false
