class_name HothLevels
extends RefCounted
## Datengetriebene Definition aller sechs Hoth-Level der Planetenkampagne.
##
## Jedes Level besitzt eigene Metadaten, Routen (Wegpunkte + Charakter), zehn Wellen,
## Bosswerte, dynamische Ereignisse, Missionsziele, Bau-Sperrflächen, Wirtschaft und
## Theme-Parameter. Die globalen Gameplay-Systeme (WaveManager, RouteData,
## DynamicEventManager, MissionObjectives, PlacementRules) bleiben unverändert und
## lesen ihre Konfiguration aus diesen Definitionen.
##
## Reihenfolge = Schwierigkeitsreihenfolge (Level 1 am einfachsten, Level 6 am schwersten).

const DEFAULT_LEVEL_ID := "echo_base"
const PATH_Y := 0.08
const ORDER: Array[String] = [
	"echo_base",
	"whiteout_canyon",
	"frozen_lake",
	"abandoned_iceworks",
	"shattered_ridge",
	"glacier_fortress",
]

static var _cache: Dictionary = {}


static func _ensure() -> void:
	if not _cache.is_empty():
		return
	_cache = {
		"echo_base": _level_echo_base(),
		"whiteout_canyon": _level_whiteout_canyon(),
		"frozen_lake": _level_frozen_lake(),
		"abandoned_iceworks": _level_abandoned_iceworks(),
		"shattered_ridge": _level_shattered_ridge(),
		"glacier_fortress": _level_glacier_fortress(),
	}


static func ids() -> Array[String]:
	return ORDER.duplicate()


static func has_level(level_id: String) -> bool:
	return ORDER.has(level_id)


static func get_level(level_id: String) -> Dictionary:
	_ensure()
	return _cache.get(level_id, {})


static func all() -> Dictionary:
	_ensure()
	return _cache


static func index_of(level_id: String) -> int:
	return ORDER.find(level_id)


static func next_level_id(level_id: String) -> String:
	var index := ORDER.find(level_id)
	if index < 0 or index + 1 >= ORDER.size():
		return ""
	return ORDER[index + 1]


static func waves_for(level_id: String) -> Array:
	return get_level(level_id).get("waves", [])


static func objectives_for(level_id: String) -> Dictionary:
	return get_level(level_id).get("objectives", {})


# --- Bausteine ---------------------------------------------------------------------------

static func _pt(x: float, z: float) -> Vector3:
	return Vector3(x, PATH_Y, z)


static func _route(id: String, name: String, short: String, desc: String, color: Color, speed_mult: float, points: Array, preferred: Array, road_style: String = "echo_ice", start_kind: String = "glacier_gate", end_kind: String = "hangar_gate") -> Dictionary:
	var waypoints: Array[Vector3] = []
	for p in points:
		var v: Vector2 = p
		waypoints.append(Vector3(v.x, PATH_Y, v.y))
	return {
		"id": id,
		"name": name,
		"short": short,
		"desc": desc,
		"color": color,
		"speed_mult": speed_mult,
		"preferred": preferred.duplicate(),
		"waypoints": waypoints,
		"road_style": road_style,
		"start_kind": start_kind,
		"end_kind": end_kind,
	}


static func _g(type: String, count: int, interval: float, route: Variant = "main", delay: float = 0.0) -> Dictionary:
	var group := {"type": type, "count": count, "interval": interval}
	if route is Array:
		group["routes"] = (route as Array).duplicate()
	else:
		group["route"] = str(route)
	if delay > 0.0:
		group["delay"] = delay
	return group


static func _w(label: String, spawn: Array) -> Dictionary:
	return {"label": label, "spawn": spawn}


static func _objective_profile(lives: int, overrides: Dictionary = {}, exclude: Array = []) -> Dictionary:
	return {
		"type": "defend_base",
		"lives": lives,
		"waves": 10,
		"exclude": exclude.duplicate(),
		"overrides": overrides.duplicate(true),
	}


## Ergänzt je Welle eine zusätzliche Gruppe (gleiche Gegnerart, feste Routenwahl) für die
## abgestufte Schwierigkeitskurve. additions = Anzahl je Welle 1..10 (0 = keine).
static func _bolster(waves: Array, additions: Array, type: String, route: Variant, interval: float, delay: float = 4.0) -> void:
	for i in additions.size():
		var count := int(additions[i])
		if count <= 0 or i >= waves.size():
			continue
		var wave: Dictionary = waves[i]
		var spawn: Array = wave.get("spawn", [])
		spawn.append(_g(type, count, interval, route, delay))
		wave["spawn"] = spawn


# --- Level 1: Echo Base Perimeter --------------------------------------------------------

