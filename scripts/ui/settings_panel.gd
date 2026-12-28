class_name SettingsPanel
extends CanvasLayer
## Einstellungsfenster im Design des Spiels (Tabs links, Inhalt rechts, Fußleiste mit
## Standardwerte / Abbrechen / Übernehmen). Arbeitet mit einem Entwurf: Grafik-, Kamera-,
## Komfort- und Sound-Änderungen werden zur Live-Vorschau gemeldet (preview_changed),
## „Übernehmen“ meldet den Entwurf an Game (applied), „Abbrechen“ verwirft ihn.
##
## Grafikprofile (Sehr niedrig … Ultra) setzen alle Profilwerte gleichzeitig. Sobald eine
## Einzeloption abweicht, steht das Profil auf „Benutzerdefiniert“. Anzeige-Einstellungen
## (Auflösung, Fenstermodus) werden erst nach Bestätigung dauerhaft übernommen (Game).

signal applied(next: Dictionary)
signal cancelled
signal return_to_menu_requested
signal preview_changed(next: Dictionary)

const PANEL_W := 920.0
const PANEL_H := 752.0
const TABS_WIDTH := 178.0

const TABS := [
	{"id": "display", "icon": "▣", "label": "Anzeige"},
	{"id": "quality", "icon": "◈", "label": "Grafikqualität"},
	{"id": "advanced", "icon": "⚙", "label": "Erweiterte Grafik"},
	{"id": "sound", "icon": "♪", "label": "Sound"},
	{"id": "keys", "icon": "⌨", "label": "Steuerung"},
	{"id": "camera", "icon": "◎", "label": "Kamera"},
	{"id": "gameplay", "icon": "✦", "label": "Gameplay"},
	{"id": "a11y", "icon": "◉", "label": "Barrierefreiheit"},
]

const OPTION_SETS := {
	"display_mode": {"labels": ["Fenster", "Randloses Fenster", "Vollbild"], "values": ["window", "borderless", "full"]},
	"quality": {"labels": ["Sehr niedrig", "Niedrig", "Mittel", "Hoch", "Ultra", "Benutzerdefiniert"], "values": ["very_low", "low", "medium", "high", "ultra", "custom"]},
	"scaling_mode": {"labels": ["Bilinear", "FSR 1.0", "FSR 2.2"], "values": ["bilinear", "fsr1", "fsr2"]},
	"aa": {"labels": ["Aus", "FXAA", "MSAA 2×", "MSAA 4×", "MSAA 8×", "TAA"], "values": ["off", "fxaa", "msaa2", "msaa4", "msaa8", "taa"]},
	"scaling": {"labels": ["50 %", "59 %", "67 %", "77 %", "85 %", "100 %", "125 % (Supersampling)", "150 % (Supersampling)"], "values": [0.5, 0.59, 0.67, 0.77, 0.85, 1.0, 1.25, 1.5]},
	"shadows": {"labels": ["Aus", "Niedrig", "Mittel", "Hoch", "Ultra"], "values": ["off", "low", "medium", "high", "ultra"]},
	"ssao": {"labels": ["Aus", "Niedrig", "Mittel", "Hoch", "Ultra"], "values": ["off", "low", "medium", "high", "ultra"]},
	"glow": {"labels": ["Aus", "An"], "values": [false, true]},
	"fog": {"labels": ["Aus", "Niedrig", "Mittel", "Hoch"], "values": ["off", "low", "medium", "high"]},
	"texture_filter": {"labels": ["Niedrig (Bilinear)", "Mittel (Trilinear)", "Hoch (Anisotrop)"], "values": ["bilinear", "trilinear", "aniso"]},
	"aniso": {"labels": ["2× (Neustart)", "4× (Neustart)", "8× (Neustart)", "16× (Neustart)"], "values": ["2x", "4x", "8x", "16x"]},
	"particles": {"labels": ["Niedrig", "Mittel", "Hoch", "Ultra"], "values": ["low", "medium", "high", "ultra"]},
	"snow": {"labels": ["Aus", "Wenig", "Normal", "Viel"], "values": ["off", "low", "normal", "high"]},
	"env_detail": {"labels": ["Niedrig", "Mittel", "Hoch", "Ultra"], "values": ["low", "medium", "high", "ultra"]},
	"decor": {"labels": ["Niedrig", "Mittel", "Hoch", "Ultra"], "values": ["low", "medium", "high", "ultra"]},
	"tonemap": {"labels": ["ACES (Standard)", "AgX (weiche Lichter)", "Filmic (flacher)"], "values": ["aces", "agx", "filmic"]},
	"height_fog": {"labels": ["Aus", "Niedrig", "Mittel", "Hoch"], "values": ["off", "low", "medium", "high"]},
	"ssr": {"labels": ["Aus", "Niedrig", "Mittel", "Hoch"], "values": ["off", "low", "medium", "high"]},
	"fps_limit": {"labels": ["Unbegrenzt", "30 fps", "60 fps", "90 fps", "120 fps", "144 fps", "165 fps", "240 fps"], "values": [0, 30, 60, 90, 120, 144, 165, 240]},
	"default_speed": {"labels": ["1× (Normal)", "2×", "3×", "4×"], "values": [1, 2, 3, 4]},
	"prep_time": {"labels": ["5 s", "10 s", "15 s", "20 s"], "values": [5, 10, 15, 20]},
}

const SWITCH_SECTION := {
	"vsync": "graphics",
	"glow": "graphics",
	"debanding": "graphics",
	"mute": "sound",
	"mute_music": "sound",
	"mute_ambience": "sound",
	"inertia": "camera",
	"invert_x": "camera",
	"invert_y": "camera",
	"invert_zoom": "camera",
	"auto_start_new": "gameplay",
	"pause_on_blur": "gameplay",
	"show_all_hp": "gameplay",
	"show_damage_numbers": "gameplay",
	"screen_shake": "gameplay",
	"show_tooltips": "gameplay",
	"show_hints": "gameplay",
	"confirm_dialogs": "gameplay",
	"show_fps": "gameplay",
	"situation_expanded": "gameplay",
	"reduce_motion": "a11y",
	"high_contrast": "a11y",
}

const SELECT_SECTION := {
	"default_speed": "gameplay",
	"prep_time": "gameplay",
}

const QUALITY_HINTS := {
	"very_low": "Sehr niedrig: 50 % 3D-Auflösung, keine Kantenglättung, keine Schatten, kein SSAO, kein Glow, bilineare Texturen, minimale Partikel/Schnee/Umgebungsdetails, geringe Dekorationssichtweite, kein Bodendunst, keine Spiegelungen. Für sehr schwache Hardware.",
	"low": "Niedrig: 67 % 3D-Auflösung, kein AA, niedrige Schatten, kein SSAO, weniger Partikel/Schnee, geringe Dekorationssichtweite, kein Bodendunst, keine Spiegelungen. Deutlich schneller, weicheres Bild.",
	"medium": "Mittel: 85 % 3D-Auflösung, FXAA, mittlere Schatten (2 Stufen), leichtes SSAO, normale Partikel, Banding-Glättung an, mittlere Umgebungsdetails. Ausgewogener Kompromiss.",
	"high": "Hoch (Standard): volle 3D-Auflösung, FXAA, weiche Schatten in 4 Stufen bis 95 m, voller Schnee und volle Partikel, SSAO aus, Banding-Glättung an, leichter Bodendunst und leichte Spiegelungen (SSR) auf dem Eis.",
	"ultra": "Ultra: 125 % Supersampling, MSAA 4×, Ultra-Schatten (4 Stufen, 120 m, 8192er-Atlas), SSAO hoch, anisotrope Texturen, mehr Partikel und Schnee, Bodendunst und Spiegelungen hoch. Höchste Qualität, deutlich mehr GPU-Last.",
	"custom": "Benutzerdefiniert: eigene Mischung aus Kantenglättung, 3D-Auflösung, Schatten, Nachbearbeitung und Effekten. Eine Voreinstellung oben setzt alles zurück.",
}

