class_name MainMenu
extends CanvasLayer
## Hauptmenü von Star Fight – „Venator-Kommandobrücke“.
## Hintergrund: eigene 3D-Kulisse (VenatorWindow) im SubViewport mit Blick durch das
## Panoramafenster auf den eigenen Venator, Hoth und das Sternenfeld. Davor liegt ein
## ruhiges Kommando-Overlay im Republik-Design-System (RepublicDesign): Titelblock links,
## Brückenkonsole rechts, klare Fokus- und Hover-Zustände, dezente Übergänge.
## Alle bestehenden Menüaktionen und Signale bleiben erhalten.

signal start_pressed
signal continue_pressed
signal slots_pressed
signal settings_pressed
signal help_pressed
signal quit_pressed
signal slot_continue_requested(slot_id: int)
signal slot_new_campaign_requested(slot_id: int)
signal ui_sound_requested(event: String)

const MENU_OVERLAY_SHADER := preload("res://shaders/main_menu_overlay.gdshader")
const LEAD_TEXT := "An Bord der RSS Venator rückt die Republik in den Hoth-Sektor vor. Errichte Verteidigungslinien gegen Sturmtruppen, AT-ST und AT-AT, halte zehn Wellen stand und schütze den Schildgenerator. Weitere Planeten folgen."
const TOP_LEFT_TEXT := "Republik-Flotte · Venator-Kommandobrücke"
const VERSION_TEXT := "Star Fight v1.0"
const FOOT_LEFT_TEXT := "Steuerung in den Einstellungen frei belegbar · Handbuch unter Hilfe & Anleitung"
const FOOT_RIGHT_TEXT := "Zehn Wellen bis zum AT-AT"
const SECTOR_TEXT := "Sektor Hoth"
const KICKER_TEXT := "Republik · Klonkriege · Brücke der RSS Venator"
const PANEL_HEADER_TEXT := "Kommandozentrale"
const PANEL_SUB_TEXT := "Brückenkonsole · Sektor Hoth"
const PANEL_STATUS_TEXT := "● Brücke bereit"
const PANEL_TIP_TEXT := "Tipp: Einheitenkarte wählen, dann ins Feld klicken."
const PANEL_WIDTH := 344.0
const PANEL_WIDTH_COMPACT := 292.0
const FLIGHT_DURATION := 0.95
const RETURN_DURATION := 0.82
const ACTION_ANCHORS := {
	"start": "projector",
	"continue": "projector",
	"slots": "archive",
	"settings": "engineering",
	"help": "communications",
	"quit": "command",
}
const SLOT_IDS: Array[int] = [1, 2, 3]

var _root: Control
var _backdrop_rect: TextureRect
var _menu_viewport: SubViewport
var _window: VenatorWindow
var _content_margin: MarginContainer
var _top_margin: MarginContainer
var _foot_margin: MarginContainer
var _brand: VBoxContainer
var _actions: VBoxContainer
var _actions_panel: PanelContainer
var _title_block: Control
var _echo_label: Label
var _base_label: GradientLabel
var _sub_margin: MarginContainer
var _sub_label: Label
var _lead_row: HBoxContainer
var _lead_label: Label
var _foot_right: Label
var _content_row: HBoxContainer
var _kicker: HBoxContainer
var _title_glow: TextureRect
var _dust: MenuDust
var _frame: MenuFrame
var _buttons: Dictionary = {}
var _button_content: Dictionary = {}
var _button_titles: Dictionary = {}
var _button_subs: Dictionary = {}
var _continue_available: bool = false
var _slide_tweens: Dictionary = {}
var _closing: bool = false
var _tween: Tween = null
var _fx_time: float = 0.0
var _last_hover_sound_ms: int = -1000
var _station_panel: PanelContainer
var _station_title: Label
var _station_sub: Label
var _station_kicker: Label
var _station_content: VBoxContainer
var _station_foot: HBoxContainer
var _station_buttons: Dictionary = {}
var _station_mode: bool = false
var _station_open: String = ""
var _flight_locked: bool = false
var _pending_action: String = ""
var _pending_return: bool = false
var _return_home_after_flight: bool = false
var _instant_flight: bool = true
var _slot_summaries: Array = []


func _ready() -> void:
	layer = 30
	_build()
	# Im Headless-Testlauf (ohne Fenster) werden Kamerafahrten sofort abgeschlossen,
	# damit bestehende Ablauftests deterministisch bleiben. Im echten Fenster fliegt die Kamera.
	_instant_flight = DisplayServer.get_name() == "headless"
	if _window != null:
		_window.camera_flight_finished.connect(_on_camera_flight_finished)
	_root.visible = false
	visible = false


func _process(delta: float) -> void:
	if not visible or _root == null or not _root.visible:
		return
	_fx_time += delta
	if _title_glow != null:
		_title_glow.modulate = Color(1.0, 1.0, 1.0, 0.82 + 0.18 * sin(_fx_time * 0.85))
	if _actions_panel != null:
		_actions_panel.queue_redraw()
	_process_station_panel_layout()


# --- Öffentliche Steuerung ----------------------------------------------------

func open(animated: bool = true) -> void:
	_closing = false
	visible = true
	_root.visible = true
	if _menu_viewport != null:
		_menu_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_reset_to_overview_state()
	_apply_layout()
	if animated and is_inside_tree():
		_root.modulate.a = 0.0
		_brand.modulate.a = 0.0
		_actions_panel.modulate.a = 0.0
		_actions.modulate.a = 1.0
		_tween = create_tween()
		_tween.set_ignore_time_scale(true)
		_tween.set_parallel(true)
		_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_tween.tween_property(_root, "modulate:a", 1.0, RepublicDesign.T_BRIDGE)
		_tween.tween_property(_brand, "modulate:a", 1.0, 0.62).from(0.0).set_delay(0.08)
		_tween.tween_property(_actions_panel, "modulate:a", 1.0, 0.52).from(0.0).set_delay(0.18)
		_tween.set_parallel(false)
	else:
		_root.modulate.a = 1.0
		_brand.modulate.a = 1.0
		_actions_panel.modulate.a = 1.0
		_actions.modulate.a = 1.0
	if is_inside_tree():
		_grab_default_focus.call_deferred()


func close_animated() -> void:
	if _closing or not _root.visible:
		return
	_closing = true
	if _tween != null and _tween.is_valid():
		_tween.kill()
	if not is_inside_tree():
		_finish_close()
		return
	_tween = create_tween()
	_tween.set_ignore_time_scale(true)
	_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_tween.tween_property(_root, "modulate:a", 0.0, 0.20)
	_tween.tween_callback(_finish_close)


func close_instant() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_closing = false
	_pending_action = ""
	_pending_return = false
	_flight_locked = false
	if _window != null:
		_window.cancel_flight()
	_hide_station_panel()
	_station_mode = false
	_root.visible = false
	_root.modulate.a = 1.0
	_brand.modulate.a = 1.0
	_brand.visible = true
	_actions.modulate.a = 1.0
	_actions_panel.modulate.a = 1.0
	_actions_panel.visible = true
	visible = false
	if _menu_viewport != null:
		_menu_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED


func is_open() -> bool:
	return _root.visible and not _closing


func is_closing() -> bool:
	return _closing


func get_button(id: String) -> Button:
	return _buttons.get(id, null)


func get_backdrop_node() -> VenatorWindow:
	return _window


func set_reduce_motion(enabled: bool) -> void:
	if _window != null:
		_window.set_reduce_motion(enabled)


func set_glow_enabled(enabled: bool) -> void:
	if _window != null:
		_window.set_glow_enabled(enabled)


