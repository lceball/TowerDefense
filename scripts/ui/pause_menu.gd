class_name PauseMenu
extends CanvasLayer
## Pausenmenü der laufenden Schlacht im Sci-Fi-Konsolen-Design.
## Native Controls: Weiter, Einstellungen, Hilfe & Anleitung, Neue Schlacht,
## Zum Hauptmenü und Spiel verlassen. Esc setzt die Schlacht fort.

signal resume_pressed
signal settings_pressed
signal guide_pressed
signal new_game_pressed
signal main_menu_pressed
signal quit_pressed

const PANEL_WIDTH := 440.0

var _root: Control
var _panel: PanelContainer
var _open: bool = false
var _tween: Tween = null
var _buttons: Dictionary = {}
var _dim: ColorRect
var _subtitle: Label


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
	_panel.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.holo_sheet_box(UIStyle.HOLO, 20.0), 28, 22, 28, 20))
	_panel.resized.connect(_update_pivot)
	center.add_child(_panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	_panel.add_child(col)

	# Kopf: Emblem, Überschrift, Status-Chip.
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head)
	var emblem := PanelContainer.new()
	emblem.custom_minimum_size = Vector2(48, 48)
	emblem.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	emblem.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.hud_inset_box(UIStyle.HOLO, true), 11, 11, 11, 11))
	emblem.add_child(UIIcon.new("pause", UIStyle.HOLO_BRIGHT, 24.0))
	head.add_child(emblem)
	var title_box := VBoxContainer.new()
	title_box.add_theme_constant_override("separation", -1)
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(title_box)
	title_box.add_child(UIStyle.eyebrow("Gefechtssteuerung", UIStyle.HOLO_SOFT))
	var title := UIStyle.label("Pause", 34, UIStyle.TEXT_BRIGHT, 700, true)
	title.add_theme_constant_override("line_spacing", -6)
	title_box.add_child(title)
	var chip := PanelContainer.new()
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chip.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.hud_inset_box(UIStyle.AMBER), 8, 4, 8, 4))
	var chip_row := HBoxContainer.new()
	chip_row.add_theme_constant_override("separation", 5)
	chip_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(chip_row)
	chip_row.add_child(UIIcon.new("pause", UIStyle.AMBER, 10.0))
	chip_row.add_child(UIStyle.label("HALT", 11, UIStyle.AMBER, 700, false, false, 0.8))
	head.add_child(chip)

	_subtitle = UIStyle.label("Die Schlacht ist angehalten.", 13, UIStyle.TEXT_SOFT)
	var sub_margin := MarginContainer.new()
	sub_margin.add_theme_constant_override("margin_top", 8)
	sub_margin.add_theme_constant_override("margin_left", 2)
	sub_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub_margin.add_child(_subtitle)
	col.add_child(sub_margin)

	var divider_margin := MarginContainer.new()
	divider_margin.add_theme_constant_override("margin_top", 12)
	divider_margin.add_theme_constant_override("margin_bottom", 12)
	divider_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	divider_margin.add_child(_divider(Color(UIStyle.HOLO.r, UIStyle.HOLO.g, UIStyle.HOLO.b, 0.24)))
	col.add_child(divider_margin)

	# Primäre Aktion
	_add_button(col, "resume", "Weiter", "autostart", "primary", 46, 15)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 8)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(gap)

	# Sekundäre Aktionen im 2er-Raster
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	col.add_child(grid)
	_add_button(grid, "settings", "Einstellungen", "settings", "neutral", 40, 13)
	_add_button(grid, "guide", "Hilfe & Anleitung", "help", "neutral", 40, 13)
	_add_button(grid, "new_game", "Neue Schlacht", "reset_view", "neutral", 40, 13)
	_add_button(grid, "main_menu", "Zum Hauptmenü", "chevron_right", "ghost", 40, 13)

	var gap2 := Control.new()
	gap2.custom_minimum_size = Vector2(0, 8)
	gap2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(gap2)
	_add_button(col, "quit", "Spiel verlassen", "close", "danger", 38, 13)

	var hint_row := HBoxContainer.new()
	hint_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hint_row.add_theme_constant_override("separation", 6)
	hint_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hint_margin := MarginContainer.new()
	hint_margin.add_theme_constant_override("margin_top", 12)
	hint_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_margin.add_child(hint_row)
	col.add_child(hint_margin)
	hint_row.add_child(UIStyle.label("Esc", 11, UIStyle.KEYCAP_TEXT, 700))
	hint_row.add_child(UIStyle.label("setzt die Schlacht fort", 11, UIStyle.FOOTER_TEXT))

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
	match kind:
		"primary":
			text_color = Color("#f2fbff")
		"danger":
			text_color = Color("#ffe1e4")
		"ghost":
			text_color = UIStyle.BTN_GHOST_TEXT
	var button := Button.new()
	button.name = "Pause_" + id
	button.text = text
	button.custom_minimum_size = Vector2(0, min_height)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_ALL
	var top_pad := maxi(6, int((min_height - font_size - 8) * 0.5))
	UIStyle.apply_button(button,
		UIStyle.padded(UIStyle.holo_button_box(kind), 34, top_pad, 12, top_pad),
		UIStyle.padded(UIStyle.holo_button_box(kind, true), 34, top_pad, 12, top_pad),
		UIStyle.padded(UIStyle.holo_button_box(kind, true), 34, top_pad, 12, top_pad),
		UIStyle.padded(UIStyle.holo_button_box(kind, false, true), 34, top_pad, 12, top_pad),
		text_color, font_size, 600 if kind != "primary" else 700, kind == "primary", null, null, text_color, 3.0)
	UIStyle.attach_motion(button, 1.012, 0.98)
	parent.add_child(button)

	var icon_color := text_color
	if kind == "primary":
		icon_color = UIStyle.HOLO_BRIGHT
	elif kind == "danger":
		icon_color = Color("#ffb0b8")
	var icon := UIIcon.new(icon_kind, icon_color, 16.0)
	icon.size = Vector2(16, 16)
	icon.set_anchors_preset(Control.PRESET_CENTER_LEFT, true)
	icon.offset_left = 15.0
	icon.offset_right = 31.0
	icon.offset_top = -8.0
	icon.offset_bottom = 8.0
	button.add_child(icon)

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
		"quit":
			button.pressed.connect(func() -> void: quit_pressed.emit())


func _divider(color: Color) -> ColorRect:
	var line := ColorRect.new()
	line.color = color
	line.custom_minimum_size = Vector2(0, 1)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line