const MSG_RETURN_CONFIRM := "Die laufende Schlacht geht verloren und wird nicht gespeichert. Zum Hauptmenü zurückkehren?"

var _settings: GameSettings = null
var _draft: Dictionary = {}
var _open: bool = false
var _from_menu: bool = true
var _active_tab: String = ""
var _capturing_action: String = ""
var _tween: Tween = null

var _root: Control
var _panel: PanelContainer
var _context_label: Label
var _close_button: Button
var _scroll: ScrollContainer
var _notice_label: Label
var _reset_button: Button
var _cancel_button: Button
var _apply_button: Button
var _display_reset_button: Button
var _tab_buttons: Dictionary = {}
var _tab_panes: Dictionary = {}

var _selects: Dictionary = {}
var _sliders: Dictionary = {}
var _switches: Dictionary = {}
var _quality_hint: Label

var _key_buttons: Dictionary = {}
var _conflict_label: Label
var _keys_reset_button: Button

var _return_margin: MarginContainer
var _return_button: Button
var _confirm: ConfirmDialog
var _sound_test_button: Button


func _ready() -> void:
	layer = 62
	_build()
	_root.visible = false


# --- Öffentliche Steuerung ----------------------------------------------------

func open(settings: GameSettings, from_menu: bool, in_game: bool) -> void:
	if not is_inside_tree():
		return
	_settings = settings
	_draft = settings.data.duplicate(true)
	# Beim Öffnen mit einem Profil: Einzeloptionen auf dessen Werte bringen.
	var draft_quality := str(_draft["graphics"].get("quality", "high"))
	if GameSettings.QUALITY_PRESETS.has(draft_quality):
		GameSettings.apply_quality_preset(_draft["graphics"], draft_quality)
	_from_menu = from_menu
	_capturing_action = ""
	_context_label.text = "Hauptmenü" if from_menu else "Laufende Schlacht · pausiert"
	_return_margin.visible = in_game and not from_menu
	_set_notice("")
	_set_conflict("", false)
	_fill_ui()
	select_tab("display")
	_confirm.close()
	_open = true
	_root.visible = true
	_layout_panel()
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_root.modulate.a = 0.0
	_panel.pivot_offset = _panel.custom_minimum_size * 0.5
	_panel.scale = Vector2(0.992, 0.992)
	if is_inside_tree():
		_tween = create_tween()
		_tween.set_ignore_time_scale(true)
		_tween.set_parallel(true)
		_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_tween.tween_property(_root, "modulate:a", 1.0, 0.16)
		_tween.tween_property(_panel, "scale", Vector2.ONE, 0.16)
		_close_button.grab_focus.call_deferred()
	else:
		_root.modulate.a = 1.0
		_panel.scale = Vector2.ONE


func close() -> void:
	if not _open:
		return
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_capturing_action = ""
	_confirm.close()
	_open = false
	_root.visible = false
	_root.modulate.a = 1.0
	_panel.scale = Vector2.ONE


func is_open() -> bool:
	return _open


func get_draft() -> Dictionary:
	return _draft


# --- Getter für Tests ---------------------------------------------------------

func get_active_tab() -> String:
	return _active_tab


func get_context_text() -> String:
	return _context_label.text


func get_notice_text() -> String:
	return _notice_label.text


func get_conflict_text() -> String:
	return _conflict_label.text


func get_quality_hint_text() -> String:
	return _quality_hint.text if _quality_hint != null else ""


func is_return_box_visible() -> bool:
	return _return_margin.visible


func get_select(key: String) -> OptionButton:
	var entry: Dictionary = _selects.get(key, {})
	return entry.get("control", null)


func get_slider(key: String) -> HSlider:
	var entry: Dictionary = _sliders.get(key, {})
	return entry.get("control", null)


func get_slider_value_text(key: String) -> String:
	var entry: Dictionary = _sliders.get(key, {})
	var label: Label = entry.get("value_label", null)
	return label.text if label != null else ""


func get_switch(key: String) -> SwitchButton:
	return _switches.get(key, null)


func get_key_button(action_id: String) -> Button:
	return _key_buttons.get(action_id, null)


func get_confirm() -> ConfirmDialog:
	return _confirm


func get_tab_button(id: String) -> Button:
	var entry: Dictionary = _tab_buttons.get(id, {})
	return entry.get("button", null)


func get_sound_test_button() -> Button:
	return _sound_test_button


func get_display_reset_button() -> Button:
	return _display_reset_button


func is_pane_visible(id: String) -> bool:
	var pane: Control = _tab_panes.get(id, null)
	return pane != null and pane.visible


# --- Aktionen (auch für Tests) ------------------------------------------------

func select_tab(id: String) -> void:
	if not _tab_panes.has(id):
		return
	if _capturing_action != "":
		_cancel_key_capture()
	_active_tab = id
	for tab_id in _tab_buttons:
		_style_tab(tab_id, tab_id == id)
	for pane_id in _tab_panes:
		_tab_panes[pane_id].visible = pane_id == id
	if _scroll != null:
		_scroll.scroll_vertical = 0


func press_apply() -> void:
	_on_apply_pressed()


func press_cancel() -> void:
	_on_cancel_pressed()


func press_reset() -> void:
	_on_reset_pressed()


func press_reset_display() -> void:
	_on_reset_display_pressed()


func press_return_to_menu() -> void:
	if _return_button != null and not _return_button.disabled:
		_return_button.pressed.emit()


func press_reset_keys() -> void:
	_reset_keys_defaults()


func start_key_capture(action_id: String) -> void:
	_start_key_capture(action_id)


func press_key_for_capture(keycode: int) -> void:
	var event := InputEventKey.new()
	event.keycode = keycode as Key
	event.pressed = true
	_input(event)


func cancel_key_capture() -> void:
	_cancel_key_capture()


func get_capturing_action() -> String:
	return _capturing_action


# --- Aufbau -------------------------------------------------------------------