## Aktualisiert die Fortsetzen-Schaltfläche und die Speicherplatz-Zeile anhand des
## tatsächlichen Speicherzustands. has_continue == false deaktiviert „Fortsetzen".
func set_save_state(has_continue: bool, continue_sub: String = "", slots_sub: String = "") -> void:
	_continue_available = has_continue
	var cont: Button = _buttons.get("continue", null)
	if cont != null:
		cont.disabled = not has_continue
		var title_color := RepublicDesign.TEXT if has_continue else Color(0.64, 0.72, 0.82, 0.48)
		var sub_color := RepublicDesign.TEXT_SOFT if has_continue else Color(0.56, 0.66, 0.78, 0.36)
		_style_action_button(cont, "normal", title_color, sub_color, RepublicDesign.HOLO, has_continue)
		var title_label: Label = _button_titles.get("continue", null)
		var sub_label: Label = _button_subs.get("continue", null)
		if title_label != null:
			title_label.add_theme_color_override("font_color", title_color)
		if sub_label != null:
			sub_label.add_theme_color_override("font_color", sub_color)
			sub_label.text = continue_sub if has_continue and not continue_sub.is_empty() else "Kein Spielstand vorhanden"
		var icon: UIIcon = cont.find_child("ActionIcon", true, false) as UIIcon
		if icon != null:
			icon.set_icon("clock", RepublicDesign.HOLO if has_continue else Color(0.58, 0.66, 0.78, 0.40))
	if not slots_sub.is_empty():
		var slots_sub_label: Label = _button_subs.get("slots", null)
		if slots_sub_label != null:
			slots_sub_label.text = slots_sub


func is_continue_available() -> bool:
	return _continue_available


func get_title_texts() -> Dictionary:
	return {"star": _echo_label.text, "fight": _base_label.text, "sub": _sub_label.text, "lead": _lead_label.text}


# --- Aufbau -------------------------------------------------------------------

