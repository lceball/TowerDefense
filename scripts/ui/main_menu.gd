class_name MainMenu
extends CanvasLayer
## Hauptmenü von Star Fight: dunkler, weich auslaufender Verlauf über der lebendigen
## Weltraum-Kulisse (Sternenfeld, Sternenzerstörer, Venator, Eisplanet mit Mond,
## Jäger, Asteroiden, Meteore und Laser). Großer STAR/FIGHT-Titel, Untertitel,
## Merkmals-Chips, Leittext und eine Glas-Kommandozentrale mit den Aktionsbuttons.
## Dazu dezente Bewegung: treibende Lichtpartikel, Eckklammern und ein weicher
## Lichtschein hinter dem Titel.

signal start_pressed
signal settings_pressed
signal help_pressed
signal quit_pressed

const LEAD_TEXT := "Die imperiale Flotte rückt in die äußeren Systeme vor. Auf Hoth beginnt der Kampf um die Galaxis: Errichte Verteidigungslinien gegen Sturmtruppen, AT-ST und AT-AT, halte zehn Wellen stand und schütze den Schildgenerator. Weitere Planeten folgen."
const TOP_LEFT_TEXT := "Rebellen-Flotte · Rand der Galaxis"
const VERSION_TEXT := "Star Fight v1.0"
const FOOT_LEFT_TEXT := "Steuerung in den Einstellungen frei belegbar · Handbuch unter Hilfe & Anleitung"
const FOOT_RIGHT_TEXT := "Zehn Wellen bis zum AT-AT"
const SECTOR_TEXT := "Sektor Hoth"
const KICKER_TEXT := "Kampagne · Eiswelt"
const PANEL_HEADER_TEXT := "Kommandozentrale"
const PANEL_STATUS_TEXT := "● Bereit"

var _root: Control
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
var _slide_tweens: Dictionary = {}
var _closing: bool = false
var _tween: Tween = null


func _ready() -> void:
	layer = 30
	_build()
	_root.visible = false
	visible = false


# --- Öffentliche Steuerung ----------------------------------------------------

func open(animated: bool = true) -> void:
	_closing = false
	visible = true
	_root.visible = true
	if _tween != null and _tween.is_valid():
		_tween.kill()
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
		_tween.tween_property(_root, "modulate:a", 1.0, 0.45)
		_tween.tween_property(_brand, "modulate:a", 1.0, 0.62).from(0.0).set_delay(0.08)
		_tween.tween_property(_actions_panel, "modulate:a", 1.0, 0.52).from(0.0).set_delay(0.20)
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
	_tween.tween_property(_root, "modulate:a", 0.0, 0.22)
	_tween.tween_callback(_finish_close)


func close_instant() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_closing = false
	_root.visible = false
	_root.modulate.a = 1.0
	_brand.modulate.a = 1.0
	_actions.modulate.a = 1.0
	_actions_panel.modulate.a = 1.0
	visible = false


func is_open() -> bool:
	return _root.visible and not _closing


func is_closing() -> bool:
	return _closing


