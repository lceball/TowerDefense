class_name AudioDefs
extends RefCounted
## Zentrale Definitionen des Soundsystems: Audio-Busse, Sound-Ereignisse (Dateien,
## Busse, Lautstärken, Prioritäten, Wiederholungsschutz, 3D-Parameter, Ducking),
## Endlos-Schleifen, Musikstücke und Umgebungsschichten.
##
## Alle Dateien wurden prozedural mit tools/audio_synth erzeugt (siehe docs/AUDIO_SYSTEM.md).

const BUS_EVENTS := "Events"
## Interne Busse (kinder von Master). "Events" hat keinen eigenen Regler und läuft mit 0 dB.
const MIX_BUSES: Array[String] = ["Music", "Ambience", "Weapons", "Explosions", "Units", "Enemies", "UI", "Events"]
## Busse, deren Lautstärke der Spieler im Einstellungsmenü regelt (Regler-Schlüssel → Bus).
const SLIDER_BUS_KEYS := {
	"music": "Music",
	"ambience": "Ambience",
	"weapons": "Weapons",
	"explosions": "Explosions",
	"units": "Units",
	"enemies": "Enemies",
	"ui": "UI",
}

## Prioritäten: 10 = kritisch (Boss, Sieg/Niederlage, schwere Explosion), 7–9 = hoch,
## 5–6 = normal, 3–4 = niedrig, 1–2 = Hintergrund (Schritte, Hover).
static var _events: Dictionary = {}
static var _loops: Dictionary = {}
static var _music: Dictionary = {}
static var _ambience: Dictionary = {}


static func _v(category: String, names: Array) -> Array:
	var out: Array = []
	for n in names:
		out.append("res://assets/audio/%s/%s.wav" % [category, str(n)])
	return out


static func _def(streams: Array, bus: String, volume_db: float, priority: int, opts: Dictionary = {}) -> Dictionary:
	var d := {
		"streams": streams, "bus": bus, "volume_db": volume_db, "priority": priority,
		"spatial": false, "pitch_min": 1.0, "pitch_max": 1.0,
		"max_instances": 4, "cooldown_ms": 0, "unit_size": 12.0, "max_distance": 45.0,
		"duck_db": 0.0, "duck_ms": 0,
	}
	for key in opts:
		d[key] = opts[key]
	return d