func _build() -> void:
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.theme = UIStyle.build_theme()
	add_child(_root)
	_root.resized.connect(_apply_layout)

	# 3D-Kulisse: Blick von der Venator-Brücke durch das Panoramafenster.
	_build_backdrop()

	# Ruhiger dunkler Verlauf links und unten für klare Lesbarkeit der Texte.
	var side_gradient := Gradient.new()
	side_gradient.offsets = PackedFloat32Array([0.0, 0.28, 0.56, 0.82, 1.0])
	side_gradient.colors = PackedColorArray([
		Color(4.0 / 255.0, 9.0 / 255.0, 18.0 / 255.0, 0.58),
		Color(6.0 / 255.0, 13.0 / 255.0, 26.0 / 255.0, 0.34),
		Color(7.0 / 255.0, 14.0 / 255.0, 28.0 / 255.0, 0.07),
		Color(7.0 / 255.0, 15.0 / 255.0, 27.0 / 255.0, 0.0),
		Color(7.0 / 255.0, 15.0 / 255.0, 27.0 / 255.0, 0.0),
	])
	var side_tex := GradientTexture2D.new()
	side_tex.gradient = side_gradient
	side_tex.width = 512
	side_tex.height = 4
	side_tex.fill = GradientTexture2D.FILL_LINEAR
	side_tex.fill_from = Vector2(0.0, 0.0)
	side_tex.fill_to = Vector2(1.0, 0.0)
	var side := TextureRect.new()
	side.name = "SideShade"
	side.texture = side_tex
	side.set_anchors_preset(Control.PRESET_FULL_RECT)
	side.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	side.stretch_mode = TextureRect.STRETCH_SCALE
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(side)

	var bottom_gradient := Gradient.new()
	bottom_gradient.offsets = PackedFloat32Array([0.0, 1.0])
	bottom_gradient.colors = PackedColorArray([
		Color(3.0 / 255.0, 7.0 / 255.0, 14.0 / 255.0, 0.0),
		Color(3.0 / 255.0, 7.0 / 255.0, 14.0 / 255.0, 0.36),
	])
	var bottom_tex := GradientTexture2D.new()
	bottom_tex.gradient = bottom_gradient
	bottom_tex.width = 4
	bottom_tex.height = 256
	bottom_tex.fill = GradientTexture2D.FILL_LINEAR
	bottom_tex.fill_from = Vector2(0.0, 0.0)
	bottom_tex.fill_to = Vector2(0.0, 1.0)
	var bottom := TextureRect.new()
	bottom.name = "BottomShade"
	bottom.texture = bottom_tex
	bottom.anchor_left = 0.0
	bottom.anchor_right = 1.0
	bottom.anchor_top = 0.62
	bottom.anchor_bottom = 1.0
	bottom.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bottom.stretch_mode = TextureRect.STRETCH_SCALE
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bottom)

	var top_gradient := Gradient.new()
	top_gradient.offsets = PackedFloat32Array([0.0, 1.0])
	top_gradient.colors = PackedColorArray([
		Color(3.0 / 255.0, 8.0 / 255.0, 16.0 / 255.0, 0.42),
		Color(3.0 / 255.0, 8.0 / 255.0, 16.0 / 255.0, 0.0),
	])
	var top_tex := GradientTexture2D.new()
	top_tex.gradient = top_gradient
	top_tex.width = 4
	top_tex.height = 128
	top_tex.fill = GradientTexture2D.FILL_LINEAR
	top_tex.fill_from = Vector2(0.0, 0.0)
	top_tex.fill_to = Vector2(0.0, 1.0)
	var top_shade := TextureRect.new()
	top_shade.name = "TopShade"
	top_shade.texture = top_tex
	top_shade.anchor_left = 0.0
	top_shade.anchor_right = 1.0
	top_shade.anchor_top = 0.0
	top_shade.anchor_bottom = 0.15
	top_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	top_shade.stretch_mode = TextureRect.STRETCH_SCALE
	top_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(top_shade)

	# Atmosphäre (Vignette und Scanlinien) unter allen Bedienelementen.
	var atmosphere := ColorRect.new()
	atmosphere.name = "Atmosphere"
	atmosphere.set_anchors_preset(Control.PRESET_FULL_RECT)
	atmosphere.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var atmosphere_mat := ShaderMaterial.new()
	atmosphere_mat.shader = MENU_OVERLAY_SHADER
	atmosphere.material = atmosphere_mat
	_root.add_child(atmosphere)

	# Weicher blauer Lichtschein hinter dem Titelblock.
	var glow_gradient := Gradient.new()
	glow_gradient.offsets = PackedFloat32Array([0.0, 0.50, 1.0])
	glow_gradient.colors = PackedColorArray([
		Color(0.24, 0.52, 0.92, 0.22),
		Color(0.12, 0.28, 0.60, 0.08),
		Color(0.0, 0.0, 0.0, 0.0),
	])
	var glow_tex := GradientTexture2D.new()
	glow_tex.gradient = glow_gradient
	glow_tex.width = 128
	glow_tex.height = 128
	glow_tex.fill = GradientTexture2D.FILL_RADIAL
	glow_tex.fill_from = Vector2(0.5, 0.5)
	glow_tex.fill_to = Vector2(1.0, 0.5)
	_title_glow = TextureRect.new()
	_title_glow.name = "TitleGlow"
	_title_glow.texture = glow_tex
	_title_glow.anchor_left = -0.06
	_title_glow.anchor_right = 0.60
	_title_glow.anchor_top = 0.04
	_title_glow.anchor_bottom = 0.96
	_title_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_title_glow.stretch_mode = TextureRect.STRETCH_SCALE
	_title_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_title_glow)

	_dust = MenuDust.new()
	_dust.name = "Dust"
	_dust.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_dust)

	_frame = MenuFrame.new()
	_frame.name = "Frame"
	_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_frame)

	# Kopfzeile: Republikanischer Akzentbalken, Flottenzeile, Sektor-Chip, Version.
	_top_margin = MarginContainer.new()
	_top_margin.name = "TopLine"
	_top_margin.anchor_left = 0.0
	_top_margin.anchor_right = 1.0
	_top_margin.anchor_top = 0.0
	_top_margin.anchor_bottom = 0.0
	_top_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_top_margin)
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 10)
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_margin.add_child(top_row)
	var tick := ColorRect.new()
	tick.color = RepublicDesign.AMBER
	tick.custom_minimum_size = Vector2(3, 12)
	tick.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(tick)
	top_row.add_child(UIStyle.label(TOP_LEFT_TEXT, 10, RepublicDesign.TEXT_MUTED, 600, false, true, 1.5))
	var top_spacer := Control.new()
	top_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(top_spacer)
	var sector_chip := PanelContainer.new()
	sector_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sector_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var sector_box := RepublicDesign.chip_box(RepublicDesign.AMBER)
	sector_box.content_margin_top = 3
	sector_box.content_margin_bottom = 3
	sector_chip.add_theme_stylebox_override("panel", sector_box)
	sector_chip.add_child(UIStyle.label(SECTOR_TEXT, 9, RepublicDesign.AMBER_SOFT, 700, false, true, 0.9))
	top_row.add_child(sector_chip)
	var ver_spacer := Control.new()
	ver_spacer.custom_minimum_size = Vector2(6, 0)
	ver_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(ver_spacer)
	top_row.add_child(UIStyle.label(VERSION_TEXT, 10, RepublicDesign.TEXT_DIM, 600, false, true, 0.9))

	# Inhalt: Marke links, Brückenkonsole rechts, vertikal zentriert.
	_content_margin = MarginContainer.new()
	_content_margin.name = "Content"
	_content_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	_content_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_content_margin)
	var center_col := VBoxContainer.new()
	center_col.alignment = BoxContainer.ALIGNMENT_CENTER
	center_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content_margin.add_child(center_col)
	_content_row = HBoxContainer.new()
	_content_row.add_theme_constant_override("separation", 56)
	_content_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_content_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_col.add_child(_content_row)

	_brand = VBoxContainer.new()
	_brand.name = "Brand"
	_brand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_brand.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_brand.add_theme_constant_override("separation", 0)
	_brand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content_row.add_child(_brand)

	_kicker = HBoxContainer.new()
	_kicker.name = "Kicker"
	_kicker.add_theme_constant_override("separation", 10)
	_kicker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_brand.add_child(_kicker)
	var kicker_line := ColorRect.new()
	kicker_line.color = RepublicDesign.AMBER
	kicker_line.custom_minimum_size = Vector2(28, 2)
	kicker_line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	kicker_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kicker.add_child(kicker_line)
	_kicker.add_child(UIStyle.label(KICKER_TEXT, 10, RepublicDesign.AMBER, 700, false, true, 2.0))
	var kicker_rule := MenuRule.new(Color(RepublicDesign.AMBER.r, RepublicDesign.AMBER.g, RepublicDesign.AMBER.b, 0.40), 1.2)
	kicker_rule.name = "KickerRule"
	kicker_rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kicker_rule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_kicker.add_child(kicker_rule)

	# Titelblock: STAR über FIGHT (Original-Farbverlauf bleibt erhalten).
	_title_block = Control.new()
	_title_block.name = "TitleBlock"
	_title_block.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_block.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_brand.add_child(_title_block)
	_echo_label = UIStyle.label("STAR", 56, Color("#a9d6f6"), 300, true, true, 22.0)
	_title_block.add_child(_echo_label)
	_base_label = GradientLabel.new()
	_base_label.name = "TitleFight"
	_base_label.text = "FIGHT"
	_base_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_base_label.set_gradient(Color("#ffffff"), Color("#cfe7fb"), Color("#86b9e2"), 0.48)
	_title_block.add_child(_base_label)

	_sub_margin = MarginContainer.new()
	_sub_margin.add_theme_constant_override("margin_top", 12)
	_sub_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_brand.add_child(_sub_margin)
	var sub_row := HBoxContainer.new()
	sub_row.add_theme_constant_override("separation", 14)
	sub_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sub_margin.add_child(sub_row)
	_sub_label = UIStyle.label("KAMPF UM DIE GALAXIS", 18, RepublicDesign.HOLO, 500, true, true, 6.0)
	sub_row.add_child(_sub_label)
	var sub_rule := MenuRule.new(Color(RepublicDesign.HOLO.r, RepublicDesign.HOLO.g, RepublicDesign.HOLO.b, 0.42), 1.2)
	sub_rule.name = "SubRule"
	sub_rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub_rule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sub_row.add_child(sub_rule)

	var chips_margin := MarginContainer.new()
	chips_margin.name = "TitleChips"
	chips_margin.add_theme_constant_override("margin_top", 12)
	chips_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_brand.add_child(chips_margin)
	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 6)
	chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chips_margin.add_child(chips)
	for chip_entry in [["ZEHN WELLEN", RepublicDesign.HOLO], ["VIER TURMTYPEN", RepublicDesign.AMBER], ["AT-AT-BOSS", RepublicDesign.WARNING], ["VENATOR-KLASSE", RepublicDesign.REPUBLIC_BLUE]]:
		var chip_color: Color = chip_entry[1]
		var chip := PanelContainer.new()
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var cbox := RepublicDesign.chip_box(chip_color)
		cbox.content_margin_top = 3
		cbox.content_margin_bottom = 3
		cbox.content_margin_left = 8
		cbox.content_margin_right = 8
		chip.add_theme_stylebox_override("panel", cbox)
		var chip_row := HBoxContainer.new()
		chip_row.add_theme_constant_override("separation", 6)
		chip_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_child(chip_row)
		var chip_dot := ColorRect.new()
		chip_dot.color = chip_color
		chip_dot.custom_minimum_size = Vector2(5, 5)
		chip_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		chip_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip_row.add_child(chip_dot)
		chip_row.add_child(UIStyle.label(str(chip_entry[0]), 9, chip_color.lightened(0.26), 700, false, false, 0.9))
		chips.add_child(chip)

	var lead_margin := MarginContainer.new()
	lead_margin.add_theme_constant_override("margin_top", 16)
	lead_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_brand.add_child(lead_margin)
	_lead_row = HBoxContainer.new()
	_lead_row.add_theme_constant_override("separation", 13)
	_lead_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lead_margin.add_child(_lead_row)
	var lead_bar := ColorRect.new()
	lead_bar.name = "LeadBar"
	lead_bar.color = Color(RepublicDesign.AMBER.r, RepublicDesign.AMBER.g, RepublicDesign.AMBER.b, 0.84)
	lead_bar.custom_minimum_size = Vector2(2, 0)
	lead_bar.size_flags_vertical = Control.SIZE_FILL
	lead_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lead_row.add_child(lead_bar)
	_lead_label = UIStyle.label(LEAD_TEXT, 13, RepublicDesign.TEXT_SOFT)
	_lead_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lead_label.custom_minimum_size = Vector2(400, 0)
	_lead_label.add_theme_constant_override("line_spacing", 5)
	_lead_row.add_child(_lead_label)
	var lead_spacer := Control.new()
	lead_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lead_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lead_row.add_child(lead_spacer)

	# Brückenkonsole rechts (abgeschrägt, Amber-Kante, Eckklammern, Lichtimpuls).
	_actions_panel = PanelContainer.new()
	_actions_panel.name = "ActionsPanel"
	_actions_panel.custom_minimum_size = Vector2(PANEL_WIDTH, 0)
	_actions_panel.size_flags_horizontal = Control.SIZE_SHRINK_END
	_actions_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_actions_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var console_box := RepublicDesign.panel_box(RepublicDesign.AMBER, false, 4)
	console_box.content_margin_left = 14
	console_box.content_margin_right = 14
	console_box.content_margin_top = 13
	console_box.content_margin_bottom = 13
	_actions_panel.add_theme_stylebox_override("panel", console_box)
	_actions_panel.draw.connect(_draw_console_overlay)
	_content_row.add_child(_actions_panel)
	var panel_col := VBoxContainer.new()
	panel_col.add_theme_constant_override("separation", 8)
	panel_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_actions_panel.add_child(panel_col)

	var panel_head := HBoxContainer.new()
	panel_head.add_theme_constant_override("separation", 8)
	panel_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel_col.add_child(panel_head)
	var head_tick := ColorRect.new()
	head_tick.color = RepublicDesign.AMBER
	head_tick.custom_minimum_size = Vector2(3, 12)
	head_tick.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head_tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel_head.add_child(head_tick)
	var head_label := UIStyle.label(PANEL_HEADER_TEXT, 11, RepublicDesign.TEXT, 700, false, true, 1.8)
	head_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	panel_head.add_child(head_label)
	var head_spacer := Control.new()
	head_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel_head.add_child(head_spacer)
	var status_chip := PanelContainer.new()
	status_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var status_box := RepublicDesign.chip_box(RepublicDesign.SUCCESS)
	status_box.content_margin_top = 2
	status_box.content_margin_bottom = 2
	status_box.content_margin_left = 8
	status_box.content_margin_right = 8
	status_chip.add_theme_stylebox_override("panel", status_box)
	var status_label := UIStyle.label(PANEL_STATUS_TEXT, 9, RepublicDesign.SUCCESS, 700, false, true, 0.8)
	status_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	status_chip.add_child(status_label)
	panel_head.add_child(status_chip)

	var panel_sub_row := HBoxContainer.new()
	panel_sub_row.add_theme_constant_override("separation", 8)
	panel_sub_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel_col.add_child(panel_sub_row)
	var panel_sub := UIStyle.label(PANEL_SUB_TEXT, 10, RepublicDesign.TEXT_MUTED, 400, false, false, 0.5)
	panel_sub_row.add_child(panel_sub)
	var sub_dash := MenuRule.new(Color(RepublicDesign.HOLO.r, RepublicDesign.HOLO.g, RepublicDesign.HOLO.b, 0.34), 1.0)
	sub_dash.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub_dash.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	panel_sub_row.add_child(sub_dash)

	var divider := ColorRect.new()
	divider.color = RepublicDesign.LINE
	divider.custom_minimum_size = Vector2(0, 1)
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel_col.add_child(divider)

	_actions = VBoxContainer.new()
	_actions.name = "Actions"
	_actions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_actions.add_theme_constant_override("separation", 5)
	_actions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel_col.add_child(_actions)

	_add_action_button("start", "Spiel starten", "Neue Kampagne an Bord der Venator", "primary", "wave")
	_add_action_button("continue", "Fortsetzen", "Kein Spielstand vorhanden", "disabled", "clock")
	_add_action_button("slots", "Kampagne laden", "Speicherplätze verwalten und laden", "normal", "save")
	_add_action_button("settings", "Einstellungen", "Grafik, Sound, Steuerung und Spiel", "normal", "settings")
	_add_action_button("help", "Hilfe & Anleitung", "Türme, Gegner, Steuerung und Tipps", "normal", "help")
	var quit_gap := MarginContainer.new()
	quit_gap.add_theme_constant_override("margin_top", 5)
	quit_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var quit_divider := ColorRect.new()
	quit_divider.color = RepublicDesign.LINE_SOFT
	quit_divider.custom_minimum_size = Vector2(0, 1)
	quit_divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quit_gap.add_child(quit_divider)
	_actions.add_child(quit_gap)
	_add_action_button("quit", "Spiel beenden", "", "quiet", "close")

	var tip_row := HBoxContainer.new()
	tip_row.add_theme_constant_override("separation", 8)
	tip_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel_col.add_child(tip_row)
	var tip_tick := ColorRect.new()
	tip_tick.color = Color(RepublicDesign.HOLO.r, RepublicDesign.HOLO.g, RepublicDesign.HOLO.b, 0.72)
	tip_tick.custom_minimum_size = Vector2(8, 2)
	tip_tick.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tip_tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tip_row.add_child(tip_tick)
	tip_row.add_child(UIStyle.label(PANEL_TIP_TEXT, 10, Color(0.62, 0.75, 0.88, 0.80)))

	# Stationspanel: erscheint nach der Kamerafahrt an der gewählten Brückenstation.
	_station_panel = PanelContainer.new()
	_station_panel.name = "StationPanel"
	_station_panel.visible = false
	_station_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_station_panel.clip_contents = true
	var st_box := RepublicDesign.panel_box(RepublicDesign.HOLO, false, 4)
	st_box.content_margin_left = 16
	st_box.content_margin_right = 16
	st_box.content_margin_top = 14
	st_box.content_margin_bottom = 14
	_station_panel.add_theme_stylebox_override("panel", st_box)
	_root.add_child(_station_panel)
	var st_col := VBoxContainer.new()
	st_col.add_theme_constant_override("separation", 8)
	_station_panel.add_child(st_col)
	var st_head := HBoxContainer.new()
	st_head.add_theme_constant_override("separation", 8)
	st_col.add_child(st_head)
	_station_kicker = UIStyle.label("BRÜCKENSTATION", 9, RepublicDesign.HOLO, 700, false, true, 1.4)
	_station_kicker.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_station_kicker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_station_kicker.clip_text = true
	_station_kicker.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	st_head.add_child(_station_kicker)
	var st_spacer := Control.new()
	st_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	st_head.add_child(st_spacer)
	var st_online := PanelContainer.new()
	var st_chip := RepublicDesign.chip_box(RepublicDesign.SUCCESS)
	st_chip.content_margin_top = 2
	st_chip.content_margin_bottom = 2
	st_chip.content_margin_left = 8
	st_chip.content_margin_right = 8
	st_online.add_theme_stylebox_override("panel", st_chip)
	st_online.add_child(UIStyle.label("● AKTIV", 8, RepublicDesign.SUCCESS, 700, false, true, 0.7))
	st_head.add_child(st_online)
	_station_title = UIStyle.label("", 22, RepublicDesign.TEXT, 700, false, false, 0.4)
	st_col.add_child(_station_title)
	_station_sub = UIStyle.label("", 11, RepublicDesign.TEXT_SOFT, 400, false, false, 0.2)
	_station_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_station_sub.custom_minimum_size = Vector2(1, 0)
	_station_sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	st_col.add_child(_station_sub)
	var st_div := ColorRect.new()
	st_div.color = RepublicDesign.LINE
	st_div.custom_minimum_size = Vector2(0, 1)
	st_col.add_child(st_div)
	_station_content = VBoxContainer.new()
	_station_content.add_theme_constant_override("separation", 6)
	st_col.add_child(_station_content)
	_station_foot = HBoxContainer.new()
	_station_foot.add_theme_constant_override("separation", 8)
	st_col.add_child(_station_foot)
	_build_station_footer()

	# Fußzeile.
	_foot_margin = MarginContainer.new()
	_foot_margin.name = "FootLine"
	_foot_margin.anchor_left = 0.0
	_foot_margin.anchor_right = 1.0
	_foot_margin.anchor_top = 1.0
	_foot_margin.anchor_bottom = 1.0
	_foot_margin.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_foot_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_foot_margin)
	var foot_row := HBoxContainer.new()
	foot_row.add_theme_constant_override("separation", 10)
	foot_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_foot_margin.add_child(foot_row)
	var foot_tick := ColorRect.new()
	foot_tick.color = RepublicDesign.AMBER
	foot_tick.custom_minimum_size = Vector2(12, 2)
	foot_tick.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot_tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot_row.add_child(foot_tick)
	foot_row.add_child(UIStyle.label(FOOT_LEFT_TEXT, 10, RepublicDesign.TEXT_DIM, 400, false, false, 0.2))
	var foot_spacer := Control.new()
	foot_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot_row.add_child(foot_spacer)
	_foot_right = UIStyle.label(FOOT_RIGHT_TEXT, 10, RepublicDesign.TEXT_DIM, 400, false, false, 0.2)
	foot_row.add_child(_foot_right)


