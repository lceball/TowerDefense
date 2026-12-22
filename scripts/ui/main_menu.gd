class_name MainMenu
extends CanvasLayer
## Hauptmenü im Design des alten Spiels: dunkler Verlauf über der live gerenderten
## 3D-Szene, großer ECHO/BASE-Titel, Untertitel, Leittext und vier Aktionsbuttons.
## Texte, Größen und Farben folgen der alten index.html (#mainMenu, .menuBtn ...).

signal start_pressed
signal settings_pressed
signal help_pressed
signal quit_pressed

const LEAD_TEXT := "Die imperiale Armee rückt mit Sturmtruppen, AT-ST und dem AT-AT auf die geheime Basis der Rebellion vor. Errichte Verteidigungslinien, halte zehn Wellen stand und schütze den Schildgenerator."
const TOP_LEFT_TEXT := "Rebellen-Kommando · Hoth-Sektor"
const VERSION_TEXT := "Echo Base v1.0"
const FOOT_LEFT_TEXT := "Ziehen dreht die Kamera · Mausrad zoomt · Tasten in den Einstellungen frei belegbar"
const FOOT_RIGHT_TEXT := "Zehn Wellen bis zum AT-AT"

var _root: Control
var _content_margin: MarginContainer
var _top_margin: MarginContainer
var _foot_margin: MarginContainer
var _brand: VBoxContainer
var _actions: VBoxContainer
var _title_block: Control
var _echo_label: Label
var _base_label: GradientLabel
var _sub_margin: MarginContainer
var _sub_label: Label
var _lead_row: HBoxContainer
var _lead_label: Label
var _foot_right: Label
var _content_row: HBoxContainer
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
		_actions.modulate.a = 0.0
		_tween = create_tween()
		_tween.set_ignore_time_scale(true)
		_tween.set_parallel(true)
		_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_tween.tween_property(_root, "modulate:a", 1.0, 0.38)
		_tween.tween_property(_actions, "modulate:a", 1.0, 0.34).from(0.0).set_delay(0.08)
		_tween.set_parallel(false)
	else:
		_root.modulate.a = 1.0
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
	_actions.modulate.a = 1.0
	visible = false


func is_open() -> bool:
	return _root.visible and not _closing


func is_closing() -> bool:
	return _closing


func get_button(id: String) -> Button:
	return _buttons.get(id, null)


func get_title_texts() -> Dictionary:
	return {"echo": _echo_label.text, "base": _base_label.text, "sub": _sub_label.text, "lead": _lead_label.text}


# --- Aufbau -------------------------------------------------------------------

