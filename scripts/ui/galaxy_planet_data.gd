class_name GalaxyPlanetData
extends RefCounted
## Datengetriebene Beschreibung des holografischen Planetensystems.
##
## Quelle der Wahrheit fuer spielbare Planeten und Level bleibt CampaignData bzw.
## HothLevels. Diese Datei ergaenzt das Darstellungs-Katalog der drei projizierten
## Himmelkoerper: Hoth (voll spielbar) sowie zwei reine Platzhalter-Projektionen
## (UNBEKANNTES SYSTEM 02 / 03) ohne Level, Gegner, Kampagnen oder Weltgeometrie.
## Platzhalter stehen bewusst NICHT in CampaignData.

const PLANET_ID := "hoth"
const PLACEHOLDER_02 := "unknown_02"
const PLACEHOLDER_03 := "unknown_03"
const PREVIEW_DIR := "res://assets/galaxy/previews"

## Katalog aller projizierten Koerper in Carousel-Reihenfolge.
const BODIES: Array[Dictionary] = [
	{
		"id": "hoth",
		"name": "Hoth",
		"short_name": "HOTH",
		"subtitle": "Eiswelt · Äußerer Rand",
		"style": "ice",
		"playable": true,
		"placeholder": false,
		"seed": 11,
		"subdivisions": 3,
		"overview_scale": 0.90,
		"zoom_scale": 1.42,
		"yaw_offset": 0.0,
		"pitch_offset": 0.14,
		"roll_offset": -0.12,
		"description": "Eiswelt am äußeren Rand. Sechs Einsatzorte sind direkt auf der Planetenoberfläche verankert.",
		"markers": {
			"echo_base": {"lon": -32.0, "lat": 20.0},
			"whiteout_canyon": {"lon": 16.0, "lat": 38.0},
			"frozen_lake": {"lon": 26.0, "lat": -14.0},
			"abandoned_iceworks": {"lon": 146.0, "lat": 16.0},
			"shattered_ridge": {"lon": 176.0, "lat": -16.0},
			"glacier_fortress": {"lon": -140.0, "lat": 12.0},
		},
	},
	{
		"id": "unknown_02",
		"name": "UNBEKANNTES SYSTEM 02",
		"short_name": "SYSTEM 02",
		"subtitle": "Wüstenwelt · Unkartiert",
		"style": "desert",
		"playable": false,
		"placeholder": true,
		"seed": 23,
		"subdivisions": 3,
		"overview_scale": 0.74,
		"zoom_scale": 1.28,
		"yaw_offset": 0.55,
		"pitch_offset": 0.04,
		"roll_offset": 0.16,
		"description": "Ockerfarbene Wüstenwelt mit tiefen Canyons und weiten Dünenfeldern.",
		"placeholder_headline": "PLANET NOCH NICHT VERFÜGBAR",
		"placeholder_text": "Dieses Planetensystem wurde noch nicht vollständig kartiert. Weitere Missionen werden zu einem späteren Zeitpunkt verfügbar sein.",
		"palette": {
			"sand": Color(0.80, 0.59, 0.35),
			"sand_hi": Color(0.94, 0.78, 0.49),
			"ochre": Color(0.56, 0.34, 0.18),
			"rust": Color(0.34, 0.19, 0.11),
			"basalt": Color(0.13, 0.09, 0.09),
			"cap": Color(0.92, 0.82, 0.66),
		},
		"look": {
			"atmo": Color(1.0, 0.60, 0.28),
			"grid": Color(1.0, 0.78, 0.46),
			"cloud": Color(0.95, 0.78, 0.52),
			"emission": Color(0.40, 0.18, 0.05),
			"ring": Color(1.0, 0.68, 0.34),
		},
	},
	{
		"id": "unknown_03",
		"name": "UNBEKANNTES SYSTEM 03",
		"short_name": "SYSTEM 03",
		"subtitle": "Ozeanwelt · Unkartiert",
		"style": "verdant",
		"playable": false,
		"placeholder": true,
		"seed": 37,
		"subdivisions": 3,
		"overview_scale": 0.72,
		"zoom_scale": 1.26,
		"yaw_offset": -0.5,
		"pitch_offset": -0.03,
		"roll_offset": -0.2,
		"description": "Dunkle Ozeane mit organischen Landmassen, türkisfarbenen Küsten und dichtem Wolkenband.",
		"placeholder_headline": "PLANET NOCH NICHT VERFÜGBAR",
		"placeholder_text": "Dieses Planetensystem wurde noch nicht vollständig kartiert. Weitere Missionen werden zu einem späteren Zeitpunkt verfügbar sein.",
		"palette": {
			"ocean_deep": Color(0.012, 0.09, 0.14),
			"ocean": Color(0.025, 0.23, 0.30),
			"shallow": Color(0.08, 0.50, 0.48),
			"land_dark": Color(0.035, 0.19, 0.11),
			"land": Color(0.09, 0.36, 0.19),
			"highland": Color(0.42, 0.42, 0.22),
			"ice": Color(0.78, 0.91, 0.91),
		},
		"look": {
			"atmo": Color(0.24, 0.92, 0.78),
			"grid": Color(0.42, 0.95, 0.82),
			"cloud": Color(0.86, 0.97, 0.95),
			"emission": Color(0.05, 0.34, 0.28),
			"ring": Color(0.30, 0.92, 0.78),
		},
	},
]

