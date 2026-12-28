class_name PauseMenu
extends CanvasLayer
## Pausenmenü der laufenden Schlacht im Sci-Fi-Konsolen-Design.
## Native Controls: Weiter, Einstellungen, Hilfe & Anleitung, Neue Schlacht,
## Zum Hauptmenü und Spiel verlassen. Esc setzt die Schlacht fort.

signal resume_pressed
signal settings_pressed
signal guide_pressed
signal save_pressed
signal new_game_pressed
signal main_menu_pressed
signal quit_pressed

const PANEL_WIDTH := 380.0

var _root: Control
var _panel: PanelContainer
var _open: bool = false
var _tween: Tween = null
var _buttons: Dictionary = {}
var _dim: ColorRect
var _subtitle: Label
var _save_status: Label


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
	_panel.modulate.a = 0.0
	_panel.scale = Vector2(0.94, 0.94)
	_update_pivot()
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.set_ignore_time_scale(true)
	_tween.set_parallel(true)
	_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_root, "modulate:a", 1.0, 0.16)
	_tween.tween_property(_panel, "modulate:a", 1.0, 0.20)
	_tween.tween_property(_panel, "scale", Vector2.ONE, 0.24)
	var resume_button: Button = _buttons.get("resume", null)
	if resume_button != null:
		resume_button.grab_focus.call_deferred()


func close() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_open = false
	_root.visible = false
	_root.modulate.a = 1.0
	_panel.modulate.a = 1.0
	_panel.scale = Vector2.ONE


func is_open() -> bool:
	return _open


func get_button(id: String) -> Button:
	return _buttons.get(id, null)


## Zeigt den tatsächlichen Speicherzustand im Pausenmenü (nie ein falsches Versprechen).
func set_save_status(text: String, ok: bool = true) -> void:
	if _save_status == null:
		return
	_save_status.text = text
	var color := UIStyle.TEXT_SOFT
	if not ok:
		color = UIStyle.DANGER_BRIGHT
	elif text.begins_with("Spielstand gespeichert") or text.begins_with("Sicherung"):
		color = UIStyle.SUCCESS_BRIGHT
	elif text.begins_with("Speicherung vorgemerkt"):
		color = UIStyle.WARNING
	_save_status.add_theme_color_override("font_color", color)


func get_save_status_text() -> String:
	return _save_status.text if _save_status != null else ""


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
	_root.resized.connect(_on_root_resized)

	# Weicher dunkler Schleier mit radialer Vignette.
	var gradient_tex := GradientTexture2D.new()
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.62, 1.0])
	gradient.colors = PackedColorArray([
		Color(0.015, 0.035, 0.06, 0.62),
		Color(0.01, 0.025, 0.045, 0.74),
		Color(0.005, 0.015, 0.03, 0.86),
	])
	gradient_tex.gradient = gradient
	gradient_tex.width = 256
	gradient_tex.height = 256
	gradient_tex.fill = GradientTexture2D.FILL_RADIAL
	gradient_tex.fill_from = Vector2(0.5, 0.5)
	gradient_tex.fill_to = Vector2(1.0, 1.0)
	var backdrop := TextureRect.new()
	backdrop.texture = gradient_tex
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_SCALE
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(backdrop)
	_dim = ColorRect.new()
	_dim.color = Color(0.008, 0.02, 0.038, 0.34)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(center)

	_panel = PanelContainer.new()
	_panel.name = "Panel"
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.holo_sheet_box(UIStyle.EMBER, 16.0), 20, 15, 20, 13))
	_panel.resized.connect(_update_pivot)
	center.add_child(_panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	_panel.add_child(col)

	# Kopf: Ember-Kante, Überschrift, Status-Tag.
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 9)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head)
	var accent_bar := ColorRect.new()
	accent_bar.color = UIStyle.EMBER
	accent_bar.custom_minimum_size = Vector2(3, 30)
	accent_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	accent_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(accent_bar)
	var title_box := VBoxContainer.new()
	title_box.add_theme_constant_override("separation", -2)
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(title_box)
	var eyebrow := UIStyle.eyebrow("Gefechtssteuerung", UIStyle.HOLO_SOFT)
	eyebrow.add_theme_font_size_override("font_size", 9)
	title_box.add_child(eyebrow)
	var title := UIStyle.label("Pause", 26, UIStyle.TEXT_BRIGHT, 700, true)
	title.add_theme_constant_override("line_spacing", -5)
	title_box.add_child(title)
	var chip := PanelContainer.new()
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chip.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.tag_box(UIStyle.AMBER), 6, 2, 6, 2))
	var chip_row := HBoxContainer.new()
	chip_row.add_theme_constant_override("separation", 4)
	chip_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(chip_row)
	chip_row.add_child(UIIcon.new("pause", UIStyle.AMBER, 9.0))
	chip_row.add_child(UIStyle.label("HALT", 9, UIStyle.AMBER, 700, false, false, 0.8))
	head.add_child(chip)

	_subtitle = UIStyle.label("Die Schlacht ist angehalten.", 11, UIStyle.TEXT_SOFT)
	var sub_margin := MarginContainer.new()
	sub_margin.add_theme_constant_override("margin_top", 7)
	sub_margin.add_theme_constant_override("margin_left", 12)
	sub_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub_margin.add_child(_subtitle)
	col.add_child(sub_margin)

	var divider_margin := MarginContainer.new()
	divider_margin.add_theme_constant_override("margin_top", 10)
	divider_margin.add_theme_constant_override("margin_bottom", 10)
	divider_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	divider_margin.add_child(_divider(Color(0.62, 0.82, 1.0, 0.16)))
	col.add_child(divider_margin)

	# Primäre Aktion als Ember-Platte.
	_add_button(col, "resume", "Weiter", "autostart", "primary", 44, 14)

	# Sekundäre Aktionen als ruhige Zeilenliste.
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 3)
	list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var list_margin := MarginContainer.new()
	list_margin.add_theme_constant_override("margin_top", 5)
	list_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	list_margin.add_child(list)
	col.add_child(list_margin)
	_add_button(list, "save", "Spiel speichern", "save", "ghost", 35, 13)
	_add_button(list, "settings", "Einstellungen", "settings", "ghost", 35, 13)
	_add_button(list, "guide", "Hilfe & Anleitung", "help", "ghost", 35, 13)
	_add_button(list, "new_game", "Neue Schlacht", "reset_view", "ghost", 35, 13)
	_add_button(list, "main_menu", "Zum Hauptmenü", "chevron_right", "ghost", 35, 13)

	var save_margin := MarginContainer.new()
	save_margin.add_theme_constant_override("margin_top", 6)
	save_margin.add_theme_constant_override("margin_left", 12)
	save_margin.add_theme_constant_override("margin_right", 6)
	save_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_save_status = UIStyle.label("Speicherpunkte entstehen nach jeder Welle.", 10, UIStyle.TEXT_SOFT)
	_save_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_save_status.add_theme_constant_override("line_spacing", 2)
	save_margin.add_child(_save_status)
	col.add_child(save_margin)

	var sep_margin := MarginContainer.new()
	sep_margin.add_theme_constant_override("margin_top", 5)
	sep_margin.add_theme_constant_override("margin_bottom", 5)
	sep_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sep_margin.add_child(_divider(Color(0.62, 0.82, 1.0, 0.12)))
	col.add_child(sep_margin)
	_add_button(col, "quit", "Spiel verlassen", "close", "danger", 33, 12)

	var hint_row := HBoxContainer.new()
	hint_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hint_row.add_theme_constant_override("separation", 5)
	hint_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hint_margin := MarginContainer.new()
	hint_margin.add_theme_constant_override("margin_top", 10)
	hint_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_margin.add_child(hint_row)
	col.add_child(hint_margin)
	hint_row.add_child(UIStyle.label("Esc", 10, UIStyle.KEYCAP_TEXT, 700))
	hint_row.add_child(UIStyle.label("setzt die Schlacht fort", 10, UIStyle.FOOTER_TEXT))

	_on_root_resized.call_deferred()


