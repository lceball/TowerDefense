extends TestCase
## Phase 2: Dynamische Ereignisse (DynamicEventManager + Anbindung in Game).
## Prüft Definitionen, Warnung/Aktiv/Ende, Versorgung, Eisfläche, Verstärkung, Blizzard,
## Einzelereignis-Regel, Mindestabstand, Boss-Sperren, Neustart und keine Doppelauslösung.

const MAIN_SCENE := preload("res://scenes/main.tscn")
const TEST_SETTINGS_PATH := "user://test_dynamic_events_settings.cfg"

var _game: Game = null


func before_each() -> void:
	OS.set_environment("EB_SETTINGS_PATH", TEST_SETTINGS_PATH)
	if FileAccess.file_exists(TEST_SETTINGS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS_PATH))
	_game = MAIN_SCENE.instantiate() as Game
	root.add_child(_game)
	_game.settings.data["graphics"]["display_mode"] = "window"
	_game.start_new_game()
	_game.main_menu.close_instant()
	_game.camera.complete_transition()


func after_each() -> void:
	if _game != null:
		root.remove_child(_game)
		_game.free()
		_game = null
		GameSettings.release_actions()
		OS.set_environment("EB_SETTINGS_PATH", "")
		if FileAccess.file_exists(TEST_SETTINGS_PATH):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS_PATH))
	Engine.time_scale = 1.0


func _wave_context(wave: int = 5, boss: bool = false, lock: bool = false) -> Dictionary:
	return {"wave_active": true, "wave": wave, "total_waves": 10, "boss_present": boss, "boss_lock": lock}


func _pool_enemies() -> Array[Enemy]:
	var result: Array[Enemy] = []
	for route_id in RouteData.ORDER:
		var route_path := _game.map.get_route_path(route_id)
		if route_path == null:
			continue
		for child in route_path.get_children():
			var enemy := child as Enemy
			if enemy != null:
				result.append(enemy)
	return result


func _finish_dying() -> void:
	for enemy in _pool_enemies():
		if enemy.is_dying():
			enemy.advance(10.0)


func _progress_on_route(route_id: String, x: float, z: float) -> float:
	var curve := _game.map.get_route_path(route_id).curve
	var length := curve.get_baked_length()
	var best_t := 0.0
	var best_d := INF
	for i in 241:
		var t := float(i) / 240.0
		var p := curve.sample_baked(t * length)
		var d := Vector2(p.x - x, p.z - z).length_squared()
		if d < best_d:
			best_d = d
			best_t = t
	return best_t * length


# --- Definitionen -------------------------------------------------------------------

func test_event_definitions_are_complete_data_driven_and_fair() -> void:
	var mgr := DynamicEventManager.new()
	var defs := mgr.get_all_defs()
	check_eq(defs.size(), 4, "vier dynamische Ereignisse")
	var ids := {}
	for raw in defs:
		var def: Dictionary = raw
		var id := str(def.get("id", ""))
		check(not ids.has(id), "eindeutige Ereignis-ID %s" % id)
		ids[id] = true
		for key in ["name", "desc", "adverse", "warning", "duration", "cooldown", "min_wave", "max_per_battle", "weight"]:
			check(def.has(key), "%s besitzt %s" % [id, key])
		check(str(def["name"]) != "" and str(def["desc"]) != "", "%s hat Namen und Beschreibung" % id)
		check(float(def["warning"]) >= 3.0, "%s wird mindestens 3 s vorher angekündigt" % id)
		check(float(def["cooldown"]) > 0.0, "%s hat eine Abklingzeit" % id)
		check(int(def["min_wave"]) >= 2, "%s startet nicht in Welle 1" % id)
		check(int(def["max_per_battle"]) >= 1 and int(def["max_per_battle"]) <= 2, "%s ist begrenzt nutzbar" % id)
		check(float(def["weight"]) > 0.0)
	check_eq(ids.keys().size(), 4)
	check(ids.has("blizzard") and ids.has("supply_drop") and ids.has("ice_instability") and ids.has("enemy_reinforcement"))
	var blizzard := mgr.get_def("blizzard")
	check_almost_eq(float(blizzard["duration"]), 18.0, 0.001)
	check_almost_eq(float(blizzard["range_mult"]), 0.8, 0.001, "Schneesturm: Reichweite 80 %")
	check(not blizzard.has("zones"))
	var supply := mgr.get_def("supply_drop")
	check_eq(int(supply["credits"]), 75)
	check_almost_eq(float(supply["duration"]), 6.0, 0.001)
	var ice := mgr.get_def("ice_instability")
	check_almost_eq(float(ice["duration"]), 10.0, 0.001)
	check_almost_eq(float(ice["slow_factor"]), 0.65, 0.001, "Eisfläche: 65 % Tempo (-35 %)")
	var zones: Array = ice["zones"]
	check(zones.size() >= 2, "Eisfeld-Definition besitzt feste Felder")
	# Levelkonfiguration: Echo Base Perimeter nutzt zwei Felder auf dem Hauptweg.
	var configured := _game.get_dynamic_events()
	var l1_zones: Array = configured.get_def("ice_instability")["zones"]
	check_eq(l1_zones.size(), 2, "Level 1 besitzt zwei feste Eisfelder")
	var seen_centers := {}
	for zone_raw in l1_zones:
		var zone: Dictionary = zone_raw
		var center: Vector2 = zone["center"]
		seen_centers[center] = true
		check(str(zone["route"]) == "main", "Level-1-Eisfeld liegt auf dem Hauptweg")
		var centerline := _game.map.route_centerline_2d(str(zone["route"]))
		var nearest := INF
		for p in centerline:
			nearest = minf(nearest, p.distance_to(center))
		check(nearest < 1.6, "Eisfeld %s liegt auf seinem Routenverlauf (Abstand %.2f)" % [str(zone["name"]), nearest])
	check_eq(seen_centers.size(), 2, "zwei unterschiedliche Felder")
	var reinforcement := configured.get_def("enemy_reinforcement")
	check_almost_eq(float(reinforcement["duration"]), 0.0, 0.001)
	check_eq(str(reinforcement["route"]), "main", "Level-1-Verstärkung nutzt den Hauptweg")
	check(str(reinforcement["desc"]).contains("Hauptweg"), "Beschreibung nennt die tatsächliche Route")
	var added := 0
	for entry_raw in reinforcement["entries"]:
		var entry: Dictionary = entry_raw
		check(GameData.is_enemy_type(str(entry["type"])), "Verstärkungstyp %s existiert" % str(entry["type"]))
		added += int(entry["count"])
	check_eq(added, 7, "Verstärkung: 5 Sturmtruppler + 2 Späher")
	# Getter liefert Kopien: Änderungen beschädigen die Definitionen nicht.
	var copy := mgr.get_def("blizzard")
	copy["duration"] = 999.0
	check_almost_eq(float(mgr.get_def("blizzard")["duration"]), 18.0, 0.001, "Definitionen sind gegen Manipulation geschützt")


