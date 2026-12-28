class_name Headquarters
extends CanvasLayer
## Interaktives 3D-Hauptquartier (Hub zwischen Hauptmenue, Planetenauswahl und Missionen).
## Zeigt die prozedurale Hangar-Szene (HQHangar) in einem eigenen SubViewport und
## legt ein 2D-Overlay mit Stations-Hotspots, Top-Leiste und rechtem Informationspanel
## darueber. Die Kampagnen-, Freischaltungs- und Speicherdaten kommen ausschliesslich
## aus dem uebergebenen CampaignProgress bzw. dem Kontext des Game (SaveManager).
## Dieses Skript speichert nichts und startet keine Mission aus eigener Logik.

signal strategy_table_requested
signal mission_start_requested(level_id: String)
signal resume_checkpoint_requested
signal main_menu_requested
signal settings_requested
signal mission_selected(level_id: String)
signal ui_sound_requested(event: String)

const VIEWPORT_SIZE := Vector2i(1920, 1080)
const PANEL_WIDTH := 416.0
const TOP_MARGIN := 82.0
const BOTTOM_MARGIN := 50.0
const STATION_ORDER: Array[String] = ["strategy_table", "briefing", "units", "ship"]
const WRAP_WIDTH := 340.0

const MENU_OVERLAY_SHADER := preload("res://shaders/main_menu_overlay.gdshader")
const HOTSPOTS := {
	"strategy_table": {"eyebrow": "TAKTISCHER HOLOTISCH", "title": "STERNKARTE", "icon": "holo", "accent": Color(0.40, 0.84, 1.0)},
	"briefing": {"eyebrow": "EINSATZPLANUNG", "title": "MISSIONSBRIEFING", "icon": "brief", "accent": Color(0.40, 0.84, 1.0)},
	"units": {"eyebrow": "PERSONALTERMINAL", "title": "TRUPPENROSTER", "icon": "unit", "accent": Color(0.50, 0.89, 0.63)},
	"ship": {"eyebrow": "VENATOR · STATUSKONSOLE", "title": "RSS VENATOR", "icon": "ship", "accent": Color(0.96, 0.75, 0.29)},
}

const UNIT_ORDER: Array[String] = ["ahsoka", "anakin", "clone_trooper", "clone_heavy"]
const UNIT_INFO := {
	"ahsoka": {
		"name": "Ahsoka Tano",
		"faction": "Republik · Echo-Kommando (Jedi-Kommandeurin)",
		"role_short": "Nahkampf · Flanke",
		"role": "Mobile Nahkämpferin mit hoher Angriffsrate. Sie sichert Flanken, bricht dichte Gruppen auf und eignet sich für schnelle Gegenstöße.",
		"desc": "Togruta-Jedi mit doppelten Lichtschwertern. Ihr Kampfstil ist schnell, wendig und auf das Durchbrechen gepanzerter Formationen ausgelegt.",
	},
	"anakin": {
		"name": "Anakin Skywalker",
		"faction": "Republik · Echo-Kommando (Jedi-General)",
		"role_short": "Nahkampf · Brecher",
		"role": "Schwerer Nahkämpfer an vorderster Linie. Er bricht Widerstandsnester und stoppt starke Ziele mit Machttechniken.",
		"desc": "Jedi-General mit direkter Kampfkraft. Wo die Linie zu brechen droht, schafft er mit Machtstoß und Klingenhieben Raum für die Verteidigung.",
	},
	"clone_trooper": {
		"name": "Clone Trooper 501st",
		"faction": "Republik · 501. Legion (Echo-Kommando)",
		"role_short": "Infanterie · Schnell",
		"role": "Schnelle Verteidigungsinfanterie. Zuverlässig gegen Infanterie und leichte Ziele, günstig einzusetzen und flexibel positionierbar.",
		"desc": "Elitesoldat der 501. Legion mit Blastergewehr. Diszipliniert, beweglich und das Rückgrat jeder Hoth-Verteidigungslinie.",
	},
	"clone_heavy": {
		"name": "Clone Trooper 212th",
		"faction": "Republik · 212. Legion (Echo-Kommando)",
		"role_short": "Schwer · Ionen-EMP",
		"role": "Schwere Waffeninfanterie. Bremst Fahrzeuge, durchbricht Schilde und trägt die Verteidigung gegen schwere Ziele.",
		"desc": "Schwerer Soldat der 212. Legion mit Ionenblaster. Seine Spezialisierung auf Fahrzeuge und Schilde verschafft der Linie wertvolle Zeit.",
	},
}

const SHIP_DESCRIPTION := "Die RSS Venator ist das Flaggschiff der Einsatzgruppe Echo-Kommando. Der Sternenzerstörer der Venator-Klasse verbindet das offene Flugdeck für Jäger und Transporter mit einer voll ausgestatteten Kommandobrücke und dient als mobiler Stützpunkt über Hoth."
const SHIP_STATUS_TEXT := "Einsatzbereit · Kommandobrücke aktiv, Einsatzgruppe Hoth"
const SHIP_FACTS: Array = [
	["Schiffsklasse", "Venator-Klasse · Sternenzerstörer der Republik"],
	["Länge / Besatzung", "1.137 m / 7.400 Besatzungsmitglieder"],
	["Antrieb", "4× Fusions-Ionentriebwerke, 4 Hilfsdüsen"],
	["Bewaffnung", "8× Turbolaser-Batterien, 2× Schwerlaser-Türme"],
	["Jägerstaffeln", "192 Jäger · 40 Transporter im offenen Flugdeck"],
	["Schutzsystem", "Deflektorschild und verstärkte Rumpfpanzerung"],
	["Brücke", "Kommandobrücke mit Panoramafenster und Strategietisch"],
	["Einsatzrolle", "Flaggschiff der Einsatzgruppe Echo-Kommando"],
	["Fraktion", "Galaktische Republik · Echo-Kommando"],
	["Kennung", "RSS-VEN 01 · Republikanisches Rot"],
]

var _progress: CampaignProgress = null
var _context: Dictionary = {}
var _open: bool = false
var _galaxy_visible: bool = false
var _input_enabled: bool = true
var _reduce_motion: bool = false
var _glow_enabled: bool = true
var _effects_enabled: bool = true
var _world_built: bool = false

# Welt
var _viewport: SubViewport
var _hangar: HQHangar

# 2D-Aufbau
var _root: Control
var _ui: Control
var _view_rect: TextureRect
var _fx_overlay: ColorRect
var _open_fade: ColorRect
var _top_bar: PanelContainer
var _hint_bar: PanelContainer
var _hotspots_layer: Control
var _back_button: Button
var _settings_button: Button
var _progress_value_label: Label
var _slot_value_label: Label
var _checkpoint_chip: VBoxContainer
var _checkpoint_value_label: Label
var _hint_label: Label
var _hotspot_buttons: Dictionary = {}
var _hovered_hotspot: String = ""

# Panel
var _panel: PanelContainer
var _panel_inner: MarginContainer
var _panel_eyebrow: Label
var _panel_title: Label
var _panel_close_button: Button
var _scroll: ScrollContainer
var _content: VBoxContainer
var _footer: HBoxContainer
var _open_panel: String = ""
var _panel_accent: Color = GalaxyUiKit.CYAN
var _panel_tween: Tween
var _root_tween: Tween

# Auswahl
var _selected_level_id: String = HothLevels.DEFAULT_LEVEL_ID
var _selected_unit_id: String = "ahsoka"
var _start_mission_button: Button
var _resume_checkpoint_button: Button
var _mission_buttons: Dictionary = {}
var _unit_buttons: Dictionary = {}


func _ready() -> void:
	layer = 31
	_build_ui()
	set_process(true)