static func _level_echo_base() -> Dictionary:
	var routes := {
		"main": _route(
			"main", "Hauptweg", "Hauptweg",
			"Einziger Weg durch das Vorfeld · klare S-Kurven",
			Color(1.0, 0.69, 0.34), 1.0,
			[
				Vector2(-17.2, -8.2), Vector2(-13.2, -8.2), Vector2(-13.2, -3.6),
				Vector2(-8.6, -3.6), Vector2(-8.6, -8.4), Vector2(-2.6, -8.4),
				Vector2(-2.6, -3.4), Vector2(2.4, -3.4), Vector2(2.4, 2.4),
				Vector2(6.0, 2.4), Vector2(6.0, 6.0), Vector2(9.6, 6.0),
				Vector2(9.6, 3.5), Vector2(13.2, 3.5),
			],
			["stormtrooper", "shield_bearer", "technician", "atSt", "atAt"],
			"echo_ice", "glacier_gate", "hangar_gate"
		),
	}
	var waves := [
		_w("Aufklärung", [_g("stormtrooper", 10, 0.9)]),
		_w("Vorstoß", [
			_g("stormtrooper", 12, 0.8, "main", 0.0),
			_g("scout", 4, 1.1, "main", 5.0),
		]),
		_w("Scout-Fahrzeuge", [
			_g("stormtrooper", 10, 0.8, "main", 0.0),
			_g("scout", 6, 0.9, "main", 1.5),
			_g("atSt", 1, 3.0, "main", 4.5),
		]),
		_w("Sturmangriff", [
			_g("stormtrooper", 12, 0.65, "main"),
			_g("scout", 5, 0.8, "main", 3.0),
			_g("shield_bearer", 2, 4.5, "main", 5.0),
			_g("atSt", 2, 3.5, "main", 7.0),
		]),
		_w("Läuferangriff", [
			_g("stormtrooper", 12, 0.6, "main"),
			_g("scout", 5, 0.8, "main", 2.0),
			_g("shield_bearer", 2, 4.5, "main", 4.0),
			_g("technician", 1, 1.0, "main", 7.0),
			_g("atSt", 3, 3.2, "main", 6.0),
		]),
		_w("Zermürbung", [
			_g("stormtrooper", 14, 0.5, "main"),
			_g("scout", 6, 0.7, "main", 2.0),
			_g("shield_bearer", 3, 4.2, "main", 3.5),
			_g("technician", 2, 6.0, "main", 5.0),
			_g("atSt", 3, 3.0, "main", 8.0),
		]),
		_w("Schwere Kolonne", [
			_g("stormtrooper", 16, 0.5, "main"),
			_g("scout", 6, 0.65, "main", 2.0),
			_g("shield_bearer", 4, 4.0, "main", 3.0),
			_g("technician", 2, 6.0, "main", 6.0),
			_g("atSt", 4, 2.8, "main", 7.0),
		]),
		_w("Blitzvorstoß", [
			_g("stormtrooper", 18, 0.42, "main"),
			_g("scout", 10, 0.5, "main", 1.5),
			_g("shield_bearer", 4, 4.0, "main", 4.0),
			_g("technician", 3, 5.5, "main", 6.0),
			_g("atSt", 5, 2.6, "main", 7.0),
		]),
		_w("Letzte Welle vor dem Boss", [
			_g("stormtrooper", 22, 0.38, "main"),
			_g("scout", 10, 0.5, "main", 1.5),
			_g("shield_bearer", 5, 3.8, "main", 3.0),
			_g("technician", 4, 5.0, "main", 4.0),
			_g("atSt", 6, 2.4, "main", 10.0),
		]),
		_w("AT-AT", [
			_g("atAt", 1, 1.0, "main"),
			_g("stormtrooper", 18, 0.55, "main", 6.0),
			_g("scout", 6, 0.7, "main", 9.0),
			_g("shield_bearer", 2, 5.0, "main", 14.0),
			_g("technician", 3, 5.5, "main", 8.0),
			_g("atSt", 4, 3.0, "main", 11.0),
		]),
	]
	return {
		"id": "echo_base",
		"planet_id": "hoth",
		"level_number": 1,
		"name": "Echo Base Perimeter",
		"short_name": "Echo Base",
		"subtitle": "Schildgenerator verteidigen · 1 Hauptweg · 10 Wellen",
		"description": "Das verschneite Vorfeld der Echo Base. Ein klarer Hauptweg mit weiten Kurven und großzügigen Bauflächen macht dieses Level zum Einstieg in die Hoth-Kampagne.",
		"difficulty": "Leicht",
		"difficulty_rank": 1,
		"seed": 7,
		"biome": "ice",
		"map": "echo_base",
		"preview_theme": "outpost",
		"theme": {
			"style": "outpost",
			"terrain_seed": 7,
			"relief": "open",
			"fog_density": 0.0045,
			"sun_color": Color(1.0, 0.96, 0.90),
			"sun_energy": 1.25,
			"ambient": 0.42,
			"accent": Color(1.0, 0.69, 0.34),
		},
		"base_position": Vector3(14.4, 0.0, 3.5),
		"base_blocker": Rect2(13.1, 1.8, 2.8, 3.4),
		"route_order": ["main"],
		"routes": routes,
		"waves": waves,
		"boss": {
			"hp_mult": 1.0, "speed_mult": 1.0, "shield_mult": 1.0,
			"escort_note": "Standard-AT-AT mit Sturmtruppler-Begleitschutz auf dem Hauptweg.",
		},
		"events": {
			"allowed": ["blizzard", "supply_drop", "ice_instability", "enemy_reinforcement"],
			"seed": 20261226,
			"reinforcement_route": "main",
			"reinforcement_entries": [
				{"type": "stormtrooper", "count": 5, "interval": 0.6, "delay": 0.0},
				{"type": "scout", "count": 2, "interval": 0.8, "delay": 1.8},
			],
			"overrides": {},
			"zones": [
				{"route": "main", "center": Vector2(-0.1, -3.4), "name": "Vorfeld · Mittelkurve"},
				{"route": "main", "center": Vector2(7.6, 6.0), "name": "Vorfeld · Südschleife"},
			],
		},
		"objectives": _objective_profile(20),
		"start_credits": 200,
		"lives": 20,
		"enemy_hp_mult": 1.0,
		"enemy_speed_mult": 1.0,
		"reward_mult": 1.0,
		"build_blocked": [
			Rect2(-15.6, 5.6, 3.2, 2.4),
			Rect2(8.2, 8.4, 3.2, 2.4),
		],
		"build_zone_note": "Weite offene Freiflächen beiderseits des Hauptwegs; zwei kleine Außenanlagen sperren Baufläche.",
		"rewards": {"unlocks": "whiteout_canyon", "credits_on_clear": 0, "note": "Schaltet Whiteout Canyon frei; Medaillen und Wertung aus optionalen Zielen."},
	}


# --- Level 2: Whiteout Canyon ------------------------------------------------------------

