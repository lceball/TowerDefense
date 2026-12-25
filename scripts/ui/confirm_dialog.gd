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
	box.custom_minimum_size = Vector2(450, 0)
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	box.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.confirm_box(), 22, 20, 22, 18))
	center.add_child(box)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	box.add_child(col)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 9)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head)
	var badge := PanelContainer.new()
	badge.custom_minimum_size = Vector2(26, 26)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_theme_stylebox_override("panel", UIStyle.icon_badge_box(UIStyle.WARNING, 13.0))
	var glyph := UIStyle.label("!", 14, UIStyle.WARNING, 700)
	glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_child(glyph)
	head.add_child(badge)
	var eyebrow := UIStyle.eyebrow("Bestätigung", UIStyle.WARNING)
	eyebrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(eyebrow)

	_title_label = UIStyle.label("Zum Hauptmenü zurückkehren?", 20, UIStyle.TEXT_BRIGHT, 600, true)
	col.add_child(_title_label)

	_text_label = UIStyle.label("", 13, UIStyle.TEXT_SOFT)
	_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_label.add_theme_constant_override("line_spacing", 3)
	col.add_child(_text_label)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 6)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(gap)

	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_END
	actions.add_theme_constant_override("separation", 8)
	col.add_child(actions)

	_cancel_button = _make_button("Hier bleiben", "default", UIStyle.TEXT)
	_cancel_button.pressed.connect(_on_cancel_pressed)
	actions.add_child(_cancel_button)

	_ok_button = _make_button("Zum Hauptmenü", "primary", Color.WHITE)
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
	button.focus_mode = Control.FOCUS_ALL
	UIStyle.apply_button(button,
		UIStyle.padded(UIStyle.dialog_button_box(kind, false), 16, 9, 16, 9),
		UIStyle.padded(UIStyle.dialog_button_box(kind, true), 16, 9, 16, 9),
		UIStyle.padded(UIStyle.dialog_button_box(kind, true), 16, 9, 16, 9),
		UIStyle.padded(UIStyle.dialog_button_box(kind, false), 16, 9, 16, 9),
		color, 13, 600, true, null, null, null, 9.0)
	UIStyle.attach_motion(button, 1.03, 0.97)
	return button
