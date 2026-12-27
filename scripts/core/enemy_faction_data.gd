class_name EnemyFactionData
extends RefCounted
## Planetenspezifische Gegnerfraktionen (Kampfsystem-Overhaul, Phase 1).
##
## Trennt streng drei Ebenen:
##  1. Gameplay-Logik  -> GameData.ENEMIES (Werte, Verhalten) + Enemy/Game (Mechaniken).
##  2. Visuelle Darstellung -> Gegnermodelle (EnemyModels/EnemyModel*.gd) + Material-,
##     Effekt- und Audioprofil je Fraktion (dieses Skript).
##  3. Planetenzuordnung -> CampaignData (Planet -> enemy_faction -> Roster/Modelle).
##
## Ein Planet wählt über seinen Eintrag in CampaignData (`enemy_faction`) eine Fraktion.
## Jede Fraktion definiert für jeden Gegnertyp ihres Rosters ein eigenes Modell
## (`builder` + `variants`), Materialien, Palette, Effektfarben und Boss.
## Neue Planeten erhalten später einen eigenen Fraktionseintrag in FACTIONS und tragen
## dessen id in CampaignData ein; Gameplay-Skripte bleiben unverändert.
##
## FUTURE_BIOME_PROFILES enthält nur Designrichtungen (Daten, keine Planeten/Level), damit
## Wüsten-, Vulkan-, Dschungel- und Industriefraktionen später schnell angelegt werden können.

const DEFAULT_FACTION_ID := "hoth_arctic"

const FACTIONS := {
	"hoth_arctic": {
		"id": "hoth_arctic",
		"name": "Arktische Garnison",
		"planet_id": "hoth",
		"biome": "ice",
		"subtitle": "Imperiale Wintertruppen · Einsatzgebiet Echo Base",
		"description": "Kältetaugliche Sturmtruppler mit isolierten Kapuzen und Heizgeräten, Schneespäher, Schildträger mit projiziertem Energieschild, Feldtechniker und winterfeste Läufer.",
		"material_preset": "trooper",
		"walker_preset": "walker",
		"material_overrides": {"snow_amount": 0.85},
		"palette": {
			"armor": Color(0.84, 0.88, 0.93),
			"cloth": Color(0.86, 0.90, 0.95),
			"gear": Color(0.30, 0.38, 0.50),
			"signal": Color(0.42, 0.80, 1.0),
			"shield": Color(0.36, 0.78, 1.0),
			"repair": Color(1.0, 0.62, 0.24),
		},
		"effects": {
			"shot_color": Color(0.72, 0.90, 1.0),
			"hit_color": Color(0.70, 0.88, 1.0),
			"death_color": Color(0.72, 0.90, 1.0),
			"debris": "snow",
		},
		## Roster: Gegnertyp -> Modellname, Varianten (Index = variant) und Modell-Builder.
		"roster": {
			"stormtrooper": {"model": "hoth_arctic_trooper", "variants": ["hoth_arctic_trooper", "hoth_arctic_commander"], "builder": "trooper"},
			"scout": {"model": "hoth_snow_scout", "variants": ["hoth_snow_scout"], "builder": "scout"},
			"shield_bearer": {"model": "hoth_shield_bearer", "variants": ["hoth_shield_bearer"], "builder": "shield_bearer"},
			"technician": {"model": "hoth_field_technician", "variants": ["hoth_field_technician"], "builder": "technician"},
			"atSt": {"model": "hoth_winter_atst", "variants": ["hoth_winter_atst"], "builder": "atSt"},
			"atAt": {"model": "hoth_winter_atat", "variants": ["hoth_winter_atat"], "builder": "atAt"},
		},
		"boss": "atAt",
		"boss_title": "AT-AT",
	},
}