static func _level_whiteout_canyon() -> Dictionary:
	var routes := {
		"main": _route(
			"main", "Canyon-Hauptroute", "Hauptroute",
			"Langer Weg durch die enge Schlucht · schwere Gegner",
			Color(1.0, 0.69, 0.34), 1.0,
			[
				Vector2(-17.2, 7.8), Vector2(-13.4, 7.8), Vector2(-13.4, 4.2),
				Vector2(-9.2, 4.2), Vector2(-9.2, 7.4), Vector2(-4.2, 7.4),
				Vector2(-4.2, 1.4), Vector2(0.6, 1.4), Vector2(0.6, 5.4),
				Vector2(5.6, 5.4), Vector2(5.6, 2.2), Vector2(8.8, 2.2),
				Vector2(8.8, 3.5), Vector2(13.0, 3.5),
			],
			["stormtrooper", "shield_bearer", "technician", "atSt", "atAt"],
			"canyon_pack", "canyon_tunnel", "canyon_bunker"
		),
		"north": _route(
			"north", "Nordplateau-Pfad", "Nordplateau",
			"Kürzerer Nebenweg über das Eisplateau · schnelle Späher",
			Color(0.42, 0.80, 1.0), 1.0,
			[
				Vector2(-16.8, -9.0), Vector2(-11.6, -9.0), Vector2(-11.6, -5.4),
				Vector2(-6.0, -5.4), Vector2(-6.0, -9.2), Vector2(-0.4, -9.2),
				Vector2(-0.4, -5.0), Vector2(4.0, -5.0), Vector2(4.0, -1.6),
				Vector2(8.2, -1.6), Vector2(10.6, -0.2), Vector2(13.5, 0.4),
			],
			["scout", "shield_bearer", "stormtrooper"],
			"plateau_ice", "ice_crevice", "north_service_hatch"
		),
	}
	var waves := [
		_w("Schluchtspäher", [
			_g("stormtrooper", 8, 0.9, "main"),
		]),
		_w("Zwei Zugänge", [
			_g("stormtrooper", 8, 0.85, "main"),
			_g("scout", 4, 1.0, "north", 4.0),
		]),
		_w("Plateauvorstoß", [
			_g("stormtrooper", 10, 0.75, ["main", "north"]),
			_g("scout", 4, 0.9, "north", 2.0),
			_g("atSt", 1, 3.0, "main", 5.0),
		]),
		_w("Canyon-Sturm", [
			_g("stormtrooper", 10, 0.65, ["main", "north"]),
			_g("scout", 5, 0.8, "north", 3.0),
			_g("shield_bearer", 1, 4.5, "main", 5.0),
			_g("atSt", 1, 3.2, "main", 7.0),
		]),
		_w("Schildkolonne", [
			_g("stormtrooper", 12, 0.6, ["main", "north"]),
			_g("scout", 5, 0.75, "north", 2.0),
			_g("shield_bearer", 2, 4.2, ["main", "north"], 4.0),
			_g("technician", 1, 1.0, "main", 6.0),
			_g("atSt", 2, 3.0, "main", 6.5),
		]),
		_w("Engpass", [
			_g("stormtrooper", 12, 0.55, ["main", "north"]),
			_g("scout", 6, 0.7, "north", 2.0),
			_g("shield_bearer", 2, 4.0, ["main", "north"], 4.0),
			_g("technician", 2, 6.0, "main", 5.0),
			_g("atSt", 2, 2.9, "main", 7.5),
		]),
		_w("Whiteout", [
			_g("stormtrooper", 14, 0.5, ["main", "north"]),
			_g("scout", 6, 0.65, "north", 1.5),
			_g("shield_bearer", 3, 3.8, ["main", "north"], 3.5),
			_g("technician", 2, 5.5, "main", 5.0),
			_g("atSt", 3, 2.8, "main", 7.0),
		]),
		_w("Doppelangriff", [
			_g("stormtrooper", 16, 0.45, ["main", "north"]),
			_g("scout", 7, 0.6, "north", 1.5),
			_g("shield_bearer", 3, 3.8, ["main", "north"], 3.0),
			_g("technician", 2, 5.5, "main", 5.0),
			_g("atSt", 3, 2.7, "main", 8.0),
		]),
		_w("Letzte Schlucht", [
			_g("stormtrooper", 18, 0.4, ["main", "north"]),
			_g("scout", 8, 0.55, "north", 1.5),
			_g("shield_bearer", 4, 3.6, ["main", "north"], 3.0),
			_g("technician", 3, 5.0, "main", 4.5),
			_g("atSt", 4, 2.5, "main", 8.5),
		]),
		_w("AT-AT im Canyon", [
			_g("atAt", 1, 1.0, "main"),
			_g("stormtrooper", 12, 0.55, ["main", "north"], 6.0),
			_g("scout", 4, 0.7, "north", 8.0),
			_g("shield_bearer", 2, 5.0, ["main", "north"], 12.0),
			_g("technician", 2, 5.5, "main", 7.0),
			_g("atSt", 3, 3.0, "main", 10.0),
		]),
	]
	_bolster(waves, [3, 5, 7, 8, 9, 10, 11, 12, 12, 10], "stormtrooper", ["main", "north"], 0.55, 4.0)
	return {
		"id": "whiteout_canyon",
		"planet_id": "hoth",
		"level_number": 2,
		"name": "Whiteout Canyon",
		"short_name": "Whiteout Canyon",
		"subtitle": "Zwei Canyonrouten verteidigen · 10 Wellen",
		"description": "Ein enger Eispass zwischen hohen Klippen. Zwei Routen treffen erst kurz vor der Basis zusammen – die Verteidigung muss früh aufgeteilt werden.",
		"difficulty": "Leicht bis mittel",
		"difficulty_rank": 2,
		"seed": 19,
		"biome": "ice",
		"map": "whiteout_canyon",
		"preview_theme": "canyon",
		"theme": {
			"style": "canyon",
			"terrain_seed": 19,
			"relief": "canyon",
			"fog_density": 0.0062,
			"sun_color": Color(0.92, 0.96, 1.0),
			"sun_energy": 1.1,
			"ambient": 0.38,
			"accent": Color(0.42, 0.80, 1.0),
		},
		"base_position": Vector3(14.4, 0.0, 3.5),
		"base_blocker": Rect2(13.1, 1.8, 2.8, 3.4),
		"route_order": ["main", "north"],
		"routes": routes,
		"waves": waves,
		"boss": {
			"hp_mult": 1.1, "speed_mult": 1.03, "shield_mult": 1.05,
			"escort_note": "AT-AT auf der Hauptroute, Späher und Sturmtruppler teilen sich beide Zugänge.",
		},
		"events": {
			"allowed": ["blizzard", "supply_drop", "enemy_reinforcement"],
			"seed": 20261227,
			"reinforcement_route": "north",
			"reinforcement_entries": [
				{"type": "stormtrooper", "count": 4, "interval": 0.6, "delay": 0.0},
				{"type": "scout", "count": 2, "interval": 0.8, "delay": 1.6},
			],
			"overrides": {
				"blizzard": {"name": "Whiteout-Böen", "desc": "Sicht und Reichweite aller Einheiten −20 % (Canyon-Schneesturm)"},
				"enemy_reinforcement": {"desc": "Zusätzliche Gruppe über das Nordplateau"},
			},
			"zones": [],
		},
		"objectives": _objective_profile(18, {
			"base_defender": {"name": "Canyon-Wächter", "desc": "Mission mit mindestens 14 von 18 Basisleben abschließen", "target": 14},
			"heavy_threat": {"name": "Schwere Kolonne zerschlagen", "desc": "12 schwere Gegner (AT-ST oder AT-AT) im Canyon besiegen", "target": 12},
			"elite_hunter": {"desc": "AT-AT innerhalb von 75 Sekunden nach seinem Erscheinen besiegen", "target": 75},
		}, ["tactical_specialist"]),
		"start_credits": 215,
		"lives": 18,
		"enemy_hp_mult": 1.05,
		"enemy_speed_mult": 1.03,
		"reward_mult": 1.0,
		"build_blocked": 			[Rect2(-15.8, -2.6, 2.6, 3.0),
			Rect2(-4.8, -3.4, 2.4, 2.8),
			Rect2(9.8, -9.2, 4.0, 3.0),
			Rect2(-11.4, 8.8, 4.0, 1.8),
			Rect2(2.0, 8.8, 4.4, 1.8),
			Rect2(11.4, 8.0, 3.6, 2.6),
		],
		"build_zone_note": "Schmale Plateauflächen zwischen den Schluchtwänden; gemeinsame Stellungen an der Route-Merge-Zone.",
		"rewards": {"unlocks": "frozen_lake", "credits_on_clear": 0, "note": "Schaltet Frozen Lake Crossing frei."},
	}


# --- Level 3: Frozen Lake Crossing -------------------------------------------------------