const EVENT_LABELS := {
	"blizzard": "Schneesturm",
	"supply_drop": "Versorgungsschiff",
	"ice_instability": "Eisinstabilität",
	"enemy_reinforcement": "Feindliche Verstärkung",
}

const STATUS_AVAILABLE := "available"
const STATUS_COMPLETED := "completed"
const STATUS_LOCKED := "locked"


## Alle projizierten Koerper (Kopien) in Carousel-Reihenfolge.
static func bodies() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for raw in BODIES:
		out.append((raw as Dictionary).duplicate(true))
	return out


static func body_ids() -> Array[String]:
	var out: Array[String] = []
	for raw in BODIES:
		out.append(str((raw as Dictionary).get("id", "")))
	return out


static func has_body(planet_id: String) -> bool:
	for raw in BODIES:
		if str((raw as Dictionary).get("id", "")) == planet_id:
			return true
	return false


static func body_def(planet_id: String) -> Dictionary:
	for raw in BODIES:
		if str((raw as Dictionary).get("id", "")) == planet_id:
			return (raw as Dictionary).duplicate(true)
	return {}


static func is_playable(planet_id: String) -> bool:
	if not has_body(planet_id):
		return false
	if not CampaignData.has_planet(planet_id):
		return false
	return bool(body_def(planet_id).get("playable", false))


static func is_placeholder(planet_id: String) -> bool:
	if not has_body(planet_id):
		return false
	return bool(body_def(planet_id).get("placeholder", false))


## Darstellungsprofil eines Koerpers (leer fuer unbekannte IDs).
static func planet_profile(planet_id: String) -> Dictionary:
	var body := body_def(planet_id)
	if body.is_empty():
		return {}
	var campaign_planet := CampaignData.get_planet(planet_id)
	var palette: Dictionary = (body.get("palette", {}) as Dictionary).duplicate(true)
	if not campaign_planet.is_empty() and palette.is_empty():
		palette = (campaign_planet.get("palette", {}) as Dictionary).duplicate(true)
	var look: Dictionary = (body.get("look", {}) as Dictionary).duplicate(true)
	return {
		"id": planet_id,
		"name": str(body.get("name", planet_id)),
		"short_name": str(body.get("short_name", planet_id)),
		"subtitle": str(body.get("subtitle", "")),
		"description": str(body.get("description", "")),
		"style": str(body.get("style", "ice")),
		"biome": str(campaign_planet.get("biome", body.get("style", "ice"))),
		"playable": bool(body.get("playable", false)),
		"placeholder": bool(body.get("placeholder", false)),
		"seed": int(body.get("seed", campaign_planet.get("seed", 11))),
		"subdivisions": int(body.get("subdivisions", 3)),
		"overview_scale": float(body.get("overview_scale", 0.84)),
		"zoom_scale": float(body.get("zoom_scale", 1.42)),
		"yaw_offset": float(body.get("yaw_offset", 0.0)),
		"pitch_offset": float(body.get("pitch_offset", 0.14)),
		"roll_offset": float(body.get("roll_offset", 0.0)),
		"palette": palette,
		"look": look,
		"placeholder_headline": str(body.get("placeholder_headline", "PLANET NOCH NICHT VERFÜGBAR")),
		"placeholder_text": str(body.get("placeholder_text", "Dieses Planetensystem wurde noch nicht vollständig kartiert.")),
	}


