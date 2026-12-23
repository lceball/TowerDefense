class_name GameSettings
extends RefCounted
## Einstellungen des Spiels nach dem Vorbild des alten "Echo Base – Schlacht von Hoth":
## gleiche Standardwerte, gleiche Optionen und Tasten. Speichert in user://settings.cfg
## (per Umgebungsvariable EB_SETTINGS_PATH überschreibbar, z. B. für Tests) und wendet
## die Werte auf Fenster, Bildrate, Audio-Busse und die InputMap an.

signal changed

const RESOLUTIONS: Array[String] = ["1280x720", "1360x860", "1440x900", "1600x900", "1920x1080", "2560x1440"]
const DISPLAY_MODES: Array[String] = ["window", "borderless", "full"]
const QUALITY_LEVELS: Array[String] = ["high", "medium", "low"]
const QUALITY_CUSTOM := "custom"
const AA_LEVELS: Array[String] = ["off", "fxaa", "msaa2", "msaa4"]
const SCALING_LEVELS: Array[float] = [0.5, 0.65, 0.8, 1.0]
const SHADOW_LEVELS: Array[String] = ["off", "low", "medium", "high"]
const FPS_LIMITS: Array[int] = [0, 30, 60, 120]
const SNOW_LEVELS: Array[String] = ["off", "low", "normal", "high"]

## Grafik-Voreinstellungen. Jede setzt Kantenglättung (aa), 3D-Auflösung (scaling),
## Schattenstufe (shadows), Umgebungsverdeckung (ssao) und Leuchteffekte (glow).
## "Hoch" nutzt bewusst FXAA statt teurem MSAA und lässt SSAO aus, damit die
## Bildrate hoch bleibt; beides lässt sich einzeln im Menü einschalten.
const QUALITY_PRESETS := {
	"high": {"aa": "fxaa", "scaling": 1.0, "shadows": "high", "ssao": false, "glow": true, "snow_factor": 1.0},
	"medium": {"aa": "fxaa", "scaling": 0.8, "shadows": "medium", "ssao": false, "glow": true, "snow_factor": 0.8},
	"low": {"aa": "off", "scaling": 0.65, "shadows": "off", "ssao": false, "glow": true, "snow_factor": 0.55},
}
const SNOW_COUNTS := {"off": 0, "low": 55, "normal": 130, "high": 220}

## Die 15 Original-Aktionen mit ihren Standardtasten (alte main.js: DEFAULT_KEYS).
const ACTIONS: Array[Dictionary] = [
	{"id": "clone_trooper", "label": "Klon-Soldat bauen", "desc": "Turmtyp Klon-Soldat auswählen", "key": KEY_1},
	{"id": "clone_heavy", "label": "Klon-Schwerer bauen", "desc": "Turmtyp Klon-Schwerer auswählen", "key": KEY_2},
	{"id": "ahsoka", "label": "Ahsoka bauen", "desc": "Turmtyp Ahsoka Tano auswählen", "key": KEY_3},
	{"id": "anakin", "label": "Anakin bauen", "desc": "Turmtyp Anakin Skywalker auswählen", "key": KEY_4},
	{"id": "upgrade", "label": "Turm verbessern", "desc": "Ausgewählten Turm aufwerten", "key": KEY_U},
	{"id": "wave", "label": "Welle starten", "desc": "Nächste Angriffswelle beginnen", "key": KEY_SPACE},
	{"id": "auto_start", "label": "Autostart umschalten", "desc": "Automatischen Wellenstart ein/aus", "key": KEY_A},
	{"id": "speed_up", "label": "Tempo erhöhen", "desc": "Nächste Spielgeschwindigkeit", "key": KEY_EQUAL},
	{"id": "speed_down", "label": "Tempo senken", "desc": "Vorherige Spielgeschwindigkeit", "key": KEY_MINUS},
	{"id": "sound", "label": "Ton an/aus", "desc": "Alle Klänge stummschalten", "key": KEY_M},
	{"id": "rotate_left", "label": "Kamera nach links", "desc": "Ansicht um die Karte drehen", "key": KEY_Q},
	{"id": "rotate_right", "label": "Kamera nach rechts", "desc": "Ansicht um die Karte drehen", "key": KEY_E},
	{"id": "tilt_up", "label": "Kamera nach oben kippen", "desc": "Flacher auf die Karte blicken", "key": KEY_R},
	{"id": "tilt_down", "label": "Kamera nach unten kippen", "desc": "Steiler auf die Karte blicken", "key": KEY_F},
	{"id": "reset_view", "label": "Ansicht zurücksetzen", "desc": "Standardblickwinkel laden", "key": KEY_0},
	{"id": "settings", "label": "Einstellungen öffnen", "desc": "Dieses Menü aufrufen", "key": KEY_P},
]

