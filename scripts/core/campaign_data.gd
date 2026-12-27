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
## Aktuell registriert ist ausschließlich der vollständig spielbare Planet Hoth mit sechs
## Leveln (Echo Base Perimeter bis Glacier Fortress). Weitere Planeten werden hier nicht als
## Platzhalter angelegt; ein neuer Planet wird später als eigener Eintrag in PLANETS ergänzt.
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
		## Planetenspezifische Gegnerfraktion (EnemyFactionData.FACTIONS): bestimmt Roster,
		## Modelle, Materialien, Effekte und Boss. Aktuell: arktische Garnison auf Hoth.
		"enemy_faction": "hoth_arctic",
		## Gegner der Eiswelt (planetenspezifischer Roster): Sturmtruppler, Späher,
		## Schildträger, Techniker, AT-ST und AT-AT (Boss).
		"enemy_types": ["stormtrooper", "scout", "shield_bearer", "technician", "atSt", "atAt"],
		## Reihenfolge der Level auf diesem Planeten.
		"levels": ["echo_base", "whiteout_canyon", "frozen_lake", "abandoned_iceworks", "shattered_ridge", "glacier_fortress"],
		## Kosmetische Varianten der globalen Einheiten: leer = Standarddesign (Eiswelt).
		"cosmetic_theme": {},
	},
]

## Levelentwürfe werden aus HothLevels gespeist (eine Quelle der Wahrheit für Wellen,
## Ziele und Metadaten). CampaignData fügt die Planet-/Kartenstruktur hinzu.
static var LEVELS: Dictionary = _build_levels()


static func _build_levels() -> Dictionary:
	var out := {}
	for level_id in HothLevels.ORDER:
		var src := HothLevels.get_level(level_id)
		if src.is_empty():
			continue
		out[level_key("hoth", level_id)] = {
			"id": level_id,
			"planet_id": "hoth",
			"name": str(src.get("name", "")),
			"short_name": str(src.get("short_name", "")),
			"subtitle": str(src.get("subtitle", "")),
			"description": str(src.get("description", "")),
			"difficulty": str(src.get("difficulty", "")),
			"difficulty_rank": int(src.get("difficulty_rank", 0)),
			"level_number": int(src.get("level_number", 0)),
			"seed": int(src.get("seed", 0)),
			"biome": str(src.get("biome", "ice")),
			"map": str(src.get("map", level_id)),
			"preview_theme": str(src.get("preview_theme", "outpost")),
			"route_order": (src.get("route_order", []) as Array).duplicate(),
			"waves": src.get("waves", []),
			"objectives": src.get("objectives", {}),
		}
	return out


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


## Gegnerfraktion eines Planeten (id aus EnemyFactionData.FACTIONS); leer für unbekannte Planeten.
static func enemy_faction_for(planet_id: String) -> String:
	return str(get_planet(planet_id).get("enemy_faction", ""))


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
		var faction_id := str(def.get("enemy_faction", ""))
		if faction_id.is_empty():
			problems.append("%s: keine Gegnerfraktion zugeordnet" % pid)
		elif EnemyFactionData.get_faction(faction_id).is_empty():
			problems.append("%s: unbekannte Gegnerfraktion %s" % [pid, faction_id])
		else:
			var faction := EnemyFactionData.get_faction(faction_id)
			if str(faction.get("planet_id", "")) != pid:
				problems.append("%s: Fraktion %s gehört zu Planet %s" % [pid, faction_id, str(faction.get("planet_id", ""))])
			var faction_roster: Array = EnemyFactionData.roster_for(faction_id)
			for type in roster:
				if not faction_roster.has(str(type)):
					problems.append("%s: Gegnertyp %s fehlt im Fraktionsroster %s" % [pid, str(type), faction_id])
			if not faction_roster.has(str(faction.get("boss", ""))):
				problems.append("%s: Boss der Fraktion %s fehlt im Roster" % [pid, faction_id])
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
		if waves.size() != 10:
			problems.append("Level %s muss genau 10 Wellen haben (hat %d)" % [str(key), waves.size()])
		if waves.is_empty():
			problems.append("Level %s hat keine Wellen" % str(key))
		if str(level.get("name", "")).is_empty() or level.get("objectives", {}).is_empty():
			problems.append("Level %s: Name oder Ziel fehlt" % str(key))
		if not def_has_level(pid2, str(level.get("id", ""))):
			problems.append("Level %s ist beim Planeten %s nicht eingetragen" % [str(key), pid2])
		var hoth_src := HothLevels.get_level(str(level.get("id", "")))
		if hoth_src.is_empty():
			problems.append("Level %s fehlt in HothLevels" % str(key))
		else:
			var r_order: Array = hoth_src.get("route_order", [])
			var r_defs: Dictionary = hoth_src.get("routes", {})
			if r_order.is_empty() or r_defs.size() != r_order.size():
				problems.append("Level %s: Routen unvollständig" % str(key))
			for rid in r_order:
				if not r_defs.has(rid):
					problems.append("Level %s: Route %s fehlt" % [str(key), str(rid)])
				elif (r_defs[rid] as Dictionary).get("waypoints", []).size() < 2:
					problems.append("Level %s: Route %s hat zu wenige Wegpunkte" % [str(key), str(rid)])
			if int(hoth_src.get("difficulty_rank", 0)) <= 0:
				problems.append("Level %s: Schwierigkeitsrang fehlt" % str(key))
			var last_spawn: Array = (waves[waves.size() - 1] as Dictionary).get("spawn", []) if not waves.is_empty() else []
			var boss_found := false
			for raw_group in last_spawn:
				if str((raw_group as Dictionary).get("type", "")) == "atAt":
					boss_found = true
			if not boss_found:
				problems.append("Level %s: Welle 10 enthält keinen AT-AT-Boss" % str(key))
	# Kompakte Fortschrittsprüfung: sechs Level auf Hoth, aufsteigende Ränge.
	var hoth_levels := level_ids_for("hoth")
	if hoth_levels.size() != 6:
		problems.append("Hoth muss genau sechs Level besitzen (hat %d)" % hoth_levels.size())
	var previous_rank := 0
	for lid in hoth_levels:
		var ldef := get_level("hoth", lid)
		var rank := int(ldef.get("difficulty_rank", 0))
		if rank <= previous_rank:
			problems.append("Hoth: Schwierigkeitsrang von %s steigt nicht ( %d <= %d)" % [lid, rank, previous_rank])
		previous_rank = rank
	for unit_id in GLOBAL_UNITS:
		if not GameData.tower_types().has(unit_id):
			problems.append("Globale Einheit %s fehlt in GameData" % unit_id)
	problems.append_array(EnemyFactionData.validate_all())
	return problems


static func def_has_level(planet_id: String, level_id: String) -> bool:
	for id in get_planet(planet_id).get("levels", []):
		if str(id) == level_id:
			return true
	return false