func _build_backdrop() -> void:
	var view_size := get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(1920.0, 1080.0)
	_menu_viewport = SubViewport.new()
	_menu_viewport.name = "MenuBackdropViewport"
	_menu_viewport.size = Vector2i(1920, 1080)
	_menu_viewport.own_world_3d = true
	_menu_viewport.transparent_bg = false
	_menu_viewport.msaa_3d = Viewport.MSAA_2X
	_menu_viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	_menu_viewport.use_debanding = true
	_menu_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_menu_viewport)
	_window = VenatorWindow.new()
	_window.name = "VenatorWindow"
	_menu_viewport.add_child(_window)
	_backdrop_rect = TextureRect.new()
	_backdrop_rect.name = "BridgeBackdrop"
	_backdrop_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_backdrop_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_backdrop_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_backdrop_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backdrop_rect.texture = _menu_viewport.get_texture()
	_root.add_child(_backdrop_rect)
	_root.move_child(_backdrop_rect, 0)


## Zeichnet Eckklammern, Seitenmarken und einen langsam wandernden Lichtimpuls auf der
## Brückenkonsole (RepublicDesign: Amber + Holo-Cyan).
func _draw_console_overlay() -> void:
	if _actions_panel == null:
		return
	var w := _actions_panel.size.x
	var h := _actions_panel.size.y
	if w < 60.0 or h < 60.0:
		return
	var p := _actions_panel
	var cut := 14.0
	var inset := 7.0
	var arm := 15.0
	_draw_panel_corner(p, Vector2(0.0, 0.0), Vector2(1.0, 1.0), cut, inset, arm, Color(RepublicDesign.AMBER.r, RepublicDesign.AMBER.g, RepublicDesign.AMBER.b, 0.90))
	_draw_panel_corner(p, Vector2(w, 0.0), Vector2(-1.0, 1.0), cut, inset, arm, Color(RepublicDesign.HOLO.r, RepublicDesign.HOLO.g, RepublicDesign.HOLO.b, 0.46))
	_draw_panel_corner(p, Vector2(0.0, h), Vector2(1.0, -1.0), cut, inset, arm, Color(RepublicDesign.HOLO.r, RepublicDesign.HOLO.g, RepublicDesign.HOLO.b, 0.46))
	_draw_panel_corner(p, Vector2(w, h), Vector2(-1.0, -1.0), cut, inset, arm, Color(RepublicDesign.AMBER.r, RepublicDesign.AMBER.g, RepublicDesign.AMBER.b, 0.90))
	for i in 3:
		var y := h * 0.5 + (float(i) - 1.0) * 16.0
		var alpha := 0.42 - 0.10 * absf(float(i) - 1.0)
		p.draw_line(Vector2(7.0, y), Vector2(11.0, y), Color(RepublicDesign.HOLO.r, RepublicDesign.HOLO.g, RepublicDesign.HOLO.b, alpha), 1.4, true)
		p.draw_line(Vector2(w - 7.0, y), Vector2(w - 11.0, y), Color(RepublicDesign.HOLO.r, RepublicDesign.HOLO.g, RepublicDesign.HOLO.b, alpha), 1.4, true)
	var rail_x0 := cut + 10.0
	var rail_x1 := w - cut - 10.0
	if rail_x1 - rail_x0 > 60.0:
		var head := lerpf(rail_x0, rail_x1, 0.5 + 0.5 * sin(_fx_time * 0.55))
		for k in 8:
			var t := float(k) / 8.0
			var x := head - t * 38.0
			if x < rail_x0 or x > rail_x1:
				continue
			var x_end := minf(x + 6.5, rail_x1)
			var glow := Color(1.0, 0.90, 0.66, (1.0 - t) * 0.72)
			p.draw_line(Vector2(x, 2.5), Vector2(x_end, 2.5), glow, 1.8, true)


