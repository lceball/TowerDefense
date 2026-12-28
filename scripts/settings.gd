class_name GameSettings
extends RefCounted
## Einstellungen des Spiels (Grafik, Sound, Tasten, Kamera, Gameplay, Barrierefreiheit).
## Speichert in user://settings.cfg (per Umgebungsvariable EB_SETTINGS_PATH überschreibbar,
## z. B. für Tests) und wendet die Werte auf Fenster, Bildrate, Audio-Busse und InputMap an.
##
## Grafikprofil: Jede Voreinstellung (Sehr niedrig … Ultra) setzt mehrere echte
## Grafikeinstellungen gleichzeitig (PRESET_KEYS). Weicht eine Einzeloption ab, steht das
## Profil auf „Benutzerdefiniert“ (custom); die Einzeloptionen bleiben dann wirksam.
## Anzeige-Einstellungen (Auflösung, Fenstermodus, VSync, FPS-Limit) sind nicht Teil der
## Profile – sie werden vom Anzeige-Bestätigungsdialog (Game) abgesichert.

signal changed

const DEFAULT_RESOLUTION := "1360x860"
## Übliche Bildschirmauflösungen; die tatsächlich angebotene Liste leitet sich zusätzlich
## aus der physischen Bildschirmgröße ab (siehe available_resolutions()).
const RESOLUTIONS: Array[String] = ["1280x720", "1366x768", "1600x900", "1920x1080", "2560x1440", "3840x2160"]
const DISPLAY_MODES: Array[String] = ["window", "borderless", "full"]

## Grafikprofile in Menü-Reihenfolge (ohne "custom").
const QUALITY_LEVELS: Array[String] = ["very_low", "low", "medium", "high", "ultra"]
const QUALITY_CUSTOM := "custom"
const QUALITY_ORDER: Array[String] = ["very_low", "low", "medium", "high", "ultra", "custom"]

const AA_LEVELS: Array[String] = ["off", "fxaa", "msaa2", "msaa4", "msaa8", "taa"]
const SCALING_LEVELS: Array[float] = [0.5, 0.59, 0.67, 0.77, 0.85, 1.0, 1.25, 1.5]
const SCALING_MODES: Array[String] = ["bilinear", "fsr1", "fsr2"]
const SHADOW_LEVELS: Array[String] = ["off", "low", "medium", "high", "ultra"]
const SSAO_LEVELS: Array[String] = ["off", "low", "medium", "high", "ultra"]
const FOG_LEVELS: Array[String] = ["off", "low", "medium", "high"]
const TEXTURE_FILTER_LEVELS: Array[String] = ["bilinear", "trilinear", "aniso"]
const ANISO_LEVELS: Array[String] = ["2x", "4x", "8x", "16x"]
const PARTICLE_LEVELS: Array[String] = ["low", "medium", "high", "ultra"]
const ENV_DETAIL_LEVELS: Array[String] = ["low", "medium", "high", "ultra"]
const DECOR_LEVELS: Array[String] = ["low", "medium", "high", "ultra"]
const TONEMAP_LEVELS: Array[String] = ["aces", "agx", "filmic"]
const HEIGHT_FOG_LEVELS: Array[String] = ["off", "low", "medium", "high"]
const SSR_LEVELS: Array[String] = ["off", "low", "medium", "high"]
const FPS_LIMITS: Array[int] = [0, 30, 60, 90, 120, 144, 165, 240]
const SNOW_LEVELS: Array[String] = ["off", "low", "normal", "high"]
const SNOW_COUNTS := {"off": 0, "low": 55, "normal": 130, "high": 220}

## Schlüssel, die zu einem Grafikprofil gehören (alles außer Anzeige, Aniso und a11y).
const PRESET_KEYS: Array[String] = [
	"aa", "scaling", "scaling_mode", "shadows", "ssao", "glow", "fog",
	"texture_filter", "particles", "snow", "env_detail", "decor",
	"debanding", "tonemap", "height_fog", "ssr",
]