func _build() -> void:
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.theme = UIStyle.build_theme()
	add_child(_root)
	_root.resized.connect(_apply_layout)

	# Hintergrund: dunkler Verlauf von links nach rechts + dunkler Saum unten.
	var side_gradient := Gradient.new()
	side_gradient.offsets = PackedFloat32Array([0.0, 0.28, 0.57, 0.84, 1.0])
	side_gradient.colors = PackedColorArray([
		Color(4.0 / 255.0, 10.0 / 255.0, 18.0 / 255.0, 0.96),
		Color(6.0 / 255.0, 14.0 / 255.0, 25.0 / 255.0, 0.88),
		Color(7.0 / 255.0, 16.0 / 255.0, 28.0 / 255.0, 0.50),
		Color(7.0 / 255.0, 16.0 / 255.0, 28.0 / 255.0, 0.06),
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
		Color(3.0 / 255.0, 8.0 / 255.0, 15.0 / 255.0, 0.62),
	])
	var bottom_tex := GradientTexture2D.new()
	bottom_tex.gradient = bottom_gradient
	bottom_tex.width = 4
	bottom_tex.height = 256
	bottom_tex.fill = GradientTexture2D.FILL_LINEAR
	bottom_tex.fill_from = Vector2(0.0, 0.0)
	bottom_tex.fill_to = Vector2(0.0, 1.0)
	var bottom := TextureRect.new()
	bottom.texture = bottom_tex
	bottom.anchor_left = 0.0
	bottom.anchor_right = 1.0
	bottom.anchor_top = 0.64
	bottom.anchor_bottom = 1.0
	bottom.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bottom.stretch_mode = TextureRect.STRETCH_SCALE
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bottom)

	# Kopfzeile.
	_top_margin = MarginContainer.new()
	_top_margin.name = "TopLine"
	_top_margin.anchor_left = 0.0
	_top_margin.anchor_right = 1.0
	_top_margin.anchor_top = 0.0
	_top_margin.anchor_bottom = 0.0
	_top_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_top_margin)
	var top_row := HBoxContainer.new()
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_margin.add_child(top_row)
	top_row.add_child(UIStyle.label(TOP_LEFT_TEXT, 11, UIStyle.MENU_TOP_TEXT, 600, false, true, 1.7))
	var top_spacer := Control.new()
	top_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(top_spacer)
	top_row.add_child(UIStyle.label(VERSION_TEXT, 11, UIStyle.MENU_VERSION_TEXT, 600, false, true, 0.9))

	# Inhalt: Marke links, Aktionen rechts, vertikal zentriert.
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
	_content_row.add_theme_constant_override("separation", 48)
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

	# Titelblock: ECHO über BASE, exakt über die Schriftmetrik ausgerichtet.
	_title_block = Control.new()
	_title_block.name = "TitleBlock"
	_title_block.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_block.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_brand.add_child(_title_block)
	_echo_label = UIStyle.label("ECHO", 56, UIStyle.TITLE_SMALL, 300, true, true, 22.0)
	_title_block.add_child(_echo_label)
	_base_label = GradientLabel.new()
	_base_label.name = "TitleBase"
	_base_label.text = "BASE"
	_base_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_base_label.set_gradient(Color("#ffffff"), Color("#cfe7fb"), Color("#86b9e2"), 0.48)
	_title_block.add_child(_base_label)

	_sub_margin = MarginContainer.new()
	_sub_margin.add_theme_constant_override("margin_top", 14)
	_sub_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_brand.add_child(_sub_margin)
	_sub_label = UIStyle.label("SCHLACHT VON HOTH", 20, UIStyle.ACCENT, 500, true, true, 7.0)
	_sub_margin.add_child(_sub_label)

	# Drei kompakte Merkmale unter dem Untertitel.
	var chips_margin := MarginContainer.new()
	chips_margin.name = "TitleChips"
	chips_margin.add_theme_constant_override("margin_top", 12)
	chips_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_brand.add_child(chips_margin)
	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 6)
	chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chips_margin.add_child(chips)
	for chip_text in ["ZEHN WELLEN", "DREI TURMTYPEN", "AT-AT-BOSS"]:
		var chip := PanelContainer.new()
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.chip_box(UIStyle.CHIP_NEUTRAL_BORDER), 9, 3, 9, 4))
		chip.add_child(UIStyle.label(chip_text, 10, UIStyle.TEXT_SOFT, 700, false, false, 0.9))
		chips.add_child(chip)

	var lead_margin := MarginContainer.new()
	lead_margin.add_theme_constant_override("margin_top", 22)
	lead_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_brand.add_child(lead_margin)
	_lead_row = HBoxContainer.new()
	_lead_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lead_margin.add_child(_lead_row)
	_lead_label = UIStyle.label(LEAD_TEXT, 14, UIStyle.TEXT_LEAD)
	_lead_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lead_label.custom_minimum_size = Vector2(356, 0)
	_lead_label.add_theme_constant_override("line_spacing", 5)
	_lead_row.add_child(_lead_label)
	var lead_spacer := Control.new()
	lead_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lead_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lead_row.add_child(lead_spacer)

	_actions = VBoxContainer.new()
	_actions.name = "Actions"
	_actions.custom_minimum_size = Vector2(356, 0)
	_actions.size_flags_horizontal = Control.SIZE_SHRINK_END
	_actions.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_actions.add_theme_constant_override("separation", 10)
	_actions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content_row.add_child(_actions)

	_add_action_button("start", "Spiel starten", "Neue Schlacht beginnen", "primary", "▶")
	_add_action_button("continue", "Fortsetzen", "Kein Spielstand vorhanden", "disabled", "↻")
	_add_action_button("settings", "Einstellungen", "Grafik, Sound, Steuerung und Spiel", "normal", "⚙")
	_add_action_button("help", "Hilfe & Anleitung", "Türme, Gegner, Steuerung und Tipps", "normal", "?")
	_add_action_button("quit", "Spiel beenden", "", "quiet", "✕")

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
	foot_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_foot_margin.add_child(foot_row)
	foot_row.add_child(UIStyle.label(FOOT_LEFT_TEXT, 11, UIStyle.FOOTER_TEXT, 400, false, false, 0.2))
	var foot_spacer := Control.new()
	foot_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot_row.add_child(foot_spacer)
	_foot_right = UIStyle.label(FOOT_RIGHT_TEXT, 11, UIStyle.FOOTER_TEXT, 400, false, false, 0.2)
	foot_row.add_child(_foot_right)