func _draw_panel_corner(p: Control, corner: Vector2, dir: Vector2, cut: float, inset: float, arm: float, color: Color) -> void:
	var diag_a := corner + Vector2(dir.x * inset, dir.y * (cut + inset))
	var diag_b := corner + Vector2(dir.x * (cut + inset), dir.y * inset)
	var arm_a := diag_a + Vector2(0.0, dir.y * arm)
	var arm_b := diag_b + Vector2(dir.x * arm, 0.0)
	p.draw_polyline(PackedVector2Array([arm_a, diag_a, diag_b, arm_b]), color, 1.6, true)


func _style_action_button(button: Button, kind: String, title_color: Color, sub_color: Color, icon_color: Color, enabled: bool) -> void:
	var disabled := not enabled or kind == "disabled"
	UIStyle.apply_button(button,
		RepublicDesign.button_box(kind, "normal"),
		RepublicDesign.button_box(kind, "hover"),
		RepublicDesign.button_box(kind, "pressed"),
		RepublicDesign.button_box(kind, "disabled"),
		title_color, 12 if kind == "quiet" else (16 if kind == "primary" else 14), 600, false, null, null, title_color, 4.0)
	if not disabled:
		UIStyle.attach_motion(button, 0.992 if kind == "quiet" else 1.008, 0.982)


func _add_action_button(id: String, label_text: String, sub_text: String, kind: String, icon_kind: String = "") -> void:
	var primary := kind == "primary"
	var disabled := kind == "disabled"
	var quiet := kind == "quiet"
	var min_height := 34 if quiet else (62 if primary else 54)
	var button := Button.new()
	button.name = "Button_" + id
	button.focus_mode = Control.FOCUS_ALL
	button.custom_minimum_size = Vector2(0, min_height)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.clip_contents = true
	button.disabled = disabled
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var title_color := RepublicDesign.TEXT
	var sub_color := RepublicDesign.TEXT_SOFT
	var icon_color := RepublicDesign.HOLO
	if primary:
		title_color = RepublicDesign.SIGNAL_INK
		sub_color = Color(0.11, 0.09, 0.03, 0.84)
		icon_color = RepublicDesign.SIGNAL_INK
	elif disabled:
		title_color = Color(0.64, 0.72, 0.82, 0.48)
		sub_color = Color(0.56, 0.66, 0.78, 0.36)
		icon_color = Color(0.58, 0.66, 0.78, 0.40)
	elif quiet:
		title_color = Color(0.78, 0.86, 0.93, 0.88)
		icon_color = Color(0.78, 0.86, 0.93, 0.72)
	_style_action_button(button, kind, title_color, sub_color, icon_color, not disabled)
	_actions.add_child(button)

	var content := MarginContainer.new()
	content.set_anchors_preset(Control.PRESET_FULL_RECT)
	content.add_theme_constant_override("margin_left", 10 if quiet else 12)
	content.add_theme_constant_override("margin_right", 10 if quiet else 10)
	content.add_theme_constant_override("margin_top", 0)
	content.add_theme_constant_override("margin_bottom", 0)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(content)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9 if quiet else 12)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(row)

	# Icon in einer abgeschrägten Kachel: auf der Primäraktion dunkel auf Amber.
	var tile_size := 24.0 if quiet else 38.0
	var tile := PanelContainer.new()
	tile.name = "IconTile"
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.custom_minimum_size = Vector2(tile_size, tile_size)
	tile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var tile_box := RepublicDesign.chip_box(icon_color if not primary else RepublicDesign.SIGNAL_INK)
	tile_box.corner_radius_top_left = 3
	tile_box.corner_radius_top_right = 9
	tile_box.corner_radius_bottom_right = 3
	tile_box.corner_radius_bottom_left = 9
	tile_box.content_margin_left = 0
	tile_box.content_margin_right = 0
	tile_box.content_margin_top = 0
	tile_box.content_margin_bottom = 0
	if primary:
		tile_box.bg_color = Color(0.10, 0.08, 0.03, 0.86)
		tile_box.border_color = Color(0.10, 0.08, 0.03, 0.9)
	elif quiet:
		tile_box.bg_color = Color(0.05, 0.09, 0.14, 0.7)
	tile.add_theme_stylebox_override("panel", tile_box)
	row.add_child(tile)
	var tile_center := CenterContainer.new()
	tile_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(tile_center)
	var icon_px := 14.0 if quiet else (19.0 if primary else 18.0)
	var row_icon := UIIcon.new(icon_kind, icon_color, icon_px)
	row_icon.name = "ActionIcon"
	row_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tile_center.add_child(row_icon)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", -1 if not quiet else 0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)

	var title_size := 12 if quiet else (16 if primary else 14)
	var title_weight := 700 if primary else (500 if (quiet or disabled) else 600)
	var title_label := UIStyle.label(label_text, title_size, title_color, title_weight, false, false, 0.18 if not quiet else 0.0)
	col.add_child(title_label)
	var sub_label: Label = null
	if not sub_text.is_empty():
		sub_label = UIStyle.label(sub_text, 11, sub_color, 400, false, false, 0.1)
		col.add_child(sub_label)

	if not disabled and not quiet:
		var chevron_color := icon_color if primary else Color(RepublicDesign.HOLO.r, RepublicDesign.HOLO.g, RepublicDesign.HOLO.b, 0.70)
		var chevron := UIIcon.new("chevron_right", chevron_color, 12.0)
		chevron.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(chevron)

	_buttons[id] = button
	_button_content[id] = content
	_button_titles[id] = title_label
	_button_subs[id] = sub_label if not sub_text.is_empty() else null
	if not disabled:
		var slide := 3.5 if quiet else 5.0
		button.mouse_entered.connect(func() -> void:
			_slide_content(id, slide)
			_play_sound("ui_hover")
		)
		button.mouse_exited.connect(func() -> void: _slide_content(id, 0.0))
		button.focus_entered.connect(func() -> void:
			_slide_content(id, slide)
			_play_sound("ui_hover")
		)
		button.focus_exited.connect(func() -> void: _slide_content(id, 0.0))
		button.pressed.connect(func() -> void: _play_sound("ui_confirm" if id == "start" else "ui_click"))
	button.pressed.connect(_on_action_pressed.bind(id))


