class_name UIIcon
extends Control
## Vektorbasiertes HUD-Icon im Stil einer taktischen Sci-Fi-Konsole.
## Wird nur bei Größen-/Farbwechsel neu gezeichnet; keine Texturen, keine Shader.

var kind: String = "backpack"
var icon_color: Color = UIStyle.ICON_TEXT
var accent_color: Color = Color(0.0, 0.0, 0.0, 0.0)

var _line_w: float = 1.8
var _scale: float = 1.0
var _offset: Vector2 = Vector2.ZERO


func _init(icon_kind: String = "backpack", color: Color = UIStyle.ICON_TEXT, pixel_size: float = 20.0) -> void:
	kind = icon_kind
	icon_color = color
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(pixel_size, pixel_size)
	size = Vector2(pixel_size, pixel_size)
	focus_mode = Control.FOCUS_NONE


func set_icon(new_kind: String, color: Color = UIStyle.ICON_TEXT) -> void:
	kind = new_kind
	icon_color = color
	queue_redraw()


func set_colors(color: Color, accent: Color = Color(0.0, 0.0, 0.0, 0.0)) -> void:
	icon_color = color
	accent_color = accent
	queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	if size.x <= 1.0 or size.y <= 1.0:
		return
	_scale = minf(size.x, size.y) / 24.0
	_offset = Vector2((size.x - 24.0 * _scale) * 0.5, (size.y - 24.0 * _scale) * 0.5)
	_line_w = 1.9
	var c := icon_color
	match kind:
		"backpack":
			_draw_backpack(c)
		"credits":
			_draw_credits(c)
		"lives":
			_draw_lives(c)
		"wave":
			_draw_wave(c)
		"enemy":
			_draw_enemy(c)
		"towers":
			_draw_tower(c)
		"sound", "sound_on":
			_draw_sound(c, true)
		"sound_off":
			_draw_sound(c, false)
		"reset_view":
			_draw_reset(c)
		"pause":
			_draw_pause(c)
		"help":
			_draw_help(c)
		"settings":
			_draw_settings(c)
		"upgrade":
			_draw_upgrade(c)
		"sell":
			_draw_sell(c)
		"autostart":
			_draw_autostart(c)
		"speed":
			_draw_speed(c)
		"check":
			_polyline([Vector2(5, 12), Vector2(10, 17), Vector2(19, 7)], c, 2.6)
		"star":
			_poly(_star_points(Vector2(12, 12), 9.5, 4.2), c)
		"close":
			_polyline([Vector2(6, 6), Vector2(18, 18)], c, 2.4)
			_polyline([Vector2(18, 6), Vector2(6, 18)], c, 2.4)
		"squad":
			_draw_squad(c)
		"boss":
			_draw_boss(c)
		"clock":
			_arc(Vector2(12, 12), 8.0, 0.0, TAU, c, 1.9)
			_polyline([Vector2(12, 7), Vector2(12, 12), Vector2(16, 14)], c, 2.0)
		"chevron_right":
			_polyline([Vector2(9, 5), Vector2(16, 12), Vector2(9, 19)], c, 2.2)
		"info":
			_arc(Vector2(12, 12), 8.5, 0.0, TAU, c, 1.8)
			_polyline([Vector2(12, 11), Vector2(12, 17)], c, 2.2)
			_circle(Vector2(12, 7.5), 1.2, c)
		"save":
			# Speichermodul: Diskette mit Etikett und Schreibschutzfenster.
			_polyline([Vector2(4.5, 4.5), Vector2(17, 4.5), Vector2(19.5, 7), Vector2(19.5, 19.5), Vector2(4.5, 19.5), Vector2(4.5, 4.5)], c, 1.8)
			_polyline([Vector2(8, 4.5), Vector2(8, 9.5), Vector2(15.5, 9.5), Vector2(15.5, 4.5)], c, 1.6)
			_poly([Vector2(8, 14.5), Vector2(16, 14.5), Vector2(16, 19.5), Vector2(8, 19.5)], c, 0.35)
			_polyline([Vector2(8, 14.5), Vector2(16, 14.5), Vector2(16, 19.5), Vector2(8, 19.5), Vector2(8, 14.5)], c, 1.5)
		"skill":
			# Skill-Tree: Wurzelknoten mit zwei Abzweigen.
			_arc(Vector2(12, 5.6), 2.5, 0.0, TAU, c, 1.8)
			_arc(Vector2(6.2, 18.0), 2.5, 0.0, TAU, c, 1.8)
			_arc(Vector2(17.8, 18.0), 2.5, 0.0, TAU, c, 1.8)
			_polyline([Vector2(12, 8.1), Vector2(12, 12.2), Vector2(7.2, 15.4)], c, 1.8)
			_polyline([Vector2(12, 12.2), Vector2(16.8, 15.4)], c, 1.8)
			_circle(Vector2(12, 12.2), 1.25, accent_color if accent_color.a > 0.0 else c)
		_:
			_arc(Vector2(12, 12), 8.0, 0.0, TAU, c, 2.0)