func _build() -> void:
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.theme = UIStyle.build_theme()
	add_child(_root)
	_root.resized.connect(_layout_panel)

	var dim := ColorRect.new()
	dim.color = Color(3.0 / 255.0, 8.0 / 255.0, 15.0 / 255.0, 0.64)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(center)

	_panel = PanelContainer.new()
	_panel.name = "Panel"
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.add_theme_stylebox_override("panel", UIStyle.holo_sheet_box(UIStyle.EMBER, 16.0))
	center.add_child(_panel)
	var panel_col := VBoxContainer.new()
	panel_col.add_theme_constant_override("separation", 0)
	_panel.add_child(panel_col)

	# Kopf: Ember-Kante, Titelblock, Kontext und Schließen.
	var head_margin := MarginContainer.new()
	head_margin.add_theme_constant_override("margin_left", 18)
	head_margin.add_theme_constant_override("margin_right", 12)
	head_margin.add_theme_constant_override("margin_top", 11)
	head_margin.add_theme_constant_override("margin_bottom", 9)
	panel_col.add_child(head_margin)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	head_margin.add_child(head)
	var accent_bar := ColorRect.new()
	accent_bar.color = UIStyle.EMBER
	accent_bar.custom_minimum_size = Vector2(3, 32)
	accent_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	accent_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(accent_bar)
	var title_col := VBoxContainer.new()
	title_col.add_theme_constant_override("separation", -2)
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(title_col)
	var head_eyebrow := UIStyle.eyebrow("Konfiguration", UIStyle.HOLO_SOFT)
	head_eyebrow.add_theme_font_size_override("font_size", 9)
	title_col.add_child(head_eyebrow)
	title_col.add_child(UIStyle.label("Einstellungen", 21, UIStyle.TEXT_BRIGHT, 700, true, false, 0.4))
	_context_label = UIStyle.label("Hauptmenü", 11, UIStyle.MUTED, 400, false, false, 0.35)
	_context_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_context_label)
	_close_button = _make_icon_button("✕", "Schließen (Esc)")
	_close_button.pressed.connect(_on_cancel_pressed)
	head.add_child(_close_button)

	panel_col.add_child(_make_divider(Color(0.62, 0.82, 1.0, 0.14)))

	# Körper: ruhige Reiterleiste + Inhalt
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 0)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel_col.add_child(body)

	var tabs_panel := PanelContainer.new()
	tabs_panel.custom_minimum_size = Vector2(TABS_WIDTH, 0)
	tabs_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs_panel.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.flat_box(Color(4.0 / 255.0, 9.0 / 255.0, 16.0 / 255.0, 0.36), 0.0), 9, 10, 9, 10))
	body.add_child(tabs_panel)
	var tabs_col := VBoxContainer.new()
	tabs_col.add_theme_constant_override("separation", 2)
	tabs_panel.add_child(tabs_col)
	for i in TABS.size():
		if i == 0 or i == 3 or i == 4 or i == 6:
			var group_titles := {0: "Darstellung", 3: "Audio", 4: "Steuerung", 6: "Spiel"}
			var group_pad := MarginContainer.new()
			group_pad.add_theme_constant_override("margin_top", 0 if i == 0 else 7)
			group_pad.add_theme_constant_override("margin_left", 4)
			group_pad.add_theme_constant_override("margin_bottom", 1)
			group_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var group_label := UIStyle.label(str(group_titles[i]), 8, Color(0.62, 0.72, 0.82, 0.55), 700, false, true, 1.0)
			group_pad.add_child(group_label)
			tabs_col.add_child(group_pad)
		var tab: Dictionary = TABS[i]
		tabs_col.add_child(_make_tab_button(str(tab["id"]), "%02d" % (i + 1), str(tab["label"])))
	var tabs_spacer := Control.new()
	tabs_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tabs_col.add_child(tabs_spacer)
	body.add_child(_make_vertical_divider(Color(0.62, 0.82, 1.0, 0.12)))

	_scroll = ScrollContainer.new()
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_scroll.follow_focus = true
	body.add_child(_scroll)
	var content_margin := MarginContainer.new()
	content_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_margin.add_theme_constant_override("margin_left", 18)
	content_margin.add_theme_constant_override("margin_right", 18)
	content_margin.add_theme_constant_override("margin_top", 11)
	content_margin.add_theme_constant_override("margin_bottom", 16)
	_scroll.add_child(content_margin)
	var panes_root := VBoxContainer.new()
	panes_root.add_theme_constant_override("separation", 0)
	panes_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_margin.add_child(panes_root)
	_build_display_pane(panes_root)
	_build_quality_pane(panes_root)
	_build_advanced_pane(panes_root)
	_build_sound_pane(panes_root)
	_build_keys_pane(panes_root)
	_build_camera_pane(panes_root)
	_build_gameplay_pane(panes_root)
	_build_a11y_pane(panes_root)

	panel_col.add_child(_make_divider(Color(0.62, 0.82, 1.0, 0.14)))

	# Fuß: flache Leiste mit Ember-Bestätigung.
	var foot := PanelContainer.new()
	foot.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.flat_box(Color(5.0 / 255.0, 11.0 / 255.0, 19.0 / 255.0, 0.55), 0.0), 14, 8, 14, 8))
	panel_col.add_child(foot)
	var foot_row := HBoxContainer.new()
	foot_row.add_theme_constant_override("separation", 7)
	foot.add_child(foot_row)
	_reset_button = _make_btn("Standardwerte", "ghost", 11, 6, 11)
	_reset_button.pressed.connect(_on_reset_pressed)
	foot_row.add_child(_reset_button)
	_notice_label = UIStyle.label("", 11, UIStyle.EYEBROW)
	_notice_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_notice_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_notice_label.clip_text = true
	foot_row.add_child(_notice_label)
	_cancel_button = _make_btn("Abbrechen", "ghost", 13, 6, 12)
	_cancel_button.pressed.connect(_on_cancel_pressed)
	foot_row.add_child(_cancel_button)
	_apply_button = _make_btn("Übernehmen", "primary", 16, 6, 12)
	_apply_button.add_theme_color_override("font_color", UIStyle.SIGNAL_INK)
	_apply_button.add_theme_color_override("font_hover_color", UIStyle.SIGNAL_INK)
	_apply_button.add_theme_color_override("font_pressed_color", UIStyle.SIGNAL_INK)
	_apply_button.add_theme_color_override("font_focus_color", UIStyle.SIGNAL_INK)
	_apply_button.add_theme_color_override("font_disabled_color", UIStyle.SIGNAL_INK)
	_apply_button.pressed.connect(_on_apply_pressed)
	foot_row.add_child(_apply_button)

	_confirm = ConfirmDialog.new()
	_confirm.name = "ConfirmReturn"
	add_child(_confirm)
	_confirm.confirmed.connect(func() -> void: return_to_menu_requested.emit())


func _build_display_pane(parent: VBoxContainer) -> void:
	var pane := _make_pane("display")
	parent.add_child(pane)
	pane.add_child(_make_intro("Fensterdarstellung, Auflösung, V-Sync, Bildrate und GUI-Größe. Auflösung und Darstellungsmodus werden beim Übernehmen zur Bestätigung vorübergehend aktiviert; ohne Bestätigung kehrt das Spiel automatisch zur vorherigen Einstellung zurück."))
	_add_section(pane, "Anzeige")
	_add_resolution_row(pane)
	_add_option_row(pane, "display_mode", "Darstellungsmodus", "Fenster, randloses Fenster (rahmenlos, bildschirmfüllend) oder Vollbild.")
	_add_switch_row(pane, "vsync", "V-Sync", "Gleicht die Bildrate an den Bildschirm an. Verhindert Bildrisse, kann Eingaben aber leicht verzögern. Wirkt sofort.")
	_add_option_row(pane, "fps_limit", "FPS-Limit", "Obergrenze der Bilder pro Sekunde. „Unbegrenzt“ überlässt die Bildrate dem Bildschirm bzw. V-Sync. Wirkt sofort.")
	_add_section(pane, "Oberfläche")
	_add_slider_row(pane, "ui_scale", "GUI-Größe (UI-Skalierung)", "Skaliert sämtliche Menüs, das HUD und die Einstellungen (80–140 %). Die 3D-Welt und die Auflösung bleiben unverändert. Wirkt sofort zur Vorschau.", 80.0, 140.0, 5.0, "%", "a11y")
	_add_section(pane, "Diagnose")
	_add_switch_row(pane, "show_fps", "FPS-Anzeige", "Zeigt die aktuelle Bildrate als kompaktes Modul in der Statusleiste des HUD an. Reine Anzeige – Schaden, Tempo und Balance bleiben unverändert.")
	_add_section(pane, "Standard")
	_add_display_reset_row(pane)