# --- Kamerafahrten und Stationspanel -------------------------------------------

## Menüaktion mit Kamerafahrt: Eingabe registrieren, sperren, zur Station fahren,
## danach das passende Panel öffnen bzw. das Signal auslösen.
func _on_action_pressed(id: String) -> void:
	if _closing or _flight_locked or _station_mode:
		return
	var button: Button = _buttons.get(id, null)
	if button == null or button.disabled:
		return
	if _instant_flight or _window == null:
		_emit_action(id)
		return
	var anchor := str(ACTION_ANCHORS.get(id, "overview"))
	_pending_action = id
	_pending_return = false
	_flight_locked = true
	_station_mode = true
	_brand.visible = false
	_actions_panel.visible = false
	_actions_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	for b in _buttons.values():
		(b as Button).mouse_filter = Control.MOUSE_FILTER_IGNORE
	_play_sound("ui_open" if id != "start" else "ui_confirm")
	_window.fly_to(anchor, FLIGHT_DURATION, true)


func _emit_action(id: String) -> void:
	match id:
		"start":
			start_pressed.emit()
		"continue":
			continue_pressed.emit()
		"slots":
			slots_pressed.emit()
		"settings":
			settings_pressed.emit()
		"help":
			help_pressed.emit()
		"quit":
			quit_pressed.emit()


func _on_camera_flight_finished(anchor_id: String) -> void:
	if not visible or _closing:
		return
	if _pending_return:
		_pending_return = false
		_flight_locked = false
		_restore_overview_ui()
		_grab_default_focus.call_deferred()
		return
	if _return_home_after_flight:
		_return_home_after_flight = false
		_flight_locked = false
		_restore_overview_ui()
		_grab_default_focus.call_deferred()
		return
	var action := _pending_action
	if action.is_empty():
		return
	_pending_action = ""
	_flight_locked = false
	match action:
		"start":
			_show_station_panel("start")
		"quit":
			_show_station_panel("quit")
		"continue":
			_emit_action("continue")
		"slots":
			_station_mode = true
			_emit_action("slots")
		"settings":
			_station_mode = true
			_emit_action("settings")
		"help":
			_station_mode = true
			_emit_action("help")


## Wechselt die Kamera für ein externes Panel (z. B. Speicherplatz-Auswahl) an eine Station.
func enter_station_view(anchor_id: String, animated: bool = true) -> void:
	if _window == null or not _root.visible:
		return
	_pending_action = ""
	_pending_return = false
	_station_mode = true
	_brand.visible = false
	_actions_panel.visible = false
	_hide_station_panel()
	var instant := _instant_flight or not animated or RepublicDesign == null
	_window.fly_to(anchor_id, FLIGHT_DURATION, not instant and not _is_reduce_motion())


## Rückkehr zur Hauptübersicht (z. B. nach Schließen von Einstellungen, Hilfe, Slots).
func return_to_overview(animated: bool = true) -> void:
	if not _root.visible or _closing:
		return
	_pending_action = ""
	_hide_station_panel()
	if _window == null or _instant_flight or not animated or _is_reduce_motion():
		_station_mode = false
		_restore_overview_ui()
		_grab_default_focus.call_deferred()
		return
	_station_mode = true
	_pending_return = true
	_flight_locked = true
	_brand.visible = false
	_actions_panel.visible = false
	_window.fly_to("overview", RETURN_DURATION, true)


func _is_reduce_motion() -> bool:
	return _window != null and _window._reduce_motion


func _reset_to_overview_state() -> void:
	_pending_action = ""
	_pending_return = false
	_return_home_after_flight = false
	_flight_locked = false
	_station_mode = false
	_hide_station_panel()
	if _window != null:
		_window.cancel_flight()
		_window.fly_to("overview", 0.0, false)
	if _station_panel != null:
		_station_panel.visible = false
	if _brand != null:
		_brand.visible = true
		_brand.modulate.a = 1.0
	if _actions_panel != null:
		_actions_panel.visible = true
		_actions_panel.modulate.a = 1.0
		_actions_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for b in _buttons.values():
		if b != null and is_instance_valid(b):
			(b as Button).mouse_filter = Control.MOUSE_FILTER_STOP


func _restore_overview_ui() -> void:
	_hide_station_panel()
	_station_mode = false
	if _brand != null:
		_brand.visible = true
		_brand.modulate.a = 1.0
	if _actions_panel != null:
		_actions_panel.visible = true
		_actions_panel.modulate.a = 1.0
		_actions_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for b in _buttons.values():
		if b != null and is_instance_valid(b):
			(b as Button).mouse_filter = Control.MOUSE_FILTER_STOP


func get_station_panel() -> PanelContainer:
	return _station_panel


func get_station_button(id: String) -> Button:
	return _station_buttons.get(id, null)


func is_station_panel_open() -> bool:
	return _station_panel != null and _station_panel.visible


func get_current_anchor_id() -> String:
	return _window.get_anchor_id() if _window != null else ""


func is_flight_locked() -> bool:
	return _flight_locked


## Speicherplatz-Übersicht für das Start-Stationspanel (von Game über SaveManager gefüllt).
func set_slot_summaries(infos: Array) -> void:
	_slot_summaries = infos.duplicate(true)
	if _station_panel != null and _station_panel.visible and _station_open == "start":
		_fill_start_station()


func _build_station_footer() -> void:
	for child in _station_foot.get_children():
		child.queue_free()
	_station_buttons.erase("back")


func _make_station_button(id: String, text: String, sub: String, kind: String, icon_kind: String) -> Button:
	var primary := kind == "primary"
	var quiet := kind == "quiet"
	var button := Button.new()
	button.name = "StationButton_" + id
	button.focus_mode = Control.FOCUS_ALL
	button.custom_minimum_size = Vector2(0, 38 if quiet else 52)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var title_color := RepublicDesign.SIGNAL_INK if primary else RepublicDesign.TEXT
	var sub_color := Color(0.11, 0.09, 0.03, 0.84) if primary else RepublicDesign.TEXT_SOFT
	var icon_color := RepublicDesign.SIGNAL_INK if primary else RepublicDesign.HOLO
	UIStyle.apply_button(button,
		RepublicDesign.button_box(kind, "normal"), RepublicDesign.button_box(kind, "hover"),
		RepublicDesign.button_box(kind, "pressed"), RepublicDesign.button_box(kind, "disabled"),
		title_color, 12 if quiet else 14, 700 if primary else 600, false, null, null, title_color, 4.0)
	var content := MarginContainer.new()
	content.set_anchors_preset(Control.PRESET_FULL_RECT)
	content.add_theme_constant_override("margin_left", 12)
	content.add_theme_constant_override("margin_right", 10)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(content)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(row)
	var tile := PanelContainer.new()
	tile.name = "IconTile"
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.custom_minimum_size = Vector2(30, 30)
	tile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var tile_box := RepublicDesign.chip_box(icon_color if not primary else RepublicDesign.SIGNAL_INK)
	tile_box.content_margin_left = 0
	tile_box.content_margin_right = 0
	tile_box.content_margin_top = 0
	tile_box.content_margin_bottom = 0
	if primary:
		tile_box.bg_color = Color(0.10, 0.08, 0.03, 0.86)
		tile_box.border_color = Color(0.10, 0.08, 0.03, 0.9)
	else:
		tile_box.bg_color = Color(0.05, 0.09, 0.14, 0.7)
	tile.add_theme_stylebox_override("panel", tile_box)
	row.add_child(tile)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(center)
	center.add_child(UIIcon.new(icon_kind if not icon_kind.is_empty() else "holo", icon_color, 16.0))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", -1)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)
	var title_label := UIStyle.label(text, 12 if quiet else 14, title_color, 700 if primary else 600)
	title_label.clip_text = true
	title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title_label.custom_minimum_size = Vector2(1, 0)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(title_label)
	if not sub.is_empty():
		var sub_label := UIStyle.label(sub, 10, sub_color, 400)
		sub_label.clip_text = true
		sub_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		sub_label.custom_minimum_size = Vector2(1, 0)
		sub_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_child(sub_label)
	button.mouse_entered.connect(func() -> void: _play_sound("ui_hover"))
	button.focus_entered.connect(func() -> void: _play_sound("ui_hover"))
	button.pressed.connect(func() -> void: _play_sound("ui_confirm" if primary else "ui_click"))
	_station_buttons[id] = button
	return button