func _build_ui() -> void:
	var view_size := get_viewport().get_visible_rect().size
	_root = Control.new()
	_root.name = "HQRuntimeRoot"
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.focus_mode = Control.FOCUS_NONE
	add_child(_root)
	_root.position = Vector2.ZERO
	_root.size = view_size
	if not get_viewport().size_changed.is_connected(_relayout):
		get_viewport().size_changed.connect(_relayout)

	_view_rect = TextureRect.new()
	_view_rect.name = "HangarView"
	_view_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_view_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_view_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_view_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_view_rect)

	# Dezente Vignette und Scanlinien über der 3D-Brücke, unter der Bedienoberfläche.
	_fx_overlay = ColorRect.new()
	_fx_overlay.name = "BridgeAtmosphere"
	_fx_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fx_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fx_mat := ShaderMaterial.new()
	fx_mat.shader = MENU_OVERLAY_SHADER
	fx_mat.set_shader_parameter("vignette_strength", 0.36)
	fx_mat.set_shader_parameter("scanline_strength", 0.018)
	_fx_overlay.material = fx_mat
	_root.add_child(_fx_overlay)

	_ui = Control.new()
	_ui.name = "HQInterface"
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_ui)
	_ui.position = Vector2.ZERO
	_ui.size = view_size

	_hotspots_layer = Control.new()
	_hotspots_layer.name = "StationHotspots"
	_hotspots_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_hotspots_layer)

	_build_top_bar()
	_build_hint_bar()
	_build_hotspots()
	_build_panel()
	# Übergang vom Hauptmenü: kurzer dunkler Brückenschleier, der beim Öffnen verblasst.
	_open_fade = ColorRect.new()
	_open_fade.name = "BridgeOpenFade"
	_open_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_open_fade.color = Color(0.012, 0.028, 0.055, 0.90)
	_open_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_open_fade.visible = false
	_root.add_child(_open_fade)
	_relayout()
	visible = false


func _build_top_bar() -> void:
	_top_bar = PanelContainer.new()
	_top_bar.name = "TopBar"
	_top_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	var box := RepublicDesign.panel_box(RepublicDesign.HOLO, false, 4)
	box.content_margin_top = 7.0
	box.content_margin_bottom = 7.0
	box.content_margin_left = 12.0
	box.content_margin_right = 14.0
	_top_bar.add_theme_stylebox_override("panel", box)
	_ui.add_child(_top_bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_bar.add_child(row)

	_back_button = Button.new()
	_back_button.name = "BackToMenuButton"
	_back_button.text = "‹  HAUPTMENÜ"
	_back_button.custom_minimum_size = Vector2(132, 34)
	_back_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_back_button.focus_mode = Control.FOCUS_ALL
	_back_button.tooltip_text = "Zurück ins Hauptmenü (Esc)"
	GalaxyUiKit.style_button(_back_button, "ghost", 10, GalaxyUiKit.CYAN, true, 700)
	_back_button.pressed.connect(_on_back_button_pressed)
	_back_button.mouse_entered.connect(_sound.bind("ui_hover"))
	row.add_child(_back_button)
	row.add_child(_v_separator(22.0))

	var brand := VBoxContainer.new()
	brand.add_theme_constant_override("separation", 0)
	brand.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	brand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(brand)
	brand.add_child(GalaxyUiKit.label("REPUBLIK // VENATOR-KLASSE · EINSATZGRUPPE ECHO-KOMMANDO", 9, RepublicDesign.TEXT_MUTED, 600, true, true, 1.1))
	brand.add_child(GalaxyUiKit.label("KOMMANDOBRÜCKE", 19, RepublicDesign.TEXT, 700, true, false, 0.9))

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(spacer)

	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 18)
	chips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(chips)
	chips.add_child(_build_stat_chip("KAMPAGNE · HOTH", "0 / 6 MISSIONEN", GalaxyUiKit.CYAN))
	var slot_chip := _build_stat_chip("SPEICHERSTAND", "SPEICHERPLATZ 1", GalaxyUiKit.SOFT)
	_slot_value_label = slot_chip.get_meta("value_label") as Label
	chips.add_child(slot_chip)
	_checkpoint_chip = _build_stat_chip("UNTERBROCHENER EINSATZ", "CHECKPOINT", GalaxyUiKit.WARM)
	_checkpoint_value_label = _checkpoint_chip.get_meta("value_label") as Label
	_checkpoint_chip.visible = false
	chips.add_child(_checkpoint_chip)

	_settings_button = Button.new()
	_settings_button.name = "SettingsButton"
	_settings_button.text = "EINSTELLUNGEN"
	_settings_button.custom_minimum_size = Vector2(128, 34)
	_settings_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_settings_button.focus_mode = Control.FOCUS_ALL
	_settings_button.tooltip_text = "Einstellungen öffnen"
	GalaxyUiKit.style_button(_settings_button, "ghost", 10, GalaxyUiKit.CYAN, true, 700)
	_settings_button.pressed.connect(_on_settings_button_pressed)
	_settings_button.mouse_entered.connect(_sound.bind("ui_hover"))
	row.add_child(_settings_button)


func _build_stat_chip(eyebrow: String, value: String, accent: Color) -> VBoxContainer:
	var chip := VBoxContainer.new()
	chip.add_theme_constant_override("separation", 0)
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(GalaxyUiKit.label(eyebrow, 8, Color(0.56, 0.68, 0.80, 0.92), 600, true, true, 1.0))
	var value_label := GalaxyUiKit.label(value, 11, accent, 700, true, false, 0.5)
	value_label.name = "Value"
	chip.add_child(value_label)
	chip.set_meta("value_label", value_label)
	if eyebrow.begins_with("KAMPAGNE"):
		_progress_value_label = value_label
	return chip


func _build_hint_bar() -> void:
	_hint_bar = PanelContainer.new()
	_hint_bar.name = "HintBar"
	_hint_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := RepublicDesign.panel_box(RepublicDesign.HOLO, false, 3)
	box.content_margin_top = 3.0
	box.content_margin_bottom = 3.0
	box.content_margin_left = 12.0
	box.content_margin_right = 12.0
	box.shadow_size = 4
	box.border_width_left = 1
	_hint_bar.add_theme_stylebox_override("panel", box)
	_ui.add_child(_hint_bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_bar.add_child(row)
	_hint_label = GalaxyUiKit.label("", 9, Color(0.68, 0.80, 0.92, 0.92), 600, true, true, 0.7)
	_hint_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_hint_label)
	row.add_child(GalaxyUiKit.label("REPUBLIK-BRÜCKE · HOLO AKTIV", 8, RepublicDesign.HOLO, 700, true, true, 1.0))


func _build_hotspots() -> void:
	for id in STATION_ORDER:
		var cfg: Dictionary = HOTSPOTS[id]
		var accent: Color = cfg["accent"]
		var btn := Button.new()
		btn.name = "Hotspot_%s" % id
		btn.text = ""
		btn.custom_minimum_size = Vector2(208, 46)
		btn.size = Vector2(208, 46)
		btn.focus_mode = Control.FOCUS_ALL
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for state in ["normal", "hover", "pressed", "focus", "disabled"]:
			btn.add_theme_stylebox_override(state, _hotspot_box(accent, state))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 9)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.set_anchors_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 11.0
		row.offset_right = -8.0
		row.offset_top = 4.0
		row.offset_bottom = -4.0
		btn.add_child(row)
		var bar := ColorRect.new()
		bar.color = accent
		bar.custom_minimum_size = Vector2(3, 24)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(bar)
		var texts := VBoxContainer.new()
		texts.add_theme_constant_override("separation", -1)
		texts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(texts)
		var eyebrow := GalaxyUiKit.label(str(cfg["eyebrow"]), 8, accent, 700, true, true, 1.0)
		eyebrow.name = "Eyebrow"
		texts.add_child(eyebrow)
		var title := GalaxyUiKit.label(str(cfg["title"]), 13, GalaxyUiKit.WHITE, 700, true, false, 0.5)
		title.name = "Title"
		texts.add_child(title)
		btn.mouse_entered.connect(_on_hotspot_hover.bind(id))
		btn.mouse_exited.connect(_on_hotspot_unhover.bind(id))
		btn.pressed.connect(_on_hotspot_pressed.bind(id))
		_hotspots_layer.add_child(btn)
		_hotspot_buttons[id] = btn
	_hotspots_layer.visible = false