## Grafikprofile. "high" ist das Standardbild: FXAA, volle 3D-Auflösung, Schatten Hoch/
## 4 Stufen, SSAO aus, Glow an, Schnee normal, volle Partikel, Banding-Glättung an sowie
## leichter Bodendunst und leichte Spiegelungen (SSR) für mehr Tiefe.
const QUALITY_PRESETS := {
	"very_low": {
		"aa": "off", "scaling": 0.5, "scaling_mode": "bilinear", "shadows": "off", "ssao": "off",
		"glow": false, "fog": "low", "texture_filter": "bilinear", "particles": "low",
		"snow": "low", "env_detail": "low", "decor": "low",
		"debanding": false, "tonemap": "aces", "height_fog": "off", "ssr": "off",
	},
	"low": {
		"aa": "off", "scaling": 0.67, "scaling_mode": "bilinear", "shadows": "low", "ssao": "off",
		"glow": true, "fog": "medium", "texture_filter": "trilinear", "particles": "low",
		"snow": "low", "env_detail": "low", "decor": "low",
		"debanding": false, "tonemap": "aces", "height_fog": "off", "ssr": "off",
	},
	"medium": {
		"aa": "fxaa", "scaling": 0.85, "scaling_mode": "bilinear", "shadows": "medium", "ssao": "low",
		"glow": true, "fog": "high", "texture_filter": "trilinear", "particles": "medium",
		"snow": "normal", "env_detail": "medium", "decor": "medium",
		"debanding": true, "tonemap": "aces", "height_fog": "off", "ssr": "off",
	},
	"high": {
		"aa": "fxaa", "scaling": 1.0, "scaling_mode": "bilinear", "shadows": "high", "ssao": "off",
		"glow": true, "fog": "high", "texture_filter": "trilinear", "particles": "high",
		"snow": "normal", "env_detail": "high", "decor": "high",
		"debanding": true, "tonemap": "aces", "height_fog": "low", "ssr": "low",
	},
	"ultra": {
		"aa": "msaa4", "scaling": 1.25, "scaling_mode": "bilinear", "shadows": "ultra", "ssao": "high",
		"glow": true, "fog": "high", "texture_filter": "aniso", "particles": "ultra",
		"snow": "high", "env_detail": "ultra", "decor": "ultra",
		"debanding": true, "tonemap": "aces", "height_fog": "high", "ssr": "high",
	},
}

## Faktoren für abhängige Effekte (nur Optik, nie Spielmechanik).
const ENV_DETAIL_SNOW_FACTOR := {"low": 0.55, "medium": 0.8, "high": 1.0, "ultra": 1.0}
const PARTICLE_FX_FACTOR := {"low": 0.4, "medium": 0.7, "high": 1.0, "ultra": 1.25}
const GAMEPLAY_SPEEDS: Array[int] = [1, 2, 3, 4]
## Vorbereitungszeit zwischen den Wellen in Sekunden (Autostart-Countdown).
const PREP_TIME_OPTIONS: Array[int] = [5, 10, 15, 20]
const PREP_TIME_DEFAULT := 10