func _show_station_panel(panel_id: String) -> void:
	_station_open = panel_id
	_station_mode = true
	_brand.visible = false
	_actions_panel.visible = false
	_station_panel.visible = true
	for child in _station_content.get_children():
		_station_content.remove_child(child)
		child.queue_free()
	for child in _station_foot.get_children():
		_station_foot.remove_child(child)
		child.queue_free()
	_station_buttons.clear()
	match panel_id:
		"start":
			_station_kicker.text = "TAKTIKSTATION"
			_station_title.text = "Kampagne starten"
			_station_sub.text = "Die RSS Venator hält im Hoth-Sektor. Wähle einen Speicherplatz für eine neue Kampagne oder setze einen vorhandenen Einsatz fort."
			_fill_start_station()
			var back := _make_station_button("back", "Zurück zur Brückenübersicht", "", "quiet", "chevron_right")
			back.pressed.connect(func() -> void: return_to_overview(true))
			_station_foot.add_child(back)
		"quit":
			_station_kicker.text = "KOMMANDOSITZ"
			_station_title.text = "Spiel beenden?"
			_station_sub.text = "Die Brücke bleibt im Orbit der RSS Venator. Nicht gespeicherte Wellenfortschritte gehen verloren; abgeschlossene Speicherplätze bleiben erhalten."
			var cancel := _make_station_button("quit_cancel", "An Bord bleiben", "Zurück zur Kommandoübersicht", "primary", "chevron_right")
			cancel.pressed.connect(func() -> void: return_to_overview(true))
			_station_content.add_child(cancel)
			var confirm := _make_station_button("quit_confirm", "Spiel beenden", "Brücke herunterfahren und Spiel schließen", "quiet", "close")
			confirm.pressed.connect(func() -> void:
				_flight_locked = true
				quit_pressed.emit()
			)
			_station_content.add_child(confirm)
	_play_sound("ui_open")
	_focus_station_default.call_deferred()


func _focus_station_default() -> void:
	if _station_panel == null or not _station_panel.visible:
		return
	if _station_buttons.has("slot_1"):
		(_station_buttons["slot_1"] as Button).grab_focus()
	elif _station_buttons.has("quit_cancel"):
		(_station_buttons["quit_cancel"] as Button).grab_focus()


func play_sound(event_name: String) -> void:
	_play_sound(event_name)


func _fill_start_station() -> void:
	for child in _station_content.get_children():
		_station_content.remove_child(child)
		child.queue_free()
	var by_id: Dictionary = {}
	for info in _slot_summaries:
		if info is Dictionary:
			by_id[int((info as Dictionary).get("slot_id", 0))] = info
	for sid in SLOT_IDS:
		var info: Dictionary = by_id.get(sid, {})
		var occupied := bool(info.get("occupied", false))
		var corrupt := bool(info.get("corrupt", false))
		var backup := bool(info.get("backup_available", false))
		var slot_label := "%02d" % sid
		if corrupt:
			var b0 := _make_station_button("slot_%d" % sid, "Speicherplatz %s prüfen" % slot_label, "Beschädigt – Sicherung verwalten", "normal", "save")
			b0.pressed.connect(func() -> void: _on_station_slot_pressed(sid, "corrupt"))
			_station_content.add_child(b0)
		elif occupied:
			var cont_title := str(info.get("last_level_name", info.get("planet_name", "Hoth")))
			var cont_sub := "Platz %s · %s · %s" % [slot_label, str(info.get("planet_name", "Hoth")), cont_title]
			if bool(info.get("has_checkpoint", false)):
				cont_sub = "Platz %s · %s · Welle %d · Checkpoint" % [slot_label, str(info.get("planet_name", "Hoth")), int(info.get("checkpoint_wave", 0))]
			var b1 := _make_station_button("slot_%d" % sid, "Fortsetzen · Platz %s" % slot_label, cont_sub, "normal", "clock")
			b1.pressed.connect(func() -> void: _on_station_slot_pressed(sid, "continue"))
			_station_content.add_child(b1)
		else:
			var b2 := _make_station_button("slot_%d" % sid, "Neue Kampagne · Platz %s" % slot_label, "Freier Speicherplatz · Hoth-Kampagne", "primary" if sid == 1 else "normal", "wave")
			b2.pressed.connect(func() -> void: _on_station_slot_pressed(sid, "new"))
			_station_content.add_child(b2)
	var manage := _make_station_button("slot_manage", "Alle Speicherplätze verwalten", "Laden, überschreiben, löschen, sichern", "quiet", "save")
	manage.pressed.connect(func() -> void:
		_hide_station_panel()
		_station_mode = true
		slots_pressed.emit()
	)
	_station_content.add_child(manage)


func _on_station_slot_pressed(slot_id: int, mode: String) -> void:
	if _flight_locked or _closing:
		return
	_flight_locked = true
	match mode:
		"continue":
			slot_continue_requested.emit(slot_id)
		"new":
			slot_new_campaign_requested.emit(slot_id)
		_:
			_flight_locked = false
			_hide_station_panel()
			_station_mode = false
			slots_pressed.emit()


func _hide_station_panel() -> void:
	if _station_panel != null:
		_station_panel.visible = false
	_station_open = ""


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not _root.visible or _closing:
		return
	if not (event is InputEventKey) or not (event as InputEventKey).pressed or (event as InputEventKey).echo:
		return
	if (event as InputEventKey).keycode != KEY_ESCAPE:
		return
	if _flight_locked:
		get_viewport().set_input_as_handled()
		return
	if _station_panel != null and _station_panel.visible:
		get_viewport().set_input_as_handled()
		_play_sound("ui_back")
		return_to_overview(true)


func _process_station_panel_layout() -> void:
	if _station_panel == null or not _station_panel.visible or _root == null:
		return
	var w := _root.size.x
	var h := _root.size.y
	if w <= 0.0 or h <= 0.0:
		return
	var mx := clampf(w * 0.058, 22.0, 92.0)
	var pw := PANEL_WIDTH_COMPACT if w <= 900.0 else PANEL_WIDTH
	_station_panel.custom_minimum_size = Vector2(pw, 0.0)
	_station_panel.size.x = pw
	_station_panel.reset_size()
	_station_panel.size.x = pw
	var ph := _station_panel.size.y
	var y := clampf((h - ph) * 0.5, 78.0, maxf(78.0, h - ph - 46.0))
	_station_panel.position = Vector2(w - mx - pw, y)


func _play_sound(event_name: String) -> void:
	if event_name == "ui_hover":
		var now := Time.get_ticks_msec()
		if now - _last_hover_sound_ms < 45:
			return
		_last_hover_sound_ms = now
	ui_sound_requested.emit(event_name)


func _slide_content(id: String, target_x: float) -> void:
	var content: Control = _button_content.get(id, null)
	if content == null or not is_inside_tree():
		return
	var old: Tween = _slide_tweens.get(id, null)
	if old != null and old.is_valid():
		old.kill()
	var tween := create_tween()
	tween.set_ignore_time_scale(true)
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(content, "position:x", target_x, RepublicDesign.T_FAST)
	_slide_tweens[id] = tween


func _grab_default_focus() -> void:
	var continue_button: Button = _buttons.get("continue", null)
	if continue_button != null and not continue_button.disabled:
		continue_button.grab_focus()
		return
	var start_button: Button = _buttons.get("start", null)
	if start_button != null:
		start_button.grab_focus()