func get_button(id: String) -> Button:
	return _buttons.get(id, null)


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

	# Hintergrund: dunkler Verlauf von links nach rechts + dunkler Saum unten,
	# damit Titel und Text ruhig lesbar bleiben und rechts die Kulisse wirkt.
	var side_gradient := Gradient.new()
	side_gradient.offsets = PackedFloat32Array([0.0, 0.30, 0.58, 0.84, 1.0])
	side_gradient.colors = PackedColorArray([
		Color(4.0 / 255.0, 8.0 / 255.0, 18.0 / 255.0, 0.90),
		Color(6.0 / 255.0, 12.0 / 255.0, 26.0 / 255.0, 0.72),
		Color(7.0 / 255.0, 15.0 / 255.0, 30.0 / 255.0, 0.30),
		Color(7.0 / 255.0, 16.0 / 255.0, 28.0 / 255.0, 0.03),
		Color(7.0 / 255.0, 16.0 / 255.0, 28.0 / 255.0, 0.0),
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
		Color(3.0 / 255.0, 8.0 / 255.0, 15.0 / 255.0, 0.0),
		Color(3.0 / 255.0, 8.0 / 255.0, 15.0 / 255.0, 0.58),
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

	# Dunkler Saum oben, damit Kopfzeile und Version immer lesbar bleiben.
	var top_gradient := Gradient.new()
	top_gradient.offsets = PackedFloat32Array([0.0, 1.0])
	top_gradient.colors = PackedColorArray([
		Color(3.0 / 255.0, 8.0 / 255.0, 16.0 / 255.0, 0.62),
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

	# Weicher blauer Lichtschein hinter dem Titelblock.
	var glow_gradient := Gradient.new()
	glow_gradient.offsets = PackedFloat32Array([0.0, 0.50, 1.0])
	glow_gradient.colors = PackedColorArray([
		Color(0.24, 0.48, 0.88, 0.20),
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

	# Schwebende Lichtpartikel (Bewegung im Menü).
	_dust = MenuDust.new()
	_dust.name = "Dust"
	_dust.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_dust)

	# Dezente Eckklammern als Rahmen.
	_frame = MenuFrame.new()
	_frame.name = "Frame"
	_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_frame)

	# Kopfzeile: gelber Akzentbalken, Flotten-Zeile links, Sektor-Chip und Version rechts.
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
	tick.color = UIStyle.EMBER
	tick.custom_minimum_size = Vector2(3, 11)
	tick.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(tick)
	top_row.add_child(UIStyle.label(TOP_LEFT_TEXT, 10, UIStyle.MENU_TOP_TEXT, 600, false, true, 1.5))
	var top_spacer := Control.new()
	top_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(top_spacer)
	var sector_chip := PanelContainer.new()
	sector_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sector_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sector_chip.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.tag_box(UIStyle.EMBER), 7, 1, 7, 2))
	sector_chip.add_child(UIStyle.label(SECTOR_TEXT, 9, UIStyle.EMBER.lightened(0.22), 700, false, true, 0.9))
	top_row.add_child(sector_chip)
	var ver_spacer := Control.new()
	ver_spacer.custom_minimum_size = Vector2(6, 0)
	ver_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(ver_spacer)
	top_row.add_child(UIStyle.label(VERSION_TEXT, 10, UIStyle.MENU_VERSION_TEXT, 600, false, true, 0.9))

	# Inhalt: Marke links, Kommandozentrale rechts, vertikal zentriert.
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

	# Aufsatz über dem Titel: kurze Linie + Kampagnen-Zeile.
	_kicker = HBoxContainer.new()
	_kicker.name = "Kicker"
	_kicker.add_theme_constant_override("separation", 10)
	_kicker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_brand.add_child(_kicker)
	var kicker_line := ColorRect.new()
	kicker_line.color = UIStyle.EMBER
	kicker_line.custom_minimum_size = Vector2(28, 2)
	kicker_line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	kicker_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kicker.add_child(kicker_line)
	_kicker.add_child(UIStyle.label(KICKER_TEXT, 10, UIStyle.EMBER, 700, false, true, 2.0))

	# Titelblock: STAR über FIGHT, exakt über die Schriftmetrik ausgerichtet.
	_title_block = Control.new()
	_title_block.name = "TitleBlock"
	_title_block.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_block.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_brand.add_child(_title_block)
	_echo_label = UIStyle.label("STAR", 56, UIStyle.TITLE_SMALL, 300, true, true, 22.0)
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
	_sub_label = UIStyle.label("KAMPF UM DIE GALAXIS", 18, UIStyle.ICE, 500, true, true, 6.0)
	_sub_margin.add_child(_sub_label)

	# Drei kompakte Merkmale unter dem Untertitel.
	var chips_margin := MarginContainer.new()
	chips_margin.name = "TitleChips"
	chips_margin.add_theme_constant_override("margin_top", 10)
	chips_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_brand.add_child(chips_margin)
	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 5)
	chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chips_margin.add_child(chips)
	for chip_entry in [["ZEHN WELLEN", UIStyle.ICE], ["VIER TURMTYPEN", UIStyle.EMBER], ["AT-AT-BOSS", UIStyle.WARNING]]:
		var chip := PanelContainer.new()
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var chip_color: Color = chip_entry[1]
		chip.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.tag_box(chip_color, false), 7, 1, 7, 2))
		chip.add_child(UIStyle.label(str(chip_entry[0]), 9, chip_color.lightened(0.20), 700, false, false, 0.9))
		chips.add_child(chip)

	var lead_margin := MarginContainer.new()
	lead_margin.add_theme_constant_override("margin_top", 14)
	lead_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_brand.add_child(lead_margin)
	_lead_row = HBoxContainer.new()
	_lead_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lead_margin.add_child(_lead_row)
	_lead_label = UIStyle.label(LEAD_TEXT, 13, UIStyle.TEXT_LEAD)
	_lead_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lead_label.custom_minimum_size = Vector2(400, 0)
	_lead_label.add_theme_constant_override("line_spacing", 4)
	_lead_row.add_child(_lead_label)
	var lead_spacer := Control.new()
	lead_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lead_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lead_row.add_child(lead_spacer)

	# Kommandozentrale: scharfe, abgeschrägte Feldterminal-Platte mit Ember-Kante.
	_actions_panel = PanelContainer.new()
	_actions_panel.name = "ActionsPanel"
	_actions_panel.custom_minimum_size = Vector2(328, 0)
	_actions_panel.size_flags_horizontal = Control.SIZE_SHRINK_END
	_actions_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_actions_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_actions_panel.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.command_panel_box(UIStyle.EMBER, 16.0), 12, 12, 12, 12))
	_content_row.add_child(_actions_panel)
	var panel_col := VBoxContainer.new()
	panel_col.add_theme_constant_override("separation", 8)
	panel_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_actions_panel.add_child(panel_col)
	var panel_head := HBoxContainer.new()
	panel_head.add_theme_constant_override("separation", 6)
	panel_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel_col.add_child(panel_head)
	var head_tick := ColorRect.new()
	head_tick.color = UIStyle.EMBER
	head_tick.custom_minimum_size = Vector2(2, 10)
	head_tick.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head_tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel_head.add_child(head_tick)
	var head_label := UIStyle.label(PANEL_HEADER_TEXT, 10, UIStyle.TEXT, 700, false, true, 1.6)
	head_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	panel_head.add_child(head_label)
	var head_spacer := Control.new()
	head_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel_head.add_child(head_spacer)
	var status_label := UIStyle.label(PANEL_STATUS_TEXT, 9, UIStyle.SUCCESS_BRIGHT, 700, false, true, 0.9)
	status_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	panel_head.add_child(status_label)
	var divider := ColorRect.new()
	divider.color = Color(0.62, 0.82, 1.0, 0.16)
	divider.custom_minimum_size = Vector2(0, 1)
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel_col.add_child(divider)

	_actions = VBoxContainer.new()
	_actions.name = "Actions"
	_actions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_actions.add_theme_constant_override("separation", 4)
	_actions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel_col.add_child(_actions)

	_add_action_button("start", "Spiel starten", "Neue Schlacht beginnen", "primary", "wave")
	_add_action_button("continue", "Fortsetzen", "Kein Spielstand vorhanden", "disabled", "clock")
	_add_action_button("settings", "Einstellungen", "Grafik, Sound, Steuerung und Spiel", "normal", "settings")
	_add_action_button("help", "Hilfe & Anleitung", "Türme, Gegner, Steuerung und Tipps", "normal", "help")
	var quit_gap := MarginContainer.new()
	quit_gap.add_theme_constant_override("margin_top", 3)
	quit_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quit_gap.add_child(divider.duplicate())
	_actions.add_child(quit_gap)
	_add_action_button("quit", "Spiel beenden", "", "quiet", "close")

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
	foot_tick.color = UIStyle.EMBER
	foot_tick.custom_minimum_size = Vector2(12, 2)
	foot_tick.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot_tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot_row.add_child(foot_tick)
	foot_row.add_child(UIStyle.label(FOOT_LEFT_TEXT, 10, UIStyle.FOOTER_TEXT, 400, false, false, 0.2))
	var foot_spacer := Control.new()
	foot_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot_row.add_child(foot_spacer)
	_foot_right = UIStyle.label(FOOT_RIGHT_TEXT, 10, UIStyle.FOOTER_TEXT, 400, false, false, 0.2)
	foot_row.add_child(_foot_right)


