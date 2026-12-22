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
const FPS_LIMITS: Array[int] = [0, 30, 60, 120]
const SNOW_LEVELS: Array[String] = ["off", "low", "normal", "high"]

const QUALITY_PRESETS := {
	"high": {"msaa": Viewport.MSAA_4X, "shadows": true, "snow_factor": 1.0},
	"medium": {"msaa": Viewport.MSAA_2X, "shadows": true, "snow_factor": 0.8},
	"low": {"msaa": Viewport.MSAA_DISABLED, "shadows": false, "snow_factor": 0.55},
}
const SNOW_COUNTS := {"off": 0, "low": 55, "normal": 130, "high": 220}

## Die 15 Original-Aktionen mit ihren Standardtasten (alte main.js: DEFAULT_KEYS).
const ACTIONS: Array[Dictionary] = [
	{"id": "blaster", "label": "Blaster bauen", "desc": "Turmtyp Blaster auswählen", "key": KEY_1},
	{"id": "ion", "label": "Ionenkanone bauen", "desc": "Turmtyp Ionenkanone auswählen", "key": KEY_2},
	{"id": "artillery", "label": "Artillerie bauen", "desc": "Turmtyp Artillerie auswählen", "key": KEY_3},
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
		"graphics": {"resolution": "1360x860", "display_mode": "window", "quality": "high", "fps_limit": 0, "snow": "normal"},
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
		if str(g.get("resolution", "")) in RESOLUTIONS:
			out["graphics"]["resolution"] = str(g["resolution"])
		if str(g.get("display_mode", "")) in DISPLAY_MODES:
			out["graphics"]["display_mode"] = str(g["display_mode"])
		if str(g.get("quality", "")) in QUALITY_LEVELS:
			out["graphics"]["quality"] = str(g["quality"])
		var fps := int(g.get("fps_limit", -1))
		if fps in FPS_LIMITS:
			out["graphics"]["fps_limit"] = fps
		if str(g.get("snow", "")) in SNOW_LEVELS:
			out["graphics"]["snow"] = str(g["snow"])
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
	_apply_window()
	apply_sound_preview(data["sound"])
	apply_keys(data["keys"])
	changed.emit()


# --- Grafik -------------------------------------------------------------------

static func quality_preset(quality: String) -> Dictionary:
	return QUALITY_PRESETS.get(quality, QUALITY_PRESETS["high"])


static func snow_flake_count(snow: String, quality: String) -> int:
	return int(round(float(SNOW_COUNTS.get(snow, 130)) * float(quality_preset(quality)["snow_factor"])))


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
