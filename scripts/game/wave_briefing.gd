class_name WaveBriefing
extends RefCounted
## Reine Aufbereitung von Wellen-, Routen- und Ereignistexten für HUD und Vorschau.
## Enthält keine Spielzustände und keine Szenenabhängigkeiten (nur lesende Zugriffe auf
## WaveManager/DynamicEventManager) und ist deshalb ohne Game-Instanz testbar.
## Die Game-Methoden `_build_wave_preview`, `_routes_plain`, `_routes_bbcode`,
## `_route_counts_for_display`, `_situation_route_entries` und `_situation_event_text`
## bleiben als dünne Weiterleitungen erhalten (stabile Schnittstelle für Tests/HUD).


static func build_wave_preview(wave_number: int, wave_manager: Variant) -> Dictionary:
	var definition: Dictionary = wave_manager.get_wave_definition(wave_number) if wave_manager.has_method("get_wave_definition") else {}
	if definition.is_empty():
		definition = GameData.wave(wave_number)
	var type_counts := {}
	for raw_group in definition.get("spawn", []):
		var group: Dictionary = raw_group
		var enemy_type := str(group.get("type", ""))
		type_counts[enemy_type] = int(type_counts.get(enemy_type, 0)) + int(group.get("count", 0))
	var enemy_parts: Array[String] = []
	for enemy_type in GameData.ENEMY_ORDER:
		if type_counts.has(enemy_type):
			enemy_parts.append("%d× %s" % [int(type_counts[enemy_type]), str(GameData.enemy(enemy_type).get("name", enemy_type))])
	var elite_parts: Array[String] = []
	if type_counts.has("atAt"):
		elite_parts.append("Boss: AT-AT (4 Phasen, Schild in Phase 2)")
	var at_st := int(type_counts.get("atSt", 0))
	if at_st >= 4:
		elite_parts.append("Elite: AT-ST-Trupp (%d×)" % at_st)
	var shields := int(type_counts.get("shield_bearer", 0))
	if shields >= 4 and at_st < 4:
		elite_parts.append("Elite: Schildträger-Trupp (%d×)" % shields)
	var specials: Array[String] = []
	if int(type_counts.get("scout", 0)) > 0:
		specials.append("Schneespäher weichen Schüssen aus (Nordrinne).")
	if shields > 0:
		specials.append("Schildträger: Schutzaura und eigener Energieschild.")
	if int(type_counts.get("technician", 0)) > 0:
		specials.append("Feldtechniker reparieren AT-ST/AT-AT in Reichweite.")
	if at_st > 0:
		specials.append("AT-ST: gepanzert, anfällig für Ionenwaffen.")
	if type_counts.has("atAt"):
		specials.append("AT-AT-Boss: vier Phasen, Verteidigungsschild in Phase 2.")
	var specials_text := "Keine besonderen Gegnerfähigkeiten." if specials.is_empty() else " ".join(specials)
	var counts: Dictionary = wave_manager.route_counts_for_wave(wave_number)
	return {
		"wave": wave_number,
		"label": wave_manager.get_wave_label(wave_number),
		"enemy_count": wave_manager.enemy_count_for_wave(wave_number),
		"enemies_text": ", ".join(enemy_parts),
		"boss_text": " · ".join(elite_parts),
		"specials_text": specials_text,
		"routes_text": routes_plain(counts, "Routen"),
		"routes_bbcode": routes_bbcode(counts, "Routen"),
		"route_counts": counts,
		"start_bonus": GameData.wave_start_bonus(wave_number),
	}


static func routes_plain(counts: Dictionary, prefix: String) -> String:
	var parts: Array[String] = []
	for route_id in RouteData.ORDER:
		var count := int(counts.get(route_id, 0))
		if count <= 0:
			continue
		var threat: Dictionary = RouteData.threat_for(count)
		parts.append("%s %d (%s)" % [RouteData.route_name(route_id), count, str(threat["label"])])
	if parts.is_empty():
		return ""
	return "%s: %s" % [prefix, " · ".join(parts)]


static func routes_bbcode(counts: Dictionary, prefix: String) -> String:
	var parts: Array[String] = []
	for route_id in RouteData.ORDER:
		var count := int(counts.get(route_id, 0))
		if count <= 0:
			continue
		var threat: Dictionary = RouteData.threat_for(count)
		var route_color := RouteData.route_color(route_id)
		parts.append("[color=#%s]%s[/color] [b]%d[/b] · %s" % [route_color.to_html(false), RouteData.route_name(route_id), count, str(threat["label"])])
	if parts.is_empty():
		return ""
	return "[color=#9fb4cc]%s:[/color] %s" % [prefix, "   ·   ".join(parts)]


## Routenverteilung, die gerade angezeigt wird: laufende Welle, sonst nächste Welle.
static func route_counts_for_display(wave_manager: Variant) -> Dictionary:
	var counts := {}
	for route_id in RouteData.ORDER:
		counts[route_id] = 0
	if wave_manager.uses_definitions():
		if wave_manager.is_wave_active():
			return wave_manager.route_counts_for_wave(wave_manager.current_wave)
		if wave_manager.has_more_waves():
			return wave_manager.route_counts_for_wave(wave_manager.current_wave + 1)
	return counts


static func situation_route_entries(wave_manager: Variant) -> Array:
	var counts := route_counts_for_display(wave_manager)
	var entries: Array = []
	for route_id in RouteData.ORDER:
		var count := int(counts.get(route_id, 0))
		var threat: Dictionary = RouteData.threat_for(count)
		entries.append({
			"id": route_id,
			"name": RouteData.route_name(route_id),
			"color": RouteData.route_color(route_id),
			"count": count,
			"threat_label": str(threat["label"]),
			"threat_color": threat["color"],
		})
	return entries


static func situation_event_text(dynamic_events: Variant) -> String:
	if dynamic_events == null:
		return "Kein aktives Ereignis."
	var info: Dictionary = dynamic_events.get_current_info()
	if info.is_empty():
		return "Kein aktives Ereignis."
	var event_name := str(info.get("name", ""))
	if str(info.get("phase", "")) == DynamicEventManager.PHASE_WARNING:
		return "Warnung: %s in %.1f s" % [event_name, float(info.get("time_left", 0.0))]
	if str(info.get("id", "")) == "supply_drop":
		return "%s · noch %.1f s" % [event_name, float(info.get("time_left", 0.0))]
	return "%s aktiv (%.1f s)" % [event_name, float(info.get("time_left", 0.0))]