## Alle Einzel-Soundereignisse (ID → Definition).
static func events() -> Dictionary:
	if not _events.is_empty():
		return _events
	var e := {}
	# --- Benutzeroberfläche (Bus UI, 2D) ---
	e["ui_hover"] = _def(_v("ui", ["ui_hover"]), "UI", -14.0, 2, {"max_instances": 3, "cooldown_ms": 32})
	e["ui_click"] = _def(_v("ui", ["ui_click"]), "UI", -8.0, 5, {"max_instances": 4, "cooldown_ms": 24})
	e["ui_confirm"] = _def(_v("ui", ["ui_confirm"]), "UI", -6.0, 6, {"max_instances": 3, "cooldown_ms": 40})
	e["ui_back"] = _def(_v("ui", ["ui_back"]), "UI", -7.0, 5, {"max_instances": 3, "cooldown_ms": 40})
	e["ui_open"] = _def(_v("ui", ["ui_open"]), "UI", -8.0, 5, {"max_instances": 2, "cooldown_ms": 60})
	e["ui_close"] = _def(_v("ui", ["ui_close"]), "UI", -8.0, 5, {"max_instances": 2, "cooldown_ms": 60})
	e["ui_settings_open"] = _def(_v("ui", ["ui_settings_open"]), "UI", -7.0, 6, {"max_instances": 1, "cooldown_ms": 80})
	e["ui_toggle"] = _def(_v("ui", ["ui_toggle"]), "UI", -8.0, 5, {"max_instances": 3, "cooldown_ms": 35})
	e["ui_slider"] = _def(_v("ui", ["ui_slider"]), "UI", -16.0, 2, {"max_instances": 2, "cooldown_ms": 45, "pitch_min": 0.96, "pitch_max": 1.04})
	e["ui_dropdown"] = _def(_v("ui", ["ui_dropdown"]), "UI", -9.0, 5, {"max_instances": 2, "cooldown_ms": 50})
	e["ui_error"] = _def(_v("ui", ["ui_error"]), "UI", -6.0, 7, {"max_instances": 2, "cooldown_ms": 280})
	e["ui_dialog"] = _def(_v("ui", ["ui_dialog"]), "UI", -7.0, 6, {"max_instances": 2, "cooldown_ms": 120})
	e["ui_select"] = _def(_v("ui", ["ui_select"]), "UI", -8.0, 4, {"max_instances": 3, "cooldown_ms": 45})
	e["ui_start"] = _def(_v("ui", ["ui_start"]), "UI", -4.0, 9, {"max_instances": 1, "cooldown_ms": 300, "duck_db": -3.0, "duck_ms": 700})
	e["ui_quit"] = _def(_v("ui", ["ui_quit"]), "UI", -5.0, 7, {"max_instances": 1, "cooldown_ms": 300})
	e["ui_pause"] = _def(_v("ui", ["ui_pause"]), "UI", -7.0, 6, {"max_instances": 1, "cooldown_ms": 100})
	e["ui_resume"] = _def(_v("ui", ["ui_resume"]), "UI", -7.0, 6, {"max_instances": 1, "cooldown_ms": 100})
	e["ui_restart"] = _def(_v("ui", ["ui_restart"]), "UI", -5.0, 7, {"max_instances": 1, "cooldown_ms": 200})
	e["ui_test"] = _def(_v("ui", ["ui_test"]), "UI", -5.0, 7, {"max_instances": 1, "cooldown_ms": 150})
	e["ui_credits_gain"] = _def(_v("ui", ["ui_credits_gain"]), "UI", -19.0, 2, {"max_instances": 2, "cooldown_ms": 90, "pitch_min": 0.97, "pitch_max": 1.05})
	e["ui_credits_spend"] = _def(_v("ui", ["ui_credits_spend"]), "UI", -13.0, 3, {"max_instances": 2, "cooldown_ms": 60})

	# --- Spielereignisse / Stinger (Bus Events) ---
	e["event_wave_start"] = _def(_v("events", ["event_wave_start"]), AudioDefs.BUS_EVENTS, -4.0, 10, {"max_instances": 1, "cooldown_ms": 800, "duck_db": -5.0, "duck_ms": 1600})
	e["event_wave_clear"] = _def(_v("events", ["event_wave_clear"]), AudioDefs.BUS_EVENTS, -6.0, 8, {"max_instances": 1, "cooldown_ms": 600, "duck_db": -3.0, "duck_ms": 1300})
	e["event_autostart"] = _def(_v("events", ["event_autostart"]), AudioDefs.BUS_EVENTS, -10.0, 4, {"max_instances": 1, "cooldown_ms": 150})
	e["event_boss_appear"] = _def(_v("events", ["event_boss_appear"]), AudioDefs.BUS_EVENTS, -2.5, 10, {"max_instances": 1, "cooldown_ms": 1500, "duck_db": -5.5, "duck_ms": 2400})
	e["event_boss_damage"] = _def(_v("events", ["event_boss_damage"]), AudioDefs.BUS_EVENTS, -3.0, 8, {"max_instances": 1, "cooldown_ms": 700, "duck_db": -3.5, "duck_ms": 900})
	e["event_base_breach"] = _def(_v("events", ["event_base_breach"]), AudioDefs.BUS_EVENTS, -3.0, 10, {"max_instances": 1, "cooldown_ms": 350, "duck_db": -4.0, "duck_ms": 1000})
	e["event_victory"] = _def(_v("events", ["event_victory"]), AudioDefs.BUS_EVENTS, -3.0, 10, {"max_instances": 1, "cooldown_ms": 1000})
	e["event_defeat"] = _def(_v("events", ["event_defeat"]), AudioDefs.BUS_EVENTS, -3.0, 10, {"max_instances": 1, "cooldown_ms": 1000})
	e["event_build_tower"] = _def(_v("events", ["event_build_tower"]), AudioDefs.BUS_EVENTS, -5.0, 8, {"spatial": true, "unit_size": 9.0, "max_distance": 42.0, "max_instances": 3, "cooldown_ms": 150})
	e["event_tower_upgrade"] = _def(_v("events", ["event_tower_upgrade"]), AudioDefs.BUS_EVENTS, -4.0, 8, {"spatial": true, "unit_size": 10.0, "max_distance": 46.0, "max_instances": 2, "cooldown_ms": 200})
	e["event_tower_sell"] = _def(_v("events", ["event_tower_sell"]), AudioDefs.BUS_EVENTS, -6.0, 6, {"spatial": true, "unit_size": 9.0, "max_distance": 40.0, "max_instances": 2, "cooldown_ms": 150})

	# --- Waffen (Bus Weapons, 3D) ---
	e["blaster_shot"] = _def(_v("weapons", ["blaster_shot_1", "blaster_shot_2", "blaster_shot_3"]), "Weapons", -6.0, 5, {"spatial": true, "pitch_min": 0.94, "pitch_max": 1.06, "max_instances": 8, "cooldown_ms": 16, "unit_size": 15.0, "max_distance": 58.0})
	e["blaster_heavy_shot"] = _def(_v("weapons", ["blaster_heavy_shot_1", "blaster_heavy_shot_2", "blaster_heavy_shot_3"]), "Weapons", -3.5, 6, {"spatial": true, "pitch_min": 0.95, "pitch_max": 1.05, "max_instances": 5, "cooldown_ms": 35, "unit_size": 20.0, "max_distance": 66.0})
	e["ion_shot"] = _def(_v("weapons", ["ion_shot_1", "ion_shot_2", "ion_shot_3"]), "Weapons", -3.0, 6, {"spatial": true, "pitch_min": 0.96, "pitch_max": 1.05, "max_instances": 5, "cooldown_ms": 45, "unit_size": 20.0, "max_distance": 66.0})
	e["sabre_swing_ahsoka"] = _def(_v("weapons", ["sabre_swing_ahsoka_1", "sabre_swing_ahsoka_2", "sabre_swing_ahsoka_3"]), "Weapons", -4.0, 6, {"spatial": true, "pitch_min": 0.96, "pitch_max": 1.06, "max_instances": 4, "cooldown_ms": 55, "unit_size": 13.0, "max_distance": 44.0})
	e["sabre_swing_anakin"] = _def(_v("weapons", ["sabre_swing_anakin_1", "sabre_swing_anakin_2", "sabre_swing_anakin_3"]), "Weapons", -3.5, 6, {"spatial": true, "pitch_min": 0.95, "pitch_max": 1.05, "max_instances": 4, "cooldown_ms": 55, "unit_size": 13.0, "max_distance": 44.0})
	e["sabre_throw_ahsoka"] = _def(_v("weapons", ["sabre_throw_ahsoka"]), "Weapons", -2.5, 7, {"spatial": true, "max_instances": 2, "cooldown_ms": 140, "unit_size": 17.0, "max_distance": 55.0})
	e["sabre_throw_anakin"] = _def(_v("weapons", ["sabre_throw_anakin"]), "Weapons", -2.0, 7, {"spatial": true, "max_instances": 2, "cooldown_ms": 140, "unit_size": 17.0, "max_distance": 55.0})
	e["sabre_ignite_ahsoka"] = _def(_v("weapons", ["sabre_ignite_ahsoka"]), "Weapons", -4.0, 8, {"spatial": true, "max_instances": 2, "cooldown_ms": 140, "unit_size": 13.0, "max_distance": 44.0})
	e["sabre_ignite_anakin"] = _def(_v("weapons", ["sabre_ignite_anakin"]), "Weapons", -3.5, 8, {"spatial": true, "max_instances": 2, "cooldown_ms": 140, "unit_size": 13.0, "max_distance": 44.0})
	e["sabre_retract_ahsoka"] = _def(_v("weapons", ["sabre_retract_ahsoka"]), "Weapons", -6.0, 5, {"spatial": true, "max_instances": 2, "cooldown_ms": 140, "unit_size": 13.0, "max_distance": 44.0})
	e["sabre_retract_anakin"] = _def(_v("weapons", ["sabre_retract_anakin"]), "Weapons", -5.5, 5, {"spatial": true, "max_instances": 2, "cooldown_ms": 140, "unit_size": 13.0, "max_distance": 44.0})
	e["hit_sabre"] = _def(_v("weapons", ["hit_sabre_1", "hit_sabre_2"]), "Weapons", -4.0, 6, {"spatial": true, "max_instances": 4, "cooldown_ms": 40, "unit_size": 13.0, "max_distance": 44.0})
	e["hit_blaster_trooper"] = _def(_v("weapons", ["hit_blaster_trooper_1", "hit_blaster_trooper_2"]), "Weapons", -8.0, 4, {"spatial": true, "pitch_min": 0.92, "pitch_max": 1.08, "max_instances": 5, "cooldown_ms": 22, "unit_size": 11.0, "max_distance": 38.0})
	e["hit_blaster_atst"] = _def(_v("weapons", ["hit_blaster_atst_1", "hit_blaster_atst_2"]), "Weapons", -5.0, 5, {"spatial": true, "max_instances": 4, "cooldown_ms": 28, "unit_size": 15.0, "max_distance": 48.0})
	e["hit_blaster_atat"] = _def(_v("weapons", ["hit_blaster_atat_1", "hit_blaster_atat_2"]), "Weapons", -3.5, 6, {"spatial": true, "max_instances": 4, "cooldown_ms": 28, "unit_size": 20.0, "max_distance": 58.0})
	e["hit_ion"] = _def(_v("weapons", ["hit_ion_1", "hit_ion_2"]), "Weapons", -4.0, 5, {"spatial": true, "max_instances": 4, "cooldown_ms": 32, "unit_size": 15.0, "max_distance": 48.0})
	e["explosion_sabre"] = _def(_v("weapons", ["explosion_sabre_1", "explosion_sabre_2"]), "Explosions", -3.0, 8, {"spatial": true, "max_instances": 4, "cooldown_ms": 45, "unit_size": 22.0, "max_distance": 68.0, "duck_db": -1.5, "duck_ms": 450})
	e["explosion_artillery"] = _def(_v("weapons", ["explosion_artillery_1", "explosion_artillery_2"]), "Explosions", -1.0, 10, {"spatial": true, "max_instances": 3, "cooldown_ms": 70, "unit_size": 28.0, "max_distance": 82.0, "duck_db": -2.5, "duck_ms": 600})

	# --- Gegner: Explosionen, Tod, Schritte, Rüstung (Busse Explosions / Enemies, 3D) ---
	e["explosion_trooper"] = _def(_v("enemies", ["explosion_trooper_1", "explosion_trooper_2"]), "Explosions", -6.0, 6, {"spatial": true, "pitch_min": 0.94, "pitch_max": 1.06, "max_instances": 5, "cooldown_ms": 35, "unit_size": 13.0, "max_distance": 42.0})
	e["enemy_death_trooper"] = _def(_v("enemies", ["enemy_death_trooper_1", "enemy_death_trooper_2"]), "Enemies", -5.0, 6, {"spatial": true, "pitch_min": 0.94, "pitch_max": 1.06, "max_instances": 5, "cooldown_ms": 40, "unit_size": 12.0, "max_distance": 40.0})
	e["explosion_atst"] = _def(_v("enemies", ["explosion_atst_1", "explosion_atst_2"]), "Explosions", -2.5, 8, {"spatial": true, "max_instances": 3, "cooldown_ms": 55, "unit_size": 20.0, "max_distance": 62.0, "duck_db": -2.0, "duck_ms": 500})
	e["enemy_death_atst"] = _def(_v("enemies", ["enemy_death_atst_1", "enemy_death_atst_2"]), "Enemies", -3.0, 9, {"spatial": true, "max_instances": 3, "cooldown_ms": 70, "unit_size": 22.0, "max_distance": 66.0})
	e["enemy_death_atat"] = _def(_v("enemies", ["enemy_death_atat_1", "enemy_death_atat_2"]), "Enemies", 0.5, 10, {"spatial": true, "max_instances": 2, "cooldown_ms": 400, "unit_size": 34.0, "max_distance": 100.0, "duck_db": -5.0, "duck_ms": 2200})
	e["step_snow"] = _def(_v("enemies", ["step_snow_1", "step_snow_2", "step_snow_3", "step_snow_4"]), "Enemies", -13.0, 2, {"spatial": true, "pitch_min": 0.9, "pitch_max": 1.1, "max_instances": 4, "cooldown_ms": 65, "unit_size": 7.0, "max_distance": 26.0})
	e["armor_clank"] = _def(_v("enemies", ["armor_clank_1", "armor_clank_2"]), "Enemies", -19.0, 1, {"spatial": true, "pitch_min": 0.9, "pitch_max": 1.1, "max_instances": 2, "cooldown_ms": 420, "unit_size": 7.0, "max_distance": 22.0})
	e["step_atst"] = _def(_v("enemies", ["step_atst_1", "step_atst_2"]), "Enemies", -4.0, 7, {"spatial": true, "pitch_min": 0.94, "pitch_max": 1.05, "max_instances": 2, "cooldown_ms": 160, "unit_size": 13.0, "max_distance": 46.0})
	e["step_atat"] = _def(_v("enemies", ["step_atat_1", "step_atat_2"]), "Enemies", 1.0, 9, {"spatial": true, "pitch_min": 0.95, "pitch_max": 1.03, "max_instances": 2, "cooldown_ms": 320, "unit_size": 26.0, "max_distance": 92.0})
	e["amb_ice_creak"] = _def(_v("ambience", ["amb_ice_creak_1", "amb_ice_creak_2", "amb_ice_creak_3"]), "Ambience", -14.0, 2, {"spatial": true, "max_instances": 2, "cooldown_ms": 1500, "unit_size": 9.0, "max_distance": 40.0, "pitch_min": 0.92, "pitch_max": 1.06})

	# --- Kampfsystem-Overhaul: Fähigkeiten, Schilde, Techniker, Bossphasen, Synergien ---
	e["ability_whirl"] = _def(_v("weapons", ["ability_whirl"]), "Weapons", -3.0, 8, {"spatial": true, "max_instances": 2, "cooldown_ms": 180, "unit_size": 16.0, "max_distance": 52.0})
	e["ability_force_push"] = _def(_v("weapons", ["ability_force_push"]), "Weapons", -2.0, 9, {"spatial": true, "max_instances": 2, "cooldown_ms": 220, "unit_size": 22.0, "max_distance": 62.0})
	e["ability_precision_salvo"] = _def(_v("weapons", ["ability_precision_salvo"]), "Weapons", -4.0, 7, {"spatial": true, "max_instances": 3, "cooldown_ms": 140, "unit_size": 16.0, "max_distance": 52.0})
	e["ability_ion_emp"] = _def(_v("weapons", ["ability_ion_emp"]), "Weapons", -2.0, 9, {"spatial": true, "max_instances": 2, "cooldown_ms": 220, "unit_size": 22.0, "max_distance": 62.0})
	e["hit_shield"] = _def(_v("weapons", ["hit_shield_1", "hit_shield_2"]), "Weapons", -5.0, 5, {"spatial": true, "pitch_min": 0.94, "pitch_max": 1.06, "max_instances": 4, "cooldown_ms": 32, "unit_size": 13.0, "max_distance": 44.0})
	e["hit_scout"] = _def(_v("weapons", ["hit_scout_1"]), "Weapons", -7.5, 4, {"spatial": true, "pitch_min": 0.94, "pitch_max": 1.08, "max_instances": 4, "cooldown_ms": 28, "unit_size": 11.0, "max_distance": 38.0})
	e["scout_dash"] = _def(_v("enemies", ["scout_dash"]), "Enemies", -7.0, 3, {"spatial": true, "pitch_min": 0.95, "pitch_max": 1.08, "max_instances": 4, "cooldown_ms": 70, "unit_size": 9.0, "max_distance": 32.0})
	e["enemy_death_scout"] = _def(_v("enemies", ["enemy_death_scout_1", "enemy_death_scout_2"]), "Enemies", -5.0, 5, {"spatial": true, "pitch_min": 0.94, "pitch_max": 1.06, "max_instances": 4, "cooldown_ms": 45, "unit_size": 11.0, "max_distance": 36.0})
	e["shield_activate"] = _def(_v("enemies", ["shield_activate"]), "Enemies", -4.0, 7, {"spatial": true, "max_instances": 3, "cooldown_ms": 180, "unit_size": 12.0, "max_distance": 42.0})
	e["shield_overload"] = _def(_v("enemies", ["shield_overload"]), "Explosions", -2.5, 9, {"spatial": true, "max_instances": 2, "cooldown_ms": 220, "unit_size": 14.0, "max_distance": 46.0, "duck_db": -1.5, "duck_ms": 450})
	e["repair_weld"] = _def(_v("enemies", ["repair_weld"]), "Enemies", -10.0, 3, {"spatial": true, "max_instances": 3, "cooldown_ms": 330, "unit_size": 8.0, "max_distance": 30.0})
	e["boss_phase_shield"] = _def(_v("events", ["boss_phase_shield"]), AudioDefs.BUS_EVENTS, -1.5, 10, {"max_instances": 1, "cooldown_ms": 1200, "duck_db": -4.0, "duck_ms": 1800})
	e["boss_phase_critical"] = _def(_v("events", ["boss_phase_critical"]), AudioDefs.BUS_EVENTS, -1.0, 10, {"max_instances": 1, "cooldown_ms": 1200, "duck_db": -4.5, "duck_ms": 2000})
	e["boss_destroy"] = _def(_v("events", ["boss_destroy"]), AudioDefs.BUS_EVENTS, 0.5, 10, {"spatial": true, "max_instances": 1, "cooldown_ms": 1500, "unit_size": 34.0, "max_distance": 110.0, "duck_db": -5.0, "duck_ms": 2200})
	e["event_synergy"] = _def(_v("events", ["event_synergy"]), AudioDefs.BUS_EVENTS, -8.0, 4, {"max_instances": 2, "cooldown_ms": 900})
	e["ability_ready"] = _def(_v("ui", ["ability_ready"]), "UI", -10.0, 4, {"max_instances": 1, "cooldown_ms": 250})
	_events = e
	return _events