const AUDIO_BUS_MUSIC := "Music"
const AUDIO_BUS_SFX := "SFX"

const MSG_CONFLICT := "„%s“ ist bereits für „%s“ belegt. Bitte eine andere Taste wählen oder Esc zum Abbrechen."
const MSG_UNSUITABLE := "Diese Taste ist nicht als Steuerungstaste geeignet. Bitte eine andere Taste drücken oder Esc zum Abbrechen."
const MSG_NOTICE_DIRTY := "Ungespeicherte Änderungen – mit „Übernehmen“ anwenden."
const MSG_NOTICE_DEFAULTS := "Standardwerte geladen – mit „Übernehmen“ anwenden."

var storage_path: String = "user://settings.cfg"
var data: Dictionary = defaults()


static func defaults() -> Dictionary:
	var keys := {}
	for action in ACTIONS:
		keys[action["id"]] = int(action["key"])
	return {
		"graphics": {
			"resolution": "1360x860", "display_mode": "window", "vsync": true,
			"quality": "high", "aa": "fxaa", "scaling": 1.0, "shadows": "high", "ssao": false, "glow": true,
			"fps_limit": 0, "snow": "normal",
		},
		"sound": {"master": 80, "music": 45, "effects": 80, "mute": false},
		"keys": keys,
		"gameplay": {"camera_sensitivity": 100, "camera_inertia": true, "auto_start_new": false, "pause_on_blur": true, "show_all_hp": false},
	}


## Wandelt gespeicherte Werte sicher in einen Wahrheitswert um.
static func to_bool(value: Variant, fallback: bool = false) -> bool:
	if value is bool:
		return value
	if value is int or value is float:
		return float(value) != 0.0
	if value is String:
		var text := (value as String).strip_edges().to_lower()
		if text in ["true", "1", "yes", "ja", "on"]:
			return true
		if text in ["false", "0", "no", "nein", "off"]:
			return false
	return fallback


## Prüft beliebige geladene Werte und ersetzt Ungültiges durch die Standardwerte.
static func sanitize(raw: Dictionary) -> Dictionary:
	var out := defaults()
	if raw.get("graphics") is Dictionary:
		var g: Dictionary = raw["graphics"]
		var gd: Dictionary = out["graphics"]
		if str(g.get("resolution", "")) in RESOLUTIONS:
			gd["resolution"] = str(g["resolution"])
		if str(g.get("display_mode", "")) in DISPLAY_MODES:
			gd["display_mode"] = str(g["display_mode"])
		if g.has("vsync"):
			gd["vsync"] = to_bool(g["vsync"], gd["vsync"])
		if str(g.get("quality", "")) in QUALITY_LEVELS or str(g.get("quality", "")) == QUALITY_CUSTOM:
			gd["quality"] = str(g["quality"])
		var fps := int(g.get("fps_limit", -1))
		if fps in FPS_LIMITS:
			gd["fps_limit"] = fps
		if str(g.get("snow", "")) in SNOW_LEVELS:
			gd["snow"] = str(g["snow"])
		# Einzeloptionen: nur gültige Werte übernehmen, sonst Standard behalten.
		var has_individual := g.has("aa") or g.has("scaling") or g.has("shadows") or g.has("ssao") or g.has("glow")
		if g.has("aa") and str(g["aa"]) in AA_LEVELS:
			gd["aa"] = str(g["aa"])
		if g.has("scaling"):
			gd["scaling"] = snap_scaling(float(g["scaling"]))
		if g.has("shadows") and str(g["shadows"]) in SHADOW_LEVELS:
			gd["shadows"] = str(g["shadows"])
		if g.has("ssao"):
			gd["ssao"] = to_bool(g["ssao"], gd["ssao"])
		if g.has("glow"):
			gd["glow"] = to_bool(g["glow"], gd["glow"])
		# Alte Spielstände ohne Einzeloptionen: Voreinstellung der Qualitätsstufe übernehmen.
		if not has_individual and gd["quality"] in QUALITY_LEVELS:
			apply_quality_preset(gd, str(gd["quality"]))
	if raw.get("sound") is Dictionary:
		var snd: Dictionary = raw["sound"]
		for key in ["master", "music", "effects"]:
			if snd.has(key):
				out["sound"][key] = clampi(int(round(float(snd[key]))), 0, 100)
		if snd.has("mute"):
			out["sound"]["mute"] = to_bool(snd["mute"], out["sound"]["mute"])
	if raw.get("keys") is Dictionary:
		var keys: Dictionary = raw["keys"]
		var clean_keys := {}
		var used := {}
		var keys_ok := true
		for action in ACTIONS:
			var id: String = action["id"]
			var code := int(keys.get(id, 0))
			if code <= 0 or used.has(code):
				keys_ok = false
				break
			used[code] = true
			clean_keys[id] = code
		if keys_ok:
			out["keys"] = clean_keys
	if raw.get("gameplay") is Dictionary:
		var gp: Dictionary = raw["gameplay"]
		if gp.has("camera_sensitivity"):
			var raw_sens := float(gp["camera_sensitivity"])
			out["gameplay"]["camera_sensitivity"] = clampi(int(round(raw_sens / 5.0)) * 5, 40, 180)
		for key in ["camera_inertia", "auto_start_new", "pause_on_blur", "show_all_hp"]:
			if gp.has(key):
				out["gameplay"][key] = to_bool(gp[key], out["gameplay"][key])
	return out