static func _level_frozen_lake() -> Dictionary:
	var routes := {
		"main": _route(
			"main", "Nordsee-Route", "Nordsee",
			"Langer Weg über das Nordeis · viele gute Stellungen",
			Color(0.42, 0.80, 1.0), 1.0,
			[
				Vector2(-17.2, -7.8), Vector2(-13.0, -7.8), Vector2(-13.0, -4.4),
				Vector2(-8.2, -4.4), Vector2(-8.2, -9.0), Vector2(-2.4, -9.0),
				Vector2(-2.4, -4.8), Vector2(2.6, -4.8), Vector2(2.6, -9.4),
				Vector2(7.8, -9.4), Vector2(7.8, -4.0), Vector2(10.0, -2.6),
				Vector2(10.0, 1.2), Vector2(11.6, 3.5), Vector2(13.0, 3.5),
			],
			["scout", "shield_bearer", "atSt", "atAt"],
			"lake_ice", "ice_arch", "lake_base_gate"
		),
		"north": _route(
			"north", "Südufer-Route", "Südufer",
			"Kurzer, direkter Uferweg mit engen Kurven · wenig Baufläche",
			Color(0.74, 0.58, 1.0), 1.0,
			[
				Vector2(-17.2, 8.6), Vector2(-13.2, 8.6), Vector2(-13.2, 5.6),
				Vector2(-8.4, 5.6), Vector2(-8.4, 9.0), Vector2(-2.6, 9.0),
				Vector2(-2.6, 5.8), Vector2(3.0, 5.8), Vector2(3.0, 9.2),
				Vector2(8.2, 9.2), Vector2(8.2, 6.6), Vector2(13.5, 6.6),
			],
			["stormtrooper", "scout", "technician"],
			"shore_snow", "lake_station_gate", "south_outpost_gate"
		),
	}
	# Hinweis: Die zweite Route nutzt aus historischen Gründen die ID "north"
	# (deutsche Bezeichnung "Südufer-Route"); die ID bleibt stabil für Wellendaten.
	var waves := [
		_w("Über das Eis", [
			_g("stormtrooper", 8, 0.85, ["main", "north"]),
		]),
		_w("Uferläufer", [
			_g("stormtrooper", 8, 0.75, ["main", "north"]),
			_g("scout", 5, 0.9, "main", 3.0),
		]),
		_w("Eisrisse", [
			_g("stormtrooper", 10, 0.65, ["main", "north"]),
			_g("scout", 6, 0.8, ["main", "north"], 2.5),
			_g("atSt", 1, 3.0, "main", 5.0),
		]),
		_w("Schildträger am Ufer", [
			_g("stormtrooper", 10, 0.6, ["main", "north"]),
			_g("scout", 6, 0.75, ["main", "north"], 2.0),
			_g("shield_bearer", 3, 4.2, ["main", "north"], 4.0),
			_g("atSt", 1, 3.0, "main", 6.0),
		]),
		_w("Gemischte Kolonnen", [
			_g("stormtrooper", 12, 0.55, ["main", "north"]),
			_g("scout", 8, 0.7, ["main", "north"], 2.0),
			_g("shield_bearer", 3, 4.0, ["main", "north"], 4.0),
			_g("technician", 1, 1.0, "main", 5.0),
			_g("atSt", 2, 3.0, "main", 6.5),
		]),
		_w("Doppeldruck", [
			_g("stormtrooper", 14, 0.5, ["main", "north"]),
			_g("scout", 8, 0.65, ["main", "north"], 1.5),
			_g("shield_bearer", 3, 3.8, ["main", "north"], 3.5),
			_g("technician", 2, 5.5, ["main", "north"], 5.0),
			_g("atSt", 2, 2.9, "main", 7.0),
		]),
		_w("Bruchkante", [
			_g("stormtrooper", 14, 0.48, ["main", "north"]),
			_g("scout", 10, 0.6, ["main", "north"], 1.5),
			_g("shield_bearer", 4, 3.6, ["main", "north"], 3.0),
			_g("technician", 2, 5.2, ["main", "north"], 4.5),
			_g("atSt", 3, 2.8, "main", 7.0),
		]),
		_w("Eissturm", [
			_g("stormtrooper", 16, 0.44, ["main", "north"]),
			_g("scout", 10, 0.55, ["main", "north"], 1.5),
			_g("shield_bearer", 4, 3.5, ["main", "north"], 3.0),
			_g("technician", 3, 5.0, "main", 4.5),
			_g("atSt", 3, 2.7, "main", 8.0),
		]),
		_w("Letzter Vorstoß über den See", [
			_g("stormtrooper", 18, 0.4, ["main", "north"]),
			_g("scout", 12, 0.5, ["main", "north"], 1.5),
			_g("shield_bearer", 5, 3.4, ["main", "north"], 3.0),
			_g("technician", 3, 5.0, ["main", "north"], 4.0),
			_g("atSt", 4, 2.6, "main", 8.5),
		]),
		_w("AT-AT über dem Eis", [
			_g("atAt", 1, 1.0, "main"),
			_g("stormtrooper", 14, 0.5, ["main", "north"], 6.0),
			_g("scout", 8, 0.6, ["main", "north"], 7.0),
			_g("shield_bearer", 3, 4.8, ["main", "north"], 11.0),
			_g("technician", 3, 5.2, "main", 8.0),
			_g("atSt", 3, 3.0, "main", 10.0),
		]),
	]
	_bolster(waves, [3, 5, 6, 7, 8, 9, 10, 10, 11, 0], "stormtrooper", ["main", "north"], 0.52, 4.0)
	return {
		"id": "frozen_lake",
		"planet_id": "hoth",
		"level_number": 3,
		"name": "Frozen Lake Crossing",
		"short_name": "Frozen Lake",
		"subtitle": "Zwei getrennte Seerouten · 10 Wellen",
		"description": "Ein weitläufiger gefrorener See mit sichtbaren Eisrissen, kleinen Inseln und verlassenen Messstationen. Die Nordroute ist lang und gut ausbaubar, die Süduferroute kurz und direkt.",
		"difficulty": "Mittel",
		"difficulty_rank": 3,
		"seed": 31,
		"biome": "ice",
		"map": "frozen_lake",
		"preview_theme": "lake",
		"theme": {
			"style": "lake",
			"terrain_seed": 31,
			"relief": "lake",
			"fog_density": 0.0050,
			"sun_color": Color(0.84, 0.93, 1.0),
			"sun_energy": 1.2,
			"ambient": 0.44,
			"accent": Color(0.55, 0.86, 1.0),
		},
		"base_position": Vector3(14.4, 0.0, 3.5),
		"base_blocker": Rect2(13.1, 1.8, 2.8, 3.4),
		"route_order": ["main", "north"],
		"routes": routes,
		"waves": waves,
		"boss": {
			"hp_mult": 1.25, "speed_mult": 1.06, "shield_mult": 1.15,
			"escort_note": "AT-AT über die Nordsee-Route, Begleitschutz auf beiden Seerouten.",
		},
		"events": {
			"allowed": ["ice_instability", "blizzard", "supply_drop"],
			"seed": 20261228,
			"reinforcement_route": "main",
			"reinforcement_entries": [],
			"overrides": {
				"ice_instability": {"name": "Eisinstabilität", "desc": "Gegner im markierten Eisfeld −30 % Tempo (10 s)", "radius": 3.4, "slow_factor": 0.70},
				"blizzard": {"name": "Schneetreiben über dem See", "desc": "Sicht und Reichweite aller Einheiten −20 %"},
				"supply_drop": {"credits": 80, "desc": "Liefert +80 Credits für die Verteidigung"},
			},
			"zones": [
				{"route": "main", "center": Vector2(-8.2, -4.6), "name": "Nordsee · Treibeis"},
				{"route": "north", "center": Vector2(-4.0, 9.0), "name": "Südufer · Bruchkante"},
				{"route": "main", "center": Vector2(2.6, -8.8), "name": "Nordsee · Eisrinne"},
			],
		},
		"objectives": _objective_profile(18, {
			"base_defender": {"name": "Seewache", "desc": "Mission mit mindestens 14 von 18 Basisleben abschließen", "target": 14},
			"heavy_threat": {"desc": "14 schwere Gegner (AT-ST oder AT-AT) auf dem See besiegen", "target": 14},
			"elite_hunter": {"desc": "AT-AT innerhalb von 75 Sekunden nach seinem Erscheinen besiegen", "target": 75},
			"synergy_expert": {"desc": "2 verschiedene Einheiten-Synergien am See aktivieren", "target": 2},
		}),
		"start_credits": 235,
		"lives": 18,
		"enemy_hp_mult": 1.12,
		"enemy_speed_mult": 1.06,
		"reward_mult": 1.0,
		"build_blocked": 			[Rect2(-15.6, -0.2, 2.4, 3.0),
			Rect2(-6.2, -1.8, 3.0, 2.2),
			Rect2(-0.8, -1.6, 2.6, 2.0),
			Rect2(4.2, -1.6, 2.4, 2.0),
			Rect2(9.8, -9.2, 3.8, 2.8),
			Rect2(12.6, 8.8, 3.0, 2.4),
			Rect2(-12.0, 0.8, 2.8, 2.2),
		],
		"build_zone_note": "Offene Eisflächen im Zentrum und an den Ufern; Eisinseln sperren kleinere Inselbereiche.",
		"rewards": {"unlocks": "abandoned_iceworks", "credits_on_clear": 0, "note": "Schaltet Abandoned Iceworks frei."},
	}


# --- Level 4: Abandoned Iceworks ---------------------------------------------------------