# --- Manager-Logik (isoliert) -------------------------------------------------------

func test_event_lifecycle_warning_active_finished_and_single_supply_payment() -> void:
	var mgr := DynamicEventManager.new()
	root.add_child(mgr)
	var warned: Array[String] = []
	var started: Array[String] = []
	var finished: Array[String] = []
	var supply_payments: Array[int] = []
	var reinforcements: Array = []
	mgr.event_warned.connect(func(id: String, _def: Dictionary, _payload: Dictionary) -> void: warned.append(id))
	mgr.event_started.connect(func(id: String, _def: Dictionary, _payload: Dictionary) -> void: started.append(id))
	mgr.event_finished.connect(func(id: String, _def: Dictionary) -> void: finished.append(id))
	mgr.supply_arrival.connect(func(credits: int) -> void: supply_payments.append(credits))
	mgr.reinforcements_requested.connect(func(route: String, entries: Array) -> void: reinforcements.append([route, entries]))
	var ctx := _wave_context(5)
	check(mgr.force_trigger("supply_drop"), "Versorgungsschiff lässt sich ankündigen")
	check_eq(mgr.get_phase(), DynamicEventManager.PHASE_WARNING)
	check_eq(mgr.get_current_event_id(), "supply_drop")
	check_eq(mgr.active_event_count(), 0, "in der Vorwarnung läuft noch kein aktives Ereignis")
	check(not mgr.force_trigger("blizzard"), "während einer Vorwarnung startet kein zweites Ereignis")
	check_eq(warned, ["supply_drop"])
	var info := mgr.get_current_info()
	check_eq(str(info["phase"]), DynamicEventManager.PHASE_WARNING)
	check_almost_eq(float(info["time_left"]), 3.0, 0.001)
	mgr.advance(1.5, ctx)
	check_eq(mgr.get_phase(), DynamicEventManager.PHASE_WARNING, "Vorwarnung dauert 3 s")
	mgr.advance(1.5, ctx)
	check_eq(mgr.get_phase(), DynamicEventManager.PHASE_ACTIVE, "nach der Warnung beginnt die Wirkung")
	check_eq(started, ["supply_drop"])
	check_eq(mgr.active_event_count(), 1)
	check(not mgr.force_trigger("ice_instability"), "nur ein aktives Ereignis gleichzeitig")
	check_eq(supply_payments.size(), 0, "Credits kommen erst bei der Landung")
	mgr.advance(2.6, ctx)
	check_eq(supply_payments.size(), 0, "kurz vor der Landung (45 % von 6 s = 2,7 s) noch keine Credits")
	mgr.advance(0.1, ctx)
	check_eq(supply_payments, [75], "Versorgung zahlt genau einmal 75 Credits")
	mgr.advance(3.3, ctx)
	check_eq(finished, ["supply_drop"], "Ereignis endet nach 6 s Wirkdauer")
	check_eq(mgr.get_phase(), DynamicEventManager.PHASE_IDLE)
	check_eq(mgr.active_event_count(), 0)
	check_eq(supply_payments.size(), 1, "keine zweite Auszahlung")
	check(mgr.get_cooldown("supply_drop") > 0.0, "Abklingzeit läuft nach dem Ende")
	check_eq(mgr.get_used_count("supply_drop"), 1)
	check_eq(warned, ["supply_drop"])
	check_eq(finished.size(), 1, "kein doppeltes Ereignisende")
	# Nach dem Ende: Mindestabstand erzwingt eine Pause, bevor zufällig das nächste kommt.
	mgr.advance(1.0, ctx)
	check_eq(mgr.get_phase(), DynamicEventManager.PHASE_IDLE, "kein direktes Folgeereignis")
	# Erzwungene Verstärkung: Warnung -> Aktivierung -> genau ein Auftrag, Dauer 0.
	mgr.reset()
	warned.clear()
	started.clear()
	finished.clear()
	check(mgr.force_trigger("enemy_reinforcement"))
	check_eq(mgr.get_reinforcement_total(), 7)
	mgr.advance(5.0, ctx)
	check_eq(started, ["enemy_reinforcement"])
	check_eq(reinforcements.size(), 1, "genau ein Verstärkungsauftrag")
	check_eq(str(reinforcements[0][0]), RouteData.normalize("north"), "Auftrag nutzt eine gültige Route des aktiven Levels")
	check_eq((reinforcements[0][1] as Array).size(), 2, "zwei Gruppen (Sturmtruppler, Späher)")
	check_eq(finished, ["enemy_reinforcement"], "Verstärkung endet sofort nach dem Auftrag")
	check_eq(mgr.get_phase(), DynamicEventManager.PHASE_IDLE)
	check_eq(mgr.get_used_count("enemy_reinforcement"), 1)
	check(mgr.force_trigger("enemy_reinforcement"), "zweite Nutzung erlaubt (max. 2)")
	mgr.advance(5.0, ctx)
	check(not mgr.force_trigger("enemy_reinforcement"), "dritte Nutzung ausgeschlossen")
	check_eq(reinforcements.size(), 2, "maximal zwei Verstärkungen pro Schlacht")
	root.remove_child(mgr)
	mgr.free()