func _add_action_button(id: String, label_text: String, sub_text: String, kind: String, icon_kind: String = "") -> void:
	var primary := kind == "primary"
	var disabled := kind == "disabled"
	var quiet := kind == "quiet"
	var min_height := 34 if quiet else (58 if primary else 49)
	var button := Button.new()
	button.name = "Button_" + id
	button.focus_mode = Control.FOCUS_ALL
	button.custom_minimum_size = Vector2(0, min_height)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.clip_contents = true
	button.disabled = disabled
	var box_kind := "signal" if primary else ("quiet" if quiet else "ghost")
	var normal := UIStyle.padded(UIStyle.command_button_box(box_kind, false, disabled, false), 10, 6, 10, 6)
	var hover := UIStyle.padded(UIStyle.command_button_box(box_kind, true, false, false), 10, 6, 10, 6)
	var disabled_box := UIStyle.padded(UIStyle.command_button_box(box_kind, false, true, false), 10, 6, 10, 6)
	var title_color := UIStyle.TEXT
	var sub_color := Color(0.66, 0.76, 0.86, 0.82)
	var icon_color := UIStyle.ICE
	if primary:
		title_color = UIStyle.SIGNAL_INK
		sub_color = Color(0.11, 0.09, 0.03, 0.82)
		icon_color = UIStyle.SIGNAL_INK
	elif disabled:
		title_color = Color(0.74, 0.80, 0.88, 0.52)
		sub_color = Color(0.68, 0.75, 0.84, 0.40)
		icon_color = Color(0.68, 0.76, 0.86, 0.42)
	elif quiet:
		title_color = Color(0.72, 0.79, 0.87, 0.82)
		icon_color = Color(0.72, 0.79, 0.87, 0.62)
	var title_size := 12 if quiet else (15 if primary else 14)
	UIStyle.apply_button(button, normal, hover, hover, disabled_box, title_color, title_size, 600, false, null, null, title_color, 12.0)
	if not disabled:
		UIStyle.attach_motion(button, 0.99, 0.975)
	_actions.add_child(button)

	var content := MarginContainer.new()
	content.set_anchors_preset(Control.PRESET_FULL_RECT)
	content.add_theme_constant_override("margin_left", 11)
	content.add_theme_constant_override("margin_right", 9)
	content.add_theme_constant_override("margin_top", 0)
	content.add_theme_constant_override("margin_bottom", 0)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(content)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(row)

	var row_icon := UIIcon.new(icon_kind, icon_color, 16.0 if not quiet else 13.0)
	row_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(row_icon)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", -1)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)

	var title_weight := 700 if primary else (500 if (quiet or disabled) else 600)
	var title_label := UIStyle.label(label_text, title_size, title_color, title_weight, false, false, 0.18 if not quiet else 0.0)
	col.add_child(title_label)
	if not sub_text.is_empty():
		col.add_child(UIStyle.label(sub_text, 10, sub_color))

	if not disabled and not quiet:
		var chevron_color := icon_color if primary else Color(UIStyle.ICE.r, UIStyle.ICE.g, UIStyle.ICE.b, 0.65)
		var chevron := UIIcon.new("chevron_right", chevron_color, 11.0)
		chevron.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(chevron)

	_buttons[id] = button
	_button_content[id] = content
	if not disabled:
		button.mouse_entered.connect(func() -> void: _slide_content(id, 4.0))
		button.mouse_exited.connect(func() -> void: _slide_content(id, 0.0))
	match id:
		"start":
			button.pressed.connect(func() -> void: start_pressed.emit())
		"settings":
			button.pressed.connect(func() -> void: settings_pressed.emit())
		"help":
			button.pressed.connect(func() -> void: help_pressed.emit())
		"quit":
			button.pressed.connect(func() -> void: quit_pressed.emit())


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
	tween.tween_property(content, "position:x", target_x, 0.14)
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

	# Zeilen wie im alten CSS: ECHO mit Zeilenhöhe 1, BASE mit Zeilenhöhe .8 und
	# engem Abstand (0.125 em). Die Labels werden über die Schriftmetrik ausgerichtet.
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
	_actions.add_theme_constant_override("separation", 3 if small_height else 4)
	_actions_panel.custom_minimum_size = Vector2(280.0 if compact_width else 328.0, 0.0)