static func _level_abandoned_iceworks() -> Dictionary:
	var routes := {
		"main": _route(
			"main", "Haupteingang", "Haupteingang",
			"Zentraler Weg durch das Werksgelände · schwere Einheiten",
			Color(1.0, 0.69, 0.34), 1.0,
			[
				Vector2(-17.2, -1.2), Vector2(-12.8, -1.2), Vector2(-12.8, 3.6),
				Vector2(-8.2, 3.6), Vector2(-8.2, 0.2), Vector2(-3.0, 0.2),
				Vector2(-3.0, -3.4), Vector2(1.4, -3.4), Vector2(1.4, 1.4),
				Vector2(5.6, 1.4), Vector2(5.6, 3.0), Vector2(13.0, 3.0),
			],
			["stormtrooper", "shield_bearer", "technician", "atSt", "atAt"],
			"industrial_steel", "factory_gate", "factory_main_gate"
		),
		"north": _route(
			"north", "Nordzufahrt", "Nordzufahrt",
			"Schmaler Anlagenzugang im Norden · Späher und Techniker",
			Color(0.42, 0.80, 1.0), 1.0,
			[
				Vector2(-16.8, -9.4), Vector2(-11.6, -9.4), Vector2(-11.6, -6.0),
				Vector2(-6.0, -6.0), Vector2(-6.0, -9.2), Vector2(-0.4, -9.2),
				Vector2(-0.4, -6.2), Vector2(4.2, -6.2), Vector2(4.2, -2.4),
				Vector2(8.2, -2.4), Vector2(8.2, 0.0), Vector2(13.5, 0.0),
			],
			["scout", "technician", "stormtrooper"],
			"service_grate", "service_tunnel", "loading_dock"
		),
		"south": _route(
			"south", "Südlicher Containerweg", "Containerweg",
			"Außenbogen zwischen Containern und Rohrbrücken · Schildträger",
			Color(0.74, 0.58, 1.0), 1.0,
			[
				Vector2(-17.2, 9.6), Vector2(-13.0, 9.6), Vector2(-13.0, 6.6),
				Vector2(-8.6, 6.6), Vector2(-8.6, 9.8), Vector2(-3.0, 9.8),
				Vector2(-3.0, 6.6), Vector2(2.6, 6.6), Vector2(2.6, 9.8),
				Vector2(8.2, 9.8), Vector2(8.2, 6.6), Vector2(10.0, 6.6),
				Vector2(10.0, 8.8), Vector2(12.2, 8.8), Vector2(12.2, 6.4),
				Vector2(13.5, 6.2),
			],
			["shield_bearer", "stormtrooper", "atSt"],
			"container_rust", "container_gate", "cargo_shutter"
		),
	}
	var waves := [
		_w("Werksgelände", [
			_g("stormtrooper", 8, 0.85, ["main", "south"]),
		]),
		_w("Seitenzugang", [
			_g("stormtrooper", 8, 0.8, ["main", "south"]),
			_g("scout", 4, 0.95, ["north", "main"], 3.5),
		]),
		_w("Rohrbrücken", [
			_g("stormtrooper", 10, 0.7, ["main", "south", "north"]),
			_g("scout", 4, 0.85, ["north"], 2.0),
			_g("shield_bearer", 1, 4.5, ["main"], 4.5),
			_g("atSt", 1, 3.2, "main", 6.0),
		]),
		_w("Schildtechnik", [
			_g("stormtrooper", 10, 0.62, ["main", "south", "north"]),
			_g("scout", 5, 0.8, "north", 2.0),
			_g("shield_bearer", 2, 4.2, ["main", "south"], 4.0),
			_g("technician", 1, 1.0, "north", 5.5),
			_g("atSt", 1, 3.0, "main", 6.5),
		]),
		_w("Generatoren unter Druck", [
			_g("stormtrooper", 12, 0.58, ["main", "south", "north"]),
			_g("scout", 5, 0.75, "north", 1.8),
			_g("shield_bearer", 2, 4.0, ["main", "south"], 3.8),
			_g("technician", 2, 5.5, ["north", "main"], 5.0),
			_g("atSt", 2, 3.0, ["main", "south"], 6.5),
		]),
		_w("Containerkolonne", [
			_g("stormtrooper", 12, 0.52, ["main", "south", "north"]),
			_g("scout", 6, 0.7, "north", 1.5),
			_g("shield_bearer", 3, 3.8, ["main", "south", "north"], 3.5),
			_g("technician", 2, 5.2, ["north", "main"], 4.8),
			_g("atSt", 2, 2.9, ["main", "south"], 7.0),
		]),
		_w("Werkssturm", [
			_g("stormtrooper", 14, 0.48, ["main", "south", "north"]),
			_g("scout", 7, 0.65, "north", 1.5),
			_g("shield_bearer", 3, 3.6, ["main", "south", "north"], 3.2),
			_g("technician", 3, 5.0, ["north", "main"], 4.5),
			_g("atSt", 3, 2.8, ["main", "south"], 7.2),
		]),
		_w("Eisverkrustete Maschinen", [
			_g("stormtrooper", 16, 0.44, ["main", "south", "north"]),
			_g("scout", 8, 0.6, "north", 1.5),
			_g("shield_bearer", 4, 3.5, ["main", "south", "north"], 3.0),
			_g("technician", 3, 4.8, ["north", "main"], 4.5),
			_g("atSt", 3, 2.7, ["main", "south"], 8.0),
		]),
		_w("Letzte Schicht", [
			_g("stormtrooper", 18, 0.4, ["main", "south", "north"]),
			_g("scout", 8, 0.55, "north", 1.5),
			_g("shield_bearer", 4, 3.4, ["main", "south", "north"], 3.0),
			_g("technician", 4, 4.6, ["north", "main"], 4.0),
			_g("atSt", 4, 2.6, ["main", "south"], 8.5),
		]),
		_w("AT-AT im Werk", [
			_g("atAt", 1, 1.0, "main"),
			_g("stormtrooper", 12, 0.5, ["main", "south"], 6.0),
			_g("scout", 6, 0.65, ["north", "main"], 7.0),
			_g("shield_bearer", 3, 4.6, ["north", "south"], 10.0),
			_g("technician", 4, 4.8, ["north", "main"], 7.5),
			_g("atSt", 4, 2.9, ["main", "south"], 9.5),
		]),
	]
	_bolster(waves, [4, 7, 9, 10, 12, 13, 15, 16, 18, 6], "stormtrooper", ["main", "south", "north"], 0.5, 4.0)
	return {
		"id": "abandoned_iceworks",
		"planet_id": "hoth",
		"level_number": 4,
		"name": "Abandoned Iceworks",
		"short_name": "Iceworks",
		"subtitle": "Drei Werkszugänge · 10 Wellen",
		"description": "Eine verlassene arktische Industrieanlage mit Förderanlagen, Containern und vereisten Maschinen. Drei Zugänge mit unterschiedlichen Verteidigungsprofilen fordern eine flexible Aufstellung.",
		"difficulty": "Mittel bis schwer",
		"difficulty_rank": 4,
		"seed": 47,
		"biome": "ice",
		"map": "abandoned_iceworks",
		"preview_theme": "industrial",
		"theme": {
			"style": "industrial",
			"terrain_seed": 47,
			"relief": "industrial",
			"fog_density": 0.0058,
			"sun_color": Color(0.95, 0.88, 0.82),
			"sun_energy": 1.05,
			"ambient": 0.36,
			"accent": Color(1.0, 0.62, 0.36),
		},
		"base_position": Vector3(14.4, 0.0, 3.0),
		"base_blocker": Rect2(13.2, 1.4, 2.8, 3.2),
		"route_order": ["main", "north", "south"],
		"routes": routes,
		"waves": waves,
		"boss": {
			"hp_mult": 1.4, "speed_mult": 1.1, "shield_mult": 1.25,
			"escort_note": "AT-AT durch den Haupteingang, Schildträger und Techniker über Nord- und Südwege.",
		},
		"events": {
			"allowed": ["supply_drop", "enemy_reinforcement", "ice_instability", "blizzard"],
			"seed": 20261229,
			"reinforcement_route": "south",
			"reinforcement_entries": [
				{"type": "stormtrooper", "count": 3, "interval": 0.6, "delay": 0.0},
				{"type": "scout", "count": 2, "interval": 0.8, "delay": 1.5},
				{"type": "shield_bearer", "count": 1, "interval": 1.0, "delay": 3.0},
			],
			"overrides": {
				"blizzard": {"name": "Energieausfall", "desc": "Kontrollsysteme gestört – Sicht und Reichweite aller Einheiten −20 %"},
				"supply_drop": {"name": "Versorgungskonvoi", "credits": 85, "desc": "Liefert +85 Credits für die Verteidigung"},
				"ice_instability": {"name": "Kühlmittel-Leck", "desc": "Gegner im markierten Feld −35 % Tempo (10 s)"},
				"enemy_reinforcement": {"desc": "Zusätzliche mechanische Gruppe über den Containerweg"},
			},
			"zones": [
				{"route": "main", "center": Vector2(-3.0, 0.2), "name": "Haupteingang · Kühlmittel"}
			],
		},
		"objectives": _objective_profile(16, {
			"base_defender": {"name": "Werkschutz", "desc": "Mission mit mindestens 13 von 16 Basisleben abschließen", "target": 13},
			"heavy_threat": {"desc": "16 schwere Gegner (AT-ST oder AT-AT) im Werk besiegen", "target": 16},
			"elite_hunter": {"desc": "AT-AT innerhalb von 70 Sekunden nach seinem Erscheinen besiegen", "target": 70},
			"synergy_expert": {"desc": "2 verschiedene Einheiten-Synergien im Werk aktivieren", "target": 2},
		}, ["unit_master"]),
		"start_credits": 250,
		"lives": 16,
		"enemy_hp_mult": 1.2,
		"enemy_speed_mult": 1.1,
		"reward_mult": 1.0,
		"build_blocked": 			[Rect2(-15.4, -8.2, 2.4, 2.6),
			Rect2(-11.4, 4.4, 1.8, 1.4),
			Rect2(-5.0, 3.8, 2.2, 1.8),
			Rect2(2.8, -9.2, 2.6, 1.6),
			Rect2(9.6, -5.0, 1.8, 1.8),
			Rect2(11.6, -5.6, 3.2, 2.8),
			Rect2(-15.6, 1.6, 2.0, 2.0),
		],
		"build_zone_note": "Beton-/Metallplattformen zwischen Förderanlagen, Containern und Rohren; Nordzugang bietet die besten weiten Sichtlinien.",
		"rewards": {"unlocks": "shattered_ridge", "credits_on_clear": 0, "note": "Schaltet Shattered Ridge frei."},
	}