func test_fairness_gates_boss_wave_cooldown_and_warning_pause() -> void:
	var mgr := DynamicEventManager.new()
	root.add_child(mgr)
	var finished: Array[String] = []
	mgr.event_finished.connect(func(id: String, _def: Dictionary) -> void: finished.append(id))
	# Keine Ereignisse außerhalb laufender Wellen (Vorbereitung/Pause) – Versuche ruhen.
	var timer_before := mgr.get_attempt_timer()
	mgr.advance(120.0, {"wave_active": false, "wave": 5, "total_waves": 10})
	check_eq(mgr.get_phase(), DynamicEventManager.PHASE_IDLE)
	check_almost_eq(mgr.get_attempt_timer(), timer_before, 0.001, "außerhalb laufender Wellen keine Zufallsversuche")
	# Welle 1: noch keine Ereignisse freigegeben.
	mgr.advance(300.0, _wave_context(1))
	check_eq(mgr.get_phase(), DynamicEventManager.PHASE_IDLE, "Welle 1 bleibt ereignisfrei")
	# Boss-Welle (Welle 10): gesperrt.
	mgr.reset()
	mgr.advance(300.0, _wave_context(10, true))
	check_eq(mgr.get_phase(), DynamicEventManager.PHASE_IDLE, "keine Ereignisse in der Boss-Welle")
	# Boss anwesend / Bossphasenwechsel-Sperre: gesperrt.
	mgr.reset()
	mgr.advance(300.0, _wave_context(8, true, false))
	check_eq(mgr.get_phase(), DynamicEventManager.PHASE_IDLE, "keine Ereignisse bei anwesendem Boss")
	mgr.reset()
	mgr.advance(300.0, _wave_context(8, false, true))
	check_eq(mgr.get_phase(), DynamicEventManager.PHASE_IDLE, "keine Ereignisse während der Bossphasen-Sperre")
	# Mindestabstand nach Ereignisende + Abklingzeit.
	mgr.reset()
	var ctx := _wave_context(5)
	check(mgr.force_trigger("blizzard"))
	mgr.advance(4.0, ctx)
	check_eq(mgr.get_phase(), DynamicEventManager.PHASE_ACTIVE)
	check(mgr.get_attempt_timer() >= 0.0)
	mgr.advance(18.0, ctx)
	check_eq(mgr.get_phase(), DynamicEventManager.PHASE_IDLE)
	check(mgr.get_attempt_timer() >= DynamicEventManager.MIN_GAP_AFTER_EVENT - 0.001, "Mindestabstand nach Ende")
	check_almost_eq(mgr.get_cooldown("blizzard"), 45.0, 0.001, "Abklingzeit beginnt nach dem Ende")
	mgr.advance(DynamicEventManager.MIN_GAP_AFTER_EVENT - 0.5, ctx)
	check_eq(mgr.get_phase(), DynamicEventManager.PHASE_IDLE, "vor Ablauf des Mindestabstands kein neues Ereignis")
	# Vorwarnung ruht im Vorbereitungsfenster und wird in der Boss-Welle abgebrochen.
	mgr.reset()
	finished.clear()
	check(mgr.force_trigger("enemy_reinforcement"))
	mgr.advance(2.0, ctx)
	check_almost_eq(mgr.get_phase_time_left(), 3.0, 0.001)
	mgr.advance(5.0, {"wave_active": false, "wave": 5, "total_waves": 10})
	check_eq(mgr.get_phase(), DynamicEventManager.PHASE_WARNING, "Vorwarnung pausiert in der Vorbereitung")
	check_almost_eq(mgr.get_phase_time_left(), 3.0, 0.001, "Countdown ruht")
	mgr.advance(1.0, _wave_context(10, true))
	check_eq(mgr.get_phase(), DynamicEventManager.PHASE_IDLE, "Vorwarnung wird vor der Boss-Welle abgebrochen")
	check_eq(mgr.get_used_count("enemy_reinforcement"), 0, "abgebrochene Vorwarnung verbraucht keine Nutzung")
	check_eq(finished, ["enemy_reinforcement"], "Banner wird über event_finished aufgeräumt")
	check_eq(mgr.get_reinforcement_total(), 0)
	# Aktives Ereignis läuft auch bei Boss-Sperre zu Ende, aber es startet nichts Neues.
	mgr.reset()
	check(mgr.force_trigger("blizzard"))
	mgr.advance(4.0, ctx)
	check_eq(mgr.get_phase(), DynamicEventManager.PHASE_ACTIVE)
	mgr.advance(5.0, _wave_context(10, true))
	check_eq(mgr.get_phase(), DynamicEventManager.PHASE_ACTIVE, "laufender Sturm läuft weiter")
	mgr.advance(13.0, _wave_context(10, true))
	check_eq(mgr.get_phase(), DynamicEventManager.PHASE_IDLE)
	root.remove_child(mgr)
	mgr.free()


