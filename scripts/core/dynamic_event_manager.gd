class_name DynamicEventManager
extends Node
## Zentraler, datengetriebener Manager für dynamische Schlachten-Ereignisse (Phase 2).
##
## Ereignisse laufen in drei Phasen: idle -> warning (Vorwarnung) -> active (Wirkung) -> idle.
## Nachteilige Ereignisse werden immer vorher angekündigt; Versorgungsschiffe ebenfalls.
## Fairness-Regeln:
##   - höchstens ein aktives Ereignis gleichzeitig,
##   - Mindestabstand zwischen Ereignissen (ATTEMPT_MIN..ATTEMPT_MAX während laufender Wellen,
##     zusätzlich MIN_GAP_AFTER_EVENT nach dem Ende),
##   - wellenabhängige Freigabe (min_wave), keine Ereignisse in der Boss-Welle (Welle 10)
##     oder solange ein Boss auf dem Feld ist / eine Bossphase frisch gewechselt hat,
##   - kontrollierte Zufälligkeit (fester Seed je Schlacht, gewichtete Auswahl),
##   - kein Ereignis unmittelbar zweimal hintereinander, begrenzte Nutzungen je Schlacht,
##   - Abklingzeit je Ereignis.
##
## Der Manager ändert keine Gegner oder Credits selbst: Er meldet Zustände über Signale
## (event_warned, event_started, event_finished, reinforcements_requested, supply_arrival).
## Game wendet die Effekte an (Gameplay, Visuals, Audio) und setzt sie beim Ende zurück.
##
## Neues Ereignis ergänzen: Eintrag in DEFS (Werte + Payload) und Signalbehandlung in Game.

signal event_warned(id: String, def: Dictionary, payload: Dictionary)
signal event_started(id: String, def: Dictionary, payload: Dictionary)
signal event_finished(id: String, def: Dictionary)
signal reinforcements_requested(route: String, entries: Array)
signal supply_arrival(credits: int)

const PHASE_IDLE := "idle"
const PHASE_WARNING := "warning"
const PHASE_ACTIVE := "active"

## Feste Seed-Basis für die kontrollierte Zufälligkeit einer Schlacht (reproduzierbar).
const DEFAULT_SEED := 20261226
## Frühestes und spätestes Intervall zwischen zwei Ereignisversuchen (Spielzeit in Wellen).
const ATTEMPT_MIN := 14.0
const ATTEMPT_MAX := 24.0
## Zusätzlicher Mindestabstand nach dem Ende eines Ereignisses (Sekunden).
const MIN_GAP_AFTER_EVENT := 12.0
## Sperre nach einem Bossphasenwechsel (Sekunden; Game meldet den Zustand als Kontext).
const BOSS_PHASE_LOCK := 8.0
## Versorgungsschiff: Credits werden bei diesem Anteil der Wirkdauer gutgeschrieben.
const SUPPLY_ARRIVAL_RATIO := 0.45