func _init() -> void:
	var override_path := OS.get_environment("EB_SETTINGS_PATH")
	if not override_path.is_empty():
		storage_path = override_path


## Lädt die gespeicherten Einstellungen (fehlende oder kaputte Werte -> Standard).
func load_from_disk() -> void:
	var config := ConfigFile.new()
	if config.load(storage_path) != OK:
		data = defaults()
		return
	var raw := {
		"graphics": config.get_value("graphics", "values", {}),
		"sound": config.get_value("sound", "values", {}),
		"keys": config.get_value("keys", "keys", {}),
		"gameplay": config.get_value("gameplay", "values", {}),
	}
	data = sanitize(raw)


func save_to_disk() -> bool:
	var config := ConfigFile.new()
	config.set_value("graphics", "values", data["graphics"])
	config.set_value("sound", "values", data["sound"])
	config.set_value("keys", "keys", data["keys"])
	config.set_value("gameplay", "values", data["gameplay"])
	return config.save(storage_path) == OK


## Übernimmt neue Werte, speichert sie und wendet sie sofort an.
func apply(next: Dictionary, save := true) -> void:
	data = sanitize(next)
	if save:
		save_to_disk()
	apply_current()


## Wendet die aktuellen Werte auf das laufende Spiel an.
func apply_current() -> void:
	Engine.max_fps = int(data["graphics"]["fps_limit"])
	_apply_vsync()
	_apply_window()
	apply_sound_preview(data["sound"])
	apply_keys(data["keys"])
	changed.emit()


func _apply_vsync() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var enabled := to_bool(data["graphics"].get("vsync", true))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if enabled else DisplayServer.VSYNC_DISABLED)


# --- Grafik -------------------------------------------------------------------

static func quality_preset(quality: String) -> Dictionary:
	return QUALITY_PRESETS.get(quality, QUALITY_PRESETS["high"])


## Runde 3D-Auflösung auf die nächste erlaubte Stufe.
static func snap_scaling(value: float) -> float:
	var best: float = SCALING_LEVELS[SCALING_LEVELS.size() - 1]
	var best_dist := INF
	for level in SCALING_LEVELS:
		var dist := absf(level - value)
		if dist < best_dist:
			best_dist = dist
			best = level
	return best