func _finish_close() -> void:
	_root.visible = false
	visible = false
	_closing = false


# --- Deko-Ebenen ----------------------------------------------------------------

## Schwebende Lichtpartikel (Staub und Glut) über dem Weltraum, langsam treibend.
class MenuDust extends Control:
	const COUNT := 56

	var _motes: Array[Dictionary] = []
	var _time: float = 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)
		var rng := RandomNumberGenerator.new()
		rng.seed = 90210
		for i in COUNT:
			var bokeh := i < 8
			_motes.append({
				"pos": Vector2(rng.randf(), rng.randf()),
				"vel": Vector2(rng.randf_range(0.004, 0.017), rng.randf_range(-0.011, -0.002)),
				"radius": rng.randf_range(3.0, 6.0) if bokeh else rng.randf_range(0.7, 2.1),
				"phase": rng.randf_range(0.0, TAU),
				"speed": rng.randf_range(0.4, 1.5),
				"warm": rng.randf() > 0.76,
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


## Dezente Eckklammern als Bilderrahmen um das Menü.
class MenuFrame extends Control:
	const INSET := 14.0
	const ARM := 20.0
	const COLOR := Color(0.58, 0.76, 0.94, 0.26)
	const ACCENT := Color(0.961, 0.82, 0.26, 0.80)

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w <= INSET * 2.0 + ARM or h <= INSET * 2.0 + ARM:
			return
		var pts: Array[Vector2] = [Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)]
		for i in 4:
			var corner: Vector2 = pts[i]
			# Richtung von der Ecke ins Bild hinein (früher zeigten die Klammern nach außen und lagen außerhalb des Bildes).
			var sx := 1.0 if corner.x <= 0.0 else -1.0
			var sy := 1.0 if corner.y <= 0.0 else -1.0
			var c := Vector2(corner.x + sx * INSET, corner.y + sy * INSET)
			draw_line(c, c + Vector2(sx * ARM, 0.0), COLOR, 1.5, true)
			draw_line(c, c + Vector2(0.0, sy * ARM), COLOR, 1.5, true)
		# Kleine gelbe Markierung an der oberen linken Klammer.
		var tl := Vector2(INSET, INSET)
		draw_circle(tl, 2.4, ACCENT)