## Ereignisdefinitionen (data-driven). Werte sind Teil der Balance-Tabelle in
## docs/PHASE_2_GAMEPLAY_OVERHAUL.md.
const DEFS := [
	{
		"id": "blizzard",
		"name": "Schwerer Schneesturm",
		"desc": "Sicht und Reichweite aller Einheiten −20 %",
		"adverse": true,
		"warning": 4.0,
		"duration": 18.0,
		"cooldown": 45.0,
		"min_wave": 2,
		"max_per_battle": 2,
		"weight": 3.0,
		"range_mult": 0.8,
	},
	{
		"id": "supply_drop",
		"name": "Versorgungsschiff",
		"desc": "Liefert +75 Credits für die Verteidigung",
		"adverse": false,
		"warning": 3.0,
		"duration": 6.0,
		"cooldown": 55.0,
		"min_wave": 2,
		"max_per_battle": 2,
		"weight": 3.0,
		"credits": 75,
	},
	{
		"id": "ice_instability",
		"name": "Instabile Eisfläche",
		"desc": "Gegner im markierten Feld −35 % Tempo (10 s)",
		"adverse": true,
		"warning": 3.5,
		"duration": 10.0,
		"cooldown": 40.0,
		"min_wave": 3,
		"max_per_battle": 2,
		"weight": 3.0,
		"radius": 3.2,
		"slow_factor": 0.65,
		## Feste, gut sichtbare Felder auf den drei Routen (werden reihum verwendet).
		"zones": [
			{"route": "main", "center": Vector2(-7.0, 0.0), "name": "Hauptweg · Westkurve"},
			{"route": "south", "center": Vector2(2.0, 9.0), "name": "Südschneise · Außenbogen"},
			{"route": "north", "center": Vector2(-2.0, -9.5), "name": "Nordrinne · Nordbogen"},
		],
	},
	{
		"id": "enemy_reinforcement",
		"name": "Feindliche Verstärkung",
		"desc": "Zusätzliche Gruppe über die Nordrinne",
		"adverse": true,
		"warning": 5.0,
		"duration": 0.0,
		"cooldown": 60.0,
		"min_wave": 4,
		"max_per_battle": 2,
		"weight": 2.0,
		"route": "north",
		"entries": [
			{"type": "stormtrooper", "count": 5, "interval": 0.6, "delay": 0.0},
			{"type": "scout", "count": 2, "interval": 0.8, "delay": 1.8},
		],
	},
]

var _defs_by_id: Dictionary = {}
var _current_id: String = ""
var _phase: String = PHASE_IDLE
var _phase_time_left: float = 0.0
var _active_elapsed: float = 0.0
var _supply_paid: bool = false
var _cooldowns: Dictionary = {}
var _used_counts: Dictionary = {}
var _last_event_id: String = ""
var _attempt_timer: float = ATTEMPT_MIN
var _rng := RandomNumberGenerator.new()
var _seed: int = DEFAULT_SEED
var _enabled: bool = true
var _warning_spawn_total: int = 0
## Levelkonfiguration: erlaubte Ereignisse, abgeleitete Defs (Überschreibungen) und Timings.
var _allowed: Array[String] = []
var _base_defs_by_id: Dictionary = {}
var _attempt_min: float = ATTEMPT_MIN
var _attempt_max: float = ATTEMPT_MAX


func _init() -> void:
	for def in DEFS:
		_base_defs_by_id[str(def["id"])] = def.duplicate(true)
	_defs_by_id = _base_defs_by_id.duplicate(true)
	for id in _defs_by_id:
		_allowed.append(str(id))
	_rng.seed = _seed
	_attempt_timer = _roll_interval()


## Wendet die Ereignis-Konfiguration eines Levels an (allowed, seed, overrides, zones,
## reinforcement_route/entries, attempt_min/max). Ohne Aufruf gelten die Standardwerte.
func configure_level(cfg: Dictionary) -> void:
	_defs_by_id = _base_defs_by_id.duplicate(true)
	_allowed.clear()
	for rid in cfg.get("allowed", []):
		var id := str(rid)
		if _defs_by_id.has(id):
			_allowed.append(id)
	if _allowed.is_empty():
		for id in _defs_by_id:
			_allowed.append(str(id))
	var overrides: Variant = cfg.get("overrides", {})
	if overrides is Dictionary:
		for id in (overrides as Dictionary):
			if not _defs_by_id.has(str(id)) or not ((overrides as Dictionary)[id] is Dictionary):
				continue
			var target: Dictionary = _defs_by_id[str(id)]
			var patch: Dictionary = (overrides as Dictionary)[id]
			for field in patch:
				target[field] = patch[field]
	if _defs_by_id.has("ice_instability") and cfg.has("zones"):
		(_defs_by_id["ice_instability"] as Dictionary)["zones"] = (cfg.get("zones", []) as Array).duplicate(true)
	if _defs_by_id.has("enemy_reinforcement"):
		var reinf: Dictionary = _defs_by_id["enemy_reinforcement"]
		if cfg.has("reinforcement_route"):
			var reinf_route := str(cfg["reinforcement_route"])
			reinf["route"] = reinf_route
			var custom_desc := overrides is Dictionary and (overrides as Dictionary).has("enemy_reinforcement") and ((overrides as Dictionary)["enemy_reinforcement"] as Dictionary).has("desc")
			if not custom_desc:
				reinf["desc"] = "Zusätzliche Gruppe auf Route: %s" % RouteData.route_name(reinf_route)
		if cfg.has("reinforcement_entries"):
			reinf["entries"] = (cfg.get("reinforcement_entries", []) as Array).duplicate(true)
	_seed = int(cfg.get("seed", DEFAULT_SEED))
	_attempt_min = float(cfg.get("attempt_min", ATTEMPT_MIN))
	_attempt_max = maxf(_attempt_min, float(cfg.get("attempt_max", ATTEMPT_MAX)))
	reset()