## Die Aktionen mit ihren Standardtasten. Kein Eintrag für Turm-Upgrades: Einheiten
## entwickeln sich seit dem Skill-Tree-Overhaul nur noch über ihren Skill Tree.
const ACTIONS: Array[Dictionary] = [
	{"id": "clone_trooper", "label": "Klon-Soldat bauen", "desc": "Turmtyp Klon-Soldat auswählen", "key": KEY_1},
	{"id": "clone_heavy", "label": "Klon-Schwerer bauen", "desc": "Turmtyp Klon-Schwerer auswählen", "key": KEY_2},
	{"id": "ahsoka", "label": "Ahsoka bauen", "desc": "Turmtyp Ahsoka Tano auswählen", "key": KEY_3},
	{"id": "anakin", "label": "Anakin bauen", "desc": "Turmtyp Anakin Skywalker auswählen", "key": KEY_4},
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

const AUDIO_BUS_MASTER := "Master"
const AUDIO_BUS_MUSIC := "Music"
const AUDIO_BUS_AMBIENCE := "Ambience"
const AUDIO_BUS_WEAPONS := "Weapons"
const AUDIO_BUS_EXPLOSIONS := "Explosions"
const AUDIO_BUS_UNITS := "Units"
const AUDIO_BUS_ENEMIES := "Enemies"
const AUDIO_BUS_UI := "UI"
const AUDIO_BUS_EVENTS := "Events"
## Alle Audio-Busse unterhalb von Master (Reihenfolge = Anlage).
const AUDIO_BUSES: Array[String] = ["Music", "Ambience", "Weapons", "Explosions", "Units", "Enemies", "UI", "Events"]
## Regler-Schlüssel im Abschnitt sound (0–100 %).
const SOUND_LEVEL_KEYS: Array[String] = ["master", "music", "ambience", "weapons", "explosions", "units", "enemies", "ui"]
## Schalter im Abschnitt sound.
const SOUND_MUTE_KEYS: Array[String] = ["mute", "mute_music", "mute_ambience"]
## Regler-Schlüssel → Audio-Bus.
const SOUND_BUS_FOR_KEY := {
	"master": "Master", "music": "Music", "ambience": "Ambience", "weapons": "Weapons",
	"explosions": "Explosions", "units": "Units", "enemies": "Enemies", "ui": "UI",
}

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
			"resolution": DEFAULT_RESOLUTION, "display_mode": "window", "vsync": true, "fps_limit": 0,
			"quality": "high", "aa": "fxaa", "scaling": 1.0, "scaling_mode": "bilinear",
			"shadows": "high", "ssao": "off", "glow": true, "fog": "high",
			"texture_filter": "trilinear", "aniso": "8x", "particles": "high",
			"snow": "normal", "env_detail": "high", "decor": "high",
			"debanding": true, "tonemap": "aces", "height_fog": "low", "ssr": "low",
		},
		"sound": {
			"master": 80, "music": 45, "ambience": 70, "weapons": 80, "explosions": 85,
			"units": 80, "enemies": 75, "ui": 70, "mute": false, "mute_music": false, "mute_ambience": false,
		},
		"keys": keys,
		"camera": {"sensitivity": 100, "inertia": true, "rotate_speed": 100, "zoom_speed": 100, "invert_x": false, "invert_y": false, "invert_zoom": false},
		"gameplay": {
			"default_speed": 1, "prep_time": PREP_TIME_DEFAULT, "auto_start_new": false, "pause_on_blur": true, "show_all_hp": false,
			"show_damage_numbers": true, "screen_shake": true, "show_tooltips": true,
			"show_hints": true, "confirm_dialogs": true, "show_fps": false, "situation_expanded": false,
		},
		"a11y": {"ui_scale": 100, "reduce_motion": false, "high_contrast": false},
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


static func _round_step(value: float, step: float, low: int, high: int) -> int:
	return clampi(int(round(value / step)) * int(step), low, high)