## Designrichtungen für künftige Planetenfraktionen (nur Daten, keine spielbaren Planeten).
const FUTURE_BIOME_PROFILES := {
	"desert": {
		"name": "Wüstenplanet",
		"design": "Sandfarbene Rüstungen, Staubschutz und Tuchwickel, breite Sonnenvisiere, Kondensat-Rucksäcke, Sandschuhe; schlanke, helle Silhouetten mit Tarnfarben in Sand und Ocker.",
		"palette": {"armor": Color(0.80, 0.70, 0.50), "cloth": Color(0.72, 0.60, 0.42), "gear": Color(0.42, 0.36, 0.28), "signal": Color(0.95, 0.76, 0.30), "shield": Color(0.95, 0.62, 0.22)},
		"gear": ["Sonnenvisier", "Staubmaske", "Kondensat-Rucksack", "Sandschuhe", "Langlauf-Gewehr"],
	},
	"volcanic": {
		"name": "Vulkanplanet",
		"design": "Hitzeresistente dunkle Panzerplatten mit Kühlrippen, geschlossene Helme mit Glutvisieren, Energieventile und leuchtende Kühlkreisläufe; schwere, kantige Silhouetten in Basalt und Glutrot.",
		"palette": {"armor": Color(0.22, 0.20, 0.22), "cloth": Color(0.16, 0.14, 0.15), "gear": Color(0.35, 0.24, 0.20), "signal": Color(1.0, 0.42, 0.16), "shield": Color(1.0, 0.36, 0.12)},
		"gear": ["Kühlrippen", "Glutvisier", "Energieventil", "Hitzeschild", "Plasma-Werfer"],
	},
	"jungle": {
		"name": "Dschungelplanet",
		"design": "Leichte Tarnausrüstung in Grün- und Brauntönen, Blattmasken und Netzstoff, organische Panzerplatten, Pfeil-/Betäubungswaffen und Ranken-Rucksäcke; bewegliche, schlanke Silhouetten.",
		"palette": {"armor": Color(0.34, 0.44, 0.28), "cloth": Color(0.28, 0.36, 0.22), "gear": Color(0.24, 0.22, 0.16), "signal": Color(0.64, 0.92, 0.38), "shield": Color(0.46, 0.86, 0.40)},
		"gear": ["Blattmaske", "Netztarnung", "Ranken-Rucksack", "Betäubungsgewehr", "Kletterkrallen"],
	},
	"industrial": {
		"name": "Industrieplanet",
		"design": "Schwere mechanische Rüstungen mit Hydraulik, Schweißvisieren, Werkzeugarmen und Fördertechnik; wuchtige Silhouetten in Stahlgrau und Warnorange mit Signalleuchten.",
		"palette": {"armor": Color(0.48, 0.50, 0.54), "cloth": Color(0.26, 0.28, 0.32), "gear": Color(0.30, 0.32, 0.36), "signal": Color(1.0, 0.68, 0.18), "shield": Color(1.0, 0.74, 0.26)},
		"gear": ["Schweißvisier", "Hydraulikarm", "Werkzeugrucksack", "Bolzenwerfer", "Signalfackel"],
	},
}

## Kurze Spielhinweise je Gegnertyp (beim ersten Auftreten einer Schlacht als Toast).
const INTRO_HINTS := {
	"stormtrooper": "Sturmtruppler sind leicht gepanzert; Klon-Soldaten halten sie schnell auf.",
	"scout": "Schneespäher sind schnell und weichen aus – Ionentreffer und Flächenangriffe bremsen sie.",
	"shield_bearer": "Schildträger schützen Gegner in ihrer Nähe. Ionenblaster (212th) überlasten ihren Schild.",
	"technician": "Feldtechniker reparieren AT-ST und AT-AT. Ionenschaden unterbricht die Reparatur.",
	"atSt": "AT-ST sind gepanzert; Ionenblaster verlangsamen sie.",
	"atAt": "AT-AT: Boss mit drei Phasen – Verteidigungsschild mit Ionenwaffen knacken, im kritischen Zustand voll zuschlagen.",
}


static func get_faction(faction_id: String) -> Dictionary:
	if FACTIONS.has(faction_id):
		return FACTIONS[faction_id]
	return {}


static func default_faction() -> Dictionary:
	return FACTIONS[DEFAULT_FACTION_ID]


static func faction_ids() -> Array[String]:
	var ids: Array[String] = []
	for id in FACTIONS:
		ids.append(str(id))
	return ids