func is_event_allowed(id: String) -> bool:
	return _allowed.has(id)


## Setzt Seed für die Ereignisauswahl (Tests/Reproduzierbarkeit) und startet neu.
func set_seed(value: int) -> void:
	_seed = value
	reset()


func get_seed() -> int:
	return _seed


## Setzt den Manager vollständig zurück (Neustart, Rückkehr ins Menü).
func reset() -> void:
	_current_id = ""
	_phase = PHASE_IDLE
	_phase_time_left = 0.0
	_active_elapsed = 0.0
	_supply_paid = false
	_cooldowns.clear()
	_used_counts.clear()
	_last_event_id = ""
	_warning_spawn_total = 0
	_rng.seed = _seed
	_attempt_timer = _roll_interval()


func set_enabled(enabled: bool) -> void:
	_enabled = enabled


func is_enabled() -> bool:
	return _enabled


func get_def(id: String) -> Dictionary:
	return (_defs_by_id.get(id, {}) as Dictionary).duplicate(true)


func get_all_defs() -> Array:
	var out: Array = []
	for def in DEFS:
		var id := str(def["id"])
		if _defs_by_id.has(id):
			out.append((_defs_by_id[id] as Dictionary).duplicate(true))
	return out


func get_phase() -> String:
	return _phase


func get_current_event_id() -> String:
	return _current_id


func is_busy() -> bool:
	return _phase != PHASE_IDLE


func get_phase_time_left() -> float:
	return _phase_time_left


func get_active_elapsed() -> float:
	return _active_elapsed


func get_cooldown(id: String) -> float:
	return float(_cooldowns.get(id, 0.0))


func get_used_count(id: String) -> int:
	return int(_used_counts.get(id, 0))


func get_attempt_timer() -> float:
	return _attempt_timer


## Aktive Ereignisinfo für HUD/Tests; leeres Wörterbuch, wenn kein Ereignis läuft.
func get_current_info() -> Dictionary:
	if _current_id.is_empty() or _phase == PHASE_IDLE:
		return {}
	var def: Dictionary = _defs_by_id.get(_current_id, {})
	return {
		"id": _current_id,
		"name": str(def.get("name", "")),
		"desc": str(def.get("desc", "")),
		"adverse": bool(def.get("adverse", false)),
		"phase": _phase,
		"time_left": maxf(0.0, _phase_time_left),
		"warning": float(def.get("warning", 0.0)),
		"duration": float(def.get("duration", 0.0)),
		"payload": _build_payload(_current_id, def),
	}


## Anzahl aktiver Ereignisse (0 oder 1): höchstens eines gleichzeitig.
func active_event_count() -> int:
	return 1 if _phase == PHASE_ACTIVE else 0


func _roll_interval() -> float:
	return _rng.randf_range(_attempt_min, _attempt_max)