func _hotspot_tooltip(id: String) -> String:
	match id:
		"strategy_table":
			return "Strategietisch: öffnet die holografische Planetenauswahl"
		"briefing":
			return "Missionsbesprechung: aktuelle Einsatzlage und Missionsstart"
		"units":
			return "Truppenroster: Informationen zu den vier spielbaren Einheiten"
		"ship":
			return "Schiffsstatus: Informationen zur RSS Venator"
	return ""


func _hotspot_box(accent: Color, state: String) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.032, 0.068, 0.108, 0.88)
	box.border_color = Color(accent.r, accent.g, accent.b, 0.46)
	match state:
		"hover", "focus":
			box.bg_color = Color(0.075, 0.185, 0.285, 0.96)
			box.border_color = Color(accent.r, accent.g, accent.b, 0.96)
			box.shadow_color = Color(accent.r * 0.45, accent.g * 0.45, accent.b * 0.45, 0.32)
			box.shadow_size = 8
		"pressed":
			box.bg_color = Color(0.11, 0.22, 0.32, 0.97)
			box.border_color = accent
		"disabled":
			box.bg_color = Color(0.03, 0.06, 0.09, 0.5)
			box.border_color = Color(0.5, 0.58, 0.68, 0.2)
	box.set_border_width_all(1)
	box.border_width_left = 3
	box.corner_radius_top_left = 3
	box.corner_radius_top_right = 10
	box.corner_radius_bottom_right = 3
	box.corner_radius_bottom_left = 10
	box.corner_detail = 1
	box.anti_aliasing = true
	return box


func _build_panel() -> void:
	_panel = PanelContainer.new()
	_panel.name = "StationPanel"
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.add_theme_stylebox_override("panel", _make_panel_box(GalaxyUiKit.CYAN))
	_ui.add_child(_panel)
	_panel_inner = MarginContainer.new()
	_panel_inner.add_theme_constant_override("margin_left", 18)
	_panel_inner.add_theme_constant_override("margin_right", 14)
	_panel_inner.add_theme_constant_override("margin_top", 14)
	_panel_inner.add_theme_constant_override("margin_bottom", 14)
	_panel.add_child(_panel_inner)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	_panel_inner.add_child(col)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(header)
	var titles := VBoxContainer.new()
	titles.add_theme_constant_override("separation", 0)
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(titles)
	_panel_eyebrow = GalaxyUiKit.label("", 9, GalaxyUiKit.CYAN, 700, true, true, 1.1)
	titles.add_child(_panel_eyebrow)
	_panel_title = GalaxyUiKit.label("", 21, GalaxyUiKit.WHITE, 700, true, false, 0.6)
	_panel_title.name = "PanelTitle"
	titles.add_child(_panel_title)
	_panel_close_button = Button.new()
	_panel_close_button.name = "PanelCloseButton"
	_panel_close_button.text = "×"
	_panel_close_button.custom_minimum_size = Vector2(34, 30)
	_panel_close_button.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_panel_close_button.tooltip_text = "Panel schließen (Esc)"
	GalaxyUiKit.style_button(_panel_close_button, "ghost", 15, GalaxyUiKit.CYAN, true, 700)
	_panel_close_button.pressed.connect(_on_panel_close_pressed)
	_panel_close_button.mouse_entered.connect(_sound.bind("ui_hover"))
	header.add_child(_panel_close_button)
	col.add_child(GalaxyUiKit.divider(GalaxyUiKit.CYAN, 0.18))

	_scroll = ScrollContainer.new()
	_scroll.name = "PanelScroll"
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_scroll.follow_focus = true
	col.add_child(_scroll)
	_content = VBoxContainer.new()
	_content.name = "PanelContent"
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 8)
	_content.mouse_filter = Control.MOUSE_FILTER_PASS
	_scroll.add_child(_content)

	_footer = HBoxContainer.new()
	_footer.name = "PanelFooter"
	_footer.add_theme_constant_override("separation", 8)
	col.add_child(_footer)
	_panel.visible = false


func _make_panel_box(accent: Color) -> StyleBoxFlat:
	var box := RepublicDesign.panel_box(accent, true, 4)
	box.content_margin_left = 0.0
	box.content_margin_right = 0.0
	box.content_margin_top = 0.0
	box.content_margin_bottom = 0.0
	return box


func _v_separator(height: float) -> ColorRect:
	var rect := ColorRect.new()
	rect.color = Color(0.52, 0.82, 1.0, 0.18)
	rect.custom_minimum_size = Vector2(1, height)
	rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


# ===========================================================================
# Welt und Sichtbarkeit
# ===========================================================================

func _ensure_world() -> void:
	if _world_built:
		return
	_world_built = true
	_viewport = SubViewport.new()
	_viewport.name = "HQViewport"
	_viewport.size = VIEWPORT_SIZE
	_viewport.own_world_3d = true
	_viewport.transparent_bg = false
	_viewport.msaa_3d = Viewport.MSAA_2X
	_viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	_viewport.use_debanding = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_viewport.handle_input_locally = false
	_viewport.gui_disable_input = true
	add_child(_viewport)
	_hangar = HQHangar.new()
	_hangar.name = "HQHangar"
	_viewport.add_child(_hangar)
	_hangar.set_reduce_motion(_reduce_motion)
	_hangar.set_glow_enabled(_glow_enabled)
	_hangar.set_effects_enabled(_effects_enabled)
	_view_rect.texture = _viewport.get_texture()


func open(progress: CampaignProgress = null, context: Dictionary = {}) -> void:
	_ensure_world()
	_progress = progress if progress != null else CampaignProgress.new()
	_context = context.duplicate(true)
	var suggested := str(_context.get("suggested_level_id", ""))
	if HothLevels.has_level(suggested) and _progress.is_unlocked("hoth", suggested):
		_selected_level_id = suggested
	else:
		_selected_level_id = _default_level_id()
	_open = true
	_galaxy_visible = false
	_input_enabled = true
	visible = true
	_root.visible = true
	_ui.visible = true
	_close_panel_internal(true)
	_refresh_summary()
	_hovered_hotspot = ""
	_hangar.set_hover_station("")
	_hangar.set_active_station("")
	_hangar.set_process_enabled(true)
	_hangar.update_markers()
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_relayout()
	_update_hotspots()
	if _open_fade != null:
		_open_fade.visible = true
		_open_fade.modulate.a = 1.0
	_animate_open()


func refresh(progress: CampaignProgress = null, context: Dictionary = {}) -> void:
	if progress != null:
		_progress = progress
	if not context.is_empty():
		_context.merge(context, true)
	if _progress == null:
		_progress = CampaignProgress.new()
	if not HothLevels.has_level(_selected_level_id) or not _progress.is_unlocked("hoth", _selected_level_id):
		_selected_level_id = _default_level_id()
	_refresh_summary()
	if _open_panel == "briefing":
		_fill_briefing_panel()


func close_instant() -> void:
	if _root_tween != null and _root_tween.is_valid():
		_root_tween.kill()
	if _panel_tween != null and _panel_tween.is_valid():
		_panel_tween.kill()
	_close_panel_internal(true)
	_open = false
	_galaxy_visible = false
	_input_enabled = true
	visible = false
	if _root != null:
		_root.visible = false
		_root.modulate.a = 1.0
	if _open_fade != null:
		_open_fade.visible = false
		_open_fade.modulate.a = 1.0
	if _viewport != null:
		_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if _hangar != null:
		_hangar.set_process_enabled(false)
		_hangar.set_hover_station("")
		_hangar.set_active_station("")