# --- Einzelne Motive ----------------------------------------------------------

func _draw_backpack(c: Color) -> void:
	# Tragegriff, Deckel, Korpus, Fronttasche und Verschluss.
	_polyline([Vector2(8.5, 6), Vector2(8.5, 4), Vector2(15.5, 4), Vector2(15.5, 6)], c, 1.7)
	_poly([Vector2(4.5, 9), Vector2(7, 6), Vector2(17, 6), Vector2(19.5, 9), Vector2(19.5, 20.5), Vector2(4.5, 20.5)], c, 0.88)
	_polyline([Vector2(5, 11.5), Vector2(19, 11.5)], Color(0.03, 0.07, 0.11, 0.9), 1.5)
	_polyline([Vector2(8, 15.5), Vector2(8, 18.5), Vector2(16, 18.5), Vector2(16, 15.5)], _contrast_ink(), 1.7)
	_poly([Vector2(10.6, 9.0), Vector2(13.4, 9.0), Vector2(13.4, 11.6), Vector2(10.6, 11.6)], _contrast_ink(), 0.95)
	_polyline([Vector2(2.6, 11), Vector2(2.6, 19)], c, 1.5)
	_polyline([Vector2(21.4, 11), Vector2(21.4, 19)], c, 1.5)
	if accent_color.a > 0.0:
		_circle(Vector2(17.0, 8.6), 1.35, accent_color)


func _draw_credits(c: Color) -> void:
	_poly([Vector2(12, 2.2), Vector2(20, 6.8), Vector2(20, 17.2), Vector2(12, 21.8), Vector2(4, 17.2), Vector2(4, 6.8)], c, 0.22)
	_polyline([Vector2(12, 2.2), Vector2(20, 6.8), Vector2(20, 17.2), Vector2(12, 21.8), Vector2(4, 17.2), Vector2(4, 6.8), Vector2(12, 2.2)], c, 1.9)
	_poly([Vector2(12, 6.6), Vector2(16.2, 12), Vector2(12, 17.4), Vector2(7.8, 12)], c, 1.0)
	_polyline([Vector2(7.4, 12), Vector2(16.6, 12)], _contrast_ink(), 1.3)


func _draw_lives(c: Color) -> void:
	_poly([Vector2(12, 2.4), Vector2(20, 6.2), Vector2(20, 13.2), Vector2(12, 21.8), Vector2(4, 13.2), Vector2(4, 6.2)], c, 0.22)
	_polyline([Vector2(12, 2.4), Vector2(20, 6.2), Vector2(20, 13.2), Vector2(12, 21.8), Vector2(4, 13.2), Vector2(4, 6.2), Vector2(12, 2.4)], c, 1.9)
	_polyline([Vector2(12, 8), Vector2(12, 15.4)], c, 2.1)
	_polyline([Vector2(8.3, 11.7), Vector2(15.7, 11.7)], c, 2.1)


func _draw_wave(c: Color) -> void:
	_polyline([Vector2(5, 5.5), Vector2(12, 12), Vector2(5, 18.5)], c, 2.3)
	_polyline([Vector2(12.5, 5.5), Vector2(19.5, 12), Vector2(12.5, 18.5)], c, 2.3)