func _layout() -> void:
	if _panel == null:
		return
	var view := Vector2(1280, 720)
	if is_inside_tree():
		view = get_viewport().get_visible_rect().size
	if _root.size.x > 0.0 and _root.size.y > 0.0:
		view = _root.size
	_panel.custom_minimum_size = Vector2(minf(PANEL_WIDTH, maxf(300.0, view.x - 36.0)), 0.0)
	_update_pivot()


func _on_root_resized() -> void:
	_layout.call_deferred()


func _update_pivot() -> void:
	if _panel != null:
		_panel.pivot_offset = _panel.size * 0.5


func _add_button(parent: Control, id: String, text: String, icon_kind: String, kind: String, min_height: int, font_size: int) -> void:
	var text_color := UIStyle.TEXT
	var icon_color := UIStyle.ICE
	var box_kind := "ghost"
	match kind:
		"primary":
			text_color = UIStyle.SIGNAL_INK
			icon_color = UIStyle.SIGNAL_INK
			box_kind = "signal"
		"danger":
			text_color = Color("#ffe1e4")
			icon_color = Color("#ffb0b8")
			box_kind = "danger"
		"ghost":
			text_color = UIStyle.TEXT
			icon_color = UIStyle.ICE
	var button := Button.new()
	button.name = "Pause_" + id
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size = Vector2(0, min_height)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_ALL
	var top_pad := maxi(4, int((min_height - font_size - 6) * 0.5))
	UIStyle.apply_button(button,
		UIStyle.padded(UIStyle.command_button_box(box_kind), 36, top_pad, 10, top_pad),
		UIStyle.padded(UIStyle.command_button_box(box_kind, true), 36, top_pad, 10, top_pad),
		UIStyle.padded(UIStyle.command_button_box(box_kind, true), 36, top_pad, 10, top_pad),
		UIStyle.padded(UIStyle.command_button_box(box_kind, false, true), 36, top_pad, 10, top_pad),
		text_color, font_size, 700 if kind == "primary" else 600, false, null, null, text_color, 3.0)
	UIStyle.attach_motion(button, 1.012, 0.98)
	parent.add_child(button)

	var icon_size := 15.0 if kind == "primary" else 13.0
	var icon := UIIcon.new(icon_kind, icon_color, icon_size)
	icon.set_anchors_preset(Control.PRESET_CENTER_LEFT, true)
	icon.offset_left = 12.0
	icon.offset_right = 12.0 + icon_size
	icon.offset_top = -icon_size * 0.5
	icon.offset_bottom = icon_size * 0.5
	button.add_child(icon)

	_buttons[id] = button
	match id:
		"resume":
			button.pressed.connect(func() -> void: resume_pressed.emit())
		"settings":
			button.pressed.connect(func() -> void: settings_pressed.emit())
		"guide":
			button.pressed.connect(func() -> void: guide_pressed.emit())
		"save":
			button.pressed.connect(func() -> void: save_pressed.emit())
		"new_game":
			button.pressed.connect(func() -> void: new_game_pressed.emit())
		"main_menu":
			button.pressed.connect(func() -> void: main_menu_pressed.emit())
		"quit":
			button.pressed.connect(func() -> void: quit_pressed.emit())


func _divider(color: Color) -> ColorRect:
	var line := ColorRect.new()
	line.color = color
	line.custom_minimum_size = Vector2(0, 1)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line