## Blendet das Hauptquartier aus, waehrend die bestehende Planetenauswahl davor liegt.
func set_galaxy_open(galaxy_open: bool) -> void:
	if _galaxy_visible == galaxy_open:
		return
	_galaxy_visible = galaxy_open
	if _root == null:
		return
	if galaxy_open:
		_close_panel_internal(true)
		_root.visible = false
		if _viewport != null:
			_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		if _hangar != null:
			_hangar.set_hover_station("")
			_hangar.set_active_station("")
			_hangar.set_process_enabled(false)
	else:
		if _open:
			_root.visible = true
			if _viewport != null:
				_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			if _hangar != null:
				_hangar.set_process_enabled(true)
				_hangar.update_markers()
			_update_hotspots()


func is_open() -> bool:
	return _open


func is_galaxy_visible() -> bool:
	return _galaxy_visible


func set_input_enabled(enabled: bool) -> void:
	_input_enabled = enabled


func set_reduce_motion(enabled: bool) -> void:
	_reduce_motion = enabled
	if _hangar != null:
		_hangar.set_reduce_motion(enabled)
	if enabled and _panel != null:
		_panel.modulate.a = 1.0
	if enabled and _root != null:
		_root.modulate.a = 1.0


func set_glow_enabled(enabled: bool) -> void:
	_glow_enabled = enabled
	if _hangar != null:
		_hangar.set_glow_enabled(enabled)


func set_effects_enabled(enabled: bool) -> void:
	_effects_enabled = enabled
	if _hangar != null:
		_hangar.set_effects_enabled(enabled)


func _relayout() -> void:
	if _root == null:
		return
	var s := get_viewport().get_visible_rect().size
	_root.size = s
	_ui.size = s
	_view_rect.position = Vector2.ZERO
	_view_rect.size = s
	_top_bar.position = Vector2(14.0, 12.0)
	_top_bar.size = Vector2(s.x - 28.0, 58.0)
	_hint_bar.position = Vector2(14.0, s.y - 40.0)
	_hint_bar.size = Vector2(s.x - 28.0, 28.0)
	_panel.position = Vector2(s.x - PANEL_WIDTH - 14.0, TOP_MARGIN)
	_panel.size = Vector2(PANEL_WIDTH, s.y - TOP_MARGIN - BOTTOM_MARGIN)


func _animate_open() -> void:
	if _root_tween != null and _root_tween.is_valid():
		_root_tween.kill()
	_root.modulate.a = 1.0
	if _open_fade != null:
		_open_fade.visible = true
		_open_fade.modulate.a = 1.0
	if _reduce_motion:
		if _open_fade != null:
			_open_fade.visible = false
		return
	_root_tween = create_tween()
	_root_tween.set_parallel(true)
	if _open_fade != null:
		_root_tween.tween_property(_open_fade, "modulate:a", 0.0, RepublicDesign.T_BRIDGE).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_root_tween.set_parallel(false)
	if _open_fade != null:
		_root_tween.tween_callback(func() -> void: _open_fade.visible = false)


func _animate_panel() -> void:
	if _panel_tween != null and _panel_tween.is_valid():
		_panel_tween.kill()
	if _reduce_motion:
		_panel.modulate.a = 1.0
		return
	_panel.modulate.a = 0.0
	_panel_tween = create_tween()
	_panel_tween.tween_property(_panel, "modulate:a", 1.0, 0.14)


# ===========================================================================
# Kampagnenstand und Auswahl
# ===========================================================================

func _default_level_id() -> String:
	if _progress != null:
		for id in HothLevels.ORDER:
			if _progress.is_unlocked("hoth", id) and not _progress.is_completed("hoth", id):
				return id
		for i in range(HothLevels.ORDER.size() - 1, -1, -1):
			var lid := HothLevels.ORDER[i]
			if _progress.is_unlocked("hoth", lid):
				return lid
	return HothLevels.DEFAULT_LEVEL_ID


func _completed_count() -> int:
	var count := 0
	if _progress != null:
		for id in HothLevels.ORDER:
			if _progress.is_completed("hoth", id):
				count += 1
	return count


func _refresh_summary() -> void:
	if _progress_value_label == null:
		return
	var completed := _completed_count()
	var total := HothLevels.ORDER.size()
	_progress_value_label.text = "%d / %d MISSIONEN · %d %%" % [completed, total, int(round(100.0 * float(completed) / float(maxi(1, total))))]
	_slot_value_label.text = str(_context.get("slot_label", "Lokaler Fortschritt")).to_upper()
	var has_cp := bool(_context.get("has_checkpoint", false))
	_checkpoint_chip.visible = has_cp
	if has_cp:
		var wave := int(_context.get("checkpoint_wave", 0))
		_checkpoint_value_label.text = "%s · WELLE %d" % [str(_context.get("checkpoint_level_name", "Einsatz")).to_upper(), wave]


func _update_hint() -> void:
	if _hint_label == null:
		return
	if _open_panel != "":
		_hint_label.text = "STATION GEÖFFNET  ·  [ESC] PANEL SCHLIESSEN  ·  [HAUPTMENÜ] ZURÜCK ZUM HAUPTMENÜ"
	else:
		_hint_label.text = "STATION WÄHLEN  ·  [1] STERNKARTE  [2] BRIEFING  [3] TRUPPENROSTER  [4] VENATOR  ·  [ESC] HAUPTMENÜ"


# ===========================================================================
# Hotspots
# ===========================================================================

func _process(_delta: float) -> void:
	if not _open or _galaxy_visible:
		return
	_update_hotspots()


func _update_hotspots() -> void:
	if _hangar == null or _hotspots_layer == null:
		return
	_hotspots_layer.visible = _open_panel == ""
	if not _hotspots_layer.visible:
		return
	var cam := _hangar.get_camera()
	if cam == null:
		return
	var ui_size := _ui.size
	var placed: Array[Rect2] = []
	var min_y := TOP_MARGIN + 2.0
	var max_y := maxf(min_y, ui_size.y - BOTTOM_MARGIN - 60.0)
	for id in STATION_ORDER:
		var btn := _hotspot_buttons.get(id) as Button
		if btn == null:
			continue
		var anchor := _hangar.get_station_anchor(id)
		if cam.is_position_behind(anchor):
			btn.visible = false
			continue
		var vp := cam.unproject_position(anchor)
		var norm := Vector2(vp.x / float(VIEWPORT_SIZE.x), vp.y / float(VIEWPORT_SIZE.y))
		var pos := Vector2(norm.x * ui_size.x, norm.y * ui_size.y)
		var bs := btn.size
		var target := pos - Vector2(bs.x * 0.5, bs.y + 12.0)
		target.x = clampf(target.x, 16.0, maxf(16.0, ui_size.x - bs.x - 16.0))
		target.y = clampf(target.y, min_y, maxf(min_y, max_y))
		# Ueberlappende Hotspots nach unten (oder notfalls oben) ausweichen lassen.
		for attempt in STATION_ORDER.size():
			var rect := Rect2(target, bs)
			var blocker: Rect2 = Rect2()
			var hit := false
			for other in placed:
				if other.grow(6.0).intersects(rect):
					blocker = other
					hit = true
					break
			if not hit:
				break
			var down_y := blocker.end.y + 8.0
			var up_y := blocker.position.y - bs.y - 8.0
			if down_y + bs.y <= max_y:
				target.y = down_y
			elif up_y >= min_y:
				target.y = up_y
			else:
				target.y = min_y
				target.x = clampf(target.x + bs.x * 0.4, 16.0, maxf(16.0, ui_size.x - bs.x - 16.0))
		placed.append(Rect2(target, bs))
		btn.position = target.round()
		btn.visible = true


func _on_hotspot_hover(id: String) -> void:
	if _open_panel != "" or _galaxy_visible:
		return
	_hovered_hotspot = id
	if _hangar != null:
		_hangar.set_hover_station(id)
	_sound("ui_hover")