## Prüft beliebige geladene Werte und ersetzt Ungültiges durch die Standardwerte.
static func sanitize(raw: Dictionary) -> Dictionary:
	var out := defaults()
	if raw.get("graphics") is Dictionary:
		var g: Dictionary = raw["graphics"]
		var gd: Dictionary = out["graphics"]
		if g.has("resolution") and _is_valid_resolution(str(g["resolution"])):
			gd["resolution"] = str(g["resolution"])
		if str(g.get("display_mode", "")) in DISPLAY_MODES:
			gd["display_mode"] = str(g["display_mode"])
		if g.has("vsync"):
			gd["vsync"] = to_bool(g["vsync"], gd["vsync"])
		var fps := int(g.get("fps_limit", -1))
		if fps in FPS_LIMITS:
			gd["fps_limit"] = fps
		var quality := str(g.get("quality", ""))
		if quality in QUALITY_LEVELS or quality == QUALITY_CUSTOM:
			gd["quality"] = quality
		if g.has("scaling"):
			gd["scaling"] = snap_scaling(float(g["scaling"]))
		for key in ["aa", "scaling_mode", "shadows", "fog", "texture_filter", "particles", "snow", "env_detail", "decor", "tonemap", "height_fog", "ssr"]:
			if g.has(key) and _is_valid_option(key, str(g[key])):
				gd[key] = str(g[key])
		if g.has("debanding"):
			gd["debanding"] = to_bool(g["debanding"], gd["debanding"])
		if g.has("ssao"):
			var raw_ssao: Variant = g["ssao"]
			if raw_ssao is bool or raw_ssao is int or raw_ssao is float:
				gd["ssao"] = "high" if to_bool(raw_ssao, false) else "off"
			elif str(raw_ssao).strip_edges().to_lower() in ["true", "1", "yes", "ja", "on"]:
				gd["ssao"] = "high"
			elif str(raw_ssao).strip_edges().to_lower() in ["false", "0", "no", "nein", "off"]:
				gd["ssao"] = "off"
			elif str(raw_ssao) in SSAO_LEVELS:
				gd["ssao"] = str(raw_ssao)
		if g.has("glow"):
			gd["glow"] = to_bool(g["glow"], gd["glow"])
		if g.has("aniso"):
			var raw_aniso := str(g["aniso"]).to_lower()
			if raw_aniso in ["2", "4", "8", "16"]:
				raw_aniso += "x"
			if raw_aniso in ANISO_LEVELS:
				gd["aniso"] = raw_aniso
		# Ein Profil bestimmt alle Profilwerte; bei "custom" gelten die Einzeloptionen.
		if gd["quality"] in QUALITY_LEVELS:
			apply_quality_preset(gd, str(gd["quality"]))
	if raw.get("sound") is Dictionary:
		var snd: Dictionary = (raw["sound"] as Dictionary).duplicate()
		# Altformat: ein gemeinsamer "effects"-Regler gilt für Waffen, Explosionen, Einheiten und Gegner.
		if snd.has("effects") and not snd.has("weapons"):
			for legacy_key in ["weapons", "explosions", "units", "enemies"]:
				snd[legacy_key] = snd["effects"]
		for key in SOUND_LEVEL_KEYS:
			if snd.has(key):
				out["sound"][key] = clampi(int(round(float(snd[key]))), 0, 100)
		for key in SOUND_MUTE_KEYS:
			if snd.has(key):
				out["sound"][key] = to_bool(snd[key], out["sound"][key])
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
	# Kamera: neuer Abschnitt "camera"; alte Spielstände hatten die Werte unter "gameplay".
	var cam_raw: Dictionary = {}
	if raw.get("gameplay") is Dictionary:
		cam_raw = raw["gameplay"]
	if raw.get("camera") is Dictionary:
		cam_raw = raw["camera"]
	var cam: Dictionary = out["camera"]
	if cam_raw.has("camera_sensitivity") and not cam_raw.has("sensitivity"):
		cam_raw["sensitivity"] = cam_raw["camera_sensitivity"]
	if cam_raw.has("camera_inertia") and not cam_raw.has("inertia"):
		cam_raw["inertia"] = cam_raw["camera_inertia"]
	if cam_raw.has("sensitivity"):
		cam["sensitivity"] = _round_step(float(cam_raw["sensitivity"]), 5.0, 40, 180)
	if cam_raw.has("rotate_speed"):
		cam["rotate_speed"] = _round_step(float(cam_raw["rotate_speed"]), 5.0, 50, 200)
	if cam_raw.has("zoom_speed"):
		cam["zoom_speed"] = _round_step(float(cam_raw["zoom_speed"]), 5.0, 50, 200)
	for key in ["inertia", "invert_x", "invert_y", "invert_zoom"]:
		if cam_raw.has(key):
			cam[key] = to_bool(cam_raw[key], cam[key])
	if raw.get("gameplay") is Dictionary:
		var gp: Dictionary = raw["gameplay"]
		if gp.has("default_speed"):
			var spd := int(round(float(gp["default_speed"])))
			if spd in GAMEPLAY_SPEEDS:
				out["gameplay"]["default_speed"] = spd
		if gp.has("prep_time"):
			var prep := int(round(float(gp["prep_time"])))
			if prep in PREP_TIME_OPTIONS:
				out["gameplay"]["prep_time"] = prep
		for key in ["auto_start_new", "pause_on_blur", "show_all_hp", "show_damage_numbers", "screen_shake", "show_tooltips", "show_hints", "confirm_dialogs", "show_fps", "situation_expanded"]:
			if gp.has(key):
				out["gameplay"][key] = to_bool(gp[key], out["gameplay"][key])
	if raw.get("a11y") is Dictionary:
		var a11y: Dictionary = raw["a11y"]
		if a11y.has("ui_scale"):
			out["a11y"]["ui_scale"] = _round_step(float(a11y["ui_scale"]), 5.0, 80, 140)
		for key in ["reduce_motion", "high_contrast"]:
			if a11y.has(key):
				out["a11y"][key] = to_bool(a11y[key], out["a11y"][key])
	return out