func _build_quality_pane(parent: VBoxContainer) -> void:
	var pane := _make_pane("quality")
	parent.add_child(pane)
	pane.add_child(_make_intro("Grafikprofil und die wichtigsten Qualitätsstufen. Jedes Profil setzt alle Grafikwerte gleichzeitig; sobald eine Einzeloption abweicht, steht das Profil auf „Benutzerdefiniert“. Änderungen wirken sofort zur Vorschau."))
	_add_section(pane, "Profil")
	_add_option_row(pane, "quality", "Grafikprofil", "Voreinstellung für Auflösung, Kantenglättung, Schatten, Nachbearbeitung, Texturen und Effekte.")
	_add_quality_hint(pane)
	_add_section(pane, "Bild und Kanten")
	_add_option_row(pane, "scaling", "3D-Renderauflösung", "Interne Auflösung der 3D-Welt (die Oberfläche bleibt immer in voller Auflösung). Unter 100 % wird das Bild weicher, über 100 % (Supersampling) schärfer und teurer.")
	_add_option_row(pane, "scaling_mode", "Skalierungsmodus", "Bilinear (einfach), FSR 1.0 oder FSR 2.2 (hochwertige Kantenrekonstruktion bei niedriger Renderauflösung).")
	_add_option_row(pane, "aa", "Kantenglättung", "Glättet Kanten. FXAA kostet fast nichts, MSAA 2×/4×/8× belastet die GPU deutlich stärker, TAA nutzt zeitliche Glättung. Verfahren schließen sich gegenseitig aus.")
	_add_switch_row(pane, "debanding", "Banding glätten (Debanding)", "Dithering gegen sichtbare Farbstufen in Himmels- und Nebelverläufen. Kostet praktisch keine Leistung.")
	_add_section(pane, "Schatten und Umgebung")
	_add_option_row(pane, "shadows", "Schattenqualität", "Auflösung des Schattenatlas, Reichweite, Filterung und Anzahl der Schattenstufen (Cascades). „Aus“ spart am meisten.")
	_add_option_row(pane, "ssao", "Umgebungsverdeckung (SSAO)", "Weiche Kontaktschatten in Ecken und Ritzen mit eigener Qualitätsstufe. Kostet spürbar Leistung.")
	_add_option_row(pane, "ssr", "Spiegelungen (SSR)", "Bildschirmraumreflexionen auf blankem Eis und in den Fahrspuren der Straße. Höhere Stufen spiegeln weiter und feiner; kostet GPU-Zeit.")


func _build_advanced_pane(parent: VBoxContainer) -> void:
	var pane := _make_pane("advanced")
	parent.add_child(pane)
	pane.add_child(_make_intro("Nachbearbeitung, Texturen, Effekte und Umgebung. Alle Optionen wirken sofort zur Vorschau; nur die Anisotropie-Stärke benötigt einen Neustart."))
	_add_section(pane, "Nachbearbeitung")
	_add_option_row(pane, "glow", "Leuchteffekte (Glow)", "Weicher Schein um helle Lichter, Triebwerke und Funken.")
	_add_option_row(pane, "tonemap", "Farbwiedergabe (Tonemapping)", "ACES (Standard, kräftig), AgX (weichere Lichter, weniger Übersättigung) oder Filmic (flacherer Kontrast). Rein Nachbearbeitung.")
	_add_option_row(pane, "fog", "Nebel / Dunst", "Dichte des exponentiellen Hoth-Dunsts. Weniger Nebel = klarere Sicht, aber weniger Tiefe.")
	_add_option_row(pane, "height_fog", "Bodendunst (Höhennebel)", "Zusätzlicher Dunst, der in Bodennähe dichter ist – Senken, Straßen und Hügel bekommen mehr Tiefe. Wirkt nur auf Hoth, nicht im Weltraum-Menü.")
	_add_section(pane, "Texturen")
	_add_option_row(pane, "texture_filter", "Texturfilterqualität", "Filter der Standard-Materialien: Bilinear (ohne Mipmaps), Trilinear (mit Mipmaps) oder Anisotrop (schärfste Texturen in flachen Winkeln).")
	_add_option_row(pane, "aniso", "Anisotrope Filterung", "Stärke der anisotropen Filterung (2×/4×/8×/16×). Godot übernimmt die Stärke nur beim Start – Änderung wirkt nach Neustart. Die An/Aus-Wahl steckt in der Texturfilterqualität.")
	_add_section(pane, "Effekte und Umgebung")
	_add_option_row(pane, "particles", "Partikelqualität (Kampf)", "Menge der Funken, Glut, Rauch- und Trümmerpartikel bei Explosionen und Treffern. Rein optisch – Schaden und Treffererkennung bleiben unverändert.")
	_add_option_row(pane, "snow", "Schneefall", "Menge der Schneeflocken vor der Szene und des treibenden 3D-Schnees.")
	_add_option_row(pane, "env_detail", "Umgebungsdetailqualität", "Dichte von Eiskristallstaub und treibendem 3D-Schnee sowie Faktor für die Schneemenge des Overlays.")
	_add_option_row(pane, "decor", "Dekorationssichtweite", "Wie weit die ferne Dekoration (Sternenzerstörer) gezeichnet wird. Im Hauptmenü bleibt die Raumkulisse immer vollständig sichtbar.")
	_add_section(pane, "Nicht verwendet")
	pane.add_child(_make_note("Die Szenen nutzen weder SSIL, noch volumetrischen Nebel, Tiefenunschärfe oder Bewegungsunschärfe – dafür gibt es bewusst keine Optionen. Ein LOD-System ist nicht implementiert; die Dekorationssichtweite übernimmt diese Aufgabe."))


func _build_sound_pane(parent: VBoxContainer) -> void:
	var pane := _make_pane("sound")
	parent.add_child(pane)
	pane.add_child(_make_intro("Die Regler steuern die Audio-Busse des Soundsystems live zur Vorschau: Master, Musik, Umgebung, Waffen, Explosionen, Einheiten, Gegner und Benutzeroberfläche. „Übernehmen“ speichert sie dauerhaft, „Abbrechen“ stellt die alten Werte wieder her. Musik und Umgebung lassen sich zusätzlich einzeln abschalten."))
	_add_section(pane, "Lautstärke")
	_add_slider_row(pane, "master", "Gesamtlautstärke", "Master-Bus: wirkt auf alle übrigen Busse zusammen.", 0.0, 100.0, 1.0, "%", "sound")
	_add_slider_row(pane, "music", "Musik", "Music-Bus: Menü-, Kampagnen-, Gameplay-, Kampf-, Boss-, Sieges- und Niederlagenmusik.", 0.0, 100.0, 1.0, "%", "sound")
	_add_slider_row(pane, "ambience", "Umgebung", "Ambience-Bus: Wind, Böen, Schneesturm, Tiefe, Generator, Radar und ferne Schiffe.", 0.0, 100.0, 1.0, "%", "sound")
	_add_slider_row(pane, "weapons", "Waffen", "Weapons-Bus: Blaster, Ionenwaffen, Lichtschwerter, Projektile und Einschläge.", 0.0, 100.0, 1.0, "%", "sound")
	_add_slider_row(pane, "explosions", "Explosionen", "Explosions-Bus: Flächenschaden, Artillerie-, Lichtschwert- und Gegnerexplosionen.", 0.0, 100.0, 1.0, "%", "sound")
	_add_slider_row(pane, "units", "Einheiten", "Units-Bus: Lichtschwert-Brummen der Jedi und ihre Waffenmechanik.", 0.0, 100.0, 1.0, "%", "sound")
	_add_slider_row(pane, "enemies", "Gegner", "Enemies-Bus: Schritte, Rüstung, Motoren, Treffer und Tod von Sturmtruppen, AT-ST und AT-AT.", 0.0, 100.0, 1.0, "%", "sound")
	_add_slider_row(pane, "ui", "Benutzeroberfläche", "UI-Bus: Klicks, Hover, Menüs, Dialoge, Schieberegler, Credit-Töne und Ereignis-Stinger.", 0.0, 100.0, 1.0, "%", "sound")
	_add_section(pane, "Stummschaltung")
	_add_switch_row(pane, "mute", "Ton stumm schalten", "Schaltet den Master-Bus stumm (Taste M).")
	_add_switch_row(pane, "mute_music", "Musik deaktivieren", "Schaltet nur den Musik-Bus stumm – Umgebung und Effekte laufen weiter.")
	_add_switch_row(pane, "mute_ambience", "Umgebung deaktivieren", "Schaltet nur den Umgebungs-Bus stumm – Musik und Effekte laufen weiter.")
	_add_section(pane, "Test")
	_sound_test_button = _make_btn("Testton abspielen", "ghost", 11, 5, 11)
	_sound_test_button.pressed.connect(_on_sound_test_pressed)
	_add_row(pane, "Test-Sound", "Spielt einen kurzen Testton über den aktuellen Einstellungs-Entwurf (Bus Benutzeroberfläche) ab.", _sound_test_button)