## Fraktion eines Planeten (aus CampaignData); leer, wenn keine Zuordnung existiert.
static func faction_for_planet(planet_id: String) -> Dictionary:
	var planet := CampaignData.get_planet(planet_id)
	var faction_id := str(planet.get("enemy_faction", ""))
	if faction_id.is_empty() and planet_id == "hoth":
		faction_id = DEFAULT_FACTION_ID
	return get_faction(faction_id)


## Modellname (Cache-/Builder-Schlüssel) für Gegnertyp + Variante innerhalb einer Fraktion.
static func model_name(faction_id: String, type: String, variant: int = 0) -> String:
	var faction := get_faction(faction_id)
	if faction.is_empty():
		faction = default_faction()
	var roster: Dictionary = faction.get("roster", {})
	var entry: Variant = roster.get(type, {})
	if not (entry is Dictionary):
		return ""
	var variants: Array = (entry as Dictionary).get("variants", [])
	if variants.is_empty():
		return str((entry as Dictionary).get("model", ""))
	return str(variants[clampi(variant, 0, variants.size() - 1)])


## Modell-Builder-Schlüssel (z. B. "trooper", "scout", "shield_bearer", "atSt").
static func builder_kind(faction_id: String, type: String) -> String:
	var faction := get_faction(faction_id)
	if faction.is_empty():
		faction = default_faction()
	var entry: Variant = faction.get("roster", {}).get(type, {})
	if entry is Dictionary:
		return str((entry as Dictionary).get("builder", ""))
	return ""


static func roster_for(faction_id: String) -> Array[String]:
	var types: Array[String] = []
	var roster: Dictionary = get_faction(faction_id).get("roster", {})
	for type in roster:
		types.append(str(type))
	return types


static func effects_for(faction_id: String) -> Dictionary:
	var faction := get_faction(faction_id)
	if faction.is_empty():
		faction = default_faction()
	return faction.get("effects", {})


static func palette_for(faction_id: String) -> Dictionary:
	var faction := get_faction(faction_id)
	if faction.is_empty():
		faction = default_faction()
	return faction.get("palette", {})


## Prüft einen Fraktionseintrag auf Konsistenz. Leeres Ergebnis = gültig.
static func validate_faction(faction_id: String) -> Array[String]:
	var problems: Array[String] = []
	var faction := get_faction(faction_id)
	if faction.is_empty():
		problems.append("Fraktion %s fehlt" % faction_id)
		return problems
	for field in ["id", "name", "planet_id", "biome", "material_preset", "walker_preset", "palette", "effects", "roster", "boss"]:
		if not faction.has(field) or (faction[field] is String and str(faction[field]).is_empty()):
			problems.append("%s: Feld %s fehlt" % [faction_id, field])
	var roster: Dictionary = faction.get("roster", {})
	if roster.is_empty():
		problems.append("%s: leerer Roster" % faction_id)
	for type in roster:
		if not GameData.is_enemy_type(str(type)):
			problems.append("%s: unbekannter Gegnertyp %s" % [faction_id, str(type)])
			continue
		var entry: Variant = roster[type]
		if not (entry is Dictionary):
			problems.append("%s: Roster-Eintrag %s ist kein Wörterbuch" % [faction_id, str(type)])
			continue
		var e: Dictionary = entry
		if str(e.get("model", "")).is_empty() or str(e.get("builder", "")).is_empty():
			problems.append("%s: %s ohne Modell oder Builder" % [faction_id, str(type)])
		var variants: Array = e.get("variants", [])
		if variants.is_empty():
			problems.append("%s: %s ohne Varianten" % [faction_id, str(type)])
	var boss := str(faction.get("boss", ""))
	if not roster.has(boss):
		problems.append("%s: Boss %s nicht im Roster" % [faction_id, boss])
	for type in GameData.enemy_types():
		if not roster.has(type):
			problems.append("%s: Gegnertyp %s fehlt im Roster" % [faction_id, type])
		elif GameData.enemy(type).get("boss", false) and type != boss:
			problems.append("%s: Boss-Typ %s ist nicht als Boss eingetragen" % [faction_id, type])
	return problems


static func validate_all() -> Array[String]:
	var problems: Array[String] = []
	for id in FACTIONS:
		problems.append_array(validate_faction(str(id)))
	return problems