func test_random_schedule_respects_limits_gaps_and_no_direct_repeat() -> void:
	var mgr := DynamicEventManager.new()
	root.add_child(mgr)
	mgr.set_seed(4711)
	var warned_ids: Array[String] = []
	var started_ids: Array[String] = []
	var finished_ids: Array[String] = []
	mgr.event_warned.connect(func(id: String, _def: Dictionary, _payload: Dictionary) -> void: warned_ids.append(id))
	mgr.event_started.connect(func(id: String, _def: Dictionary, _payload: Dictionary) -> void: started_ids.append(id))
	mgr.event_finished.connect(func(id: String, _def: Dictionary) -> void: finished_ids.append(id))
	var ctx := _wave_context(5)
	var dt := 0.1
	var max_active := 0
	var gap_ok := true
	var warnings_ok := true
	var durations_ok := true
	var warn_clocks: Array[float] = []
	var start_clocks: Array[float] = []
	var last_finish_clock := -1000.0
	var prev_phase := DynamicEventManager.PHASE_IDLE
	var prev_started := 0
	var prev_finished := 0
	for step in 9000:  # 900 s Spielzeit
		var clock := float(step) * dt
		mgr.advance(dt, ctx)
		max_active = maxi(max_active, mgr.active_event_count())
		var phase := mgr.get_phase()
		if phase == DynamicEventManager.PHASE_WARNING and prev_phase == DynamicEventManager.PHASE_IDLE:
			warn_clocks.append(clock)
		if started_ids.size() > prev_started:
			var idx := started_ids.size() - 1
			start_clocks.append(clock)
			var sdef := mgr.get_def(started_ids[idx])
			if idx >= warn_clocks.size():
				warnings_ok = false
			else:
				var wdiff := clock - warn_clocks[idx]
				if wdiff < float(sdef["warning"]) - 0.001 or wdiff > float(sdef["warning"]) + 2.0 * dt + 0.001:
					warnings_ok = false
			if idx > 0 and clock - last_finish_clock < DynamicEventManager.MIN_GAP_AFTER_EVENT - dt - 0.001:
				gap_ok = false
			prev_started = started_ids.size()
		if finished_ids.size() > prev_finished:
			var fidx := finished_ids.size() - 1
			var fdef := mgr.get_def(finished_ids[fidx])
			var ddur := clock - start_clocks[fidx]
			if ddur < float(fdef["duration"]) - 0.001 or ddur > float(fdef["duration"]) + 2.0 * dt + 0.001:
				durations_ok = false
			last_finish_clock = clock
			prev_finished = finished_ids.size()
		prev_phase = phase
	check(max_active <= 1, "höchstens ein aktives Ereignis gleichzeitig")
	check(started_ids.size() >= 4, "über 900 s treten mehrere Ereignisse auf (%d)" % started_ids.size())
	check(started_ids.size() <= 8, "höchstens 2 je Ereignis = 8 insgesamt (%d)" % started_ids.size())
	var counts := {}
	for id in started_ids:
		counts[id] = int(counts.get(id, 0)) + 1
	for id in counts:
		check(int(counts[id]) <= int(mgr.get_def(id)["max_per_battle"]), "%s höchstens %d Mal" % [id, int(mgr.get_def(id)["max_per_battle"])])
	for i in range(1, started_ids.size()):
		check(started_ids[i] != started_ids[i - 1], "kein Ereignis direkt zweimal hintereinander (%s)" % started_ids[i])
	check(gap_ok, "Mindestabstand zwischen Ereignissen wird eingehalten")
	check(warnings_ok, "jedes Ereignis wird genau seine Vorwarnzeit vorher angekündigt")
	check(durations_ok, "jedes Ereignis hat seine definierte Wirkdauer")
	check_eq(warned_ids, started_ids, "jedes gestartete Ereignis wurde vorher angekündigt, keines doppelt")
	check_eq(finished_ids.size(), started_ids.size(), "jedes Ereignis endet genau einmal")
	# Gleicher Seed -> gleiche Reihenfolge (kontrollierte Zufälligkeit).
	var mgr2 := DynamicEventManager.new()
	root.add_child(mgr2)
	mgr2.set_seed(4711)
	var second_ids: Array[String] = []
	mgr2.event_started.connect(func(id: String, _def: Dictionary, _payload: Dictionary) -> void: second_ids.append(id))
	for step in 9000:
		mgr2.advance(dt, ctx)
	check_eq(second_ids, started_ids, "fester Seed reproduziert denselben Ereignisablauf")
	root.remove_child(mgr)
	mgr.free()
	root.remove_child(mgr2)
	mgr2.free()