static func _is_valid_option(key: String, value: String) -> bool:
	match key:
		"aa":
			return value in AA_LEVELS
		"scaling_mode":
			return value in SCALING_MODES
		"shadows":
			return value in SHADOW_LEVELS
		"fog":
			return value in FOG_LEVELS
		"texture_filter":
			return value in TEXTURE_FILTER_LEVELS
		"particles":
			return value in PARTICLE_LEVELS
		"snow":
			return value in SNOW_LEVELS
		"env_detail":
			return value in ENV_DETAIL_LEVELS
		"decor":
			return value in DECOR_LEVELS
		"tonemap":
			return value in TONEMAP_LEVELS
		"height_fog":
			return value in HEIGHT_FOG_LEVELS
		"ssr":
			return value in SSR_LEVELS
	return false


static func _is_valid_resolution(text: String) -> bool:
	var parts := text.split("x")
	if parts.size() != 2:
		return false
	if not parts[0].is_valid_int() or not parts[1].is_valid_int():
		return false
	var w := int(parts[0])
	var h := int(parts[1])
	return w >= 640 and w <= 7680 and h >= 360 and h <= 4320 and text == "%dx%d" % [w, h]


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
		"camera": config.get_value("camera", "values", {}),
		"gameplay": config.get_value("gameplay", "values", {}),
		"a11y": config.get_value("a11y", "values", {}),
	}
	data = sanitize(raw)


func save_to_disk() -> bool:
	var config := ConfigFile.new()
	config.set_value("graphics", "values", data["graphics"])
	config.set_value("sound", "values", data["sound"])
	config.set_value("keys", "keys", data["keys"])
	config.set_value("camera", "values", data["camera"])
	config.set_value("gameplay", "values", data["gameplay"])
	config.set_value("a11y", "values", data["a11y"])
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
	apply_aniso_project_setting(data["graphics"]["aniso"])
	changed.emit()


func _apply_vsync() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var enabled := to_bool(data["graphics"].get("vsync", true))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if enabled else DisplayServer.VSYNC_DISABLED)


## Anisotropie-Stärke ist eine globale Godot-Projekteinstellung, die Materialien beim
## Anlegen lesen. Sie wird beim Start (Game._enter_tree, vor dem Erzeugen der Materialien)
## gesetzt; eine Änderung wirkt daher erst nach einem Neustart.
static func apply_aniso_project_setting(aniso: String) -> void:
	ProjectSettings.set_setting("rendering/textures/default_filters/anisotropic_filtering_level", aniso_index(aniso))


static func aniso_index(aniso: String) -> int:
	match aniso:
		"2x":
			return 0
		"4x":
			return 1
		"16x":
			return 3
	return 2


# --- Grafik -------------------------------------------------------------------

static func quality_preset(quality: String) -> Dictionary:
	if QUALITY_PRESETS.has(quality):
		return QUALITY_PRESETS[quality]
	return QUALITY_PRESETS["high"]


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


## Kopiert alle Profilwerte einer Voreinstellung in einen Grafik-Abschnitt.
static func apply_quality_preset(graphics: Dictionary, quality: String) -> void:
	if not QUALITY_PRESETS.has(quality):
		return
	var preset: Dictionary = QUALITY_PRESETS[quality]
	graphics["quality"] = quality
	for key in PRESET_KEYS:
		graphics[key] = preset[key]


static func snow_flake_count(snow: String, env_detail: String = "high") -> int:
	var factor := float(ENV_DETAIL_SNOW_FACTOR.get(env_detail, 1.0))
	return int(round(float(SNOW_COUNTS.get(snow, 130)) * factor))


static func particle_factor(particles: String) -> float:
	return float(PARTICLE_FX_FACTOR.get(particles, 1.0))