func _build_payload(id: String, def: Dictionary) -> Dictionary:
	match id:
		"blizzard":
			return {"range_mult": float(def.get("range_mult", 0.8))}
		"supply_drop":
			return {"credits": int(def.get("credits", 75)), "arrival_ratio": SUPPLY_ARRIVAL_RATIO}
		"ice_instability":
			var zones: Array = def.get("zones", [])
			# _used_counts wird beim Start der Vorwarnung erhöht; das erste Feld ist Index 0.
			var used := maxi(0, int(_used_counts.get(id, 0)) - 1)
			var zone: Dictionary = zones[posmod(used, zones.size())] if not zones.is_empty() else {}
			return {
				"zone": zone.duplicate(true),
				"radius": float(def.get("radius", 3.2)),
				"slow_factor": float(def.get("slow_factor", 0.65)),
			}
		"enemy_reinforcement":
			return {
				"route": RouteData.normalize(str(def.get("route", RouteData.NORTH))),
				"entries": (def.get("entries", []) as Array).duplicate(true),
			}
	return {}


## Treibt Abklingzeiten und die laufende Warn-/Wirkphase. `context` kommt von Game:
## { wave_active: bool, wave: int, total_waves: int, boss_present: bool, boss_lock: bool }.
func advance(delta: float, context: Dictionary = {}) -> void:
	if delta < 0.0:
		delta = 0.0
	for id in _cooldowns.keys():
		var left := maxf(0.0, float(_cooldowns[id]) - delta)
		if left <= 0.0:
			_cooldowns.erase(id)
		else:
			_cooldowns[id] = left
	if not _enabled:
		return
	var wave_active := bool(context.get("wave_active", false))
	var wave := int(context.get("wave", 0))
	var total_waves := int(context.get("total_waves", 0))
	var boss_present := bool(context.get("boss_present", false))
	var boss_lock := bool(context.get("boss_lock", false))
	if _phase != PHASE_IDLE:
		if _phase == PHASE_WARNING:
			# Vorwarnungen laufen nur während einer laufenden Welle: Im Vorbereitungsfenster
			# ruht der Countdown, und in der Boss-Welle bzw. bei Bossphasenwechsel wird eine
			# noch nicht aktive Vorwarnung abgebrochen (Fairness-Regel).
			if not wave_active:
				return
			if boss_present or boss_lock or (total_waves > 0 and wave >= total_waves):
				_cancel_pending()
				return
		_phase_time_left -= delta
		if _phase == PHASE_ACTIVE:
			_active_elapsed += delta
			if _current_id == "supply_drop" and not _supply_paid:
				var def: Dictionary = _defs_by_id.get(_current_id, {})
				var arrival := float(def.get("duration", 0.0)) * SUPPLY_ARRIVAL_RATIO
				if _active_elapsed >= arrival or _phase_time_left <= 0.0:
					_supply_paid = true
					supply_arrival.emit(int(def.get("credits", 0)))
		if _phase_time_left <= 0.0:
			_phase_time_left = 0.0
			if _phase == PHASE_WARNING:
				if boss_present or boss_lock or (total_waves > 0 and wave >= total_waves):
					_cancel_pending()
				else:
					_begin_active()
			else:
				_end_current()
		return
	if not wave_active or boss_present:
		# Keine Ereignisse außerhalb laufender Wellen oder während Bossphasen.
		return
	if total_waves > 0 and wave >= total_waves:
		return
	if boss_lock:
		return
	_attempt_timer = maxf(0.0, _attempt_timer - delta)
	if _attempt_timer > 0.0:
		return
	_attempt_timer = _roll_interval()
	var next_id := _pick_event(wave)
	if not next_id.is_empty():
		_begin_warning(next_id)


## Erzwingt ein Ereignis (Tests, Debug). Nur erlaubt, wenn gerade keines läuft und das
## Ereignis nicht erschöpft ist; die Fairness-Fenster werden dabei umgangen.
func force_trigger(id: String) -> bool:
	if _phase != PHASE_IDLE or not _defs_by_id.has(id):
		return false
	var def: Dictionary = _defs_by_id[id]
	if int(_used_counts.get(id, 0)) >= int(def.get("max_per_battle", 1)):
		return false
	_begin_warning(id)
	return true