# --- Anbindung in Game --------------------------------------------------------------

func test_blizzard_warns_reduces_tower_range_and_restores_everything() -> void:
	check(_game.place_tower_at(Vector2(-15.0, 2.0), "clone_trooper"), "Erster Turm wird platziert")
	var first := _game.towers_root.get_child(0) as Tower
	var base_range := float(first.stats["range"])
	check(_game.start_wave(), "Welle 1 läuft")
	var events := _game.get_dynamic_events()
	check(events.force_trigger("blizzard"), "Schneesturm angekündigt")
	_game._update_dynamic_events(2.0)
	check(_game.hud.is_event_banner_visible(), "Warnbanner sichtbar")
	check(_game.hud.get_event_banner_title().contains("Warnung") and _game.hud.get_event_banner_title().contains("Schwerer Schneesturm"))
	check(_game.hud.get_event_banner_desc().contains("−20"), "Banner erklärt die Auswirkung")
	check(_game.hud.get_event_banner_status().contains("Warnung"), "Status zeigt die Vorwarnzeit")
	check(not _game.map.is_blizzard() and not _game.map.get_weather().is_storm(), "vor der Warnzeit noch kein Sturm")
	check_almost_eq(first.get_event_range_mult(), 1.0, 0.001)
	check(_game.hud.get_situation_event_text().begins_with("Warnung: Schwerer Schneesturm in "), "Einsatzlage zeigt die Vorwarnung: %s" % _game.hud.get_situation_event_text())
	_game._update_dynamic_events(2.0)
	check(_game.map.is_blizzard(), "Sturm beginnt nach 4 s Warnung")
	check(_game.map.get_weather().is_storm(), "Schneefall verstärkt")
	check(_game.hud.get_event_banner_title() == "Schwerer Schneesturm")
	check(_game.hud.get_event_banner_status().begins_with("Aktiv"))
	check(_game.hud.get_situation_event_text().begins_with("Schwerer Schneesturm aktiv"), "Einsatzlage zeigt das aktive Ereignis")
	check_almost_eq(first.get_event_range_mult(), 0.8, 0.001)
	check_almost_eq(float(first.stats["range"]), base_range * 0.8, 0.01, "Reichweite um 20 % reduziert")
	# Während des Sturms platzierte Einheiten erhalten ebenfalls den Ereignisfaktor.
	check(_game.place_tower_at(Vector2(-12.0, 2.0), "clone_heavy"), "Zweiter Turm während des Sturms platziert")
	var second := _game.towers_root.get_child(1) as Tower
	check_almost_eq(second.get_event_range_mult(), 0.8, 0.001, "neue Einheit übernimmt den aktiven Sturmeffekt")
	_game._update_dynamic_events(10.0)
	check(_game.hud.get_event_banner_status().contains("Aktiv"))
	check_eq(_game.hud.get_event_banner_status(), "Aktiv · 8.0 s", "Banner-Restzeit läuft mit")
	check_eq(_game.hud.get_situation_event_text(), "Schwerer Schneesturm aktiv (8.0 s)", "Einsatzlage zeigt dieselbe Restzeit")
	_game._update_dynamic_events(8.0)
	check(not _game.map.is_blizzard(), "Sturm endet nach 18 s")
	check(not _game.map.get_weather().is_storm())
	check(not _game.hud.is_event_banner_visible(), "Banner verschwindet mit dem Ende")
	check_almost_eq(first.get_event_range_mult(), 1.0, 0.001)
	check_almost_eq(float(first.stats["range"]), base_range, 0.01, "Reichweite vollständig wiederhergestellt")
	check_almost_eq(second.get_event_range_mult(), 1.0, 0.001)
	check_eq(_game.hud.get_situation_event_text(), "Kein aktives Ereignis.")
	check_eq(events.get_phase(), DynamicEventManager.PHASE_IDLE)
	# Maximal zweimal pro Schlacht.
	check(events.force_trigger("blizzard"), "zweiter Sturm erlaubt")
	_game._update_dynamic_events(4.0)
	check(_game.map.is_blizzard())
	_game._update_dynamic_events(18.0)
	check(not _game.map.is_blizzard())
	check(not events.force_trigger("blizzard"), "dritter Sturm ausgeschlossen (max. 2)")
	# Neustart setzt Ereignis, Sturm und Effekte sauber zurück.
	_game.start_new_game()
	_game.main_menu.close_instant()
	check_eq(_game.get_dynamic_events().get_phase(), DynamicEventManager.PHASE_IDLE)
	check_eq(_game.get_dynamic_events().get_used_count("blizzard"), 0, "Nutzungszähler nach Neustart zurückgesetzt")
	check(not _game.map.is_blizzard() and not _game.hud.is_event_banner_visible())
	check_eq(_game.hud.get_situation_event_text(), "Kein aktives Ereignis.")