func _build_keys_pane(parent: VBoxContainer) -> void:
	var pane := _make_pane("keys")
	parent.add_child(pane)
	pane.add_child(_make_intro("Klicke auf die Taste eines Befehls und drücke dann die neue Taste. Esc bricht die Aufnahme ab. Belegte Tasten werden nicht doppelt vergeben; Konflikte werden unten gemeldet. Pfeiltasten bleiben zusätzlich für die Kamera belegt."))
	_add_section(pane, "Befehle")
	var key_list := VBoxContainer.new()
	key_list.add_theme_constant_override("separation", 0)
	pane.add_child(key_list)
	for action in GameSettings.ACTIONS:
		key_list.add_child(_make_key_row(str(action["id"]), str(action["label"]), str(action["desc"])))
	_conflict_label = UIStyle.label("", 12, UIStyle.SET_DESC)
	_conflict_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_conflict_label.custom_minimum_size = Vector2(0, 17)
	_conflict_label.add_theme_constant_override("line_spacing", 2)
	var conflict_margin := MarginContainer.new()
	conflict_margin.add_theme_constant_override("margin_top", 10)
	conflict_margin.add_child(_conflict_label)
	pane.add_child(conflict_margin)
	var actions_margin := MarginContainer.new()
	actions_margin.add_theme_constant_override("margin_top", 12)
	pane.add_child(actions_margin)
	var actions_row := HBoxContainer.new()
	actions_row.add_theme_constant_override("separation", 8)
	actions_margin.add_child(actions_row)
	_keys_reset_button = _make_btn("Standardbelegung wiederherstellen", "ghost", 11, 5, 11)
	_keys_reset_button.pressed.connect(_reset_keys_defaults)
	actions_row.add_child(_keys_reset_button)


func _build_camera_pane(parent: VBoxContainer) -> void:
	var pane := _make_pane("camera")
	parent.add_child(pane)
	pane.add_child(_make_intro("Kamera-Empfindlichkeit, Rotations- und Zoomtempo, Trägheit und Achsen. Änderungen wirken sofort zur Vorschau; die Standardwerte entsprechen dem bisherigen Spielgefühl."))
	_add_section(pane, "Geschwindigkeit")
	_add_slider_row(pane, "sensitivity", "Maus-Empfindlichkeit", "Geschwindigkeit beim Drehen und Kippen mit Maus oder Tasten.", 40.0, 180.0, 5.0, "%", "camera")
	_add_slider_row(pane, "rotate_speed", "Rotationsgeschwindigkeit", "Tempo beim Drehen und Kippen der Kamera (Maus und Tasten Q/E/R/F).", 50.0, 200.0, 5.0, "%", "camera")
	_add_slider_row(pane, "zoom_speed", "Zoomgeschwindigkeit", "Stärke jedes Mausrad-Schritts beim Zoomen.", 50.0, 200.0, 5.0, "%", "camera")
	_add_section(pane, "Verhalten")
	_add_switch_row(pane, "inertia", "Kamera-Trägheit", "Die Kamera läuft nach dem Ziehen kurz weich nach.")
	_add_switch_row(pane, "invert_x", "Horizontale Achse umkehren", "Dreht die Drehrichtung der Kamera um (Ziehen und Q/E).")
	_add_switch_row(pane, "invert_y", "Vertikale Achse umkehren", "Dreht die Kipprichtung der Kamera um (Ziehen und R/F).")
	_add_switch_row(pane, "invert_zoom", "Zoomrichtung umkehren", "Dreht die Mausrad-Richtung um: Mausrad nach oben zoomt dann aus der Szene heraus.")


func _build_gameplay_pane(parent: VBoxContainer) -> void:
	var pane := _make_pane("gameplay")
	parent.add_child(pane)
	pane.add_child(_make_intro("Spielablauf, Anzeigen, Bildschirmbewegung und Dialoge. Alle Optionen sind reine Anzeige- oder Bedienvoreinstellungen und ändern weder Schaden noch Balance."))
	_add_section(pane, "Spielablauf")
	_add_option_row(pane, "default_speed", "Standard-Spielgeschwindigkeit", "Tempo, mit dem eine neue Schlacht startet (jederzeit im HUD änderbar).", "gameplay")
	_add_option_row(pane, "prep_time", "Vorbereitungszeit zwischen Wellen", "Dauer des Autostart-Countdowns im Vorbereitungsfenster nach einer abgeschlossenen Welle (manueller Start ist jederzeit möglich).", "gameplay")
	_add_switch_row(pane, "auto_start_new", "Autostart für neue Partien", "Startet die nächste Welle in neuen Spielen automatisch nach kurzer Pause.")
	_add_switch_row(pane, "pause_on_blur", "Pause bei Fokusverlust", "Pausiert das Spiel, wenn das Fenster in den Hintergrund gerät.")
	_add_section(pane, "Anzeige und Hinweise")
	_add_switch_row(pane, "show_all_hp", "Lebensbalken immer anzeigen", "Zeigt auch bei unverletzten Gegnern einen Lebensbalken.")
	_add_switch_row(pane, "show_damage_numbers", "Schadenszahlen anzeigen", "Blendet bei Treffern die verursachte Schadenshöhe über dem Gegner ein. Reine Anzeige.")
	_add_switch_row(pane, "screen_shake", "Bildschirmwackeln", "Kurzes Wackeln bei Explosionen, Basisverlust und Bossabschüssen. Aus = ruhigeres Bild.")
	_add_switch_row(pane, "show_tooltips", "Tooltips anzeigen", "Einblendungen mit Erklärungen beim Überfahren von Schaltflächen.")
	_add_switch_row(pane, "show_hints", "Hinweise anzeigen", "Hilfetexte und Wellen-Hinweise im laufenden Spiel.")
	_add_switch_row(pane, "situation_expanded", "Einsatzlage ausgeklappt starten", "Zeigt Ziele, Routen und Ereignis im HUD nach jedem Schlachtstart sofort geöffnet (sonst eingeklappt; im Spiel über „Details“ umschaltbar).")
	_add_section(pane, "Dialoge")
	_add_switch_row(pane, "confirm_dialogs", "Bestätigungsdialoge", "Sicherheitsabfrage vor dem Verlassen einer laufenden Schlacht.")

	_return_margin = MarginContainer.new()
	_return_margin.add_theme_constant_override("margin_top", 12)
	_return_margin.visible = false
	pane.add_child(_return_margin)
	var return_box := PanelContainer.new()
	return_box.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.hud_inset_box(UIStyle.WARNING), 11, 8, 11, 8))
	_return_margin.add_child(return_box)
	var return_row := HBoxContainer.new()
	return_row.add_theme_constant_override("separation", 12)
	return_box.add_child(return_row)
	var return_text := VBoxContainer.new()
	return_text.add_theme_constant_override("separation", 1)
	return_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return_row.add_child(return_text)
	return_text.add_child(UIStyle.label("Aktuelle Schlacht verlassen", 12, UIStyle.RETURN_BOX_TITLE, 600))
	var return_desc := UIStyle.label("Die laufende Schlacht geht verloren und wird nicht gespeichert. Über „Neue Schlacht“ im Hauptmenü beginnst du von vorn.", 11, UIStyle.RETURN_BOX_TEXT)
	return_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return_desc.add_theme_constant_override("line_spacing", 2)
	return_text.add_child(return_desc)
	_return_button = _make_btn("Zurück zum Hauptmenü", "ghost", 11, 5, 11)
	_return_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_return_button.pressed.connect(_open_return_confirm)
	return_row.add_child(_return_button)