func _draw_enemy(c: Color) -> void:
	_arc(Vector2(12, 12), 7.2, 0.0, TAU, c, 1.9)
	_circle(Vector2(12, 12), 2.0, c)
	_polyline([Vector2(12, 1.8), Vector2(12, 6.2)], c, 1.9)
	_polyline([Vector2(12, 17.8), Vector2(12, 22.2)], c, 1.9)
	_polyline([Vector2(1.8, 12), Vector2(6.2, 12)], c, 1.9)
	_polyline([Vector2(17.8, 12), Vector2(22.2, 12)], c, 1.9)


func _draw_tower(c: Color) -> void:
	_poly([Vector2(4.5, 20.5), Vector2(19.5, 20.5), Vector2(16.5, 15.6), Vector2(7.5, 15.6)], c, 0.9)
	_arc(Vector2(12, 13.2), 4.4, PI, TAU, c, 2.1)
	_polyline([Vector2(14.2, 11.2), Vector2(21.2, 7.6)], c, 2.5)
	_polyline([Vector2(9.0, 20.5), Vector2(9.0, 15.6)], _contrast_ink(), 1.3)


func _draw_sound(c: Color, on: bool) -> void:
	_poly([Vector2(3.8, 9.2), Vector2(7.8, 9.2), Vector2(12.8, 5.2), Vector2(12.8, 18.8), Vector2(7.8, 14.8), Vector2(3.8, 14.8)], c, 0.95)
	if on:
		_arc(Vector2(13.2, 12), 4.4, -0.85, 0.85, c, 1.9)
		_arc(Vector2(13.2, 12), 7.4, -0.75, 0.75, c, 1.9)
	else:
		_polyline([Vector2(16.0, 9.0), Vector2(21.0, 15.0)], c, 2.1)
		_polyline([Vector2(21.0, 9.0), Vector2(16.0, 15.0)], c, 2.1)


func _draw_reset(c: Color) -> void:
	_arc(Vector2(12, 12.6), 7.2, -2.7, 1.5, c, 2.0)
	_poly([Vector2(6.4, 2.9), Vector2(6.9, 9.4), Vector2(12.8, 6.4)], c, 1.0)


func _draw_pause(c: Color) -> void:
	_poly([Vector2(6.6, 4.8), Vector2(10.2, 4.8), Vector2(10.2, 19.2), Vector2(6.6, 19.2)], c, 0.95)
	_poly([Vector2(13.8, 4.8), Vector2(17.4, 4.8), Vector2(17.4, 19.2), Vector2(13.8, 19.2)], c, 0.95)