## Kopiert die Werte einer Voreinstellung in einen Grafik-Abschnitt.
static func apply_quality_preset(graphics: Dictionary, quality: String) -> void:
	if not QUALITY_PRESETS.has(quality):
		return
	var preset: Dictionary = QUALITY_PRESETS[quality]
	graphics["quality"] = quality
	graphics["aa"] = str(preset["aa"])
	graphics["scaling"] = float(preset["scaling"])
	graphics["shadows"] = str(preset["shadows"])
	graphics["ssao"] = bool(preset["ssao"])
	graphics["glow"] = bool(preset["glow"])


static func snow_flake_count(snow: String, quality: String) -> int:
	return int(round(float(SNOW_COUNTS.get(snow, 130)) * float(quality_preset(quality)["snow_factor"])))


## Name der Voreinstellung, zu der die Einzeloptionen passen – sonst "custom".
static func preset_matches(graphics: Dictionary) -> String:
	for quality in QUALITY_LEVELS:
		var preset: Dictionary = QUALITY_PRESETS[quality]
		if str(graphics.get("aa", "")) == str(preset["aa"]) \
				and is_equal_approx(float(graphics.get("scaling", 0.0)), float(preset["scaling"])) \
				and str(graphics.get("shadows", "")) == str(preset["shadows"]) \
				and to_bool(graphics.get("ssao", false)) == bool(preset["ssao"]) \
				and to_bool(graphics.get("glow", true)) == bool(preset["glow"]):
			return quality
	return QUALITY_CUSTOM


## Wirksame Grafikwerte: bei einer Voreinstellung deren Werte, bei "custom" die Einzeloptionen.
static func effective_graphics(graphics: Dictionary) -> Dictionary:
	var result := {
		"aa": str(graphics.get("aa", "fxaa")),
		"scaling": float(graphics.get("scaling", 1.0)),
		"shadows": str(graphics.get("shadows", "high")),
		"ssao": to_bool(graphics.get("ssao", false)),
		"glow": to_bool(graphics.get("glow", true)),
	}
	var quality := str(graphics.get("quality", "high"))
	if QUALITY_PRESETS.has(quality):
		var preset: Dictionary = QUALITY_PRESETS[quality]
		result["aa"] = str(preset["aa"])
		result["scaling"] = float(preset["scaling"])
		result["shadows"] = str(preset["shadows"])
		result["ssao"] = bool(preset["ssao"])
		result["glow"] = bool(preset["glow"])
	return result


static func resolution_size(resolution: String) -> Vector2i:
	var parts := resolution.split("x")
	if parts.size() != 2:
		return Vector2i(1360, 860)
	return Vector2i(maxi(320, int(parts[0])), maxi(240, int(parts[1])))


func _apply_window() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var size := resolution_size(str(data["graphics"]["resolution"]))
	var mode := str(data["graphics"]["display_mode"])
	if mode == "full":
		# Randlos-Flag zuerst löschen: sonst bleibt der Wechsel von randlos zu Vollbild
		# auf Windows in einem randlosen Fenster ohne echten Vollbildmodus hängen (QA 4.4).
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
		return
	if mode == "borderless":
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		var screen := DisplayServer.window_get_current_screen()
		var usable := DisplayServer.screen_get_usable_rect(screen)
		DisplayServer.window_set_position(usable.position)
		DisplayServer.window_set_size(usable.size)
		return
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(size)
	var screen := DisplayServer.window_get_current_screen()
	var usable := DisplayServer.screen_get_usable_rect(screen)
	if usable.size.x > 0 and usable.size.y > 0:
		var position := usable.position + Vector2i((usable.size - size) / 2)
		DisplayServer.window_set_position(Vector2i(maxi(usable.position.x, position.x), maxi(usable.position.y, position.y)))


# --- Sound --------------------------------------------------------------------

static func ensure_audio_buses() -> void:
	for bus_name in [AUDIO_BUS_MUSIC, AUDIO_BUS_SFX]:
		if AudioServer.get_bus_index(bus_name) == -1:
			var index := AudioServer.bus_count
			AudioServer.add_bus(index)
			AudioServer.set_bus_name(index, bus_name)
			AudioServer.set_bus_send(index, "Master")


## Wendet die Lautstärkewerte an (auch für die Live-Vorschau im Einstellungsdialog).
func apply_sound_preview(sound: Dictionary) -> void:
	ensure_audio_buses()
	var mute := to_bool(sound.get("mute", false))
	_set_bus("Master", float(sound.get("master", 80)), mute)
	_set_bus(AUDIO_BUS_MUSIC, float(sound.get("music", 45)), false)
	_set_bus(AUDIO_BUS_SFX, float(sound.get("effects", 80)), false)