func _on_hotspot_unhover(id: String) -> void:
	if _hovered_hotspot == id:
		_hovered_hotspot = ""
		if _hangar != null:
			_hangar.set_hover_station("")


func _on_hotspot_pressed(id: String) -> void:
	activate_station(id)


## Oeffentliche Aktivierung einer Station (wie Klick auf den Hotspot).
func activate_station(id: String) -> void:
	if not _open or _galaxy_visible or not STATION_ORDER.has(id):
		return
	if id == "strategy_table":
		_close_panel_internal(true)
		_sound("ui_open")
		strategy_table_requested.emit()
		return
	_open_station_panel(id)


func _open_station_panel(station_id: String) -> void:
	if _open_panel == station_id:
		return
	_open_panel = station_id
	match station_id:
		"ship":
			_panel_accent = Color(1.0, 0.70, 0.36)
		"units":
			_panel_accent = Color(0.48, 0.88, 0.74)
		_:
			_panel_accent = GalaxyUiKit.CYAN
	_panel.add_theme_stylebox_override("panel", _make_panel_box(_panel_accent))
	_panel_eyebrow.add_theme_color_override("font_color", _panel_accent)
	_hotspots_layer.visible = false
	if _hangar != null:
		_hangar.set_active_station(station_id)
	match station_id:
		"ship":
			_fill_ship_panel()
		"briefing":
			_fill_briefing_panel()
		"units":
			_fill_units_panel()
	_panel.visible = true
	_scroll.scroll_vertical = 0
	_update_hint()
	_animate_panel()
	if _hangar != null:
		_hangar.fly_to_station(station_id, not _reduce_motion)
	_sound("ui_open")


func _on_panel_close_pressed() -> void:
	close_panel()


func close_panel() -> void:
	if _open_panel == "":
		return
	_close_panel_internal(false)
	_sound("ui_close")


func _close_panel_internal(silent: bool) -> void:
	_open_panel = ""
	if _panel != null:
		_panel.visible = false
		_panel.modulate.a = 1.0
	if _content != null:
		_clear_children(_content)
	if _footer != null:
		_clear_children(_footer)
	_start_mission_button = null
	_resume_checkpoint_button = null
	_mission_buttons.clear()
	_unit_buttons.clear()
	if _hangar != null:
		_hangar.set_active_station("")
		if not silent and _open:
			_hangar.fly_to_station("overview", not _reduce_motion)
	if _hotspots_layer != null and _open:
		_hotspots_layer.visible = not _galaxy_visible
	_update_hint()


func _on_back_button_pressed() -> void:
	_request_main_menu()


func _request_main_menu() -> void:
	_sound("ui_back")
	main_menu_requested.emit()


func _on_settings_button_pressed() -> void:
	_sound("ui_settings_open")
	settings_requested.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not _open or not _input_enabled or _galaxy_visible:
		return
	if not (event is InputEventKey):
		return
	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return
	var key := key_event.keycode
	if key == KEY_ESCAPE:
		if _open_panel != "":
			close_panel()
		else:
			_request_main_menu()
		get_viewport().set_input_as_handled()
		return
	if _open_panel != "":
		return
	match key:
		KEY_1:
			activate_station("strategy_table")
			get_viewport().set_input_as_handled()
		KEY_2:
			activate_station("briefing")
			get_viewport().set_input_as_handled()
		KEY_3:
			activate_station("units")
			get_viewport().set_input_as_handled()
		KEY_4:
			activate_station("ship")
			get_viewport().set_input_as_handled()


func _sound(event_name: String) -> void:
	ui_sound_requested.emit(event_name)


# ===========================================================================
# Panel-Inhalte
# ===========================================================================

