class_name DisplayConfirmDialog
extends CanvasLayer
## Bestätigungsdialog für Anzeigeänderungen (Auflösung, Fenstermodus). Die neue Einstellung
## ist bereits vorübergehend aktiv; bestätigt der Spieler nicht innerhalb der Frist,
## wird automatisch die vorherige Anzeige wiederhergestellt (Game).
## Enter/Leertaste = Behalten, Esc = Zurück.

signal confirmed
signal reverted

const TIMEOUT_SECONDS := 10.0

var _root: Control
var _title_label: Label
var _text_label: Label
var _countdown_label: Label
var _ok_button: Button
var _revert_button: Button
var _open: bool = false
var _remaining: float = 0.0
var _total: float = TIMEOUT_SECONDS


func _ready() -> void:
	layer = 72
	process_mode = Node.PROCESS_MODE_ALWAYS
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
	box.custom_minimum_size = Vector2(480, 0)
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
	var glyph := UIStyle.label("▣", 14, UIStyle.WARNING, 700)
	glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_child(glyph)
	head.add_child(badge)
	var eyebrow := UIStyle.eyebrow("Anzeige bestätigen", UIStyle.WARNING)
	eyebrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(eyebrow)

	_title_label = UIStyle.label("Neue Anzeige übernehmen?", 20, UIStyle.TEXT_BRIGHT, 600, true)
	col.add_child(_title_label)

	_text_label = UIStyle.label("", 13, UIStyle.TEXT_SOFT)
	_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_label.add_theme_constant_override("line_spacing", 3)
	col.add_child(_text_label)

	_countdown_label = UIStyle.label("", 13, UIStyle.WARNING, 600)
	col.add_child(_countdown_label)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 6)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(gap)

	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_END
	actions.add_theme_constant_override("separation", 8)
	col.add_child(actions)

	_revert_button = _make_button("Zurück", "default", UIStyle.TEXT)
	_revert_button.pressed.connect(_on_revert_pressed)
	actions.add_child(_revert_button)

	_ok_button = _make_button("Behalten", "primary", Color.WHITE)
	_ok_button.pressed.connect(_on_ok_pressed)
	actions.add_child(_ok_button)
	set_process(false)


func open(summary: String, timeout_seconds: float = TIMEOUT_SECONDS) -> void:
	if not is_inside_tree():
		return
	_text_label.text = "%s\nNicht bestätigt → automatische Rückkehr zur vorherigen Anzeige." % summary
	_total = maxf(timeout_seconds, 0.1)
	_remaining = _total
	_open = true
	AudioManager.play_ui("ui_dialog")
	_root.visible = true
	_root.modulate.a = 0.0
	_update_countdown()
	set_process(true)
	var tween := create_tween()
	tween.set_ignore_time_scale(true)
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(_root, "modulate:a", 1.0, 0.16)
	_ok_button.grab_focus.call_deferred()


func close() -> void:
	_open = false
	_root.visible = false
	set_process(false)


func is_open() -> bool:
	return _open


func get_remaining() -> float:
	return _remaining


func get_text() -> String:
	return _text_label.text


func press_confirm() -> void:
	_on_ok_pressed()


func press_revert() -> void:
	_on_revert_pressed()


## Zählt die Frist herunter; bei Ablauf wird automatisch zurückgesetzt. Auch für Tests.
func advance(delta: float) -> void:
	if not _open or delta <= 0.0:
		return
	_remaining = maxf(0.0, _remaining - delta)
	_update_countdown()
	if _remaining <= 0.0:
		close()
		reverted.emit()


func _process(delta: float) -> void:
	if _open:
		advance(delta)


func _update_countdown() -> void:
	_countdown_label.text = "Automatische Rückkehr in %d s" % int(ceil(_remaining))


func _input(event: InputEvent) -> void:
	if not _open or not (event is InputEventKey):
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	if key.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_on_revert_pressed()
	elif key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER:
		get_viewport().set_input_as_handled()
		_on_ok_pressed()


func _on_ok_pressed() -> void:
	if not _open:
		return
	close()
	confirmed.emit()


func _on_revert_pressed() -> void:
	if not _open:
		return
	close()
	reverted.emit()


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