func test_supply_drop_ship_animation_and_single_credit_gain() -> void:
	check(_game.start_wave(), "Welle läuft")
	var events := _game.get_dynamic_events()
	var credits_before := _game.economy.resources
	check(events.force_trigger("supply_drop"))
	_game._update_dynamic_events(1.0)
	check(_game.hud.get_event_banner_title().contains("Ankündigung") and _game.hud.get_event_banner_title().contains("Versorgungsschiff"))
	check(not _game.map.is_supply_ship_active(), "Schiff noch nicht unterwegs")
	_game._update_dynamic_events(2.0)
	check(_game.hud.get_event_banner_title() == "Versorgungsschiff")
	check(_game.map.is_supply_ship_active(), "Versorgungsschiff erscheint")
	var ship := _game.map.get_supply_ship_node()
	check_not_null(ship, "Schiffsknoten vorhanden")
	if ship != null:
		check(ship.is_visible_in_tree(), "Schiff ist sichtbar")
		check(_game.map.event_visuals.get_supply_state() == "in", "Schiff befindet sich im Anflug")
	check_eq(_game.economy.resources, credits_before, "Credits erst bei der Landung")
	_game._update_dynamic_events(2.6)
	check_eq(_game.economy.resources, credits_before, "kurz vor der Landung noch keine Gutschrift")
	_game._update_dynamic_events(0.1)
	check_eq(_game.economy.resources, credits_before + 75, "Versorgung schreibt genau +75 Credits gut")
	_game._update_dynamic_events(0.5)
	check_eq(_game.economy.resources, credits_before + 75, "keine doppelte Gutschrift")
	_game._update_dynamic_events(3.0)
	check_eq(_game.map.event_visuals.get_supply_state(), "out", "Schiff befindet sich im Abflug")
	check(not _game.hud.is_event_banner_visible())
	_game.map.event_visuals._update_supply(10.0)
	check(not _game.map.is_supply_ship_active(), "Schiff nach dem Abflug nicht mehr aktiv")
	check_eq(_game.map.event_visuals.get_supply_state(), "idle")
	check_eq(_game.economy.resources, credits_before + 75, "auch nach Ereignisende keine weitere Gutschrift")
	check_eq(events.get_used_count("supply_drop"), 1)
	# Zweite und letzte Versorgung möglich, danach gesperrt.
	check(events.force_trigger("supply_drop"))
	_game._update_dynamic_events(3.0)
	_game._update_dynamic_events(2.7)
	check_eq(_game.economy.resources, credits_before + 150, "zweite Versorgung +75")
	_game._update_dynamic_events(4.0)
	check(not events.force_trigger("supply_drop"), "dritte Versorgung ausgeschlossen")