# --- Level 5: Shattered Ridge ------------------------------------------------------------

static func _level_shattered_ridge() -> Dictionary:
	var routes := {
		"main": _route(
			"main", "Breiter Gebirgspass", "Hauptpass",
			"Mittlerer Weg über den Hauptkamm · gemischte Kolonnen",
			Color(1.0, 0.69, 0.34), 1.0,
			[
				Vector2(-17.2, 1.0), Vector2(-12.8, 1.0), Vector2(-12.8, -2.2),
				Vector2(-8.0, -2.2), Vector2(-8.0, 3.4), Vector2(-3.0, 3.4),
				Vector2(-3.0, -1.0), Vector2(2.2, -1.0), Vector2(2.2, 3.8),
				Vector2(6.0, 3.8), Vector2(9.2, 3.7), Vector2(11.0, 3.5),
				Vector2(13.0, 3.5),
			],
			["stormtrooper", "shield_bearer", "technician", "atSt", "atAt"],
			"ridge_snow", "ridge_pass_arch", "ridge_base_gate"
		),
		"north": _route(
			"north", "Gewundener Nordgrat", "Nordgrat",
			"Langer, verwinkelter Höhenweg · schnelle Späher",
			Color(0.42, 0.80, 1.0), 1.0,
			[
				Vector2(-16.8, -8.8), Vector2(-12.4, -8.8), Vector2(-12.4, -5.6),
				Vector2(-7.6, -5.6), Vector2(-7.6, -9.2), Vector2(-2.0, -9.2),
				Vector2(-2.0, -5.8), Vector2(3.4, -5.8), Vector2(3.4, -9.6),
				Vector2(8.4, -9.6), Vector2(8.4, -5.4), Vector2(11.4, -5.4),
				Vector2(11.4, -1.2), Vector2(11.4, 0.4), Vector2(13.5, 0.4),
			],
			["scout", "shield_bearer", "technician"],
			"ridge_ice", "ice_cave", "ridge_north_door"
		),
		"south": _route(
			"south", "Schmaler Südgrat", "Südgrat",
			"Kurzer, enger Gratzugang · wenig Stellfläche, hoher Druck",
			Color(0.74, 0.58, 1.0), 1.0,
			[
				Vector2(-17.2, 9.2), Vector2(-13.2, 9.2), Vector2(-13.2, 6.6),
				Vector2(-8.0, 6.6), Vector2(-8.0, 9.4), Vector2(-2.2, 9.4),
				Vector2(-2.2, 6.6), Vector2(3.2, 6.6), Vector2(3.2, 8.8),
				Vector2(8.0, 8.8), Vector2(8.0, 6.6), Vector2(13.5, 6.6),
			],
			["stormtrooper", "scout", "atSt"],
			"ledge_rock", "rock_tunnel", "ridge_south_sally"
		),
	}
	var waves := [
		_w("Gratwache", [
			_g("stormtrooper", 8, 0.85, ["main", "south"]),
		]),
		_w("Drei Kammpfade", [
			_g("stormtrooper", 8, 0.75, ["main", "north", "south"]),
			_g("scout", 5, 0.85, ["north", "south"], 3.0),
		]),
		_w("Windschneise", [
			_g("stormtrooper", 10, 0.65, ["main", "north", "south"]),
			_g("scout", 5, 0.75, ["north", "main"], 2.0),
			_g("shield_bearer", 1, 4.5, ["south"], 4.0),
			_g("atSt", 1, 3.0, "main", 5.5),
		]),
		_w("Doppelzange", [
			_g("stormtrooper", 10, 0.6, ["main", "south", "north"]),
			_g("scout", 6, 0.7, ["north", "main"], 1.8),
			_g("shield_bearer", 2, 4.0, ["main", "south"], 3.8),
			_g("technician", 1, 1.0, "north", 5.0),
			_g("atSt", 1, 3.0, "main", 6.0),
		]),
		_w("Gratsturm", [
			_g("stormtrooper", 12, 0.55, ["main", "south", "north"]),
			_g("scout", 8, 0.65, ["north", "main"], 1.5),
			_g("shield_bearer", 2, 3.9, ["main", "south"], 3.5),
			_g("technician", 2, 5.2, ["north", "main"], 4.5),
			_g("atSt", 2, 2.9, ["main", "south"], 6.5),
		]),
		_w("Eisformationen", [
			_g("stormtrooper", 12, 0.5, ["main", "south", "north"]),
			_g("scout", 8, 0.6, ["north", "main"], 1.5),
			_g("shield_bearer", 3, 3.7, ["main", "south", "north"], 3.2),
			_g("technician", 2, 5.0, ["north", "main"], 4.5),
			_g("atSt", 2, 2.8, ["main", "south"], 7.0),
		]),
		_w("Gleichzeitiger Ansturm", [
			_g("stormtrooper", 14, 0.46, ["main", "south", "north"]),
			_g("scout", 10, 0.56, ["north", "main"], 1.2),
			_g("shield_bearer", 3, 3.6, ["main", "south", "north"], 3.0),
			_g("technician", 2, 4.8, ["north", "main"], 4.2),
			_g("atSt", 3, 2.7, ["main", "south"], 7.0),
		]),
		_w("Sturmboen", [
			_g("stormtrooper", 16, 0.42, ["main", "south", "north"]),
			_g("scout", 10, 0.52, ["north", "main", "south"], 1.2),
			_g("shield_bearer", 4, 3.4, ["main", "south", "north"], 3.0),
			_g("technician", 3, 4.6, ["north", "main"], 4.0),
			_g("atSt", 3, 2.6, ["main", "south"], 7.8),
		]),
		_w("Zerklüftete Linien", [
			_g("stormtrooper", 18, 0.4, ["main", "south", "north"]),
			_g("scout", 12, 0.48, ["north", "main", "south"], 1.2),
			_g("shield_bearer", 4, 3.4, ["main", "south", "north"], 2.8),
			_g("technician", 3, 4.5, ["north", "main"], 3.8),
			_g("atSt", 4, 2.5, ["main", "south"], 8.2),
		]),
		_w("AT-AT am Hauptkamm", [
			_g("atAt", 1, 1.0, "main"),
			_g("stormtrooper", 12, 0.5, ["main", "south", "north"], 6.0),
			_g("scout", 10, 0.55, ["north", "south"], 7.0),
			_g("shield_bearer", 3, 4.4, ["main", "south", "north"], 10.0),
			_g("technician", 3, 4.6, ["north", "main"], 7.5),
			_g("atSt", 4, 2.8, ["main", "south"], 9.5),
		]),
	]
	_bolster(waves, [5, 7, 9, 11, 13, 14, 16, 17, 20, 0], "scout", ["north", "south", "main"], 0.52, 3.2)
	return {
		"id": "shattered_ridge",
		"planet_id": "hoth",
		"level_number": 5,
		"name": "Shattered Ridge",
		"short_name": "Shattered Ridge",
		"subtitle": "Drei Gebirgsrouten · 10 Wellen",
		"description": "Zerklüftete Bergzüge mit drei deutlich verschiedenen Angriffswegen: ein breiter Hauptpass, ein langer Nordgrat und ein kurzer, enger Südgrat. Gleichzeitige Angriffe bestrafen jede Konzentration auf einen Punkt.",
		"difficulty": "Schwer",
		"difficulty_rank": 5,
		"seed": 59,
		"biome": "ice",
		"map": "shattered_ridge",
		"preview_theme": "ridge",
		"theme": {
			"style": "ridge",
			"terrain_seed": 59,
			"relief": "ridge",
			"fog_density": 0.0048,
			"sun_color": Color(0.96, 0.90, 0.88),
			"sun_energy": 1.15,
			"ambient": 0.34,
			"accent": Color(0.66, 0.80, 1.0),
		},
		"base_position": Vector3(14.4, 0.0, 3.5),
		"base_blocker": Rect2(13.1, 1.8, 2.8, 3.4),
		"route_order": ["main", "north", "south"],
		"routes": routes,
		"waves": waves,
		"boss": {
			"hp_mult": 1.6, "speed_mult": 1.15, "shield_mult": 1.4,
			"escort_note": "AT-AT über den Hauptpass, schnelle Späher über Nord- und Südgrat, Techniker über den Nordgrat.",
		},
		"events": {
			"allowed": ["blizzard", "supply_drop", "ice_instability", "enemy_reinforcement"],
			"seed": 20261230,
			"reinforcement_route": "north",
			"reinforcement_entries": [
				{"type": "stormtrooper", "count": 4, "interval": 0.55, "delay": 0.0},
				{"type": "scout", "count": 3, "interval": 0.7, "delay": 1.4},
				{"type": "shield_bearer", "count": 1, "interval": 1.0, "delay": 3.0},
			],
			"overrides": {
				"blizzard": {"name": "Starke Windböen", "desc": "Sicht und Reichweite aller Einheiten −20 %", "weight": 4.0},
				"supply_drop": {"credits": 65, "desc": "Liefert +65 Credits für die Verteidigung"},
				"enemy_reinforcement": {"desc": "Zusätzliche Gruppe über den Nordgrat"},
			},
			"zones": [
				{"route": "main", "center": Vector2(-8.0, 3.4), "name": "Hauptpass · Windecke"},
				{"route": "south", "center": Vector2(-4.0, 6.6), "name": "Südgrat · Eisplatte"},
				{"route": "north", "center": Vector2(3.4, -5.8), "name": "Nordgrat · Gratkehre"},
			],
		},
		"objectives": _objective_profile(16, {
			"base_defender": {"name": "Kammhalter", "desc": "Mission mit mindestens 13 von 16 Basisleben abschließen", "target": 13},
			"heavy_threat": {"desc": "20 schwere Gegner (AT-ST oder AT-AT) an den Graten besiegen", "target": 20},
			"elite_hunter": {"desc": "AT-AT innerhalb von 60 Sekunden nach seinem Erscheinen besiegen", "target": 60},
		}),
		"start_credits": 265,
		"lives": 16,
		"enemy_hp_mult": 1.3,
		"enemy_speed_mult": 1.15,
		"reward_mult": 1.0,
		"build_blocked": 			[Rect2(-15.6, 2.4, 2.4, 2.4),
			Rect2(-6.2, 0.8, 2.0, 1.5),
			Rect2(0.6, -4.6, 2.2, 2.0),
			Rect2(5.4, -8.6, 2.2, 1.6),
			Rect2(12.2, -7.8, 3.4, 2.4),
			Rect2(14.4, 8.0, 2.8, 2.4),
			Rect2(-5.4, 10.4, 4.0, 1.4),
		],
		"build_zone_note": "Terrasse zwischen Hauptpass und Nordgrat für zentrale Stellungen; Südgrat bietet nur schmale, nahe Positionen an der Basis.",
		"rewards": {"unlocks": "glacier_fortress", "credits_on_clear": 0, "note": "Schaltet Glacier Fortress frei."},
	}