func _clear_children(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()


func _section(title: String) -> void:
	_content.add_child(GalaxyUiKit.label(title, 9, _panel_accent, 700, true, true, 1.1))


func _body(text: String, size: int = 11, color: Color = GalaxyUiKit.SOFT) -> Label:
	var lbl := GalaxyUiKit.label(text, size, color, 500, false, false, 0.0)
	GalaxyUiKit.wrap_label(lbl, WRAP_WIDTH)
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_child(lbl)
	return lbl


func _inset(accent: Color = GalaxyUiKit.CYAN) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", GalaxyUiKit.inset_box(accent, false))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	panel.add_child(box)
	box.set_meta("panel", panel)
	return box


func _fact_row(key: String, value: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(row)
	var k := GalaxyUiKit.label(key, 10, Color(0.56, 0.70, 0.82, 0.95), 600, false, false, 0.0)
	k.custom_minimum_size = Vector2(132, 0)
	k.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(k)
	var v := GalaxyUiKit.label(value, 11, GalaxyUiKit.WHITE, 500, false, false, 0.0)
	v.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.custom_minimum_size = Vector2(WRAP_WIDTH - 142.0, 0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(v)


func _add_footer_button(text: String, kind: String = "ghost", accent: Color = GalaxyUiKit.CYAN, callback: Callable = Callable()) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(0, 38)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.focus_mode = Control.FOCUS_ALL
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	GalaxyUiKit.style_button(btn, kind, 11, accent, true, 700)
	if callback.is_valid():
		btn.pressed.connect(callback)
	btn.mouse_entered.connect(_sound.bind("ui_hover"))
	_footer.add_child(btn)
	return btn


func _set_header(eyebrow: String, title: String) -> void:
	_panel_eyebrow.text = eyebrow
	_panel_title.text = title


# --- Schiffsstation ---------------------------------------------------------

func _fill_ship_panel() -> void:
	_set_header("VENATOR-KOMMANDOBRÜCKE · SCHIFFSSTATUS", "RSS Venator")
	_clear_children(_content)
	_clear_children(_footer)
	var sub := HBoxContainer.new()
	sub.add_theme_constant_override("separation", 8)
	_content.add_child(sub)
	sub.add_child(_status_chip("EINSATZBEREIT", GalaxyUiKit.GREEN))
	sub.add_child(GalaxyUiKit.label("Venator-Klasse · Sternenzerstörer der Republik", 10, GalaxyUiKit.SOFT, 600, false, false, 0.0))
	_body(SHIP_DESCRIPTION, 11, GalaxyUiKit.SOFT)
	var status_box := _inset(galaxy_warm())
	status_box.add_child(GalaxyUiKit.label("EINSATZSTATUS", 9, galaxy_warm(), 700, true, true, 1.0))
	status_box.add_child(GalaxyUiKit.label(SHIP_STATUS_TEXT, 11, GalaxyUiKit.WHITE, 600, false, false, 0.0))
	status_box.add_child(GalaxyUiKit.label("Wartung: Routineprüfung nach Rückkehr · Station: Orbit über Hoth", 10, GalaxyUiKit.SOFT, 500, false, false, 0.0))
	_section("TECHNISCHE ECKDATEN")
	for entry in SHIP_FACTS:
		_fact_row(str(entry[0]), str(entry[1]))
	_content.add_child(GalaxyUiKit.divider(GalaxyUiKit.CYAN, 0.14))
	_body("Reine Informationsstation. Das Schiff dient der Atmosphäre und dem Einsatztransport; es gibt keine Schiffs-Upgrades oder Ressourcen.", 10, Color(0.58, 0.72, 0.84, 0.86))
	_add_footer_button("SCHLIESSEN", "ghost", galaxy_warm(), _on_panel_close_pressed)


func galaxy_warm() -> Color:
	return Color(1.0, 0.70, 0.36)


func _status_chip(text: String, color: Color) -> Label:
	var lbl := GalaxyUiKit.label(text, 9, color, 700, true, true, 0.8)
	return lbl


# --- Missionsbesprechung ----------------------------------------------------

func _fill_briefing_panel() -> void:
	_clear_children(_content)
	_clear_children(_footer)
	_mission_buttons.clear()
	_start_mission_button = null
	_resume_checkpoint_button = null
	_set_header("MISSIONSBESPRECHUNG · HOTH", "Kampagnenlage")

	# Unterbrochener Einsatz (Checkpoint aus dem SaveSystem).
	if bool(_context.get("has_checkpoint", false)):
		var cp_box := _inset(galaxy_warm())
		var cp_level_id := str(_context.get("checkpoint_level_id", ""))
		var cp_name := str(_context.get("checkpoint_level_name", ""))
		if cp_name.is_empty() and HothLevels.has_level(cp_level_id):
			cp_name = str(HothLevels.get_level(cp_level_id).get("name", cp_level_id))
		cp_box.add_child(GalaxyUiKit.label("UNTERBROCHENER EINSATZ", 9, galaxy_warm(), 700, true, true, 1.0))
		cp_box.add_child(GalaxyUiKit.label("%s · Welle %d abgeschlossen" % [cp_name, int(_context.get("checkpoint_wave", 0))], 12, GalaxyUiKit.WHITE, 600, false, false, 0.0))
		var cp_desc := GalaxyUiKit.label("Dein Speicherstand enthält einen Checkpoint nach einer abgeschlossenen Welle. Setze den Einsatz mit deiner aufgebauten Verteidigung fort.", 10, GalaxyUiKit.SOFT, 500, false, false, 0.0)
		GalaxyUiKit.wrap_label(cp_desc, WRAP_WIDTH - 20.0)
		cp_box.add_child(cp_desc)
		_resume_checkpoint_button = Button.new()
		_resume_checkpoint_button.name = "ResumeCheckpointButton"
		_resume_checkpoint_button.text = "EINSATZ FORTSETZEN"
		_resume_checkpoint_button.custom_minimum_size = Vector2(0, 36)
		_resume_checkpoint_button.focus_mode = Control.FOCUS_ALL
		GalaxyUiKit.style_button(_resume_checkpoint_button, "warm", 10, GalaxyUiKit.WARM, true, 700)
		_resume_checkpoint_button.pressed.connect(_on_resume_checkpoint_pressed)
		_resume_checkpoint_button.mouse_entered.connect(_sound.bind("ui_hover"))
		cp_box.add_child(_resume_checkpoint_button)

	# Missionsliste (sechs Hoth-Level).
	_content.add_child(GalaxyUiKit.label("MISSION AUSWÄHLEN", 9, _panel_accent, 700, true, true, 1.1))
	for i in HothLevels.ORDER.size():
		var level_id := HothLevels.ORDER[i]
		var d := GalaxyPlanetData.mission_details("hoth", level_id, _progress)
		if d.is_empty():
			continue
		var row_btn := Button.new()
		row_btn.name = "MissionButton_%s" % level_id
		row_btn.text = ""
		row_btn.custom_minimum_size = Vector2(0, 34)
		row_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_btn.focus_mode = Control.FOCUS_ALL
		row_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		row_btn.tooltip_text = str(d.get("name", level_id))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.set_anchors_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 10.0
		row.offset_right = -10.0
		row.offset_top = 2.0
		row.offset_bottom = -2.0
		row_btn.add_child(row)
		var num := GalaxyUiKit.label("%02d" % int(d.get("level_number", i + 1)), 10, _panel_accent, 700, true, false, 0.6)
		num.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(num)
		var status := str(d.get("status", ""))
		var name_color := GalaxyUiKit.WHITE
		var name_text := str(d.get("name", level_id))
		if status == GalaxyPlanetData.STATUS_LOCKED:
			name_color = Color(0.58, 0.68, 0.78, 0.9)
			name_text = str(d.get("short_name", name_text))
		var name_lbl := GalaxyUiKit.label(name_text, 11, name_color, 600, false, false, 0.0)
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		name_lbl.clip_text = true
		row.add_child(name_lbl)
		var st_text := "FREI"
		match status:
			GalaxyPlanetData.STATUS_COMPLETED:
				st_text = "SIEG"
			GalaxyPlanetData.STATUS_LOCKED:
				st_text = "GESPERRT"
		var st_color: Color = d.get("status_color", GalaxyUiKit.SOFT)
		var st_lbl := GalaxyUiKit.label(st_text, 8, st_color, 700, true, true, 0.7)
		st_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(st_lbl)
		row_btn.pressed.connect(_on_mission_row_pressed.bind(level_id))
		row_btn.mouse_entered.connect(_sound.bind("ui_hover"))
		_content.add_child(row_btn)
		_mission_buttons[level_id] = row_btn

	_content.add_child(GalaxyUiKit.divider(GalaxyUiKit.CYAN, 0.16))
	_fill_briefing_detail()

	# Fussleiste: Mission starten + Karte oeffnen.
	var d_sel := GalaxyPlanetData.mission_details("hoth", _selected_level_id, _progress)
	var unlocked := bool(d_sel.get("unlocked", false))
	_start_mission_button = _add_footer_button("MISSION STARTEN" if unlocked else "MISSION GESPERRT", "primary" if unlocked else "ghost", GalaxyUiKit.CYAN, _on_start_mission_pressed)
	_start_mission_button.name = "StartMissionButton"
	_start_mission_button.disabled = not unlocked
	_start_mission_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if unlocked else Control.CURSOR_ARROW
	var map_btn := _add_footer_button("PLANETENKARTE", "ghost", GalaxyUiKit.CYAN, _on_open_map_from_panel_pressed)
	map_btn.name = "OpenGalaxyButton"
	map_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	map_btn.custom_minimum_size = Vector2(128, 38)
	_style_mission_rows()


func _style_mission_rows() -> void:
	for level_id in _mission_buttons.keys():
		var btn := _mission_buttons[level_id] as Button
		if btn == null:
			continue
		var selected: bool = str(level_id) == _selected_level_id
		GalaxyUiKit.style_button(btn, "selected" if selected else "ghost", 11, GalaxyUiKit.CYAN, false, 600)
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func _fill_briefing_detail() -> void:
	var d := GalaxyPlanetData.mission_details("hoth", _selected_level_id, _progress)
	if d.is_empty():
		return
	var status := str(d.get("status", ""))
	var unlocked := bool(d.get("unlocked", false))
	var completed := status == GalaxyPlanetData.STATUS_COMPLETED
	var title := GalaxyUiKit.label("%02d · %s" % [int(d.get("level_number", 1)), str(d.get("name", _selected_level_id))], 19, GalaxyUiKit.WHITE, 700, true, false, 0.5)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.custom_minimum_size = Vector2(WRAP_WIDTH, 0)
	_content.add_child(title)
	if not str(d.get("subtitle", "")).is_empty():
		_body(str(d.get("subtitle", "")), 10, Color(0.62, 0.78, 0.9, 0.95))
	# Statuszeile.
	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 10)
	_content.add_child(chips)
	var st_text := str(d.get("status_text", ""))
	if completed:
		st_text = "ABGESCHLOSSEN · SIEG"
	elif unlocked:
		st_text = "FREIGESCHALTET · BEREIT"
	else:
		st_text = "GESPERRT"
	chips.add_child(_status_chip(st_text, d.get("status_color", GalaxyUiKit.SOFT)))
	chips.add_child(GalaxyUiKit.label("WELLEN %d" % int(d.get("wave_count", 0)), 9, GalaxyUiKit.SOFT, 600, true, true, 0.6))
	if not str(d.get("difficulty", "")).is_empty():
		chips.add_child(GalaxyUiKit.label("STUFE %s" % str(d.get("difficulty", "")).to_upper(), 9, d.get("difficulty_color", GalaxyUiKit.SOFT), 600, true, true, 0.6))
	# Freigabe / Bestwerte direkt unter der Statuszeile, damit sie ohne Scrollen sichtbar sind.
	_add_briefing_status_box(d, unlocked, completed)
	_body(str(d.get("description", "")), 11, GalaxyUiKit.SOFT)

	# Missionsziele.
	_section("MISSIONSZIELE")
	var primary := GalaxyUiKit.label("›  %s" % str(d.get("objective_primary", d.get("objectives_text", ""))), 11, GalaxyUiKit.WHITE, 500, false, false, 0.0)
	GalaxyUiKit.wrap_label(primary, WRAP_WIDTH - 6.0)
	_content.add_child(primary)
	for raw_opt in d.get("objective_optional", []):
		var opt := GalaxyUiKit.label("›  Optional: %s" % str(raw_opt), 10, Color(0.66, 0.82, 0.94, 0.94), 500, false, false, 0.0)
		GalaxyUiKit.wrap_label(opt, WRAP_WIDTH - 6.0)
		_content.add_child(opt)


func _add_briefing_status_box(d: Dictionary, unlocked: bool, completed: bool) -> void:
	if not unlocked:
		var lock_box := _inset(galaxy_warm())
		lock_box.add_child(GalaxyUiKit.label("FREIGABESTATUS · GESPERRT", 9, galaxy_warm(), 700, true, true, 1.0))
		var hint := GalaxyUiKit.label(str(d.get("unlock_hint", "Diese Mission ist noch nicht freigeschaltet.")), 11, GalaxyUiKit.WHITE, 500, false, false, 0.0)
		GalaxyUiKit.wrap_label(hint, WRAP_WIDTH - 20.0)
		lock_box.add_child(hint)
		var lock_note := GalaxyUiKit.label("Gesperrte Missionen können nicht über das Hauptquartier gestartet werden.", 10, GalaxyUiKit.SOFT, 500, false, false, 0.0)
		GalaxyUiKit.wrap_label(lock_note, WRAP_WIDTH - 20.0)
		lock_box.add_child(lock_note)
	elif completed:
		var rec := _inset(GalaxyUiKit.CYAN)
		rec.add_child(GalaxyUiKit.label("BESTWERTE & ABSCHLUSS", 9, GalaxyUiKit.CYAN, 700, true, true, 1.0))
		var tier := str(d.get("best_medal_tier", ""))
		var rating := str(d.get("best_rating", ""))
		var total_obj := 1 + (d.get("objective_optional", []) as Array).size()
		var rec_rows := HBoxContainer.new()
		rec_rows.add_theme_constant_override("separation", 14)
		rec.add_child(rec_rows)
		rec_rows.add_child(_mini_stat("MEDAILLE", CampaignProgress.medal_display_name(tier) if not tier.is_empty() else "–", galaxy_warm()))
		rec_rows.add_child(_mini_stat("WERTUNG", rating if not rating.is_empty() else "–", GalaxyUiKit.GREEN))
		rec_rows.add_child(_mini_stat("ZIELE", "%d / %d" % [int(d.get("objectives_done", 0)), total_obj], GalaxyUiKit.CYAN))
		rec_rows.add_child(_mini_stat("MEDAILLEN", str(int(d.get("best_medals", 0))), GalaxyUiKit.WHITE))
		var best_time := float(d.get("best_time_seconds", 0.0))
		var time_text := _format_time(best_time) if best_time > 0.0 else "–"
		var best_lives := int(d.get("best_lives", 0))
		var detail_rows := HBoxContainer.new()
		detail_rows.add_theme_constant_override("separation", 14)
		rec.add_child(detail_rows)
		detail_rows.add_child(_mini_stat("BESTZEIT", time_text, GalaxyUiKit.WHITE))
		detail_rows.add_child(_mini_stat("BESTE LEBEN", str(best_lives) if best_lives > 0 else "–", GalaxyUiKit.WHITE))
		detail_rows.add_child(_mini_stat("VERSUCHE", str(int(d.get("attempts", 0))), GalaxyUiKit.SOFT))
		var record_lbl := GalaxyUiKit.label(str(d.get("record_text", "")), 10, GalaxyUiKit.SOFT, 500, false, false, 0.0)
		GalaxyUiKit.wrap_label(record_lbl, WRAP_WIDTH - 20.0)
		rec.add_child(record_lbl)
	else:
		var ready_box := _inset(GalaxyUiKit.GREEN)
		ready_box.add_child(GalaxyUiKit.label("FREIGABESTATUS · FREIGESCHALTET", 9, GalaxyUiKit.GREEN, 700, true, true, 1.0))
		var ready_lbl := GalaxyUiKit.label("Noch nicht abgeschlossen. Die Mission ist über den strategischen Tisch oder direkt hier startbar.", 11, GalaxyUiKit.WHITE, 500, false, false, 0.0)
		GalaxyUiKit.wrap_label(ready_lbl, WRAP_WIDTH - 20.0)
		ready_box.add_child(ready_lbl)
		var ready_note := GalaxyUiKit.label("Bestzeit und Bestwerte erscheinen nach dem ersten Abschluss.", 10, GalaxyUiKit.SOFT, 500, false, false, 0.0)
		GalaxyUiKit.wrap_label(ready_note, WRAP_WIDTH - 20.0)
		ready_box.add_child(ready_note)



func _mini_stat(label_text: String, value: String, color: Color) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 1)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(GalaxyUiKit.label(label_text, 8, Color(0.56, 0.70, 0.82, 0.92), 600, true, true, 0.8))
	box.add_child(GalaxyUiKit.label(value, 13, color, 700, true, false, 0.4))
	return box


func _format_time(seconds: float) -> String:
	var total := int(roundf(seconds))
	return "%02d:%02d" % [total / 60, total % 60]


func _on_mission_row_pressed(level_id: String) -> void:
	_sound("ui_select")
	select_mission(level_id)


## Waehlt eine Mission fuer die Besprechung (oeffentlich fuer Tests/Steuerung).
func select_mission(level_id: String) -> void:
	if not HothLevels.has_level(level_id):
		return
	_selected_level_id = level_id
	mission_selected.emit(level_id)
	if _open_panel == "briefing":
		var keep_scroll := _scroll.scroll_vertical
		_fill_briefing_panel()
		_scroll.scroll_vertical = keep_scroll


func _on_start_mission_pressed() -> void:
	if _open_panel != "briefing" or _progress == null:
		return
	if not HothLevels.has_level(_selected_level_id):
		return
	if not _progress.is_unlocked("hoth", _selected_level_id):
		_sound("ui_error")
		return
	_sound("ui_confirm")
	mission_start_requested.emit(_selected_level_id)


func _on_resume_checkpoint_pressed() -> void:
	_sound("ui_confirm")
	resume_checkpoint_requested.emit()


func _on_open_map_from_panel_pressed() -> void:
	_close_panel_internal(true)
	_sound("ui_open")
	strategy_table_requested.emit()


# --- Einheiten-Informationsbereich -----------------------------------------

func _fill_units_panel() -> void:
	_clear_children(_content)
	_clear_children(_footer)
	_unit_buttons.clear()
	_set_header("TRUPPENROSTER · ECHO-KOMMANDO", "Einsatzteam")
	var intro := _body("Vier spielbare Einheiten des Echo-Kommandos. Der Eintrag zeigt Rolle, Fähigkeit und Einsatzprofil.", 10, Color(0.66, 0.8, 0.92, 0.95))
	intro.name = "UnitsIntro"

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_child(grid)
	for type_id in UNIT_ORDER:
		var info: Dictionary = UNIT_INFO[type_id]
		var accent := _unit_accent(type_id)
		var selected: bool = str(type_id) == _selected_unit_id
		var card := Button.new()
		card.name = "UnitCard_%s" % type_id
		card.text = ""
		card.custom_minimum_size = Vector2(170, 62)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.focus_mode = Control.FOCUS_ALL
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.tooltip_text = str(info["name"])
		GalaxyUiKit.style_button(card, "selected" if selected else "ghost", 10, accent, true, 700)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.set_anchors_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 7.0
		row.offset_right = -6.0
		row.offset_top = 6.0
		row.offset_bottom = -6.0
		card.add_child(row)
		var portrait := UnitPortrait.new(type_id, 42.0)
		portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(portrait)
		var texts := VBoxContainer.new()
		texts.add_theme_constant_override("separation", 1)
		texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		texts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(texts)
		var nm := GalaxyUiKit.label(str(info["name"]), 10, GalaxyUiKit.WHITE if selected else Color(0.9, 0.95, 1.0), 700, true, false, 0.3)
		nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nm.custom_minimum_size = Vector2(96, 0)
		texts.add_child(nm)
		var role_lbl := GalaxyUiKit.label(str(info["role_short"]), 8, accent, 600, true, true, 0.5)
		role_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		role_lbl.custom_minimum_size = Vector2(96, 0)
		texts.add_child(role_lbl)
		card.pressed.connect(_on_unit_card_pressed.bind(type_id))
		card.mouse_entered.connect(_sound.bind("ui_hover"))
		grid.add_child(card)
		_unit_buttons[type_id] = card

	_content.add_child(GalaxyUiKit.divider(GalaxyUiKit.CYAN, 0.16))
	_fill_unit_detail(_selected_unit_id)

	_add_footer_button("SCHLIESSEN", "ghost", _panel_accent, _on_panel_close_pressed)


func _unit_accent(type_id: String) -> Color:
	return GameData.tower_color(type_id)


func _on_unit_card_pressed(type_id: String) -> void:
	_sound("ui_select")
	select_unit(type_id)


## Waehlt eine Einheit fuer die Detailanzeige (oeffentlich fuer Tests/Steuerung).
func select_unit(type_id: String) -> void:
	if not UNIT_INFO.has(type_id):
		return
	_selected_unit_id = type_id
	if _open_panel == "units":
		var keep_scroll := _scroll.scroll_vertical
		_fill_units_panel()
		_scroll.scroll_vertical = keep_scroll


func _fill_unit_detail(type_id: String) -> void:
	var info: Dictionary = UNIT_INFO[type_id]
	var accent := _unit_accent(type_id)
	var detail := PanelContainer.new()
	detail.name = "UnitDetail"
	detail.add_theme_stylebox_override("panel", GalaxyUiKit.inset_box(accent, true))
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_child(detail)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	detail.add_child(col)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	col.add_child(head)
	var portrait := UnitPortrait.new(type_id, 58.0)
	portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(portrait)
	var head_text := VBoxContainer.new()
	head_text.add_theme_constant_override("separation", 1)
	head_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(head_text)
	var nm := GalaxyUiKit.label(str(info["name"]), 17, GalaxyUiKit.WHITE, 700, true, false, 0.4)
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nm.custom_minimum_size = Vector2(WRAP_WIDTH - 86.0, 0)
	head_text.add_child(nm)
	var faction := GalaxyUiKit.label(str(info["faction"]), 9, accent, 600, true, false, 0.4)
	faction.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	faction.custom_minimum_size = Vector2(WRAP_WIDTH - 86.0, 0)
	head_text.add_child(faction)

	col.add_child(GalaxyUiKit.divider(accent, 0.2))
	col.add_child(GalaxyUiKit.label("BESCHREIBUNG", 8, accent, 700, true, true, 1.0))
	col.add_child(_wrap_in_col(str(info["desc"]), 10, GalaxyUiKit.SOFT, WRAP_WIDTH - 24.0))
	col.add_child(GalaxyUiKit.label("ROLLE IM KAMPF", 8, accent, 700, true, true, 1.0))
	col.add_child(_wrap_in_col(str(info["role"]), 10, Color(0.84, 0.92, 0.98), WRAP_WIDTH - 24.0))

	var ability_name := AbilityData.ability_name(type_id)
	var ability_desc := AbilityData.ability_desc(type_id)
	var cooldown := float(AbilityData.def(type_id).get("cooldown", 0.0))
	col.add_child(GalaxyUiKit.label("AKTIVE FÄHIGKEIT", 8, accent, 700, true, true, 1.0))
	var ab_head := HBoxContainer.new()
	ab_head.add_theme_constant_override("separation", 8)
	col.add_child(ab_head)
	ab_head.add_child(GalaxyUiKit.label(ability_name.to_upper(), 11, GalaxyUiKit.WHITE, 700, true, false, 0.4))
	if cooldown > 0.0:
		ab_head.add_child(GalaxyUiKit.label("ABKLINGZEIT %d S" % int(roundf(cooldown)), 8, GalaxyUiKit.CYAN, 600, true, true, 0.6))
	col.add_child(_wrap_in_col(ability_desc, 10, GalaxyUiKit.SOFT, WRAP_WIDTH - 24.0))

	var tree_box := PanelContainer.new()
	tree_box.add_theme_stylebox_override("panel", GalaxyUiKit.inset_box(GalaxyUiKit.SOFT, false))
	col.add_child(tree_box)
	var tree_text := "SKILL TREE: START-Kern mit drei radialen Zweigen. Er ist das einzige Upgrade-System; Erfahrung und Knoten gelten nur für die jeweils platzierte Einheit. Im Hauptquartier gibt es keine Einheitenprogression."
	tree_box.add_child(_wrap_in_col(tree_text, 9, Color(0.66, 0.8, 0.9, 0.92), WRAP_WIDTH - 42.0))


func _wrap_in_col(text: String, size: int, color: Color, width: float) -> Label:
	var lbl := GalaxyUiKit.label(text, size, color, 500, false, false, 0.0)
	GalaxyUiKit.wrap_label(lbl, width)
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return lbl


# ===========================================================================
# Test- und Diagnose-Getter
# ===========================================================================

func get_hangar() -> HQHangar:
	return _hangar


func get_viewport_node() -> SubViewport:
	return _viewport


func get_root_control() -> Control:
	return _root


func get_hotspot_button(id: String) -> Button:
	return _hotspot_buttons.get(id) as Button


func get_hotspot_ids() -> Array[String]:
	return STATION_ORDER.duplicate()


func get_open_panel() -> String:
	return _open_panel


func is_panel_open() -> bool:
	return _open_panel != ""


func get_panel_title_text() -> String:
	return _panel_title.text if _panel_title != null else ""


func get_panel_eyebrow_text() -> String:
	return _panel_eyebrow.text if _panel_eyebrow != null else ""


func get_back_button() -> Button:
	return _back_button


func get_settings_button() -> Button:
	return _settings_button


func get_panel_close_button() -> Button:
	return _panel_close_button


func get_selected_mission_id() -> String:
	return _selected_level_id


func get_selected_unit_id() -> String:
	return _selected_unit_id


func get_start_mission_button() -> Button:
	return _start_mission_button


func get_resume_checkpoint_button() -> Button:
	return _resume_checkpoint_button


func get_mission_button(level_id: String) -> Button:
	return _mission_buttons.get(level_id) as Button


func get_unit_card(type_id: String) -> Button:
	return _unit_buttons.get(type_id) as Button


func get_panel_node() -> PanelContainer:
	return _panel


func get_top_bar() -> PanelContainer:
	return _top_bar


func get_progress_text() -> String:
	return _progress_value_label.text if _progress_value_label != null else ""


func get_slot_text() -> String:
	return _slot_value_label.text if _slot_value_label != null else ""


func is_checkpoint_chip_visible() -> bool:
	return _checkpoint_chip != null and _checkpoint_chip.visible


func get_checkpoint_text() -> String:
	return _checkpoint_value_label.text if _checkpoint_value_label != null else ""


func get_hint_text() -> String:
	return _hint_label.text if _hint_label != null else ""


func get_panel_text() -> String:
	if _panel == null or not _panel.visible:
		return ""
	return _collect_label_text(_panel)


func _collect_label_text(node: Node) -> String:
	var out := ""
	if node is Label:
		out += (node as Label).text + "\n"
	for child in node.get_children():
		out += _collect_label_text(child)
	return out


func get_hotspot_center(id: String) -> Vector2:
	var btn := _hotspot_buttons.get(id) as Button
	if btn == null:
		return Vector2.ZERO
	return btn.position + btn.size * 0.5