## Name der Voreinstellung, zu der alle Profilwerte passen – sonst "custom".
static func preset_matches(graphics: Dictionary) -> String:
	for quality in QUALITY_LEVELS:
		var preset: Dictionary = QUALITY_PRESETS[quality]
		var matches := true
		for key in PRESET_KEYS:
			var have: Variant = graphics.get(key)
			var want: Variant = preset[key]
			if want is float:
				if not is_equal_approx(float(have), float(want)):
					matches = false
					break
			elif have != want:
				matches = false
				break
		if matches:
			return quality
	return QUALITY_CUSTOM


## Wirksame Grafikwerte: bei einem Profil dessen Werte, bei "custom" die Einzeloptionen.
static func effective_graphics(graphics: Dictionary) -> Dictionary:
	var fallback: Dictionary = defaults()["graphics"]
	var result := {}
	for key in PRESET_KEYS:
		result[key] = graphics.get(key, fallback[key])
	var quality := str(graphics.get("quality", "high"))
	if QUALITY_PRESETS.has(quality):
		var preset: Dictionary = QUALITY_PRESETS[quality]
		for key in PRESET_KEYS:
			result[key] = preset[key]
	result["aniso"] = str(graphics.get("aniso", fallback["aniso"]))
	result["quality"] = quality
	return result


static func resolution_size(resolution: String) -> Vector2i:
	var parts := resolution.split("x")
	if parts.size() != 2:
		return Vector2i(1360, 860)
	return Vector2i(maxi(320, int(parts[0])), maxi(240, int(parts[1])))


## Physische Bildschirmgröße in Pixeln (Godot meldet bei Windows-Skalierung oft die
## logische Größe; screen_get_scale rechnet auf echte Pixel hoch).
static func physical_screen_size() -> Vector2i:
	if DisplayServer.get_name() == "headless":
		return Vector2i.ZERO
	var logical := DisplayServer.screen_get_size()
	var factor := maxf(DisplayServer.screen_get_scale(), 1.0)
	return Vector2i(int(round(float(logical.x) * factor)), int(round(float(logical.y) * factor)))


## Tatsächlich angebotene Auflösungen: übliche Modi bis zur Bildschirmgröße, dazu die
## physische Bildschirmauflösung und die Standard-Fenstergröße. Godot 4.8 bietet keine
## Abfrage der Bildschirmmodi (DisplayServer), daher diese sichere Ableitung.
static func available_resolutions() -> Array[String]:
	var physical := physical_screen_size()
	var result: Array[String] = []
	for res in RESOLUTIONS:
		var size := resolution_size(res)
		if physical.x <= 0 or (size.x <= physical.x and size.y <= physical.y):
			result.append(res)
	if physical.x > 0:
		var native := "%dx%d" % [physical.x, physical.y]
		if not result.has(native):
			result.append(native)
	if not result.has(DEFAULT_RESOLUTION):
		result.append(DEFAULT_RESOLUTION)
	result.sort_custom(func(a: String, b: String) -> bool:
		var sa := resolution_size(a)
		var sb := resolution_size(b)
		if sa.x != sb.x:
			return sa.x < sb.x
		return sa.y < sb.y)
	return result


## Rechnet einen logischen Bildschirm-Rect (screen_get_usable_rect) in physische Pixel um.
## Godot meldet Bildschirmmaße unter Windows bei Skalierung (z. B. 133 %) logisch, während
## Fenstergröße und -position in physischen Pixeln gesetzt werden.
static func _physical_rect(rect: Rect2i, factor: float) -> Rect2i:
	if factor <= 1.0:
		return rect
	return Rect2i(
		Vector2i(int(round(float(rect.position.x) * factor)), int(round(float(rect.position.y) * factor))),
		Vector2i(int(round(float(rect.size.x) * factor)), int(round(float(rect.size.y) * factor))))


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
	var factor := maxf(DisplayServer.screen_get_scale(), 1.0)
	var screen := DisplayServer.window_get_current_screen()
	var usable := _physical_rect(DisplayServer.screen_get_usable_rect(screen), factor)
	if mode == "borderless":
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		if usable.size.x > 0 and usable.size.y > 0:
			DisplayServer.window_set_position(usable.position)
			DisplayServer.window_set_size(usable.size)
		return
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(size)
	if usable.size.x > 0 and usable.size.y > 0:
		var position := usable.position + Vector2i((usable.size - size) / 2)
		DisplayServer.window_set_position(Vector2i(maxi(usable.position.x, position.x), maxi(usable.position.y, position.y)))