# --- Level 6: Glacier Fortress -----------------------------------------------------------

static func _level_glacier_fortress() -> Dictionary:
	var routes := {
		"main": _route(
			"main", "Festungs-Hauptkorridor", "Hauptkorridor",
			"Zentraler Korridor durch die Vorwerke · schwere Kolonnen",
			Color(1.0, 0.69, 0.34), 1.0,
			[
				Vector2(-17.2, -0.8), Vector2(-13.4, -0.8), Vector2(-11.2, 2.8),
				Vector2(-6.8, 3.2), Vector2(-5.2, -0.8), Vector2(-0.8, -2.2),
				Vector2(0.6, 1.6), Vector2(4.8, 2.8), Vector2(6.4, 0.8),
				Vector2(8.8, 1.4), Vector2(9.6, 3.4), Vector2(13.0, 3.5),
			],
			["stormtrooper", "shield_bearer", "technician", "atSt", "atAt"],
			"fortress_ice", "fortress_gate", "fortress_blast_gate"
		),
		"north": _route(
			"north", "Gletscherpass", "Gletscherpass",
			"Langer Weg entlang der Gletscherwand · Späher und Schildträger",
			Color(0.42, 0.80, 1.0), 1.0,
			[
				Vector2(-16.8, -9.4), Vector2(-13.2, -9.4), Vector2(-13.2, -6.0),
				Vector2(-8.8, -6.0), Vector2(-8.8, -9.6), Vector2(-3.4, -9.6),
				Vector2(-3.4, -6.2), Vector2(1.8, -6.2), Vector2(1.8, -9.6),
				Vector2(6.8, -9.6), Vector2(6.8, -5.8), Vector2(10.8, -5.8),
				Vector2(10.8, -2.4), Vector2(11.8, -0.6), Vector2(13.5, 0.4),
			],
			["scout", "shield_bearer", "technician"],
			"glacier_ice", "glacier_cave", "glacier_sally"
		),
		"south": _route(
			"south", "Südlicher Zugangsweg", "Südlicher Zugang",
			"Gewundener Zugang durch das tiefe Schneebecken · gemischte Gruppen",
			Color(0.74, 0.58, 1.0), 1.0,
			[
				Vector2(-17.2, 9.4), Vector2(-13.2, 9.4), Vector2(-13.2, 6.6),
				Vector2(-8.8, 6.6), Vector2(-8.8, 9.6), Vector2(-3.4, 9.6),
				Vector2(-3.4, 6.4), Vector2(1.8, 6.4), Vector2(1.8, 9.6),
				Vector2(7.0, 9.6), Vector2(7.0, 6.6), Vector2(13.5, 6.6),
			],
			["stormtrooper", "shield_bearer", "technician", "atSt"],
			"snow_basin", "snow_trench", "basin_sally"
		),
	}
	var waves := [
		_w("Vorwerk-Aufklärung", [
			_g("stormtrooper", 8, 0.8, ["main", "south"]),
			_g("scout", 4, 0.9, "north", 3.0),
		]),
		_w("Drei Tore", [
			_g("stormtrooper", 8, 0.72, ["main", "south", "north"]),
			_g("scout", 6, 0.8, ["north", "south"], 2.2),
		]),
		_w("Schildwälle", [
			_g("stormtrooper", 10, 0.62, ["main", "south", "north"]),
			_g("scout", 6, 0.75, ["north", "south", "main"], 1.8),
			_g("shield_bearer", 2, 4.2, ["main", "south"], 3.8),
			_g("atSt", 1, 3.0, "main", 5.5),
		]),
		_w("Techniker-Kolonne", [
			_g("stormtrooper", 10, 0.58, ["main", "south", "north"]),
			_g("scout", 6, 0.7, ["north", "south", "main"], 1.5),
			_g("shield_bearer", 2, 4.0, ["main", "south", "north"], 3.5),
			_g("technician", 2, 5.0, ["north", "south"], 4.5),
			_g("atSt", 2, 2.9, ["main", "north"], 6.0),
		]),
		_w("Gletscherfront", [
			_g("stormtrooper", 12, 0.52, ["main", "south", "north"]),
			_g("scout", 8, 0.65, ["north", "south", "main"], 1.4),
			_g("shield_bearer", 3, 3.8, ["main", "south", "north"], 3.2),
			_g("technician", 2, 4.8, ["north", "south"], 4.2),
			_g("atSt", 2, 2.8, ["main", "north"], 6.8),
		]),
		_w("Eisbarrikade", [
			_g("stormtrooper", 12, 0.48, ["main", "south", "north"]),
			_g("scout", 8, 0.6, ["north", "south", "main"], 1.2),
			_g("shield_bearer", 3, 3.6, ["main", "south", "north"], 3.0),
			_g("technician", 3, 4.6, ["north", "south"], 4.0),
			_g("atSt", 3, 2.7, ["main", "north"], 7.0),
		]),
		_w("Festungssturm", [
			_g("stormtrooper", 14, 0.44, ["main", "south", "north"]),
			_g("scout", 10, 0.55, ["north", "south", "main"], 1.2),
			_g("shield_bearer", 4, 3.5, ["main", "south", "north"], 2.8),
			_g("technician", 3, 4.5, ["north", "south"], 3.8),
			_g("atSt", 3, 2.6, ["main", "north"], 7.5),
		]),
		_w("Gletscherwand unter Druck", [
			_g("stormtrooper", 16, 0.42, ["main", "south", "north"]),
			_g("scout", 10, 0.52, ["north", "south", "main"], 1.2),
			_g("shield_bearer", 4, 3.4, ["main", "south", "north"], 2.8),
			_g("technician", 4, 4.4, ["north", "south"], 3.6),
			_g("atSt", 4, 2.5, ["main", "north"], 7.8),
		]),
		_w("Letzte Verteidigungslinie", [
			_g("stormtrooper", 18, 0.38, ["main", "south", "north"]),
			_g("scout", 12, 0.48, ["north", "south", "main"], 1.0),
			_g("shield_bearer", 5, 3.3, ["main", "south", "north"], 2.6),
			_g("technician", 4, 4.2, ["north", "south"], 3.4),
			_g("atSt", 5, 2.4, ["main", "north", "south"], 8.0),
		]),
		_w("AT-AT vor der Festung", [
			_g("atAt", 1, 1.0, "main"),
			_g("stormtrooper", 16, 0.46, ["main", "south", "north"], 5.5),
			_g("scout", 10, 0.52, ["north", "south"], 6.5),
			_g("shield_bearer", 4, 4.2, ["main", "south", "north"], 9.0),
			_g("technician", 4, 4.4, ["north", "south", "main"], 7.0),
			_g("atSt", 5, 2.7, ["main", "north", "south"], 9.0),
		]),
	]
	_bolster(waves, [3, 5, 7, 8, 9, 10, 11, 12, 14, 13], "stormtrooper", ["main", "north", "south"], 0.46, 3.8)
	_bolster(waves, [0, 0, 0, 1, 1, 2, 2, 2, 3, 3], "shield_bearer", ["north", "south"], 1.4, 6.5)
	return {
		"id": "glacier_fortress",
		"planet_id": "hoth",
		"level_number": 6,
		"name": "Glacier Fortress",
		"short_name": "Glacier Fortress",
		"subtitle": "Drei Festungsrouten · Finale · 10 Wellen",
		"description": "Die militärische Festung tief im Gletscher. Drei voll ausgebaute Hauptrouten, vereiste Mauern und ein imposantes Verteidigungszentrum bilden den Höhepunkt der Hoth-Kampagne.",
		"difficulty": "Sehr schwer",
		"difficulty_rank": 6,
		"seed": 73,
		"biome": "ice",
		"map": "glacier_fortress",
		"preview_theme": "fortress",
		"theme": {
			"style": "fortress",
			"terrain_seed": 73,
			"relief": "fortress",
			"fog_density": 0.0052,
			"sun_color": Color(0.78, 0.86, 1.0),
			"sun_energy": 1.05,
			"ambient": 0.30,
			"accent": Color(0.45, 0.80, 1.0),
		},
		"base_position": Vector3(14.4, 0.0, 3.4),
		"base_blocker": Rect2(13.2, 1.6, 2.8, 3.4),
		"route_order": ["main", "north", "south"],
		"routes": routes,
		"waves": waves,
		"boss": {
			"hp_mult": 1.85, "speed_mult": 1.2, "shield_mult": 1.6,
			"escort_note": "Finaler AT-AT mit verstärktem Schild, schnellerem Sturm und Begleitschutz über alle drei Routen.",
		},
		"events": {
			"allowed": ["blizzard", "supply_drop", "ice_instability", "enemy_reinforcement"],
			"seed": 20261231,
			"attempt_min": 10.0,
			"attempt_max": 18.0,
			"reinforcement_route": "north",
			"reinforcement_entries": [
				{"type": "stormtrooper", "count": 4, "interval": 0.5, "delay": 0.0},
				{"type": "shield_bearer", "count": 2, "interval": 1.2, "delay": 1.5},
				{"type": "scout", "count": 2, "interval": 0.7, "delay": 2.5},
				{"type": "technician", "count": 1, "interval": 1.0, "delay": 3.5},
			],
			"overrides": {
				"blizzard": {"name": "Gletschersturm", "desc": "Sicht und Reichweite aller Einheiten −20 %", "weight": 4.0, "max_per_battle": 3},
				"supply_drop": {"credits": 60, "desc": "Liefert +60 Credits für die Verteidigung"},
				"enemy_reinforcement": {"desc": "Zusätzliche Schildgruppe über den Gletscherpass"},
			},
			"zones": [
				{"route": "main", "center": Vector2(-6.0, 1.2), "name": "Hauptkorridor · Eisdecke"},
				{"route": "north", "center": Vector2(1.8, -6.2), "name": "Gletscherpass · Pressung"},
				{"route": "south", "center": Vector2(-0.8, 6.4), "name": "Südlicher Zugang · Schneebecken"},
			],
		},
		"objectives": _objective_profile(14, {
			"base_defender": {"name": "Festungskommandant", "desc": "Mission mit mindestens 11 von 14 Basisleben abschließen", "target": 11},
			"heavy_threat": {"desc": "24 schwere Gegner (AT-ST oder AT-AT) vor der Festung besiegen", "target": 24},
			"elite_hunter": {"desc": "AT-AT innerhalb von 55 Sekunden nach seinem Erscheinen besiegen", "target": 55},
			"efficient_defense": {"desc": "Sieg mit höchstens 2 Basisdurchbrüchen", "target": 2},
		}),
		"start_credits": 285,
		"lives": 14,
		"enemy_hp_mult": 1.42,
		"enemy_speed_mult": 1.22,
		"reward_mult": 1.0,
		"build_blocked": 			[Rect2(-16.2, 3.0, 2.2, 2.2),
			Rect2(-10.4, 4.4, 2.2, 1.6),
			Rect2(-5.6, -4.8, 2.4, 1.8),
			Rect2(2.8, -4.4, 2.2, 1.6),
			Rect2(12.4, -8.8, 3.4, 3.0),
			Rect2(14.4, 8.2, 2.6, 2.2),
			Rect2(-6.4, -7.4, 2.0, 1.6),
		],
		"build_zone_note": "Mehrere getrennte Plattformen zwischen Vorwerken und Gletscherwänden; zentrale Stellungen decken zwei Routen ab, kosten aber Flexibilität.",
		"rewards": {"unlocks": "", "credits_on_clear": 0, "note": "Finale der Hoth-Kampagne; höchste Medaillen- und Wertungsstufe."},
	}