## Nur tatsaechlich spielbare Planeten (aus CampaignData), aktuell ausschliesslich Hoth.
static func playable_planet_ids() -> Array[String]:
	var out: Array[String] = []
	for def in CampaignData.planets():
		if bool(def.get("unlocked", true)):
			out.append(str(def.get("id", "")))
	return out


## Sphaerische Richtung (Einheitsvektor) aus Laenge/Breite in Grad. lon 0 zeigt nach +Z.
static func direction_from_angles(lon_deg: float, lat_deg: float) -> Vector3:
	var lon := deg_to_rad(lon_deg)
	var lat := deg_to_rad(lat_deg)
	return Vector3(sin(lon) * cos(lat), sin(lat), cos(lon) * cos(lat)).normalized()


## Alle Missionspunkte eines Planeten in Level-Reihenfolge, inklusive Oberflaechenrichtung.
## Platzhalter und unbekannte Sektoren liefern immer eine leere Liste.
static func markers_for(planet_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not is_playable(planet_id):
		return out
	var explicit: Dictionary = (body_def(planet_id).get("markers", {}) as Dictionary)
	var level_ids := CampaignData.level_ids_for(planet_id)
	for i in level_ids.size():
		var level_id := level_ids[i]
		var lon := 0.0
		var lat := 0.0
		if explicit.has(level_id):
			var entry: Dictionary = explicit[level_id]
			lon = float(entry.get("lon", 0.0))
			lat = float(entry.get("lat", 0.0))
		else:
			lon = -180.0 + (float(i) + 0.5) * (360.0 / float(maxi(1, level_ids.size())))
			lat = sin(float(i) * 2.399963 + 0.4) * 48.0
		var dir := direction_from_angles(lon, lat)
		out.append({
			"level_id": level_id,
			"planet_id": planet_id,
			"level_number": i + 1,
			"lon": lon,
			"lat": lat,
			"surface_dir": dir,
		})
	return out


static func marker_definition(planet_id: String, level_id: String) -> Dictionary:
	for def in markers_for(planet_id):
		if str(def.get("level_id", "")) == level_id:
			return def
	return {}


static func surface_direction(planet_id: String, level_id: String) -> Vector3:
	var def := marker_definition(planet_id, level_id)
	if def.is_empty():
		return Vector3.ZERO
	return def["surface_dir"] as Vector3


## Grosskreisbogen (Slerp) zwischen zwei Oberflaechenrichtungen auf der Einheitskugel.
static func route_arc_points(dir_a: Vector3, dir_b: Vector3, samples: int = 32) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var a := dir_a.normalized()
	var b := dir_b.normalized()
	var steps := maxi(2, samples)
	for i in steps:
		var t := float(i) / float(steps - 1)
		out.append(a.slerp(b, t).normalized())
	return out


## Prueft, ob sich zwei Grosskreisbogen (kuerzere Bogen, ohne gemeinsame Enden)
## auf der Einheitskugel schneiden. Liefert den Schnittpunkt oder Vector3.ZERO.
static func arc_intersection(a1: Vector3, a2: Vector3, b1: Vector3, b2: Vector3) -> Vector3:
	var n1 := a1.cross(a2)
	var n2 := b1.cross(b2)
	if n1.length_squared() < 0.0000001 or n2.length_squared() < 0.0000001:
		return Vector3.ZERO
	n1 = n1.normalized()
	n2 = n2.normalized()
	var line := n1.cross(n2)
	if line.length_squared() < 0.0000001:
		return Vector3.ZERO
	line = line.normalized()
	for sign_v in [1.0, -1.0]:
		var p: Vector3 = line * float(sign_v)
		if _point_on_arc(p, a1, a2) and _point_on_arc(p, b1, b2):
			return p
	return Vector3.ZERO


static func _point_on_arc(p: Vector3, a: Vector3, b: Vector3) -> bool:
	# p liegt auf dem kuerzeren Bogen a->b, wenn der Winkel a-p-b dem Bogen entspricht.
	var total := a.angle_to(b)
	if total < 0.00001:
		return false
	var d1 := a.angle_to(p)
	var d2 := p.angle_to(b)
	return absf((d1 + d2) - total) < 0.002


## Prueft alle nicht benachbarten Segmente der Kampagnenroute auf Kreuzungen.
## Rueckgabe: Liste der kollidierenden Segmentpaare (leer = kreuzungsfrei).
static func route_crossings(planet_id: String) -> Array[Dictionary]:
	var dirs: Array[Vector3] = []
	for def in markers_for(planet_id):
		dirs.append((def["surface_dir"] as Vector3).normalized())
	var hits: Array[Dictionary] = []
	for i in range(dirs.size() - 1):
		for j in range(i + 2, dirs.size() - 1):
			if i == 0 and j == dirs.size() - 2:
				continue
			var p := arc_intersection(dirs[i], dirs[i + 1], dirs[j], dirs[j + 1])
			if p != Vector3.ZERO:
				hits.append({"segment_a": i, "segment_b": j, "point": p})
	return hits


## Die zwei Platzhalter-Koerper (Kompatibilitaetsname; reine Darstellung, keine Daten).
static func future_slots() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for raw in BODIES:
		var body: Dictionary = raw
		if bool(body.get("placeholder", false)):
			out.append({
				"id": str(body.get("id", "")),
				"label": str(body.get("name", "")),
				"status": "PLATZHALTER",
				"playable": false,
			})
	return out


## Vorschau-Textur eines Levels: echte Levelaufnahme, sonst prozedurale Kartenkarte.
static func preview_texture(planet_id: String, level_id: String) -> Texture2D:
	var path := "%s/%s.png" % [PREVIEW_DIR, level_id]
	if ResourceLoader.exists(path):
		var loaded := load(path)
		if loaded is Texture2D:
			return loaded as Texture2D
	var def := CampaignData.get_level(planet_id, level_id)
	if def.is_empty():
		return null
	var planet := CampaignData.get_planet(planet_id)
	var kind := str(planet.get("icon_kind", planet.get("biome", "ice")))
	return GalaxyPreviewArt.map_texture(def, kind, GameData.tower_color("clone_trooper"))


## Schwierigkeitsfarbe passend zur bisherigen Kampagnenansicht.
static func difficulty_color(rank: int) -> Color:
	match rank:
		1:
			return Color(0.44, 0.86, 0.62)
		2:
			return Color(0.48, 0.80, 0.96)
		3:
			return Color(0.40, 0.72, 1.0)
		4:
			return Color(1.0, 0.74, 0.36)
		5:
			return Color(1.0, 0.56, 0.32)
		_:
			return Color(1.0, 0.42, 0.42)


static func status_color(status: String) -> Color:
	match status:
		STATUS_COMPLETED:
			return UIStyle.MOSS
		STATUS_AVAILABLE:
			return UIStyle.ICE
		_:
			return Color(0.62, 0.70, 0.80)


static func status_text(status: String) -> String:
	match status:
		STATUS_COMPLETED:
			return "ABGESCHLOSSEN"
		STATUS_AVAILABLE:
			return "VERFÜGBAR"
		_:
			return "GESPERRT"


## Vollstaendige Missionsdaten fuer Missionsmarker, Tooltip und Detailkarte.
static func mission_details(planet_id: String, level_id: String, progress: CampaignProgress = null) -> Dictionary:
	var def := CampaignData.get_level(planet_id, level_id)
	if def.is_empty():
		return {}
	var tracker := progress if progress != null else CampaignProgress.new()
	var unlocked := tracker.is_unlocked(planet_id, level_id)
	var completed := tracker.is_completed(planet_id, level_id)
	var status := STATUS_AVAILABLE
	if not unlocked:
		status = STATUS_LOCKED
	elif completed:
		status = STATUS_COMPLETED
	var rank := int(def.get("difficulty_rank", 1))
	var routes: Array = def.get("route_order", [])
	var waves: Array = def.get("waves", [])
	var enemies := _enemy_names(def)
	var environment := _environment_names(def)
	var objective_data := _objective_lines(def)
	var raw_level := HothLevels.get_level(level_id)
	var idx := HothLevels.index_of(level_id)
	var previous_name := ""
	if idx > 0:
		var prev_id := HothLevels.ORDER[idx - 1]
		previous_name = str(HothLevels.get_level(prev_id).get("name", prev_id))
	var unlock_hint := ""
	if status == STATUS_LOCKED:
		if previous_name.is_empty():
			unlock_hint = "Dieser Einsatz ist noch nicht freigeschaltet."
		else:
			unlock_hint = "Schließe zuerst Mission %02d · %s ab." % [idx, previous_name]
	var rating := tracker.best_rating(planet_id, level_id) if completed else ""
	var medals := tracker.best_medals(planet_id, level_id) if completed else 0
	var objectives_done := tracker.completed_objectives(planet_id, level_id).size() if completed else 0
	var medal_tier := tracker.best_medal_tier(planet_id, level_id) if completed else ""
	var best_lives := tracker.best_lives(planet_id, level_id) if completed else 0
	var best_time := tracker.best_time_seconds(planet_id, level_id) if completed else 0.0
	var attempts := tracker.attempt_count(planet_id, level_id) if tracker != null else 0
	var record_text := ""
	if status == STATUS_COMPLETED:
		record_text = "Abgeschlossen · Wertung %s · %d %s · %d %s" % [
			rating if not rating.is_empty() else "–",
			medals, "Medaille" if medals == 1 else "Medaillen",
			objectives_done, "Ziel" if objectives_done == 1 else "Ziele",
		]
		if not medal_tier.is_empty():
			record_text += " · Stufe %s" % CampaignProgress.medal_display_name(medal_tier)
		if best_lives > 0:
			record_text += " · Bestwert %d Leben" % best_lives
		if best_time > 0.0:
			var total_seconds := int(roundf(best_time))
			record_text += " · Bestzeit %02d:%02d" % [total_seconds / 60, total_seconds % 60]
	elif status == STATUS_AVAILABLE:
		record_text = "Noch nicht abgeschlossen · bereit für den Einsatz"
	else:
		record_text = unlock_hint
	var marker := marker_definition(planet_id, level_id)
	return {
		"planet_id": planet_id,
		"planet_name": str(CampaignData.get_planet(planet_id).get("name", planet_id)),
		"level_id": level_id,
		"name": str(def.get("name", "")),
		"short_name": str(def.get("short_name", def.get("name", ""))),
		"subtitle": str(def.get("subtitle", "")),
		"description": str(def.get("description", "")),
		"difficulty": str(def.get("difficulty", "")),
		"difficulty_rank": rank,
		"difficulty_color": difficulty_color(rank),
		"level_number": int(def.get("level_number", idx + 1)),
		"level_total": CampaignData.level_ids_for(planet_id).size(),
		"status": status,
		"status_text": status_text(status),
		"status_color": status_color(status),
		"unlocked": unlocked,
		"completed": completed,
		"best_rating": rating,
		"best_medals": medals,
		"best_medal_tier": medal_tier,
		"best_lives": best_lives,
		"best_time_seconds": best_time,
		"attempts": attempts,
		"objectives_done": objectives_done,
		"record_text": record_text,
		"unlock_hint": unlock_hint,
		"route_count": routes.size(),
		"wave_count": waves.size(),
		"lives": int(raw_level.get("lives", def.get("objectives", {}).get("lives", 20))),
		"start_credits": int(raw_level.get("start_credits", 200)),
		"enemies": enemies,
		"enemies_text": ", ".join(enemies),
		"environment": environment,
		"environment_text": " · ".join(environment),
		"objective_primary": str(objective_data["primary"]),
		"objective_optional": objective_data["optional"] as Array,
		"objectives_text": str(objective_data["summary"]),
		"preview_theme": str(def.get("preview_theme", "outpost")),
		"lon": float(marker.get("lon", 0.0)),
		"lat": float(marker.get("lat", 0.0)),
	}


static func _enemy_names(def: Dictionary) -> Array[String]:
	var seen: Dictionary = {}
	var out: Array[String] = []
	for raw_wave in def.get("waves", []):
		for raw_group in (raw_wave as Dictionary).get("spawn", []):
			var type_id := str((raw_group as Dictionary).get("type", ""))
			if type_id.is_empty() or seen.has(type_id):
				continue
			seen[type_id] = true
			var enemy := GameData.enemy(type_id)
			out.append(str(enemy.get("name", type_id)))
	# Boss zuerst nennen, danach die uebrigen Typen in Wellenreihenfolge.
	var boss_name := str(GameData.enemy("atAt").get("name", "AT-AT"))
	out.erase(boss_name)
	out.push_front(boss_name)
	return out


static func _environment_names(def: Dictionary) -> Array[String]:
	var out: Array[String] = ["Eiswelt", "Schneefall"]
	var raw_events: Dictionary = def.get("events", {})
	var overrides: Dictionary = raw_events.get("overrides", {})
	for raw_id in raw_events.get("allowed", []):
		var id := str(raw_id)
		var name := str(EVENT_LABELS.get(id, id))
		if overrides.has(id) and overrides[id] is Dictionary:
			var override: Dictionary = overrides[id]
			if override.has("name"):
				name = str(override["name"])
		if not out.has(name):
			out.append(name)
	return out


static func _objective_lines(def: Dictionary) -> Dictionary:
	var obj_cfg: Dictionary = def.get("objectives", {})
	var lives := int(obj_cfg.get("lives", 20))
	var waves := int(obj_cfg.get("waves", 10))
	var primary := "Basis mit %d Leben gegen %d Wellen verteidigen" % [lives, waves]
	var excluded: Array = obj_cfg.get("exclude", [])
	var overrides: Dictionary = obj_cfg.get("overrides", {})
	var optional: Array[String] = []
	for base in MissionObjectives.DEFS:
		var id := str((base as Dictionary).get("id", ""))
		if excluded.has(id):
			continue
		var name := str((base as Dictionary).get("name", id))
		if overrides.has(id) and overrides[id] is Dictionary:
			var patch: Dictionary = overrides[id]
			if patch.has("name"):
				name = str(patch["name"])
		optional.append(name)
	var shown: Array[String] = []
	for i in mini(2, optional.size()):
		shown.append(optional[i])
	var summary := primary
	if not optional.is_empty():
		summary += "\n%d optionale Ziele: %s%s" % [
			optional.size(), ", ".join(shown), " …" if optional.size() > shown.size() else "",
		]
	return {"primary": primary, "optional": optional, "shown": shown, "summary": summary}
