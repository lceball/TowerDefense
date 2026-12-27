class_name ConfirmDialog
extends CanvasLayer
## Kleiner Bestätigungsdialog (z. B. "Zum Hauptmenü zurückkehren?"), liegt über den
## Einstellungen. Schließen mit Esc oder "Hier bleiben", Bestätigen mit Enter.

signal confirmed

var _root: Control
var _title_label: Label
var _text_label: Label
var _ok_button: Button
var _cancel_button: Button
var _open: bool = false


func _ready() -> void:
	layer = 70
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.theme = UIStyle.build_theme()
	_root.visible = false
	add_child(_root)

	var dim := ColorRect.new()
	dim.color = Color(2.0 / 255.0, 6.0 / 255.0, 12.0 / 255.0, 0.66)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(center)

	var box := PanelContainer.new()
	box.custom_minimum_size = Vector2(408, 0)
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	box.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.holo_sheet_box(UIStyle.EMBER, 14.0), 18, 14, 18, 12))
	center.add_child(box)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	box.add_child(col)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 9)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head)
	var warn_bar := ColorRect.new()
	warn_bar.color = UIStyle.EMBER
	warn_bar.custom_minimum_size = Vector2(3, 16)
	warn_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	warn_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(warn_bar)
	var eyebrow := UIStyle.eyebrow("Bestätigung", UIStyle.EMBER)
	eyebrow.add_theme_font_size_override("font_size", 10)
	eyebrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(eyebrow)

	_title_label = UIStyle.label("Zum Hauptmenü zurückkehren?", 18, UIStyle.TEXT_BRIGHT, 600)
	col.add_child(_title_label)

	_text_label = UIStyle.label("", 12, UIStyle.TEXT_SOFT)
	_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_label.add_theme_constant_override("line_spacing", 2)
	col.add_child(_text_label)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 6)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(gap)

	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_END
	actions.add_theme_constant_override("separation", 8)
	col.add_child(actions)

	_cancel_button = _make_button("Hier bleiben", "ghost", UIStyle.TEXT)
	_cancel_button.pressed.connect(_on_cancel_pressed)
	actions.add_child(_cancel_button)

	_ok_button = _make_button("Zum Hauptmenü", "signal", UIStyle.SIGNAL_INK)
	_ok_button.pressed.connect(_on_ok_pressed)
	actions.add_child(_ok_button)


func open(title_text: String, text: String, ok_text: String = "Zum Hauptmenü") -> void:
	if not is_inside_tree():
		return
	_title_label.text = title_text
	_text_label.text = text
	_ok_button.text = ok_text
	_open = true
	AudioManager.play_ui("ui_dialog")
	_root.visible = true
	_root.modulate.a = 0.0
	var tween := create_tween()
	tween.set_ignore_time_scale(true)
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(_root, "modulate:a", 1.0, 0.16)
	_cancel_button.grab_focus.call_deferred()


func close() -> void:
	_open = false
	_root.visible = false


func is_open() -> bool:
	return _open


func press_ok() -> void:
	_on_ok_pressed()


func press_cancel() -> void:
	_on_cancel_pressed()


func _input(event: InputEvent) -> void:
	if not _open or not (event is InputEventKey):
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	# Enter/Leertaste löst den fokussierten Knopf aus (Standardfokus: „Hier bleiben“).
	# Nur Esc wird hier abgefangen, damit Enter nicht am Fokus vorbei bestätigt.
	if key.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_on_cancel_pressed()


func _on_ok_pressed() -> void:
	if not _open:
		return
	close()
	confirmed.emit()


func _on_cancel_pressed() -> void:
	if not _open:
		return
	close()


func _make_button(text: String, kind: String, color: Color) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 34)
	button.focus_mode = Control.FOCUS_ALL
	UIStyle.apply_button(button,
		UIStyle.padded(UIStyle.command_button_box(kind), 15, 6, 15, 6),
		UIStyle.padded(UIStyle.command_button_box(kind, true), 15, 6, 15, 6),
		UIStyle.padded(UIStyle.command_button_box(kind, true), 15, 6, 15, 6),
		UIStyle.padded(UIStyle.command_button_box(kind, false, true), 15, 6, 15, 6),
		color, 12, 700 if kind == "signal" else 600, false, null, null, null, 4.0)
	UIStyle.attach_motion(button, 1.03, 0.97)
	return button