func test_ice_instability_slows_only_enemies_in_zone_and_rotates_zones() -> void:
	check(_game.start_wave(), "Welle 1 läuft")
	var zone_a := _game.spawn_enemy("stormtrooper", 1, 1.0, 1.0, 0, "main")
	var zone_b := _game.spawn_enemy("stormtrooper", 1, 1.0, 1.0, 0, "main")
	zone_a.set_physics_process(false)
	zone_b.set_physics_process(false)
	zone_a.progress = _progress_on_route("main", -0.5, -7.2)
	zone_a.advance(0.0)
	zone_b.progress = _progress_on_route("main", 6.4, 1.2)
	zone_b.advance(0.0)
	check(Vector2(zone_a.global_position.x, zone_a.global_position.z).distance_to(Vector2(-0.5, -7.2)) < 0.6, "Gegner A steht im ersten Eisfeld")
	check(Vector2(zone_b.global_position.x, zone_b.global_position.z).distance_to(Vector2(-0.5, -7.2)) > 5.0, "Gegner B steht außerhalb")
	var events := _game.get_dynamic_events()
	check(events.force_trigger("ice_instability"))
	_game._update_dynamic_events(2.0)
	check(_game.hud.get_event_banner_title().contains("Warnung") and _game.hud.get_event_banner_title().contains("Instabile Eisfläche"))
	check(not _game.map.is_ice_zone_active(), "Eisfeld noch nicht aktiv")
	check(not zone_a.is_slowed() and not zone_b.is_slowed())
	_game._update_dynamic_events(1.5)
	check(_game.map.is_ice_zone_active(), "Eisfeld wird nach 3,5 s Warnung aktiv")
	check(not _game.map.is_blizzard(), "kein Schneesturm durch die Eisfläche")
	var center := _game.map.get_ice_zone_center()
	check_almost_eq(center.distance_to(Vector2(-0.5, -7.2)), 0.0, 0.05, "erstes Feld auf dem Hauptweg")
	# 4-Hz-Takt: nach 0,25 s Wirkzeit wird der Slow angewendet.
	_game._update_dynamic_events(0.25)
	check(zone_a.is_slowed(), "Gegner im Eisfeld werden verlangsamt")
	check_almost_eq(zone_a.get_slow_factor(), 0.65, 0.001, "Tempo im Eisfeld 65 %")
	check(not zone_b.is_slowed(), "Gegner außerhalb des Eisfelds bleiben unberührt")
	check(zone_a.get_slow_time_left() > 0.0 and zone_a.get_slow_time_left() <= 0.7)
	check_eq(zone_a.get_route_id(), "main", "Route bleibt unverändert")
	check(zone_a.get_parent() == _game.map.path)
	# Abklingen ohne weitere Ticks: Slow läuft aus, kein permanenter Effekt.
	zone_a.advance(1.2)
	check(not zone_a.is_slowed(), "Verlangsamung ist vorübergehend")
	zone_a.progress = _progress_on_route("main", -0.5, -7.2)
	zone_a.advance(0.0)
	_game._update_dynamic_events(9.5)
	check(_game.map.is_ice_zone_active(), "Eisfeld bleibt bis zum Ablauf der 10 s aktiv")
	_game._update_dynamic_events(0.5)
	check(not _game.map.is_ice_zone_active(), "Eisfeld endet nach 10 s")
	check(not _game.hud.is_event_banner_visible())
	check_eq(events.get_phase(), DynamicEventManager.PHASE_IDLE)
	# Zweite Nutzung: nächstes Feld auf dem Hauptweg.
	check(events.force_trigger("ice_instability"), "zweite Eisfläche erlaubt")
	_game._update_dynamic_events(3.5)
	check(_game.map.is_ice_zone_active())
	check_almost_eq(_game.map.get_ice_zone_center().distance_to(Vector2(7.6, 6.0)), 0.0, 0.05, "zweites Feld auf dem Hauptweg")
	_game._update_dynamic_events(10.0)
	check(not _game.map.is_ice_zone_active())
	check(not events.force_trigger("ice_instability"), "drittes Eisfeld ausgeschlossen (max. 2)")