func _build_a11y_pane(parent: VBoxContainer) -> void:
	var pane := _make_pane("a11y")
	parent.add_child(pane)
	pane.add_child(_make_intro("Barrierefreiheit: reduzierte Bewegung und erhöhter Szenenkontrast. Beide Optionen wirken sofort zur Vorschau."))
	_add_section(pane, "Bewegung und Kontrast")
	_add_switch_row(pane, "reduce_motion", "Reduzierte Bewegung", "Stoppt die Kamerafahrt im Hauptmenü, überspringt Kamerafahrten sofort und schaltet das Bildschirmwackeln ab.")
	_add_switch_row(pane, "high_contrast", "Erhöhter Szenenkontrast", "Hebt Kontrast und Sättigung der 3D-Szene an, damit helle und dunkle Bereiche deutlicher trennen.")
	_add_section(pane, "Oberfläche")
	pane.add_child(_make_note("GUI-Größe (UI-Skalierung): Reiter „Anzeige“ → Abschnitt „Oberfläche“. Dort lässt sich die gesamte Oberfläche von 80 % bis 140 % skalieren."))


func _add_quality_hint(pane: VBoxContainer) -> void:
	_quality_hint = UIStyle.label("", 11, UIStyle.TEXT_SOFT)
	_quality_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quality_hint.add_theme_constant_override("line_spacing", 1)
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.hud_inset_box(), 10, 6, 10, 6))
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_quality_hint)
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_top", 3)
	pad.add_theme_constant_override("margin_bottom", 6)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(box)
	pane.add_child(pad)


func _make_note(text: String) -> Control:
	var label := UIStyle.label(text, 11, UIStyle.TEXT_SOFT)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_constant_override("line_spacing", 1)
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.hud_inset_box(), 10, 6, 10, 6))
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(label)
	return box


func _make_pane(id: String) -> VBoxContainer:
	var pane := VBoxContainer.new()
	pane.name = "Pane_" + id
	pane.add_theme_constant_override("separation", 0)
	pane.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pane.visible = false
	_tab_panes[id] = pane
	return pane


func _make_intro(text: String) -> MarginContainer:
	var label := UIStyle.label(text, 11, UIStyle.PANE_INTRO)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_constant_override("line_spacing", 1)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_bottom", 2)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(label)
	return margin


## Abschnitts-Überschrift mit Farbbalken und Trennlinie.
func _add_section(pane: VBoxContainer, title: String) -> void:
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_top", 12)
	pad.add_theme_constant_override("margin_bottom", 4)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pane.add_child(pad)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(row)
	var accent := ColorRect.new()
	accent.color = UIStyle.EMBER
	accent.custom_minimum_size = Vector2(2, 9)
	accent.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(accent)
	var head := UIStyle.label(title.to_upper(), 9, UIStyle.ICE, 700, false, false, 1.2)
	head.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(head)
	var line := _make_divider(UIStyle.DIVIDER)
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(line)


func _add_resolution_row(pane: VBoxContainer) -> void:
	var resolutions := GameSettings.available_resolutions()
	var labels: Array = []
	for res in resolutions:
		var size := GameSettings.resolution_size(res)
		labels.append("%d × %d" % [size.x, size.y])
	_add_option_row_with(pane, "resolution", "Auflösung", "Fenstergröße im Fenster- und randlosen Modus. Angeboten werden die üblichen Modi bis zur physischen Bildschirmgröße.", labels, resolutions)


func _add_option_row(pane: VBoxContainer, key: String, title: String, desc: String, section: String = "graphics") -> void:
	var set_def: Dictionary = OPTION_SETS[key]
	_add_option_row_with(pane, key, title, desc, set_def["labels"], set_def["values"], section)


func _add_option_row_with(pane: VBoxContainer, key: String, title: String, desc: String, labels: Array, values: Array, section: String = "graphics") -> void:
	var select := _make_select(labels, values)
	select.item_selected.connect(_on_select_changed.bind(key))
	select.tooltip_text = desc
	_selects[key] = {"control": select, "values": values, "section": section}
	_add_row(pane, title, desc, select)


func _add_slider_row(pane: VBoxContainer, key: String, title: String, desc: String, min_value: float, max_value: float, step: float, suffix: String, section: String) -> void:
	var slider := _make_slider(min_value, max_value, step)
	slider.tooltip_text = desc
	var value_label := UIStyle.label("0", 12, UIStyle.RANGE_VALUE)
	value_label.custom_minimum_size = Vector2(46, 0)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.add_child(slider)
	box.add_child(value_label)
	_sliders[key] = {"control": slider, "value_label": value_label, "suffix": suffix, "section": section}
	slider.value_changed.connect(_on_slider_changed.bind(key))
	_add_row(pane, title, desc, box)


func _add_switch_row(pane: VBoxContainer, key: String, title: String, desc: String) -> void:
	var switch := SwitchButton.new()
	switch.name = "Switch_" + key
	switch.tooltip_text = desc
	switch.toggled.connect(_on_switch_toggled.bind(key))
	_switches[key] = switch
	_add_row(pane, title, desc, switch)


func _add_display_reset_row(pane: VBoxContainer, _unused: String = "") -> void:
	_display_reset_button = _make_btn("Anzeige auf Standard zurücksetzen", "ghost", 11, 5, 11)
	_display_reset_button.pressed.connect(_on_reset_display_pressed)
	_add_row(pane, "Anzeige-Standard", "Setzt Auflösung, Darstellungsmodus, V-Sync und FPS-Limit auf die Standardwerte zurück (Fenster 1360 × 860, V-Sync an, unbegrenzt).", _display_reset_button)


func _add_row(pane: VBoxContainer, title: String, desc: String, control: Control) -> void:
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_top", 5)
	pad.add_theme_constant_override("margin_bottom", 5)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pane.add_child(pad)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(row)
	var text_col := VBoxContainer.new()
	text_col.add_theme_constant_override("separation", 1)
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(text_col)
	text_col.add_child(UIStyle.label(title, 13, UIStyle.TEXT, 500))
	var desc_label := UIStyle.label(desc, 10, UIStyle.SET_DESC)
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_label.add_theme_constant_override("line_spacing", 0)
	text_col.add_child(desc_label)
	control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(control)
	pane.add_child(_make_divider(UIStyle.ROW_DIVIDER))


func _make_select(labels: Array, values: Array) -> OptionButton:
	var select := OptionButton.new()
	select.custom_minimum_size = Vector2(200, 0)
	select.focus_mode = Control.FOCUS_ALL
	select.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	UIStyle.apply_button(select,
		UIStyle.padded(UIStyle.select_box(false), 9, 5, 26, 5),
		UIStyle.padded(UIStyle.select_box(true), 9, 5, 26, 5),
		UIStyle.padded(UIStyle.select_box(true), 9, 5, 26, 5),
		UIStyle.padded(UIStyle.select_box(false), 9, 5, 26, 5),
		UIStyle.TEXT, 12, 400, false, null, null, null, 5.0)
	for i in labels.size():
		select.add_item(str(labels[i]), i)
	var popup := select.get_popup()
	var popup_box := UIStyle.make_box(UIStyle.SELECT_BG, UIStyle.SELECT_BG, Color(0.62, 0.82, 1.0, 0.42), 0.0, 1.1)
	popup_box.chamfer = 5.0
	popup_box.chamfer_mask = 5
	popup.add_theme_stylebox_override("panel", UIStyle.padded(popup_box, 5, 5, 5, 5))
	popup.add_theme_stylebox_override("hover", UIStyle.padded(UIStyle.flat_box(UIStyle.BTN_HOVER_BG, 3.0), 8, 5, 8, 5))
	popup.add_theme_font_override("font", UIStyle.body_font(400))
	popup.add_theme_font_size_override("font_size", 12)
	popup.add_theme_color_override("font_color", UIStyle.TEXT)
	popup.add_theme_color_override("font_hover_color", Color.WHITE)
	select.set_meta("values", values)
	return select