## Endlos-Schleifen (3D-Quellen), verwaltet über acquire_loop/update_loop/release_loop.
static func loops() -> Dictionary:
	if not _loops.is_empty():
		return _loops
	_loops = {
		"sabre_hum_ahsoka": {"stream": "res://assets/audio/weapons/sabre_hum_ahsoka.wav", "bus": "Units", "volume_db": -15.0, "unit_size": 5.0, "max_distance": 22.0},
		"sabre_hum_anakin": {"stream": "res://assets/audio/weapons/sabre_hum_anakin.wav", "bus": "Units", "volume_db": -14.0, "unit_size": 5.0, "max_distance": 22.0},
		"enemy_motor_atst": {"stream": "res://assets/audio/enemies/enemy_motor_atst.wav", "bus": "Enemies", "volume_db": -10.0, "unit_size": 9.0, "max_distance": 36.0},
		"enemy_motor_atat": {"stream": "res://assets/audio/enemies/enemy_motor_atat.wav", "bus": "Enemies", "volume_db": -5.0, "unit_size": 18.0, "max_distance": 62.0},
	}
	return _loops


## Musikzustände: Datei, Bus Music, Pegel (dB), Schleife.
static func music() -> Dictionary:
	if not _music.is_empty():
		return _music
	_music = {
		"menu": {"stream": "res://assets/audio/music/music_menu.wav", "bus": "Music", "volume_db": -2.0, "loop": true},
		"campaign": {"stream": "res://assets/audio/music/music_campaign.wav", "bus": "Music", "volume_db": -2.5, "loop": true},
		"calm": {"stream": "res://assets/audio/music/music_calm.wav", "bus": "Music", "volume_db": -2.0, "loop": true},
		"combat": {"stream": "res://assets/audio/music/music_combat.wav", "bus": "Music", "volume_db": -1.5, "loop": true},
		"boss": {"stream": "res://assets/audio/music/music_boss.wav", "bus": "Music", "volume_db": -1.2, "loop": true},
		"victory": {"stream": "res://assets/audio/music/music_victory.wav", "bus": "Music", "volume_db": -1.0, "loop": false},
		"defeat": {"stream": "res://assets/audio/music/music_defeat.wav", "bus": "Music", "volume_db": -1.0, "loop": false},
	}
	return _music