func _add_action_button(id: String, label_text: String, sub_text: String, kind: String, glyph: String = "") -> void:
	var primary := kind == "primary"
	var disabled := kind == "disabled"
	var quiet := kind == "quiet"
	var top_pad := 10.0 if quiet else 13.0
	var button := Button.new()
	button.name = "Button_" + id
	button.focus_mode = Control.FOCUS_ALL
	button.custom_minimum_size = Vector2(0, 39 if quiet else 64)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.clip_contents = true
	button.disabled = disabled
	var normal := UIStyle.padded(UIStyle.menu_button_box(primary, false, disabled, quiet), 16, top_pad, 17, top_pad)
	var hover := UIStyle.padded(UIStyle.menu_button_box(primary, true, false, quiet), 16, top_pad, 17, top_pad)
	var disabled_box := UIStyle.padded(UIStyle.menu_button_box(primary, false, true, quiet), 16, top_pad, 17, top_pad)
	var title_color := UIStyle.TEXT
	var sub_color := UIStyle.PRIMARY_TEXT_SUB if primary else UIStyle.MUTED
	if disabled:
		title_color = UIStyle.MENU_DISABLED_TEXT
		sub_color = UIStyle.MENU_DISABLED_SUB
	elif quiet:
		title_color = UIStyle.QUIET_TEXT
	UIStyle.apply_button(button, normal, hover, hover, disabled_box, title_color, 16, 600, false, null, null, UIStyle.MENU_DISABLED_TEXT, 12.0)
	if not disabled:
		UIStyle.attach_motion(button, 0.985, 0.97)
	_actions.add_child(button)

	var content := MarginContainer.new()
	content.set_anchors_preset(Control.PRESET_FULL_RECT)
	content.add_theme_constant_override("margin_left", 16)
	content.add_theme_constant_override("margin_right", 17)
	content.add_theme_constant_override("margin_top", int(top_pad))
	content.add_theme_constant_override("margin_bottom", int(top_pad))
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(content)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(row)

	# Icon links: primärer Button mit gefüllter Plakette, sonst dezentes Symbol.
	var glyph_color := title_color
	if primary:
		glyph_color = Color(1.0, 1.0, 1.0, 0.95)
	var icon_holder := PanelContainer.new()
	icon_holder.custom_minimum_size = Vector2(30, 30)
	icon_holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if primary:
		icon_holder.add_theme_stylebox_override("panel", UIStyle.icon_badge_box(Color.WHITE, 9.0))
	else:
		icon_holder.add_theme_stylebox_override("panel", UIStyle.flat_box(Color(1.0, 1.0, 1.0, 0.035), 9.0, Color(1.0, 1.0, 1.0, 0.08), 1.0))
	var glyph_label := UIStyle.label(glyph, 13, glyph_color, 600)
	glyph_label.add_theme_font_override("font", UIStyle.icon_font(600))
	glyph_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	glyph_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	icon_holder.add_child(glyph_label)
	row.add_child(icon_holder)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)

	var title_size := 14 if quiet else 16
	var title_weight := 500 if (quiet or disabled) else 600
	var title_label := UIStyle.label(label_text, title_size, title_color, title_weight, false, false, 0.16 if not quiet else 0.0)
	col.add_child(title_label)
	if not sub_text.is_empty():
		col.add_child(UIStyle.label(sub_text, 12, sub_color))

	_buttons[id] = button
	_button_content[id] = content
	if not disabled:
		button.mouse_entered.connect(func() -> void: _slide_content(id, 3.0))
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
	var mx := clampf(w * 0.06, 24.0, 100.0)
	var top_pad := clampf(h * 0.08, 52.0, 84.0)
	var bottom_pad := clampf(h * 0.07, 48.0, 70.0)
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
	var base_size := clampf(w * 0.11, 76.0, 150.0)
	if small_height:
		base_size = clampf(w * 0.09, 52.0, 96.0)
	elif compact_width:
		base_size = clampf(w * 0.15, 64.0, 112.0)
	base_size = roundf(base_size)
	var echo_size := roundf(base_size * 0.4)
	var sub_size := roundf(clampf(w * 0.0155, 15.0, 20.0))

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
	_sub_margin.add_theme_constant_override("margin_top", int(round(base_size * 0.12)))

	_lead_row.visible = not (small_height or compact_width)
	_foot_right.visible = not compact_width
	_content_row.add_theme_constant_override("separation", 24 if (small_height or compact_width) else 48)
	_actions.add_theme_constant_override("separation", 8 if small_height else 10)


func _finish_close() -> void:
	_root.visible = false
	visible = false
	_closing = false