func _make_slider(min_value: float, max_value: float, step: float) -> HSlider:
	var slider := HSlider.new()
	slider.min_value = min_value
	slider.max_value = max_value
	slider.step = step
	slider.custom_minimum_size = Vector2(200, 20)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.focus_mode = Control.FOCUS_ALL
	slider.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	slider.add_theme_stylebox_override("slider", UIStyle.padded(UIStyle.flat_box(UIStyle.SLIDER_TRACK, 2.0), 0, 2, 0, 2))
	slider.add_theme_stylebox_override("grabber_area", UIStyle.padded(UIStyle.flat_box(UIStyle.SLIDER_FILL, 2.0), 0, 2, 0, 2))
	slider.add_theme_stylebox_override("grabber_area_highlight", UIStyle.padded(UIStyle.flat_box(UIStyle.SLIDER_FILL, 2.0), 0, 2, 0, 2))
	slider.add_theme_icon_override("grabber", UIStyle.grabber_texture(false))
	slider.add_theme_icon_override("grabber_highlight", UIStyle.grabber_texture(true))
	slider.add_theme_icon_override("grabber_disabled", UIStyle.grabber_texture(false))
	return slider


func _make_tab_button(id: String, icon_glyph: String, label_text: String) -> Button:
	var button := Button.new()
	button.name = "Tab_" + id
	button.custom_minimum_size = Vector2(0, 30)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_ALL
	button.pressed.connect(func() -> void: select_tab(id))
	_actions_connect_hover(button, id)
	var content := MarginContainer.new()
	content.set_anchors_preset(Control.PRESET_FULL_RECT)
	content.add_theme_constant_override("margin_left", 10)
	content.add_theme_constant_override("margin_right", 8)
	content.add_theme_constant_override("margin_top", 0)
	content.add_theme_constant_override("margin_bottom", 0)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(content)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(row)
	var icon_label := UIStyle.label(icon_glyph, 9, Color(0.62, 0.82, 1.0, 0.5), 600, true, false, 0.6)
	icon_label.custom_minimum_size = Vector2(18, 0)
	icon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	icon_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon_label)
	var text_label := UIStyle.label(label_text, 13, UIStyle.TEXT_SOFT, 500)
	text_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(text_label)
	_tab_buttons[id] = {"button": button, "icon": icon_label, "label": text_label}
	_style_tab(id, false)
	return button


func _actions_connect_hover(button: Button, id: String) -> void:
	button.mouse_entered.connect(func() -> void:
		if _active_tab != id:
			_style_tab(id, false, true)
	)
	button.mouse_exited.connect(func() -> void:
		if _active_tab != id:
			_style_tab(id, false, false)
	)


func _style_tab(id: String, active: bool, hover: bool = false) -> void:
	var entry: Dictionary = _tab_buttons.get(id, {})
	if entry.is_empty():
		return
	var button: Button = entry["button"]
	var icon_label: Label = entry["icon"]
	var text_label: Label = entry["label"]
	UIStyle.apply_button(button,
		UIStyle.nav_tab_box(active, false),
		UIStyle.nav_tab_box(active, true),
		UIStyle.nav_tab_box(active, true),
		UIStyle.nav_tab_box(active, false),
		UIStyle.TEXT, 13, 500, false, null, null, null, 4.0)
	var color := UIStyle.EMBER.lightened(0.18) if active else (UIStyle.TEXT_BRIGHT if hover else UIStyle.TEXT_SOFT)
	var icon_color := UIStyle.EMBER if active else Color(UIStyle.ICE.r, UIStyle.ICE.g, UIStyle.ICE.b, 0.80 if hover else 0.42)
	icon_label.add_theme_color_override("font_color", icon_color)
	text_label.add_theme_color_override("font_color", color)
	text_label.add_theme_font_override("font", UIStyle.body_font(600 if active else 400))


func _make_key_row(action_id: String, label_text: String, desc: String) -> Control:
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_top", 4)
	pad.add_theme_constant_override("margin_bottom", 4)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(row)
	var text_col := VBoxContainer.new()
	text_col.add_theme_constant_override("separation", 0)
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(text_col)
	text_col.add_child(UIStyle.label(label_text, 12, UIStyle.TEXT))
	text_col.add_child(UIStyle.label(desc, 10, UIStyle.SET_DESC))
	var button := Button.new()
	button.name = "Key_" + action_id
	button.custom_minimum_size = Vector2(112, 0)
	button.focus_mode = Control.FOCUS_ALL
	button.pressed.connect(func() -> void: _start_key_capture(action_id))
	row.add_child(button)
	_key_buttons[action_id] = button
	var holder := VBoxContainer.new()
	holder.add_theme_constant_override("separation", 0)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(pad)
	holder.add_child(_make_divider(UIStyle.ROW_DIVIDER))
	return holder


func _make_divider(color: Color) -> ColorRect:
	var divider := ColorRect.new()
	divider.color = color
	divider.custom_minimum_size = Vector2(0, 1)
	divider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return divider


func _make_vertical_divider(color: Color) -> ColorRect:
	var divider := ColorRect.new()
	divider.color = color
	divider.custom_minimum_size = Vector2(1, 0)
	divider.size_flags_vertical = Control.SIZE_EXPAND_FILL
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return divider


func _make_icon_button(glyph: String, tooltip: String) -> Button:
	var button := Button.new()
	button.text = glyph
	button.tooltip_text = tooltip
	button.custom_minimum_size = Vector2(28, 28)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.focus_mode = Control.FOCUS_ALL
	UIStyle.apply_button(button,
		UIStyle.command_button_box("ghost"),
		UIStyle.command_button_box("ghost", true),
		UIStyle.command_button_box("ghost", true),
		UIStyle.command_button_box("ghost", false, true),
		UIStyle.TEXT, 12, 600, false, UIStyle.TEXT_BRIGHT, UIStyle.TEXT_BRIGHT, null, 4.0)
	button.add_theme_font_override("font", UIStyle.icon_font(600))
	UIStyle.attach_motion(button, 1.08, 0.94)
	return button


func _make_btn(text: String, kind: String, pad_h: int, pad_v: int, font_size: int) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_ALL
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var box_kind := "ghost"
	var color := UIStyle.TEXT
	var hover_color := UIStyle.TEXT_BRIGHT
	if kind == "primary":
		box_kind = "signal"
		color = UIStyle.SIGNAL_INK
		hover_color = UIStyle.SIGNAL_INK
	elif kind == "danger":
		box_kind = "danger"
		color = Color("#ffe1e4")
		hover_color = Color("#fff0f2")
	elif kind == "ghost":
		color = UIStyle.TEXT
	UIStyle.apply_button(button,
		UIStyle.padded(UIStyle.command_button_box(box_kind), pad_h, pad_v, pad_h, pad_v),
		UIStyle.padded(UIStyle.command_button_box(box_kind, true), pad_h, pad_v, pad_h, pad_v),
		UIStyle.padded(UIStyle.command_button_box(box_kind, true), pad_h, pad_v, pad_h, pad_v),
		UIStyle.padded(UIStyle.command_button_box(box_kind, false, true), pad_h, pad_v, pad_h, pad_v),
		color, font_size, 600, false, hover_color, hover_color, color, 4.0)
	UIStyle.attach_motion(button, 1.03, 0.97)
	return button


# --- Layout -------------------------------------------------------------------

func _layout_panel() -> void:
	if _panel == null:
		return
	var view := Vector2(1280, 720)
	if is_inside_tree():
		view = get_viewport().get_visible_rect().size
	if _root.size.x > 0.0 and _root.size.y > 0.0:
		view = _root.size
	_panel.custom_minimum_size = Vector2(minf(PANEL_W, maxf(320.0, view.x - 36.0)), minf(PANEL_H, maxf(360.0, view.y - 36.0)))


# --- Datenfluss ---------------------------------------------------------------

func _fill_ui() -> void:
	_sync_graphics_controls()
	for key in _sliders:
		var entry: Dictionary = _sliders[key]
		var slider: HSlider = entry["control"]
		var section: String = entry["section"]
		slider.set_value_no_signal(float(_draft[section].get(key, slider.min_value)))
		_update_slider_label(key)
	for key in _switches:
		var section: String = SWITCH_SECTION.get(key, "gameplay")
		_switches[key].set_pressed_no_signal(_draft[section].get(key, false) == true, true)
	_update_key_buttons()


