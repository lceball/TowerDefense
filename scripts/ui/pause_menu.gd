class_name PauseMenu
extends CanvasLayer
## Pausenmenü der laufenden Schlacht (Button „Ⅱ“ im Status-Dock).
## Native Controls im gemeinsamen Glas-Design: Weiter, Einstellungen, Hilfe & Anleitung,
## Neue Schlacht und Zum Hauptmenü. Esc setzt die Schlacht fort.

signal resume_pressed
signal settings_pressed
signal guide_pressed
signal new_game_pressed
signal main_menu_pressed

const PANEL_WIDTH := 400.0

var _root: Control
var _panel: PanelContainer
var _open: bool = false
var _tween: Tween = null
var _buttons: Dictionary = {}


func _ready() -> void:
	layer = 55
	_build()
	_root.visible = false


# --- Öffentliche Steuerung ----------------------------------------------------

func open() -> void:
	if not is_inside_tree():
		return
	_open = true
	_root.visible = true
	_root.modulate.a = 0.0
	_panel.scale = Vector2(0.985, 0.985)
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.set_ignore_time_scale(true)
	_tween.set_parallel(true)
	_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_root, "modulate:a", 1.0, 0.16)
	_tween.tween_property(_panel, "scale", Vector2.ONE, 0.16)
	var resume_button: Button = _buttons.get("resume", null)
	if resume_button != null:
		resume_button.grab_focus.call_deferred()


func close() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_open = false
	_root.visible = false
	_root.modulate.a = 1.0
	_panel.scale = Vector2.ONE


func is_open() -> bool:
	return _open


func get_button(id: String) -> Button:
	return _buttons.get(id, null)


func _input(event: InputEvent) -> void:
	if not _open or not (event is InputEventKey):
		return
	var key := event as InputEventKey
	if key.pressed and not key.echo and key.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		resume_pressed.emit()


# --- Aufbau -------------------------------------------------------------------

func _build() -> void:
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.theme = UIStyle.build_theme()
	add_child(_root)
	_root.resized.connect(_layout)

	var dim := ColorRect.new()
	dim.color = Color(2.0 / 255.0, 6.0 / 255.0, 12.0 / 255.0, 0.62)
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
	_panel.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.sheet_box(), 28, 24, 28, 22))
	center.add_child(_panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	_panel.add_child(col)

	var eyebrow := UIStyle.eyebrow("Gefechtssteuerung", UIStyle.EYEBROW)
	eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(eyebrow)

	var title := UIStyle.label("Pause", 32, UIStyle.TEXT_BRIGHT, 700, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_constant_override("line_spacing", -4)
	col.add_child(_margin_wrap(title, 4, 0, 4, 0))

	var sub := UIStyle.label("Die Schlacht ist angehalten.", 13, UIStyle.TEXT_SOFT)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_margin_wrap(sub, 0, 2, 0, 14))

	col.add_child(_divider(UIStyle.SECTION_RULE))

	var buttons := VBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	col.add_child(_margin_wrap(buttons, 0, 14, 0, 0))
	_add_button(buttons, "resume", "Weiter", "▶", "green", true)
	_add_button(buttons, "settings", "Einstellungen", "⚙", "upgrade", false)
	_add_button(buttons, "guide", "Hilfe & Anleitung", "?", "neutral", false)
	_add_button(buttons, "new_game", "Neue Schlacht", "↺", "ghost", false)
	_add_button(buttons, "main_menu", "Zum Hauptmenü", "⌂", "danger", false)

	var hint := UIStyle.label("Esc setzt die Schlacht fort", 11, UIStyle.FOOTER_TEXT)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_margin_wrap(hint, 0, 14, 0, 0))

	_layout.call_deferred()


func _layout() -> void:
	if _panel == null:
		return
	var view := Vector2(1280, 720)
	if is_inside_tree():
		view = get_viewport().get_visible_rect().size
	if _root.size.x > 0.0 and _root.size.y > 0.0:
		view = _root.size
	_panel.custom_minimum_size = Vector2(minf(PANEL_WIDTH, maxf(300.0, view.x - 36.0)), 0.0)
	_panel.pivot_offset = _panel.size * 0.5 if _panel.size.x > 0.0 else Vector2.ZERO


func _add_button(parent: VBoxContainer, id: String, text: String, glyph: String, kind: String, primary: bool) -> void:
	var color := UIStyle.TEXT
	match kind:
		"green":
			color = UIStyle.BIG_GREEN_TEXT
		"upgrade":
			color = UIStyle.BIG_UPGRADE_TEXT
		"danger":
			color = UIStyle.BIG_DANGER_TEXT
		"ghost":
			color = UIStyle.BTN_GHOST_TEXT
	var button := Button.new()
	button.name = "Pause_" + id
	button.custom_minimum_size = Vector2(0, 46 if primary else 40)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_ALL
	var top_pad := 13 if primary else 10
	UIStyle.apply_button(button,
		UIStyle.padded(UIStyle.big_button_box(kind), 18, top_pad, 18, top_pad),
		UIStyle.padded(UIStyle.big_button_box(kind, true), 18, top_pad, 18, top_pad),
		UIStyle.padded(UIStyle.big_button_box(kind, true), 18, top_pad, 18, top_pad),
		UIStyle.padded(UIStyle.big_button_box(kind), 18, top_pad, 18, top_pad),
		color, 14 if primary else 13, 600, false, Color.WHITE if kind == "ghost" else null, null, color, 10.0)
	UIStyle.attach_motion(button, 1.015, 0.98)
	parent.add_child(button)

	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.add_theme_constant_override("separation", 12)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(row)
	var left_pad := Control.new()
	left_pad.custom_minimum_size = Vector2(18, 0)
	left_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(left_pad)
	var icon := UIStyle.label(glyph, 13, color, 400)
	icon.add_theme_font_override("font", UIStyle.icon_font(600))
	icon.custom_minimum_size = Vector2(18, 0)
	icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)
	var title := UIStyle.label(text, 14 if primary else 13, color, 600)
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(title)

	_buttons[id] = button
	match id:
		"resume":
			button.pressed.connect(func() -> void: resume_pressed.emit())
		"settings":
			button.pressed.connect(func() -> void: settings_pressed.emit())
		"guide":
			button.pressed.connect(func() -> void: guide_pressed.emit())
		"new_game":
			button.pressed.connect(func() -> void: new_game_pressed.emit())
		"main_menu":
			button.pressed.connect(func() -> void: main_menu_pressed.emit())


func _margin_wrap(child: Control, left: int, top: int, right: int, bottom: int) -> MarginContainer:
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", left)
	margin.add_theme_constant_override("margin_top", top)
	margin.add_theme_constant_override("margin_right", right)
	margin.add_theme_constant_override("margin_bottom", bottom)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(child)
	return margin


func _divider(color: Color) -> ColorRect:
	var line := ColorRect.new()
	line.color = color
	line.custom_minimum_size = Vector2(0, 1)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line
