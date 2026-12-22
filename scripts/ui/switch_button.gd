class_name SwitchButton
extends Control
## Nativer Kippschalter im Stil der alten Einstellungen (42 x 24 px, CSS ".switch").
## Aus: dunkelblau mit grauem Knopf. Ein: blau mit blauem Rand und weißem Knopf.

signal toggled(pressed: bool)

const TRACK_SIZE := Vector2(42.0, 24.0)
const KNOB_RADIUS := 8.0
const KNOB_OFF_X := 11.0
const KNOB_ON_X := 31.0

var _pressed: bool = false
var _knob: float = 0.0
var _tween: Tween = null


func _init() -> void:
	custom_minimum_size = TRACK_SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func is_pressed() -> bool:
	return _pressed


## Setzt den Zustand ohne Signal. instant = true überspringt die kurze Animation.
func set_pressed_no_signal(value: bool, instant: bool = false) -> void:
	_pressed = value
	var target := 1.0 if value else 0.0
	if instant or not is_inside_tree():
		if _tween != null and _tween.is_valid():
			_tween.kill()
		_knob = target
		queue_redraw()
		return
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.set_ignore_time_scale(true)
	_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.tween_method(_set_knob, _knob, target, 0.15)
	queue_redraw()


func toggle() -> void:
	set_pressed_no_signal(not _pressed)
	toggled.emit(_pressed)


func _set_knob(value: float) -> void:
	_knob = value
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.button_index == MOUSE_BUTTON_LEFT and mouse.pressed:
			grab_focus()
			toggle()
			accept_event()
	elif event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo and (key.keycode == KEY_SPACE or key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER):
			toggle()
			accept_event()


func _draw() -> void:
	var track := GlassStyleBox.new()
	track.corner_radius = TRACK_SIZE.y * 0.5
	track.border_width = 1.0
	track.highlight_color = Color(0.0, 0.0, 0.0, 0.0)
	track.shadow_size = 0.0
	track.shadow_color = Color(0.0, 0.0, 0.0, 0.0)
	var fill := UIStyle.SWITCH_ON_BG if _pressed else UIStyle.SWITCH_OFF_BG
	track.fill_top = fill
	track.fill_bottom = fill
	track.border_color = UIStyle.SWITCH_ON_BORDER if _pressed else UIStyle.SWITCH_OFF_BORDER
	draw_style_box(track, Rect2(Vector2.ZERO, TRACK_SIZE))
	var k := clampf(_knob, 0.0, 1.0)
	draw_circle(Vector2(lerpf(KNOB_OFF_X, KNOB_ON_X, k), TRACK_SIZE.y * 0.5), KNOB_RADIUS, UIStyle.SWITCH_OFF_KNOB.lerp(UIStyle.SWITCH_ON_KNOB, k), true, -1.0, true)
	if has_focus():
		draw_style_box(UIStyle.focus_box(14.0), Rect2(-3.0, -3.0, TRACK_SIZE.x + 6.0, TRACK_SIZE.y + 6.0))