func _set_bus(bus_name: String, percent: float, muted: bool) -> void:
	var index := AudioServer.get_bus_index(bus_name)
	if index == -1:
		return
	var linear := clampf(percent / 100.0, 0.0, 1.0)
	AudioServer.set_bus_volume_db(index, -80.0 if linear <= 0.0 else linear_to_db(linear))
	AudioServer.set_bus_mute(index, muted)


func is_muted() -> bool:
	return to_bool(data["sound"]["mute"])


func get_bus_volume_percent(bus_name: String) -> float:
	var index := AudioServer.get_bus_index(bus_name)
	if index == -1 or AudioServer.is_bus_mute(index):
		return 0.0
	var linear := db_to_linear(AudioServer.get_bus_volume_db(index))
	return round(linear * 100.0)


# --- Tastenbelegung -----------------------------------------------------------

static func action_name(id: String) -> String:
	return "eb_" + id


static func apply_keys(keys: Dictionary) -> void:
	for action in ACTIONS:
		var id: String = action["id"]
		var name := action_name(id)
		if not InputMap.has_action(name):
			InputMap.add_action(name)
		InputMap.action_erase_events(name)
		var code := int(keys.get(id, action["key"]))
		if code > 0:
			var event := InputEventKey.new()
			event.keycode = code as Key
			InputMap.action_add_event(name, event)


## Entfernt die Spiel-Aktionen wieder aus der InputMap (für Tests).
static func release_actions() -> void:
	for action in ACTIONS:
		var name := action_name(action["id"])
		if InputMap.has_action(name):
			InputMap.action_erase_events(name)
			InputMap.erase_action(name)


static func key_label(keycode: int) -> String:
	if keycode <= 0:
		return "—"
	match keycode:
		KEY_SPACE:
			return "Leertaste"
		KEY_ESCAPE:
			return "Esc"
		KEY_EQUAL:
			return "+"
		KEY_MINUS:
			return "-"
		KEY_KP_ADD:
			return "Num +"
		KEY_KP_SUBTRACT:
			return "Num -"
		KEY_ENTER, KEY_KP_ENTER:
			return "Enter"
		KEY_HOME:
			return "Pos1"
		KEY_END:
			return "Ende"
		KEY_PAGEUP:
			return "Bild ↑"
		KEY_PAGEDOWN:
			return "Bild ↓"
		KEY_INSERT:
			return "Einfg"
		KEY_DELETE:
			return "Entf"
		KEY_BACKSPACE:
			return "Rücktaste"
		KEY_TAB:
			return "Tab"
		KEY_SHIFT:
			return "Shift"
		KEY_CTRL:
			return "Strg"
		KEY_ALT:
			return "Alt"
		KEY_LEFT:
			return "←"
		KEY_RIGHT:
			return "→"
		KEY_UP:
			return "↑"
		KEY_DOWN:
			return "↓"
	var label := OS.get_keycode_string(keycode as Key)
	return label if not label.is_empty() else "—"


static func is_bindable_keycode(keycode: int) -> bool:
	if keycode <= 0 or keycode == KEY_ESCAPE:
		return false
	const BLOCKED: Array[int] = [KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META, KEY_CAPSLOCK, KEY_NUMLOCK, KEY_SCROLLLOCK, KEY_TAB, KEY_UNKNOWN]
	return not (keycode in BLOCKED)


## Sucht eine andere Aktion mit derselben Taste. Leer, wenn die Taste frei ist.
static func find_key_conflict(keys: Dictionary, action_id: String, keycode: int) -> Dictionary:
	for action in ACTIONS:
		var id: String = action["id"]
		if id == action_id:
			continue
		if int(keys.get(id, action["key"])) == keycode:
			return {"id": id, "label": str(action["label"])}
	return {}


static func key_for(keys: Dictionary, action_id: String) -> int:
	return int(keys.get(action_id, 0))


static func get_action_def(action_id: String) -> Dictionary:
	for action in ACTIONS:
		if action["id"] == action_id:
			return action
	return {}
