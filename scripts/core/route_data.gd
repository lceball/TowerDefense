class_name RouteData
extends RefCounted
## Datengetriebene Angriffsrouten für Echo Base (Phase 2).
##
## Drei Routen teilen sich den letzten Abschnitt vor dem Hangartor:
##   main  – Hauptweg (bisherige Straße): direkt, bevorzugt von schweren Gegnern.
##   north – Nordrinne: längerer, kurviger Weg nördlich des Hauptwegs; Späher bevorzugen ihn.
##   south – Südschneise: weiter Außenbogen südlich; gemischte Gruppen und Schildträger.
## Die Wegpunkte selbst stehen in HothWorld (Geometrie/Pfade), hier stehen nur die
## Daten für Zuordnung, Anzeige und Wellenverteilung.
##
## Wellendaten (GameData.WAVES) ordnen jede Spawn-Gruppe über "route" (feste Route) oder
## "routes" (reihum verteilte Routenliste) zu. Die Zuordnung ist deterministisch und
## vorhersehbar; die Wellenvorschau zeigt die Verteilung je Route.

const DEFAULT_ROUTE := "main"
const MAIN := "main"
const NORTH := "north"
const SOUTH := "south"
## Aktive Routenreihenfolge des aktuellen Levels (wird von HothLevels.apply_level gesetzt).
## Standard vor dem ersten Levelstart: Level 1 mit einem Hauptweg.
static var ORDER: Array[String] = ["main"]

## Routen-Stammdaten (Basisdefinitionen für alle Levels; Farben/Charakter werden je
## Level in HothLevels überschrieben).
const BASE_ROUTES := {
	"main": {
		"id": "main",
		"name": "Hauptweg",
		"short": "Hauptweg",
		"desc": "Direkter Weg · schwerer Gegner",
		"color": Color(1.0, 0.69, 0.34),
		"speed_mult": 1.0,
		"preferred": ["atAt", "atSt", "technician", "shield_bearer"],
	},
	"north": {
		"id": "north",
		"name": "Nordrinne",
		"short": "Nordrinne",
		"desc": "Kurviger Nordweg · schnelle Späher",
		"color": Color(0.42, 0.80, 1.0),
		"speed_mult": 1.0,
		"preferred": ["scout", "technician"],
	},
	"south": {
		"id": "south",
		"name": "Südschneise",
		"short": "Südschneise",
		"desc": "Weiter Außenbogen · gemischte Gruppen",
		"color": Color(0.74, 0.58, 1.0),
		"speed_mult": 1.0,
		"preferred": ["stormtrooper", "scout", "shield_bearer"],
	},
}

## Gegnerpräferenz je Typ (Dokumentation und Prüfungen; die konkrete Wellenzuordnung
## steht in GameData.WAVES). Techniker folgen ihren mechanischen Einheiten (Hauptweg),
## Schildträger unterstützen Gruppen auf mehreren Wegen.
const ENEMY_PREFERENCE := {
	"stormtrooper": "main",
	"scout": "north",
	"shield_bearer": "main",
	"technician": "main",
	"atSt": "main",
	"atAt": "main",
}

const THREAT_LEVELS := [
	{"min": 13, "label": "hoch", "color": Color(1.0, 0.50, 0.46)},
	{"min": 6, "label": "mittel", "color": Color(1.0, 0.72, 0.36)},
	{"min": 1, "label": "gering", "color": Color(0.62, 0.88, 1.0)},
	{"min": 0, "label": "frei", "color": Color(0.56, 0.64, 0.72)},
]


## Aktive Routen-Stammdaten des aktuellen Levels (id -> Metadaten).
static var ROUTES: Dictionary = {"main": BASE_ROUTES["main"]}


## Lädt Routenreihenfolge und Metadaten eines Hoth-Levels.
static func apply_level(level_id: String) -> void:
	var level := HothLevels.get_level(level_id)
	if level.is_empty():
		level = HothLevels.get_level(HothLevels.DEFAULT_LEVEL_ID)
	var order: Array[String] = []
	for rid in level.get("route_order", []):
		order.append(str(rid))
	if order.is_empty():
		order = [DEFAULT_ROUTE]
	var routes := {}
	var defs: Dictionary = level.get("routes", {})
	for rid in order:
		var src: Dictionary = defs.get(rid, BASE_ROUTES.get(rid, BASE_ROUTES[DEFAULT_ROUTE]))
		routes[rid] = {
			"id": rid,
			"name": str(src.get("name", rid)),
			"short": str(src.get("short", src.get("name", rid))),
			"desc": str(src.get("desc", "")),
			"color": src.get("color", Color.WHITE),
			"speed_mult": float(src.get("speed_mult", 1.0)),
			"preferred": (src.get("preferred", []) as Array).duplicate(),
			"road_style": str(src.get("road_style", "echo_ice")),
			"start_kind": str(src.get("start_kind", "glacier_gate")),
			"end_kind": str(src.get("end_kind", "hangar_gate")),
		}
	ORDER = order
	ROUTES = routes


static func reset() -> void:
	apply_level(HothLevels.DEFAULT_LEVEL_ID)


static func is_route(id: String) -> bool:
	return ROUTES.has(id)


static func normalize(id: String) -> String:
	return id if ROUTES.has(id) else DEFAULT_ROUTE


static func ids() -> Array[String]:
	return ORDER.duplicate()


static func get_route(id: String) -> Dictionary:
	return ROUTES.get(normalize(id), {})


static func route_name(id: String) -> String:
	return str(get_route(id).get("name", ""))


static func route_color(id: String) -> Color:
	return get_route(id).get("color", Color.WHITE)


static func route_desc(id: String) -> String:
	return str(get_route(id).get("desc", ""))


static func speed_mult(id: String) -> float:
	return float(get_route(id).get("speed_mult", 1.0))


## Route eines Gegners innerhalb einer Spawn-Gruppe bei Index i (deterministisch):
## "routes" wird reihum verwendet, sonst "route", sonst der Hauptweg.
static func route_for_group(group: Dictionary, index: int) -> String:
	var listed: Array = group.get("routes", [])
	if not listed.is_empty():
		return normalize(str(listed[posmod(index, listed.size())]))
	return normalize(str(group.get("route", DEFAULT_ROUTE)))


## Anzahl Gegner einer Gruppe je Route: {route_id: count}.
static func group_route_counts(group: Dictionary) -> Dictionary:
	var counts := {}
	var count := int(group.get("count", 0))
	for i in count:
		var rid := route_for_group(group, i)
		counts[rid] = int(counts.get(rid, 0)) + 1
	return counts


## Routenverteilung einer Wellendefinition: {route_id: count} für alle drei Routen.
static func wave_route_counts(wave_definition: Dictionary) -> Dictionary:
	var counts := {}
	for rid in ORDER:
		counts[rid] = 0
	for group in wave_definition.get("spawn", []):
		var group_counts := group_route_counts(group)
		for rid in group_counts:
			counts[rid] = int(counts.get(rid, 0)) + int(group_counts[rid])
	return counts


## Bedrohungsstufe einer Route für eine Gegnerzahl: {label, color, count}.
static func threat_for(count: int) -> Dictionary:
	for entry in THREAT_LEVELS:
		if count >= int(entry["min"]):
			return {"label": str(entry["label"]), "color": entry["color"], "count": count}
	return {"label": "frei", "color": Color(0.56, 0.64, 0.72), "count": count}