func _draw_help(c: Color) -> void:
	_arc(Vector2(12, 12), 8.6, 0.0, TAU, c, 1.8)
	var font := UIStyle.body_font(700)
	var font_size := int(round(15.0 * _scale))
	var text_size := font.get_string_size("?", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var baseline := Vector2(12.0 * _scale + _offset.x - text_size.x * 0.5, 12.0 * _scale + _offset.y + text_size.y * 0.5 - 3.0 * _scale)
	draw_string(font, baseline, "?", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, c)


func _draw_settings(c: Color) -> void:
	for i in 8:
		var angle := float(i) * TAU / 8.0 + TAU / 16.0
		var dir := Vector2(cos(angle), sin(angle))
		_polyline([dir * 5.6, dir * 9.6], c, 2.6)
	_arc(Vector2(12, 12), 5.2, 0.0, TAU, c, 2.2)
	_circle(Vector2(12, 12), 2.0, c)


func _draw_upgrade(c: Color) -> void:
	_polyline([Vector2(5.5, 11.2), Vector2(12, 4.8), Vector2(18.5, 11.2)], c, 2.4)
	_polyline([Vector2(5.5, 17.8), Vector2(12, 11.4), Vector2(18.5, 17.8)], c, 2.4)
	_polyline([Vector2(6.5, 21.0), Vector2(17.5, 21.0)], accent_color if accent_color.a > 0.0 else c, 2.0)


func _draw_sell(c: Color) -> void:
	_poly([Vector2(5, 3.4), Vector2(19, 3.4), Vector2(21.4, 6.2), Vector2(21.4, 19.6), Vector2(2.6, 19.6), Vector2(2.6, 6.2)], c, 0.20)
	_polyline([Vector2(5, 3.4), Vector2(19, 3.4), Vector2(21.4, 6.2), Vector2(21.4, 19.6), Vector2(2.6, 19.6), Vector2(2.6, 6.2), Vector2(5, 3.4)], c, 1.8)
	_polyline([Vector2(12, 7.2), Vector2(12, 15.8)], c, 2.1)
	_polyline([Vector2(8.3, 12.2), Vector2(12, 16.0), Vector2(15.7, 12.2)], c, 2.1)


func _draw_autostart(c: Color) -> void:
	_arc(Vector2(12, 12), 7.6, -2.4, 2.2, c, 1.9)
	_poly([Vector2(15.8, 3.4), Vector2(18.6, 8.4), Vector2(13.0, 7.6)], c, 1.0)
	_poly([Vector2(9.6, 8.2), Vector2(16.2, 12), Vector2(9.6, 15.8)], c, 0.95)


func _draw_speed(c: Color) -> void:
	_poly([Vector2(13.6, 1.8), Vector2(4.8, 13.4), Vector2(10.6, 13.4), Vector2(8.8, 22.2), Vector2(19.2, 10.2), Vector2(13.0, 10.2)], c, 0.95)


func _draw_squad(c: Color) -> void:
	_circle(Vector2(12, 8.2), 3.2, c)
	_polyline([Vector2(6.6, 20.4), Vector2(7.4, 16.2), Vector2(12, 14.2), Vector2(16.6, 16.2), Vector2(17.4, 20.4)], c, 2.0)
	_circle(Vector2(4.6, 10.8), 2.0, Color(c.r, c.g, c.b, 0.7))
	_circle(Vector2(19.4, 10.8), 2.0, Color(c.r, c.g, c.b, 0.7))
	_polyline([Vector2(2.8, 19.0), Vector2(3.4, 16.6), Vector2(5.6, 15.4)], Color(c.r, c.g, c.b, 0.7), 1.6)
	_polyline([Vector2(21.2, 19.0), Vector2(20.6, 16.6), Vector2(18.4, 15.4)], Color(c.r, c.g, c.b, 0.7), 1.6)


func _draw_boss(c: Color) -> void:
	_poly([Vector2(12, 2.4), Vector2(22, 20.4), Vector2(2, 20.4)], c, 0.20)
	_polyline([Vector2(12, 2.4), Vector2(22, 20.4), Vector2(2, 20.4), Vector2(12, 2.4)], c, 1.9)
	_polyline([Vector2(12, 8.6), Vector2(12, 14.6)], c, 2.2)
	_circle(Vector2(12, 17.6), 1.2, c)


# --- Zeichen-Helfer -----------------------------------------------------------

func _contrast_ink() -> Color:
	var luma := icon_color.r * 0.299 + icon_color.g * 0.587 + icon_color.b * 0.114
	return Color(0.03, 0.07, 0.11, 0.92) if luma > 0.55 else Color(0.92, 0.97, 1.0, 0.95)


func _p(point: Vector2) -> Vector2:
	return _offset + point * _scale


func _points(raw: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for item in raw:
		out.append(_p(item))
	return out


func _poly(raw: Array, color: Color, alpha: float = 1.0) -> void:
	if raw.size() < 3:
		return
	draw_colored_polygon(_points(raw), Color(color.r, color.g, color.b, color.a * alpha))


func _polyline(raw: Array, color: Color, width: float = 2.0) -> void:
	if raw.size() < 2:
		return
	draw_polyline(_points(raw), color, maxf(1.0, width * _scale), true)


func _arc(center: Vector2, radius: float, start_angle: float, end_angle: float, color: Color, width: float = 2.0) -> void:
	draw_arc(_p(center), radius * _scale, start_angle, end_angle, 28, color, maxf(1.0, width * _scale), true)


func _circle(center: Vector2, radius: float, color: Color) -> void:
	draw_circle(_p(center), radius * _scale, color)


func _star_points(center: Vector2, outer: float, inner: float) -> Array:
	var pts: Array = []
	for i in 10:
		var angle := -PI * 0.5 + float(i) * PI / 5.0
		var radius := outer if i % 2 == 0 else inner
		pts.append(center + Vector2(cos(angle), sin(angle)) * radius)
	return pts