func test_reinforcement_event_queues_group_over_level_route_in_running_wave() -> void:
	_game.wave_manager.current_wave = 3
	check(_game.start_wave(), "Welle 4 läuft")
	var wm := _game.wave_manager
	var base_total := wm.get_total_to_spawn()
	var base_counts := wm.route_counts_for_wave(4)
	check_eq(base_total, 21)
	var events := _game.get_dynamic_events()
	check(events.force_trigger("enemy_reinforcement"), "Verstärkung angekündigt")
	_game._update_dynamic_events(2.0)
	check(_game.hud.is_event_banner_visible())
	check(_game.hud.get_event_banner_title().contains("Warnung") and _game.hud.get_event_banner_title().contains("Feindliche Verstärkung"))
	check(_game.hud.get_event_banner_desc().contains("Hauptweg"), "Banner nennt die betroffene Route")
	check_eq(wm.get_total_to_spawn(), base_total, "vor Ablauf der Warnung noch keine zusätzlichen Gegner")
	_game._update_dynamic_events(3.0)
	check_eq(wm.get_total_to_spawn(), base_total + 7, "5 Sturmtruppler + 2 Späher werden in die Spawn-Queue eingereiht")
	check_eq(_game.get_active_enemy_count(), 0, "Verstärkung erscheint über die normale Spawn-Queue, nicht sofort")
	check_eq(events.get_phase(), DynamicEventManager.PHASE_IDLE, "Verstärkungsereignis endet mit dem Auftrag")
	check(not _game.hud.is_event_banner_visible())
	# Alle 28 Gegner spawnen über die bestehenden Pfade.
	var routes := []
	var types := []
	var listener := func(_wave: int, type: String) -> void:
		types.append(type)
		routes.append(wm.get_last_spawn_route())
	wm.enemy_type_spawn_requested.connect(listener)
	wm.advance(1000.0)
	wm.enemy_type_spawn_requested.disconnect(listener)
	check_eq(types.size(), base_total + 7, "alle Gegner inklusive Verstärkung gespawnt")
	var main_added := 0
	for i in routes.size():
		if str(routes[i]) == "main":
			main_added += 1
	check_eq(main_added, int(base_counts["main"]) + 7, "alle 7 zusätzlichen Gegner kommen über den Hauptweg")
	check_eq(_game.get_active_enemy_count(), 28, "normale Gegner + Verstärkung aktiv")
	var on_own_path := 0
	for enemy in _game.get_active_enemies():
		var route_path := _game.map.get_route_path(enemy.get_route_id())
		if route_path != null and enemy.get_parent() == route_path:
			on_own_path += 1
	check_eq(on_own_path, 28, "jeder Gegner hängt an seiner Route (auch die Verstärkung)")
	# Welle abschließen: alle 28 sind besiegt, das Vorbereitungsfenster zählt sie mit.
	for enemy in _game.get_active_enemies():
		enemy.take_damage(1000000.0)
	_finish_dying()
	check(not wm.is_wave_active(), "Welle 4 gilt nach 28 besiegten Gegnern als abgeschlossen")
	check(_game.hud.is_prep_window_visible(), "Vorbereitungsfenster öffnet sich")
	check(_game.hud.get_prep_summary_text().contains("Besiegte Gegner gesamt 28"), "Verstärkung zählt zu den besiegten Gegnern")
	check_eq(_game.get_enemy_pool_active_count(), 0, "auch Verstärkungsgegner kehren vollständig in den Pool zurück")
	# Keine dritte Verstärkung.
	check(events.force_trigger("enemy_reinforcement"), "zweite Verstärkung erlaubt")
	_game._update_dynamic_events(5.0)
	check(not events.force_trigger("enemy_reinforcement"), "dritte Verstärkung ausgeschlossen")


func test_boss_wave_and_boss_phase_lock_never_trigger_events_in_game() -> void:
	# Welle 10 mit Boss: auch über lange Spielzeit startet kein Ereignis.
	_game.wave_manager.current_wave = 9
	check(_game.start_wave(), "Welle 10 läuft")
	var boss := _game.spawn_enemy("atAt", 10, 1.0, 1.0, 0, "main")
	check_not_null(boss)
	check(_game.hud.is_boss_bar_visible())
	var events := _game.get_dynamic_events()
	_game._update_dynamic_events(120.0)
	check_eq(events.get_phase(), DynamicEventManager.PHASE_IDLE, "keine Ereignisse in der Boss-Welle")
	for def_raw in events.get_all_defs():
		var id := str((def_raw as Dictionary)["id"])
		check_eq(events.get_used_count(id), 0, "%s wurde in der Boss-Welle nicht ausgelöst" % id)
	# Bossphasenwechsel setzt die Sperre; in dieser Zeit keine neuen Ereignisse.
	_game.start_new_game()
	_game.main_menu.close_instant()
	_game.wave_manager.current_wave = 7
	check(_game.start_wave(), "Welle 8 läuft")
	var events2 := _game.get_dynamic_events()
	check(events2.force_trigger("blizzard"), "Sturm in Welle 8 angekündigt")
	_game._boss_phase_lock_left = DynamicEventManager.BOSS_PHASE_LOCK
	_game._update_dynamic_events(1.0)
	check_eq(events2.get_phase(), DynamicEventManager.PHASE_IDLE, "Vorwarnung wird bei Bossphasen-Sperre abgebrochen")
	check_eq(events2.get_used_count("blizzard"), 0)
	check(not _game.hud.is_event_banner_visible(), "Banner wird aufgeräumt")
	check(not _game.map.is_blizzard())
	# Sperre läuft über _process ab; danach sind Ereignisse wieder möglich.
	_game._boss_phase_lock_left = 0.2
	_game._process(0.3)
	check_almost_eq(_game._boss_phase_lock_left, 0.0, 0.001)
	check(events2.get_phase() == DynamicEventManager.PHASE_IDLE or events2.get_phase() == DynamicEventManager.PHASE_WARNING, "nach Ablauf der Sperre wieder bereit")
	if events2.get_phase() == DynamicEventManager.PHASE_IDLE:
		check(events2.force_trigger("blizzard"), "nach der Sperre wieder auslösbar")