# --- Sound --------------------------------------------------------------------

static func ensure_audio_buses() -> void:
	for bus_name in AUDIO_BUSES:
		if AudioServer.get_bus_index(bus_name) == -1:
			var index := AudioServer.bus_count
			AudioServer.add_bus(index)
			AudioServer.set_bus_name(index, bus_name)
			AudioServer.set_bus_send(index, "Master")
	_ensure_bus_effects()


## Begrenzer auf Master (Schutz vor Übersteuerung bei Massenschlachten) und ein
## Verstärker-Effekt auf Music/Ambience, den das Ducking absenkt.
static func _ensure_bus_effects() -> void:
	var master := AudioServer.get_bus_index("Master")
	if master >= 0 and not _bus_has_effect(master, "Limiter"):
		var limiter: AudioEffect = null
		if ClassDB.class_exists("AudioEffectHardLimiter"):
			limiter = ClassDB.instantiate("AudioEffectHardLimiter") as AudioEffect
			if limiter != null:
				limiter.set("ceiling_db", -0.4)
				limiter.set("pre_gain_db", 0.0)
		elif ClassDB.class_exists("AudioEffectLimiter"):
			limiter = ClassDB.instantiate("AudioEffectLimiter") as AudioEffect
			if limiter != null:
				limiter.set("threshold_db", -1.5)
				limiter.set("ceiling_db", -0.4)
				limiter.set("soft_clip_db", 0.0)
				limiter.set("soft_clip_ratio", 2.0)
		if limiter != null:
			AudioServer.add_bus_effect(master, limiter)
	for bus_name in [AUDIO_BUS_MUSIC, AUDIO_BUS_AMBIENCE]:
		var idx := AudioServer.get_bus_index(bus_name)
		if idx >= 0 and not _bus_has_effect(idx, "Amplify"):
			var amp := AudioEffectAmplify.new()
			amp.volume_db = 0.0
			AudioServer.add_bus_effect(idx, amp)


static func _bus_has_effect(bus_index: int, kind: String) -> bool:
	for i in AudioServer.get_bus_effect_count(bus_index):
		var fx := AudioServer.get_bus_effect(bus_index, i)
		if fx != null and fx.get_class().find(kind) >= 0:
			return true
	return false


func _apply_sound_preview(sound: Dictionary) -> void:
	ensure_audio_buses()
	_set_bus("Master", float(sound.get("master", 80)), to_bool(sound.get("mute", false)))
	_set_bus(AUDIO_BUS_MUSIC, float(sound.get("music", 45)), to_bool(sound.get("mute_music", false)))
	_set_bus(AUDIO_BUS_AMBIENCE, float(sound.get("ambience", 70)), to_bool(sound.get("mute_ambience", false)))
	_set_bus(AUDIO_BUS_WEAPONS, float(sound.get("weapons", 80)), false)
	_set_bus(AUDIO_BUS_EXPLOSIONS, float(sound.get("explosions", 85)), false)
	_set_bus(AUDIO_BUS_UNITS, float(sound.get("units", 80)), false)
	_set_bus(AUDIO_BUS_ENEMIES, float(sound.get("enemies", 75)), false)
	_set_bus(AUDIO_BUS_UI, float(sound.get("ui", 70)), false)
	_set_bus(AUDIO_BUS_EVENTS, 100.0, false)


## Wendet die Lautstärkewerte an (auch für die Live-Vorschau im Einstellungsdialog).
func apply_sound_preview(sound: Dictionary) -> void:
	if sound.has("effects") and not sound.has("weapons"):
		var migrated: Dictionary = sound.duplicate()
		for legacy_key in ["weapons", "explosions", "units", "enemies"]:
			migrated[legacy_key] = sound["effects"]
		_apply_sound_preview(migrated)
		return
	_apply_sound_preview(sound)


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