## Wählt gewichtet ein freies Ereignis (nicht das zuletzt gelaufene, Cooldown abgelaufen,
## Wellenfreigabe erreicht, Nutzungslimit nicht erschöpft). Leer = keines verfügbar.
func _pick_event(wave: int) -> String:
	var candidates: Array = []
	var total_weight := 0.0
	for raw_def in DEFS:
		var id := str((raw_def as Dictionary)["id"])
		if not _defs_by_id.has(id) or not _allowed.has(id):
			continue
		var def: Dictionary = _defs_by_id[id]
		if id == _last_event_id:
			continue
		if wave < int(def.get("min_wave", 1)):
			continue
		if int(_used_counts.get(id, 0)) >= int(def.get("max_per_battle", 1)):
			continue
		if float(_cooldowns.get(id, 0.0)) > 0.0:
			continue
		var weight := float(def.get("weight", 1.0))
		if weight <= 0.0:
			continue
		candidates.append({"id": id, "weight": weight})
		total_weight += weight
	if candidates.is_empty() or total_weight <= 0.0:
		return ""
	var roll := _rng.randf() * total_weight
	var acc := 0.0
	for entry in candidates:
		acc += float(entry["weight"])
		if roll <= acc:
			return str(entry["id"])
	return str(candidates[candidates.size() - 1]["id"])


func _begin_warning(id: String) -> void:
	var def: Dictionary = _defs_by_id.get(id, {})
	_current_id = id
	_phase = PHASE_WARNING
	_phase_time_left = float(def.get("warning", 0.0))
	_active_elapsed = 0.0
	_supply_paid = false
	_used_counts[id] = int(_used_counts.get(id, 0)) + 1
	_last_event_id = id
	_warning_spawn_total = int(_reinforcement_count(def))
	var payload := _build_payload(id, def)
	event_warned.emit(id, def.duplicate(true), payload)


func _begin_active() -> void:
	var def: Dictionary = _defs_by_id.get(_current_id, {})
	_phase = PHASE_ACTIVE
	_phase_time_left = float(def.get("duration", 0.0))
	_active_elapsed = 0.0
	_supply_paid = false
	var payload := _build_payload(_current_id, def)
	event_started.emit(_current_id, def.duplicate(true), payload)
	if _current_id == "enemy_reinforcement":
		reinforcements_requested.emit(str(payload.get("route", RouteData.NORTH)), payload.get("entries", []))
	if _phase_time_left <= 0.0:
		_end_current()


## Bricht eine Vorwarnung ab, bevor sie gewirkt hat (kein Effekt, kein Verbrauch).
func _cancel_pending() -> void:
	var id := _current_id
	var def: Dictionary = _defs_by_id.get(id, {})
	var used := int(_used_counts.get(id, 1)) - 1
	if used <= 0:
		_used_counts.erase(id)
	else:
		_used_counts[id] = used
	_current_id = ""
	_phase = PHASE_IDLE
	_phase_time_left = 0.0
	_active_elapsed = 0.0
	_warning_spawn_total = 0
	_attempt_timer = _roll_interval()
	event_finished.emit(id, def.duplicate(true))


func _end_current() -> void:
	var id := _current_id
	var def: Dictionary = _defs_by_id.get(id, {})
	if id == "supply_drop" and not _supply_paid:
		# Sicherheitsnetz: Versorgung wird auch bei sehr kurzer Dauer genau einmal geliefert.
		_supply_paid = true
		supply_arrival.emit(int(def.get("credits", 0)))
	_cooldowns[id] = float(def.get("cooldown", 0.0))
	_current_id = ""
	_phase = PHASE_IDLE
	_phase_time_left = 0.0
	_active_elapsed = 0.0
	_attempt_timer = maxf(_attempt_timer, MIN_GAP_AFTER_EVENT)
	event_finished.emit(id, def.duplicate(true))


func _reinforcement_count(def: Dictionary) -> int:
	var total := 0
	for entry in def.get("entries", []):
		total += int((entry as Dictionary).get("count", 0))
	return total


## Anzahl zusätzlicher Gegner, die das aktuell angekündigte Verstärkungsereignis bringt.
func get_reinforcement_total() -> int:
	return _warning_spawn_total