func _apply_layout() -> void:
	var w := _root.size.x
	var h := _root.size.y
	if w <= 0.0 or h <= 0.0:
		return
	var mx := clampf(w * 0.058, 22.0, 92.0)
	var top_pad := clampf(h * 0.08, 46.0, 82.0)
	var bottom_pad := clampf(h * 0.065, 40.0, 64.0)
	_content_margin.add_theme_constant_override("margin_left", int(mx))
	_content_margin.add_theme_constant_override("margin_right", int(mx))
	_content_margin.add_theme_constant_override("margin_top", int(top_pad))
	_content_margin.add_theme_constant_override("margin_bottom", int(bottom_pad))
	_top_margin.add_theme_constant_override("margin_left", int(mx))
	_top_margin.add_theme_constant_override("margin_right", int(mx))
	_top_margin.add_theme_constant_override("margin_top", int(clampf(h * 0.028, 16.0, 28.0)))
	_foot_margin.add_theme_constant_override("margin_left", int(mx))
	_foot_margin.add_theme_constant_override("margin_right", int(mx))
	_foot_margin.add_theme_constant_override("margin_bottom", int(clampf(h * 0.03, 14.0, 26.0)))

	var small_height := h <= 700.0
	var compact_width := w <= 900.0
	var base_size := clampf(w * 0.102, 68.0, 140.0)
	if small_height:
		base_size = clampf(w * 0.088, 50.0, 92.0)
	elif compact_width:
		base_size = clampf(w * 0.14, 60.0, 104.0)
	base_size = roundf(base_size)
	var echo_size := roundf(base_size * 0.40)
	var sub_size := roundf(clampf(w * 0.014, 13.0, 18.0))

	_echo_label.add_theme_font_size_override("font_size", int(echo_size))
	_echo_label.add_theme_font_override("font", UIStyle.spaced(UIStyle.display_font(300), echo_size * 0.4))
	_base_label.add_theme_font_size_override("font_size", int(base_size))
	_base_label.add_theme_font_override("font", UIStyle.spaced(UIStyle.display_font(700), base_size * 0.02))
	_sub_label.add_theme_font_size_override("font_size", int(sub_size))
	_sub_label.add_theme_font_override("font", UIStyle.spaced(UIStyle.display_font(500), sub_size * 0.34))

	const CAP_RATIO := 0.72
	var echo_ascent := UIStyle.display_font(300).get_ascent(int(echo_size))
	var base_ascent := UIStyle.display_font(700).get_ascent(int(base_size))
	var echo_cap := echo_size * CAP_RATIO
	var base_cap := base_size * CAP_RATIO
	var base_ink_top := echo_cap + echo_size * 0.125
	var echo_ink_offset := maxf(echo_ascent - echo_cap, 0.0)
	var base_ink_offset := maxf(base_ascent - base_cap, 0.0)
	_echo_label.position = Vector2(6.0, -echo_ink_offset)
	_base_label.position = Vector2(0.0, base_ink_top - base_ink_offset)
	_base_label.set_ink(base_ink_offset, base_cap * 1.02)
	_title_block.custom_minimum_size = Vector2(0.0, base_ink_top + base_cap + base_size * 0.05)
	_sub_margin.add_theme_constant_override("margin_top", int(round(base_size * 0.10)))

	_kicker.visible = not (small_height or compact_width)
	_lead_row.visible = not (small_height or compact_width)
	_foot_right.visible = not compact_width
	_content_row.add_theme_constant_override("separation", 22 if (small_height or compact_width) else 56)
	_actions.add_theme_constant_override("separation", 3 if small_height else 5)
	_actions_panel.custom_minimum_size = Vector2(PANEL_WIDTH_COMPACT if compact_width else PANEL_WIDTH, 0.0)
	if _actions_panel != null:
		_actions_panel.queue_redraw()


func _finish_close() -> void:
	_root.visible = false
	visible = false
	_closing = false
	_pending_action = ""
	_pending_return = false
	_flight_locked = false
	if _window != null:
		_window.cancel_flight()
	_hide_station_panel()
	_station_mode = false
	if _menu_viewport != null:
		_menu_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED


# --- Deko-Ebenen ----------------------------------------------------------------

class MenuRule extends Control:
	var from_color: Color = Color(0.62, 0.82, 1.0, 0.45)
	var thickness: float = 1.0

	func _init(color: Color = Color(0.62, 0.82, 1.0, 0.45), line_thickness: float = 1.0) -> void:
		from_color = color
		thickness = maxf(line_thickness, 1.0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(24.0, thickness)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		resized.connect(queue_redraw)

	func _draw() -> void:
		var w := size.x
		if w <= 1.0:
			return
		var y := size.y * 0.5
		const SEGMENTS := 14
		for i in SEGMENTS:
			var t0 := float(i) / float(SEGMENTS)
			var t1 := float(i + 1) / float(SEGMENTS)
			var a0 := pow(1.0 - t0, 1.6)
			var a1 := pow(1.0 - t1, 1.6)
			draw_line(Vector2(w * t0, y), Vector2(w * t1, y), Color(from_color.r, from_color.g, from_color.b, from_color.a * (a0 + a1) * 0.5), thickness, true)


class MenuDust extends Control:
	const COUNT := 64

	var _motes: Array[Dictionary] = []
	var _time: float = 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)
		var rng := RandomNumberGenerator.new()
		rng.seed = 90210
		for i in COUNT:
			var bokeh := i < 9
			_motes.append({
				"pos": Vector2(rng.randf(), rng.randf()),
				"vel": Vector2(rng.randf_range(0.004, 0.017), rng.randf_range(-0.011, -0.002)),
				"radius": rng.randf_range(3.0, 6.0) if bokeh else rng.randf_range(0.7, 2.1),
				"phase": rng.randf_range(0.0, TAU),
				"speed": rng.randf_range(0.4, 1.5),
				"warm": rng.randf() > 0.70,
				"bright": rng.randf_range(0.035, 0.075) if bokeh else rng.randf_range(0.22, 0.7),
			})

	func _process(delta: float) -> void:
		if not is_visible_in_tree() or size.x <= 0.0:
			return
		_time += delta
		for m in _motes:
			var pos: Vector2 = m["pos"] + (m["vel"] as Vector2) * delta
			pos.x = fposmod(pos.x, 1.04) - 0.02
			pos.y = fposmod(pos.y, 1.04) - 0.02
			m["pos"] = pos
		queue_redraw()

	func _draw() -> void:
		for m in _motes:
			var pos: Vector2 = m["pos"]
			var tw := 0.55 + 0.45 * sin(_time * float(m["speed"]) + float(m["phase"]))
			var col := Color(1.0, 0.86, 0.62) if bool(m["warm"]) else Color(0.70, 0.86, 1.0)
			col.a = float(m["bright"]) * tw
			draw_circle(pos * size, float(m["radius"]), col)


class MenuFrame extends Control:
	const INSET := 14.0
	const ARM := 24.0
	const COLOR := Color(0.58, 0.78, 0.96, 0.34)
	const HAIRLINE := Color(0.58, 0.78, 0.96, 0.07)
	const ACCENT := Color(0.961, 0.753, 0.290, 0.90)

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w <= INSET * 2.0 + ARM or h <= INSET * 2.0 + ARM:
			return
		draw_rect(Rect2(Vector2(INSET, INSET), Vector2(w - INSET * 2.0, h - INSET * 2.0)), HAIRLINE, false, 1.0)
		var pts: Array[Vector2] = [Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)]
		for i in 4:
			var corner: Vector2 = pts[i]
			var sx := 1.0 if corner.x <= 0.0 else -1.0
			var sy := 1.0 if corner.y <= 0.0 else -1.0
			var c := Vector2(corner.x + sx * INSET, corner.y + sy * INSET)
			draw_line(c, c + Vector2(sx * ARM, 0.0), COLOR, 1.8, true)
			draw_line(c, c + Vector2(0.0, sy * ARM), COLOR, 1.8, true)
			draw_line(c + Vector2(sx * (ARM - 5.0), 0.0), c + Vector2(sx * (ARM - 5.0), sy * 5.0), Color(COLOR.r, COLOR.g, COLOR.b, 0.22), 1.2, true)
		var tl := Vector2(INSET, INSET)
		draw_circle(tl, 2.6, ACCENT)
		draw_line(tl + Vector2(8.0, 0.0), tl + Vector2(22.0, 0.0), ACCENT, 2.0, true)
		draw_circle(Vector2(w - INSET, h - INSET), 2.2, Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.62))