## 2D-Umgebungsschichten (Bus Ambience): Datei, Pegel, Grundpegel je Zustand (linear).
static func ambience_layers() -> Dictionary:
	if not _ambience.is_empty():
		return _ambience
	_ambience = {
		"wind_calm": {"stream": "res://assets/audio/ambience/amb_wind_calm.wav", "bus": "Ambience", "volume_db": -13.0, "menu": 0.0, "gameplay": 1.0, "hq": 0.0},
		"wind_gust": {"stream": "res://assets/audio/ambience/amb_wind_gust.wav", "bus": "Ambience", "volume_db": -12.5, "menu": 0.0, "gameplay": 0.72, "hq": 0.0},
		"blizzard": {"stream": "res://assets/audio/ambience/amb_blizzard.wav", "bus": "Ambience", "volume_db": -17.0, "menu": 0.0, "gameplay": 0.5, "hq": 0.0},
		"deep": {"stream": "res://assets/audio/ambience/amb_deep.wav", "bus": "Ambience", "volume_db": -9.0, "menu": 0.7, "gameplay": 0.8, "hq": 0.46},
		"space": {"stream": "res://assets/audio/ambience/amb_space.wav", "bus": "Ambience", "volume_db": -10.0, "menu": 1.0, "gameplay": 0.0, "hq": 0.2},
		# Hauptquartier-Atmosphaere: leise technische Betten aus vorhandenen Streams.
		"hq_generator": {"stream": "res://assets/audio/ambience/amb_generator.wav", "bus": "Ambience", "volume_db": -21.0, "menu": 0.0, "gameplay": 0.0, "hq": 0.8},
		"hq_radar": {"stream": "res://assets/audio/ambience/amb_radar.wav", "bus": "Ambience", "volume_db": -25.0, "menu": 0.0, "gameplay": 0.0, "hq": 0.55},
		"hq_ship": {"stream": "res://assets/audio/ambience/amb_ship_far.wav", "bus": "Ambience", "volume_db": -19.0, "menu": 0.0, "gameplay": 0.0, "hq": 0.6},
	}
	return _ambience


## 3D-Umgebungsquellen der Echo Base (Bus Ambience; nur im Gameplay-Zustand aktiv).
static func ambience_emitters() -> Dictionary:
	return {
		"generator": {"stream": "res://assets/audio/ambience/amb_generator.wav", "bus": "Ambience", "volume_db": -13.0, "unit_size": 5.0, "max_distance": 30.0, "position": Vector3(17.2, 1.0, 3.4)},
		"radar": {"stream": "res://assets/audio/ambience/amb_radar.wav", "bus": "Ambience", "volume_db": -17.0, "unit_size": 6.5, "max_distance": 36.0, "position": Vector3(15.4, 5.6, -2.0)},
		"ship_far": {"stream": "res://assets/audio/ambience/amb_ship_far.wav", "bus": "Ambience", "volume_db": -10.0, "unit_size": 26.0, "max_distance": 150.0, "position": Vector3(34.0, 26.0, -38.0)},
	}