## Überträgt die Grafikwerte des Entwurfs in die Grafik-Bedienelemente (ohne Signale).
func _sync_graphics_controls() -> void:
	var graphics: Dictionary = _draft["graphics"]
	for key in _selects:
		var entry: Dictionary = _selects[key]
		var control: OptionButton = entry["control"]
		var values: Array = entry["values"]
		var section: String = entry["section"]
		control.selected = maxi(0, values.find(_draft[section].get(key)))
	for key in _switches:
		if SWITCH_SECTION.get(key, "") == "graphics":
			_switches[key].set_pressed_no_signal(graphics.get(key, false) == true, true)
	_update_quality_hint()


func _update_quality_hint() -> void:
	if _quality_hint == null:
		return
	var quality := str(_draft["graphics"].get("quality", "high"))
	_quality_hint.text = str(QUALITY_HINTS.get(quality, QUALITY_HINTS["custom"]))


func _pull_draft_from_controls() -> void:
	for key in _selects:
		var entry: Dictionary = _selects[key]
		var control: OptionButton = entry["control"]
		var values: Array = entry["values"]
		var section: String = entry["section"]
		if control.selected >= 0 and control.selected < values.size():
			_draft[section][key] = values[control.selected]
	for key in _sliders:
		var entry2: Dictionary = _sliders[key]
		var slider: HSlider = entry2["control"]
		_draft[entry2["section"]][key] = int(round(slider.value))
	for key in _switches:
		var section2: String = SWITCH_SECTION.get(key, "gameplay")
		_draft[section2][key] = _switches[key].is_pressed()


func _update_slider_label(key: String) -> void:
	var entry: Dictionary = _sliders.get(key, {})
	if entry.is_empty():
		return
	var slider: HSlider = entry["control"]
	var label: Label = entry["value_label"]
	label.text = "%d %s" % [int(round(slider.value)), str(entry["suffix"])]


func _preview_sound() -> void:
	if _settings != null:
		_settings.apply_sound_preview(_draft["sound"])


func _emit_preview() -> void:
	# Live-Vorschau: Grafik, Kamera, Komfort und Barrierefreiheit sofort anwenden.
	# Anzeige-Einstellungen (Auflösung, Fenstermodus) prüft Game beim Übernehmen.
	preview_changed.emit(_draft.duplicate(true))


func _set_notice(text: String) -> void:
	_notice_label.text = text


func _mark_dirty() -> void:
	_set_notice(GameSettings.MSG_NOTICE_DIRTY)


func _set_conflict(text: String, warn: bool) -> void:
	_conflict_label.text = text
	_conflict_label.add_theme_color_override("font_color", UIStyle.WARNING if warn else UIStyle.SET_DESC)


func _on_select_changed(_index: int, key: String) -> void:
	_pull_draft_from_controls()
	if key == "quality":
		var picked := str(_draft["graphics"]["quality"])
		if picked != GameSettings.QUALITY_CUSTOM:
			GameSettings.apply_quality_preset(_draft["graphics"], picked)
	elif key in GameSettings.PRESET_KEYS:
		_draft["graphics"]["quality"] = GameSettings.preset_matches(_draft["graphics"])
	_sync_graphics_controls()
	_mark_dirty()
	_emit_preview()


func _on_slider_changed(_value: float, key: String) -> void:
	_update_slider_label(key)
	_pull_draft_from_controls()
	var section: String = _sliders[key]["section"]
	if section == "sound":
		_preview_sound()
	else:
		_emit_preview()
	_mark_dirty()


func _on_switch_toggled(_pressed: bool, key: String) -> void:
	_pull_draft_from_controls()
	var section: String = SWITCH_SECTION.get(key, "")
	if section == "graphics":
		_draft["graphics"]["quality"] = GameSettings.preset_matches(_draft["graphics"])
		_sync_graphics_controls()
	if section == "sound":
		_preview_sound()
	else:
		_emit_preview()
	_mark_dirty()


## Testton mit dem aktuellen Entwurf (Regler/Stummschaltung wirken sofort).
func _on_sound_test_pressed() -> void:
	_pull_draft_from_controls()
	_preview_sound()
	AudioManager.play_ui("ui_test")


func _on_reset_pressed() -> void:
	_draft = GameSettings.defaults()
	_capturing_action = ""
	_set_conflict("", false)
	_fill_ui()
	_preview_sound()
	_emit_preview()
	_set_notice(GameSettings.MSG_NOTICE_DEFAULTS)


func _on_reset_display_pressed() -> void:
	var fresh: Dictionary = GameSettings.defaults()["graphics"]
	for key in ["resolution", "display_mode", "vsync", "fps_limit"]:
		_draft["graphics"][key] = fresh[key]
	_sync_graphics_controls()
	_mark_dirty()
	_emit_preview()


func _on_cancel_pressed() -> void:
	if _capturing_action != "":
		_cancel_key_capture()
		return
	cancelled.emit()


func _on_apply_pressed() -> void:
	if _capturing_action != "":
		return
	_pull_draft_from_controls()
	applied.emit(_draft.duplicate(true))


func _open_return_confirm() -> void:
	if not bool(_draft["gameplay"].get("confirm_dialogs", true)):
		return_to_menu_requested.emit()
		return
	_confirm.open("Zum Hauptmenü zurückkehren?", MSG_RETURN_CONFIRM, "Zum Hauptmenü")


# --- Tastenbelegung -----------------------------------------------------------

func _update_key_buttons() -> void:
	for action in GameSettings.ACTIONS:
		var id: String = action["id"]
		var button: Button = _key_buttons.get(id, null)
		if button == null:
			continue
		var capturing := id == _capturing_action
		button.text = "Taste drücken…" if capturing else GameSettings.key_label(GameSettings.key_for(_draft["keys"], id))
		UIStyle.apply_button(button,
			UIStyle.padded(UIStyle.keybind_box(capturing, false), 8, 4, 8, 4),
			UIStyle.padded(UIStyle.keybind_box(capturing, true), 8, 4, 8, 4),
			UIStyle.padded(UIStyle.keybind_box(capturing, true), 8, 4, 8, 4),
			UIStyle.padded(UIStyle.keybind_box(false, false), 8, 4, 8, 4),
			UIStyle.CAPTURE_TEXT if capturing else UIStyle.TEXT, 11, 600, false, null, null, null, 4.0)


func _start_key_capture(action_id: String) -> void:
	if not _open:
		return
	_capturing_action = action_id
	_set_conflict("", false)
	_update_key_buttons()


func _cancel_key_capture() -> void:
	_capturing_action = ""
	_set_conflict("", false)
	_update_key_buttons()


func _input(event: InputEvent) -> void:
	if not _open or _confirm.is_open():
		return
	if not (event is InputEventKey):
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	if _capturing_action != "":
		get_viewport().set_input_as_handled()
		if key.keycode == KEY_ESCAPE:
			_cancel_key_capture()
			return
		_try_assign_key(_capturing_action, int(key.keycode))
		return
	if key.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_on_cancel_pressed()


func _try_assign_key(action_id: String, keycode: int) -> void:
	if not GameSettings.is_bindable_keycode(keycode):
		_set_conflict(GameSettings.MSG_UNSUITABLE, true)
		return
	var conflict := GameSettings.find_key_conflict(_draft["keys"], action_id, keycode)
	if not conflict.is_empty():
		_set_conflict(GameSettings.MSG_CONFLICT % [GameSettings.key_label(keycode), str(conflict["label"])], true)
		return
	_draft["keys"][action_id] = keycode
	_capturing_action = ""
	_set_conflict("", false)
	_update_key_buttons()
	_mark_dirty()


func _reset_keys_defaults() -> void:
	_draft["keys"] = GameSettings.defaults()["keys"]
	_cancel_key_capture()
	_set_conflict("", false)
	_update_key_buttons()
	_mark_dirty()
